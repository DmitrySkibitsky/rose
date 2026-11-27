import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' hide SqlError;

import '../../core/chunk_codec.dart';
import '../database_connection.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import 'sqlite_protocol.dart';
import 'sqlite_worker.dart';

/// A SQLite database file, opened in a background isolate.
///
/// The worker isolate owns the connection and does all the work, so a slow
/// query never blocks the UI. Cancelling calls `sqlite3_interrupt`, which is
/// thread-safe, on the connection from this isolate: the worker may be
/// stuck in a single long step and unable to read messages.
class SqliteConnection implements DatabaseConnection {
  SqliteConnection._(
    this.name,
    this._isolate,
    this._replies,
    this._commands,
    this._interruptible,
  );

  /// Opens the file at [path], which must exist.
  static Future<SqliteConnection> open(
    String path, {
    bool readOnly = false,
  }) async {
    final replies = ReceivePort();
    final exits = ReceivePort();
    final first = Completer<SqliteReply>();
    SqliteConnection? connection;
    replies.listen((message) {
      final reply = message as SqliteReply;
      if (!first.isCompleted) {
        first.complete(reply);
      } else {
        connection?._handle(reply);
      }
    });

    final isolate = await Isolate.spawn(
      sqliteWorkerMain,
      (replies.sendPort, path, readOnly),
      debugName: 'sqlite ${p.basename(path)}',
      onExit: exits.sendPort,
      onError: exits.sendPort,
    );
    final reply = await first.future;
    switch (reply) {
      case OpenedReply(:final handleAddress, :final commands):
        connection = SqliteConnection._(
          p.basename(path),
          isolate,
          replies,
          commands,
          // Borrowed: this wrapper must never close the worker's connection.
          sqlite3.fromPointer(
            Pointer<Void>.fromAddress(handleAddress),
            borrowed: true,
          ),
        );
        exits.listen((_) => connection?._workerStopped());
        return connection;
      case OpenFailedReply(:final error):
        replies.close();
        exits.close();
        throw error;
      default:
        throw StateError('unexpected reply $reply');
    }
  }

  @override
  final String name;

  @override
  SqlDialect get dialect => const SqliteDialect();

  @override
  Future<List<SchemaObject>> listObjects() async {
    final rows = await queryAll(
      this,
      "SELECT name, type FROM sqlite_master WHERE type IN ('table', 'view') "
      r"AND name NOT LIKE 'sqlite\_%' ESCAPE '\' ORDER BY name",
    );
    return [
      for (var r = 0; r < rows.rowCount; r++)
        SchemaObject(
          rows.format(r, 0),
          rows.format(r, 1) == 'view'
              ? SchemaObjectKind.view
              : SchemaObjectKind.table,
        ),
    ];
  }

  @override
  Future<TableDetails> describeTable(String name) async {
    final table = dialect.quoteLiteral(name);
    final columns = await queryAll(
      this,
      'SELECT name, type, "notnull", dflt_value, pk '
      'FROM pragma_table_info($table) ORDER BY cid',
    );
    final indexes = await queryAll(
      this,
      'SELECT il.name, il."unique", ii.name FROM pragma_index_list($table) il '
      'JOIN pragma_index_info(il.name) ii ORDER BY il.name, ii.seqno',
    );
    final byIndex = <String, ({bool unique, List<String> columns})>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      final index = byIndex.putIfAbsent(
        indexes.format(r, 0),
        () => (unique: indexes.format(r, 1) == '1', columns: <String>[]),
      );
      // An expression index has no column name.
      index.columns.add(
        indexes.isNull(r, 2) ? '<expression>' : indexes.format(r, 2),
      );
    }
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.isNull(r, 1) ? '' : columns.format(r, 1),
            notNull: columns.format(r, 2) == '1',
            defaultValue: columns.isNull(r, 3) ? null : columns.format(r, 3),
            primaryKeyPosition: int.parse(columns.format(r, 4)),
          ),
      ],
      indexes: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          IndexInfo(name: key, unique: value.unique, columns: value.columns),
      ],
    );
  }

  final Isolate _isolate;
  final ReceivePort _replies;
  final SendPort _commands;
  final Database _interruptible;

  int _lastId = 0;
  ({int id, StreamController<QueryEvent> events})? _active;
  bool _closed = false;

  @override
  Stream<QueryEvent> execute(String sql, {int fetchLimit = defaultFetchLimit}) {
    if (_closed) throw StateError('connection is closed');
    if (_active != null) throw StateError('a query is already running');
    final id = ++_lastId;
    final events = StreamController<QueryEvent>(
      onCancel: () {
        if (_active?.id == id) cancel();
      },
    );
    _active = (id: id, events: events);
    _commands.send(ExecuteCommand(id, sql, fetchLimit));
    return events.stream;
  }

  @override
  void fetchMore({int? limit}) {
    final active = _active;
    if (active != null) _commands.send(FetchMoreCommand(active.id, limit));
  }

  @override
  void cancel() {
    final active = _active;
    if (active == null || _closed) return;
    _interruptible.interrupt();
    _commands.send(CancelCommand(active.id));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    cancel();
    // From here on the handle may be freed: never interrupt again.
    _closed = true;
    _commands.send(const CloseCommand());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    _isolate.kill();
    _replies.close();
    _finish(const SqlError('connection closed'));
  }

  void _handle(SqliteReply reply) {
    final active = _active;
    if (reply is! QueryReply || active == null || reply.id != active.id) {
      return;
    }
    final events = active.events;
    switch (reply) {
      case ColumnsReply(:final names):
        events.add(QueryColumns(names));
      case RowsReply(:final chunk):
        events.add(QueryRows(decodeChunk(chunk)));
      case PausedReply(:final rows):
        events.add(QueryPaused(rows));
      case FinishedReply():
        events.add(
          QueryFinished(
            rows: reply.rows,
            affectedRows: reply.affectedRows,
            statements: reply.statements,
            elapsed: Duration(microseconds: reply.elapsedMicros),
            cancelled: reply.cancelled,
          ),
        );
        _active = null;
        events.close();
      case FailedReply(:final error):
        _finish(error);
    }
  }

  void _workerStopped() {
    _closed = true;
    _finish(const SqlError('the database worker stopped'));
  }

  /// Ends the running query, if any, with [error].
  void _finish(SqlError error) {
    final active = _active;
    if (active == null) return;
    _active = null;
    active.events
      ..addError(error)
      ..close();
  }
}
