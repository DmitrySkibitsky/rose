// The raw statement API (step, column types, columnBlobInto) reads values
// without a Row object and a Dart string per cell; package:sqlite3 marks it
// experimental, so the driver tests cover every use of it.
// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:sqlite3/sqlite3.dart';

import '../../core/chunk_builder.dart';
import '../../core/chunk_codec.dart';
import '../database_connection.dart';
import 'sql_splitter.dart';
import '../worker/worker_protocol.dart';

/// Rows in the first chunk: small, so the first rows show up quickly.
const _firstChunkRows = 500;

/// Cells per later chunk, and the row limits around it.
const _chunkCells = 200000;
const _minChunkRows = 500;
const _maxChunkRows = 20000;

/// SQLITE_INTERRUPT: the statement was stopped by `sqlite3_interrupt`.
const _interrupted = 9;

/// Entry point of the isolate that owns one SQLite connection.
void sqliteWorkerMain((SendPort, (String, bool)) message) {
  final (replies, (path, readOnly)) = message;
  final Database db;
  try {
    db = sqlite3.open(
      path,
      mode: readOnly ? OpenMode.readOnly : OpenMode.readWrite,
    );
  } on SqliteException catch (e) {
    replies.send(
      OpenFailedReply(SqlException(e.message, code: e.extendedResultCode)),
    );
    return;
  }
  final commands = ReceivePort();
  replies.send(
    OpenedReply(commands.sendPort, handleAddress: db.handle.address),
  );
  final worker = SqliteRunner(db, replies);
  commands.listen((command) {
    switch (command as WorkerCommand) {
      case ExecuteCommand(:final id, :final sql, :final fetchLimit):
        // Not awaited: commands keep arriving while the query runs.
        unawaited(worker.execute(id, sql, fetchLimit));
      case FetchMoreCommand(:final id, :final limit):
        worker.fetchMore(id, limit);
      case CancelCommand(:final id):
        worker.cancel(id);
      case CloseCommand():
        worker.cancel(worker.current);
        db.close();
        commands.close();
    }
  });
}

/// Runs scripts on [db] for one worker, one at a time, and streams their
/// results to [replies]: the SQLite driver's, and the Access driver's on its
/// copy of the file's tables.
class SqliteRunner(
  final Database db,
  final SendPort replies, {

  /// Runs before a script, with a check whether it was cancelled since:
  /// the Access driver reads the tables the script names here.
  final Future<void> Function(String sql, bool Function() cancelled)? prepare,

  /// Rewrites each statement before SQLite prepares it: the Access driver
  /// translates Access SQL. A [SqlException] it throws has its offset in
  /// the statement.
  final String Function(String statement)? translate,

  /// Runs a statement that returns no rows, by calling `run`: the Access
  /// driver writes the copy's changes into its file around it. A
  /// [SqlException] it throws fails the statement.
  final void Function(String statement, void Function() run)? guardWrite,
}) {
  int current = -1;
  bool _cancelled = false;

  /// Completed by [fetchMore] or [cancel] while the query is paused; the
  /// value is the new row limit, -1 meaning "no limit", null "cancelled".
  Completer<int?>? _resume;

  late final _statements = StatementReporter(replies);

  void fetchMore(int id, int? limit) {
    if (id != current) return;
    _resume?.complete(limit ?? -1);
    _resume = null;
  }

  void cancel(int id) {
    if (id != current) return;
    _cancelled = true;
    _resume?.complete(null);
    _resume = null;
  }

  Future<void> execute(int id, String sql, int fetchLimit) async {
    current = id;
    _cancelled = false;
    try {
      await prepare?.call(sql, () => _cancelled);
      if (_cancelled) {
        replies.send(
          FinishedReply(
            id,
            rows: 0,
            affectedRows: 0,
            statements: 0,
            elapsedMicros: 0,
            cancelled: true,
          ),
        );
        return;
      }
      await _execute(id, sql, fetchLimit);
    } on Object catch (e, stack) {
      replies.send(FailedReply.unexpected(id, e, stack));
    } finally {
      current = -1;
    }
  }

  Future<void> _execute(int id, String sql, int fetchLimit) async {
    final watch = Stopwatch()..start();
    final ranges = splitSqliteStatements(sql);
    var affected = 0;
    var statements = 0;
    var rows = 0;

    for (var i = 0; i < ranges.length && !_cancelled; i++) {
      final range = ranges[i];
      _statements.start(id, range.start, range.end);
      var text = sql.substring(range.start, range.end);
      if (translate case final translate?) {
        try {
          text = translate(text);
        } on SqlException catch (e) {
          replies.send(FailedReply(id, _translationError(e, range)));
          return;
        }
      }
      final PreparedStatement statement;
      try {
        statement = db.prepare(text);
      } on SqliteException catch (e) {
        replies.send(FailedReply(id, _error(e, sql, range)));
        return;
      }
      try {
        if (statement.raw.columnCount > 0) {
          // Only the last statement's rows are shown; earlier ones still run.
          final shown = i == ranges.length - 1;
          rows = await _readRows(id, statement, shown ? fetchLimit : -1, shown);
        } else {
          var changed = 0;
          // Counted right after the statement: a guard runs statements of
          // its own.
          void run() {
            statement.execute();
            changed = _changesRows(statement, text) ? db.updatedRows : 0;
          }

          final guard = guardWrite;
          if (guard != null) {
            guard(text, run);
          } else {
            run();
          }
          affected += changed;
        }
        statements++;
        if (!_cancelled) _statements.report();
      } on SqliteException catch (e) {
        if (e.extendedResultCode & 0xFF == _interrupted) {
          _cancelled = true;
        } else {
          replies.send(FailedReply(id, _error(e, sql, range)));
          return;
        }
      } on SqlException catch (e) {
        replies.send(FailedReply(id, _translationError(e, range)));
        return;
      } finally {
        statement.close();
      }
    }

    replies.send(
      FinishedReply(
        id,
        rows: rows,
        affectedRows: affected,
        statements: statements,
        elapsedMicros: watch.elapsedMicroseconds,
        cancelled: _cancelled,
      ),
    );
  }

  /// Steps through [statement]; when [send] is set, streams its rows in
  /// chunks and pauses every [limit] rows (-1: never). Returns the row
  /// count.
  Future<int> _readRows(
    int id,
    PreparedStatement statement,
    int limit,
    bool send,
  ) async {
    final raw = statement.raw;
    final columnCount = raw.columnCount;
    final names = [for (var c = 0; c < columnCount; c++) raw.columnName(c)];
    if (send) replies.send(ColumnsReply(id, names));

    final steadyRows = (_chunkCells ~/ math.max(1, columnCount)).clamp(
      _minChunkRows,
      _maxChunkRows,
    );
    var chunkRows = _firstChunkRows;
    var builder = ResultChunkBuilder(names);
    var total = 0;
    var budget = limit;

    Future<void> flush() async {
      if (builder.rowCount == 0) return;
      total += builder.rowCount;
      if (send) replies.send(RowsReply(id, encodeChunk(builder.build())));
      builder = ResultChunkBuilder(names);
      chunkRows = steadyRows;
      // Let cancel and fetch-more commands in.
      await Future<void>.delayed(Duration.zero);
    }

    while (!_cancelled && raw.step()) {
      for (var c = 0; c < columnCount; c++) {
        _readValue(raw, c, builder.columns[c]);
      }
      if (builder.rowCount >= chunkRows) await flush();
      if (send && budget >= 0 && total + builder.rowCount >= budget) {
        await flush();
        if (_cancelled) break;
        _statements.report();
        replies.send(PausedReply(id, total));
        final resume = _resume = Completer<int?>();
        final more = await resume.future;
        if (more == null) break;
        budget = more < 0 ? -1 : total + more;
      }
    }
    if (!_cancelled) await flush();
    return total + builder.rowCount;
  }

  void _readValue(RawPreparedStatement raw, int c, DynamicColumnBuilder out) {
    final type = raw.columnType(c) as int;
    if (type == SqlType.SQLITE_INTEGER) {
      out.addInt(raw.columnInt64(c));
    } else if (type == SqlType.SQLITE_FLOAT) {
      out.addDouble(raw.columnDouble(c));
    } else if (type == SqlType.SQLITE_TEXT || type == SqlType.SQLITE_BLOB) {
      // Copy the bytes straight into the chunk, without a Dart string.
      final size = raw.columnBytes(c);
      final start = out.reserveBytes(size);
      raw.columnBlobInto(c, out.bytesBuffer, start);
      type == SqlType.SQLITE_TEXT ? out.commitText(size) : out.commitBlob(size);
    } else {
      out.addNull();
    }
  }

  /// Converts [e] into a [SqlException] positioned in the whole script.
  /// SQLite reports the offset in UTF-8 bytes from the start of the
  /// statement; in a translated statement it points nowhere in the script.
  SqlException _error(SqliteException e, String sql, StatementRange range) {
    int? offset;
    final byteOffset = e.offset;
    if (translate == null && byteOffset != null && byteOffset >= 0) {
      final bytes = utf8.encode(sql.substring(range.start, range.end));
      final prefix = bytes.sublist(0, math.min(byteOffset, bytes.length));
      offset = range.start + utf8.decode(prefix, allowMalformed: true).length;
    }
    return SqlException(
      e.message,
      offset: offset,
      statementStart: range.start,
      statementEnd: range.end,
      code: e.extendedResultCode,
    );
  }

  /// [e], found in the statement of [range], placed in the whole script.
  SqlException _translationError(SqlException e, StatementRange range) =>
      SqlException(
        e.message,
        offset: e.offset == null ? null : range.start + e.offset!,
        statementStart: range.start,
        statementEnd: range.end,
      );
}

/// Whether [statement] changes rows, so `sqlite3_changes` is meaningful
/// for it (it is left over from the previous change after DDL).
bool _changesRows(PreparedStatement statement, String text) {
  if (statement.isReadOnly) return false;
  final first = RegExp(r'[A-Za-z]+').firstMatch(text)?.group(0)?.toUpperCase();
  return const {
    'INSERT',
    'UPDATE',
    'DELETE',
    'REPLACE',
    'WITH',
  }.contains(first);
}
