import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import '../../core/chunk_codec.dart';
import '../database_connection.dart';
import '../ssh/ssh_tunnel.dart';
import '../worker/worker_protocol.dart';
import 'mariadb_protocol.dart';
import 'mariadb_splitter.dart';
import 'mariadb_values.dart';

/// Rows per chunk; the first one is small so the first rows show up
/// quickly. A chunk is also sent whenever the rows received so far are
/// used up, so a slow query shows what it has.
const _firstChunk = 500;
const _chunkRows = 5000;

/// ER_QUERY_INTERRUPTED: the statement was stopped by `KILL QUERY`.
const _interrupted = 1317;

/// How long the server waits for the client to read a result, in seconds.
/// A result paused at the fetch limit is not read until the user asks for
/// more: the default (60 s) would abort it.
const _writeTimeout = 24 * 60 * 60;

/// Entry point of the isolate that owns one MariaDB connection.
Future<void> mariaDbWorkerMain((SendPort, MariaDbTarget) message) async {
  final (replies, requested) = message;
  SshTunnel? tunnel;
  final MariaDbTarget target;
  final MariaDbSession session;
  try {
    if (requested.ssh case final ssh?) {
      tunnel = await SshTunnel.open(
        ssh,
        host: requested.host,
        port: requested.port,
      );
    }
    target = tunnel == null ? requested : requested.through(tunnel.port);
    session = await MariaDbSession.connect(target);
    await session.run('SET SESSION net_write_timeout = $_writeTimeout');
    if (target.readOnly) await session.run('SET SESSION TRANSACTION READ ONLY');
  } on SqlException catch (e) {
    await tunnel?.close();
    replies.send(OpenFailedReply(e));
    return;
  }
  final commands = ReceivePort();
  replies.send(OpenedReply(commands.sendPort));
  final worker = _MariaDbWorker(session, target, replies);
  var closing = false;
  // A statement running then reports the loss itself, where it failed.
  unawaited(
    session.reader.ended.then((_) {
      if (!closing && !worker.onServer) {
        replies.send(
          const LostReply(ConnectionLost('the server closed the connection')),
        );
      }
    }),
  );
  commands.listen((command) {
    switch (command as WorkerCommand) {
      case ExecuteCommand(:final id, :final sql, :final fetchLimit):
        unawaited(worker.execute(id, sql, fetchLimit));
      case FetchMoreCommand(:final id, :final limit):
        worker.fetchMore(id, limit);
      case CancelCommand(:final id):
        worker.cancel(id);
      case CloseCommand():
        closing = true;
        worker.cancel(worker.current);
        unawaited(session.close().whenComplete(() => tunnel?.close()));
        commands.close();
    }
  });
}

class _MariaDbWorker(
  final MariaDbSession session,
  final MariaDbTarget target,
  final SendPort replies,
) {
  PacketReader get reader => session.reader;

  int current = -1;
  bool _cancelled = false;

  /// A statement of the current query is on the server: not idle, not
  /// paused at the fetch limit.
  bool get onServer => current != -1 && _resume == null;

  /// A statement was sent and its last packet not read yet.
  bool _serverBusy = false;
  Completer<int?>? _resume;

  late final _statements = StatementReporter(replies);

  /// The `KILL QUERY` in flight: the next statement waits for it, so the
  /// kill cannot reach a statement sent after the cancelled one.
  Future<void>? _kill;

  void fetchMore(int id, int? limit) {
    if (id != current) return;
    _resume?.complete(limit ?? -1);
    _resume = null;
  }

  void cancel(int id) {
    if (id != current || _cancelled) return;
    _cancelled = true;
    final resume = _resume;
    _resume = null;
    resume?.complete(null);
    if (_serverBusy) _kill ??= _killQuery();
  }

  /// Asks the server to stop the statement from a second connection;
  /// allowed for one's own sessions without extra privileges. The rows it
  /// sent meanwhile are read and dropped.
  Future<void> _killQuery() async {
    try {
      final side = await MariaDbSession.connect(target);
      try {
        await side.run('KILL QUERY ${session.connectionId}');
      } finally {
        await side.close();
      }
    } on Object {
      // The statement may have finished meanwhile; nothing to stop.
    }
  }

  Future<void> execute(int id, String sql, int fetchLimit) async {
    await _kill;
    _kill = null;
    current = id;
    _cancelled = false;
    try {
      await _execute(id, sql, fetchLimit);
    } on Object catch (e, stack) {
      // The connection broke or sent what it should not: the query cannot
      // go on.
      replies.send(FailedReply.unexpected(id, e, stack));
    } finally {
      current = -1;
      _serverBusy = false;
      await _kill;
      _kill = null;
    }
  }

  Future<void> _execute(int id, String sql, int fetchLimit) async {
    final watch = Stopwatch()..start();
    final statements = splitMariaDbScript(sql);
    var affected = 0;
    var executed = 0;
    var rows = 0;

    for (var i = 0; i < statements.length && !_cancelled; i++) {
      final statement = statements[i];
      _statements.start(id, statement.start, statement.end);
      final text = sql
          .substring(statement.start, statement.textEnd)
          .trimRight();
      final last = i == statements.length - 1;
      _serverBusy = true;
      session.query(text);
      final (int, int?, SqlException?) outcome;
      try {
        outcome = await _readResults(id, show: last, limit: fetchLimit);
      } on ConnectionLost catch (e) {
        throw ConnectionLost(
          e.message,
          statementStart: statement.start,
          statementEnd: statement.end,
        );
      }
      _serverBusy = false;
      final (changed, shown, error) = outcome;
      rows = shown ?? rows;
      if (error == null) {
        affected += changed;
        executed++;
        if (!_cancelled) _statements.report();
      } else if (error.code == _interrupted) {
        _cancelled = true;
      } else {
        replies.send(FailedReply(id, _positioned(error, sql, statement, text)));
        return;
      }
    }

    replies.send(
      FinishedReply(
        id,
        rows: rows,
        affectedRows: affected,
        statements: executed,
        elapsedMicros: watch.elapsedMicroseconds,
        cancelled: _cancelled,
      ),
    );
  }

  /// Reads every result of the statement just sent: OK packets and result
  /// sets (CALL may return several). With [show], the first result set's
  /// rows go to the UI; the others are read and dropped.
  ///
  /// Returns the affected rows, the rows shown (null if no result set was
  /// shown) and the server's error, if any.
  Future<(int, int?, SqlException?)> _readResults(
    int id, {
    required bool show,
    required int limit,
  }) async {
    var affected = 0;
    int? shown;
    while (true) {
      final packet = await reader.read();
      int status;
      if (isError(packet)) {
        return (affected, shown, serverError(packet));
      } else if (isOk(packet)) {
        final ok = parseOk(packet);
        affected += ok.affectedRows;
        status = ok.status;
      } else if (packet[0] == 0xFB) {
        // A LOAD DATA LOCAL request, though the capability was not offered:
        // an empty packet says there is no file.
        throw const SqlException('the server asked for a local file');
      } else {
        final count = Payload(packet).lenenc();
        final columns = [
          for (var c = 0; c < count; c++)
            MariaDbColumn.parse(await reader.read()),
        ];
        await reader.read(); // EOF after the column definitions
        final (end, sent) = show && shown == null && !_cancelled
            ? await _streamRows(id, columns, limit)
            : (await _skipRows(), 0);
        if (show && shown == null) shown = sent;
        if (isError(end)) return (affected, shown, serverError(end));
        status = eofStatus(end);
      }
      if (status & moreResultsExist == 0) return (affected, shown, null);
    }
  }

  /// Reads rows until the result's last packet (EOF or ERR) and returns it.
  Future<Uint8List> _skipRows() async {
    while (true) {
      final packet = reader.tryRead() ?? await reader.read();
      if (isEof(packet) || isError(packet)) return Uint8List.fromList(packet);
    }
  }

  /// Sends rows in chunks, pausing at the fetch limit; returns the
  /// result's last packet and the rows sent. After a cancel the rest is
  /// read and dropped.
  Future<(Uint8List, int)> _streamRows(
    int id,
    List<MariaDbColumn> columns,
    int limit,
  ) async {
    replies.send(
      ColumnsReply(
        id,
        [for (final c in columns) c.name],
        [for (final c in columns) kindOf(c)],
      ),
    );
    var builder = MariaDbChunkBuilder(columns);
    var chunkRows = _firstChunk;
    var sent = 0;
    var budget = limit;

    void flush() {
      if (builder.rowCount == 0) return;
      sent += builder.rowCount;
      replies.send(RowsReply(id, encodeChunk(builder.build())));
      builder = MariaDbChunkBuilder(columns);
      chunkRows = _chunkRows;
    }

    while (true) {
      var packet = reader.tryRead();
      if (packet == null) {
        flush();
        packet = await reader.read();
      }
      if (isEof(packet) || isError(packet)) {
        if (!isError(packet)) flush();
        return (Uint8List.fromList(packet), sent);
      }
      if (_cancelled) return (await _skipRows(), sent);
      builder.addRow(packet);
      if (budget >= 0 && sent + builder.rowCount >= budget) {
        flush();
        // Pause only if more rows follow.
        final next = Uint8List.fromList(
          reader.tryRead() ?? await reader.read(),
        );
        if (isEof(next) || isError(next)) return (next, sent);
        _statements.report();
        replies.send(PausedReply(id, sent));
        final more = await (_resume = Completer<int?>()).future;
        if (more == null) return (await _skipRows(), sent);
        budget = more < 0 ? -1 : sent + more;
        builder.addRow(next);
      }
      if (builder.rowCount >= chunkRows) {
        flush();
        // Let cancel and fetch-more commands in.
        await Future<void>.delayed(Duration.zero);
      }
    }
  }
}

/// Places a server error in the whole script. MariaDB names the line and
/// quotes the text from the error on: "… near 'FROMM t' at line 2".
SqlException _positioned(
  SqlException e,
  String sql,
  MariaDbStatement statement,
  String text,
) {
  final at = errorOffset(text, e.message);
  return SqlException(
    e.message,
    code: e.code,
    offset: at == null ? null : statement.start + at,
    statementStart: statement.start,
    statementEnd: statement.end,
  );
}

/// Where in [statement] the error in [message] was found, or null if the
/// message does not say.
int? errorOffset(String statement, String message) {
  final match = _near.firstMatch(message);
  if (match == null) return null;
  final near = match.group(1)!;
  final line = int.parse(match.group(2)!);
  var lineStart = 0;
  for (var l = 1; l < line; l++) {
    final next = statement.indexOf('\n', lineStart);
    if (next < 0) return null;
    lineStart = next + 1;
  }
  if (near.isEmpty) return statement.length;
  // The quote is the rest of the statement, cut at 80 characters.
  if (statement.endsWith(near)) return statement.length - near.length;
  final found = statement.indexOf(near, lineStart);
  return found < 0 ? null : found;
}

final _near = RegExp(r"near '([\s\S]*)' at line (\d+)$");
