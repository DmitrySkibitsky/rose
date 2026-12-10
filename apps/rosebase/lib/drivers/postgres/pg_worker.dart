import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:postgres/postgres.dart';

import '../../core/chunk_codec.dart';
import '../../core/table_data.dart';
import '../database_connection.dart';
import '../ssh/ssh_tunnel.dart';
import '../sql_dialect.dart';
import '../statement_range.dart';
import '../worker/worker_protocol.dart';
import 'pg_splitter.dart';
import 'pg_values.dart';

/// Where to connect; sent to the worker isolate.
class const PgTarget({
  required final String host,
  required final int port,
  required final String database,
  required final String user,
  required final String? password,
  required final SslMode sslMode,

  /// Schema to put first on the session's search path.
  final String? searchPath,

  /// The SSH server [host] is reached through; null for a direct
  /// connection.
  final SshTarget? ssh,

  /// The session is read-only.
  final bool readOnly = false,
}) {
  /// This server, reached at a tunnel's loopback [port].
  PgTarget through(int port) => PgTarget(
    host: '127.0.0.1',
    port: port,
    database: database,
    user: user,
    password: password,
    sslMode: sslMode,
    searchPath: searchPath,
    readOnly: readOnly,
  );

  Endpoint get endpoint => Endpoint(
    host: host,
    port: port,
    database: database,
    username: user,
    password: password,
  );
}

/// Rows per FETCH from the server-side cursor; the first one is small so
/// the first rows show up quickly.
const _firstFetch = 500;
const _fetchRows = 5000;

/// SQLSTATE of a statement stopped by `pg_cancel_backend`.
const _queryCanceled = '57014';

const _cursor = 'rosebase_cursor';
const _declare = 'DECLARE $_cursor NO SCROLL CURSOR FOR ';

Future<Connection> _open(PgTarget target) => Connection.open(
  target.endpoint,
  settings: ConnectionSettings(
    applicationName: 'rosebase',
    sslMode: target.sslMode,
    timeZone: localTimeZone(),
    typeRegistry: rawTypeRegistry,
    connectTimeout: const Duration(seconds: 15),
    queryMode: QueryMode.simple,
  ),
);

/// The system time zone, so timestamptz values show in local time like in
/// psql; the package would otherwise ask for UTC.
String localTimeZone() {
  final tz = Platform.environment['TZ'];
  if (tz != null && tz.isNotEmpty) return tz.replaceFirst(':', '');
  try {
    final path = File('/etc/localtime').resolveSymbolicLinksSync();
    final match = RegExp(r'zoneinfo/(.+)$').firstMatch(path);
    if (match != null) return match.group(1)!;
  } on FileSystemException {
    // No zone file: fall through.
  }
  return 'UTC';
}

/// Entry point of the isolate that owns one PostgreSQL connection.
Future<void> postgresWorkerMain((SendPort, PgTarget) message) async {
  final (replies, requested) = message;
  SshTunnel? tunnel;
  final PgTarget target;
  final Connection connection;
  final String pid;
  try {
    if (requested.ssh case final ssh?) {
      // The driver would check the certificate against the tunnel's
      // address (DriverKind.checksTlsHostThroughSsh).
      if (requested.sslMode == .verifyFull) {
        throw const SqlException(
          'verify-full cannot check the certificate through an SSH tunnel: '
          'choose require',
        );
      }
      tunnel = await SshTunnel.open(
        ssh,
        host: requested.host,
        port: requested.port,
      );
    }
    target = tunnel == null ? requested : requested.through(tunnel.port);
    connection = await _open(target);
    pid = firstText(await connection.execute('SELECT pg_backend_pid()'))!;
    if (target.readOnly) {
      await connection.execute(
        'SET SESSION CHARACTERISTICS AS TRANSACTION READ ONLY',
      );
    }
    final schema = target.searchPath;
    if (schema != null && schema.isNotEmpty) {
      await connection.execute(
        'SET search_path TO "${schema.replaceAll('"', '""')}", public',
      );
    }
  } on Object catch (e) {
    await tunnel?.close();
    replies.send(OpenFailedReply(_openError(e)));
    return;
  }
  final commands = ReceivePort();
  replies.send(OpenedReply(commands.sendPort));
  final worker = _PgWorker(connection, target, pid, replies);
  var closing = false;
  // A statement running then reports the loss itself, where it failed.
  unawaited(
    connection.closed.then((_) {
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
        unawaited(worker.cancel(id));
      case CloseCommand():
        closing = true;
        unawaited(worker.cancel(worker.current));
        unawaited(
          connection.close(force: true).whenComplete(() => tunnel?.close()),
        );
        commands.close();
    }
  });
}

SqlException _openError(Object e) => switch (e) {
  SqlException() => e,
  ServerException() => SqlException(
    e.message,
    code: int.tryParse(e.code ?? ''),
  ),
  PgException() => SqlException(e.message),
  SocketException() => SqlException('cannot reach the server: ${e.message}'),
  TimeoutException() => const SqlException('the server did not answer in time'),
  _ => SqlException('$e'),
};

class _PgWorker(
  final Connection connection,
  final PgTarget target,
  final String pid,
  final SendPort replies,
) {
  int current = -1;
  bool _cancelled = false;
  bool _running = false;

  /// A statement of the current query is on the server: not idle, not
  /// paused at the fetch limit.
  bool get onServer => current != -1 && _resume == null;

  /// Characters the server saw before the statement's own text: an error
  /// position inside a cursor's DECLARE counts its prefix.
  int _positionShift = 0;
  Completer<int?>? _resume;

  late final _statements = StatementReporter(replies);

  void fetchMore(int id, int? limit) {
    if (id != current) return;
    _resume?.complete(limit ?? -1);
    _resume = null;
  }

  Future<void> cancel(int id) async {
    if (id != current) return;
    _cancelled = true;
    final resume = _resume;
    if (resume != null) {
      _resume = null;
      resume.complete(null);
      return;
    }
    if (!_running) return;
    // The statement runs on the server: ask it to stop from a second
    // connection. Allowed for one's own sessions without extra privileges.
    try {
      final side = await _open(target);
      try {
        await side.execute('SELECT pg_cancel_backend($pid)');
      } finally {
        await side.close();
      }
    } on Object {
      // The query may have finished meanwhile; nothing to stop.
    }
  }

  Future<void> execute(int id, String sql, int fetchLimit) async {
    current = id;
    _cancelled = false;
    try {
      await _execute(id, sql, fetchLimit);
    } on Object catch (e, stack) {
      replies.send(_lostOr(FailedReply.unexpected(id, e, stack)));
    } finally {
      current = -1;
      _running = false;
    }
  }

  /// [reply], or a [ConnectionLost] when its error closed the connection.
  FailedReply _lostOr(FailedReply reply) {
    final error = reply.error;
    if (connection.isOpen || error is ConnectionLost) return reply;
    return FailedReply(
      reply.id,
      ConnectionLost(
        error.message,
        statementStart: error.statementStart,
        statementEnd: error.statementEnd,
      ),
    );
  }

  Future<void> _execute(int id, String sql, int fetchLimit) async {
    final watch = Stopwatch()..start();
    final ranges = splitPostgresStatements(sql);
    var affected = 0;
    var statements = 0;
    var rows = 0;

    for (var i = 0; i < ranges.length && !_cancelled; i++) {
      final range = ranges[i];
      _statements.start(id, range.start, range.end);
      final text = _withoutSemicolon(sql.substring(range.start, range.end));
      final last = i == ranges.length - 1;
      try {
        // DECLARE takes the queries isReadQuery accepts.
        if (last && isReadQuery(text)) {
          rows = await _readCursor(id, text, fetchLimit);
        } else {
          _running = true;
          final result = await connection.execute(text);
          _running = false;
          if (result.schema.columns.isNotEmpty && last) {
            rows = await _sendResult(id, result, fetchLimit);
          } else {
            affected += result.affectedRows;
          }
        }
        statements++;
        if (!_cancelled) _statements.report();
      } on ServerException catch (e) {
        _running = false;
        if (e.code == _queryCanceled) {
          _cancelled = true;
        } else {
          replies.send(
            _lostOr(
              FailedReply(id, _error(e, sql, range, shift: _positionShift)),
            ),
          );
          return;
        }
      } on PgException catch (e) {
        replies.send(
          _lostOr(
            FailedReply(
              id,
              SqlException(
                e.message,
                statementStart: range.start,
                statementEnd: range.end,
              ),
            ),
          ),
        );
        return;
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

  /// Reads a query through a server-side cursor, a page at a time, so a
  /// paused result holds no more rows than were fetched. Outside a
  /// transaction the cursor gets one of its own.
  Future<int> _readCursor(int id, String text, int limit) async {
    final ownTransaction =
        connection.transactionStatus == TransactionStatus.idle;
    if (ownTransaction) await connection.execute('BEGIN');
    var total = 0;
    try {
      _running = true;
      _positionShift = _declare.length;
      await connection.execute('$_declare$text');
      _positionShift = 0;
      var budget = limit;
      var fetch = _firstFetch;
      var first = true;
      while (!_cancelled) {
        final page = await connection.execute(
          'FETCH FORWARD $fetch FROM $_cursor',
        );
        if (first) {
          replies.send(ColumnsReply(id, _names(page), _kinds(page)));
          first = false;
        }
        if (page.isNotEmpty) {
          _sendChunk(id, page, 0, page.length);
          total += page.length;
        }
        if (page.length < fetch) break;
        fetch = _fetchRows;
        if (budget >= 0 && total >= budget) {
          _running = false;
          _statements.report();
          replies.send(PausedReply(id, total));
          final resume = _resume = Completer<int?>();
          final more = await resume.future;
          if (more == null) break;
          budget = more < 0 ? -1 : total + more;
          _running = true;
        }
        if (budget >= 0) fetch = math.min(fetch, budget - total);
        // Let cancel and fetch-more commands in.
        await Future<void>.delayed(Duration.zero);
      }
      _running = false;
      await connection.execute('CLOSE $_cursor');
      if (ownTransaction) await connection.execute('COMMIT');
    } on Object {
      _running = false;
      // A failed or cancelled statement aborts the transaction.
      if (ownTransaction) {
        await _quietly('ROLLBACK');
      } else if (connection.transactionStatus ==
          TransactionStatus.transaction) {
        await _quietly('CLOSE $_cursor');
      }
      rethrow;
    }
    return total;
  }

  /// Clean-up that must not hide the error being handled.
  Future<void> _quietly(String sql) async {
    try {
      await connection.execute(sql);
    } on Object {
      // The original failure is the one to report.
    }
  }

  /// Sends an in-memory result in chunks, pausing at the fetch limit.
  Future<int> _sendResult(int id, Result result, int limit) async {
    replies.send(ColumnsReply(id, _names(result), _kinds(result)));
    var sent = 0;
    var budget = limit;
    while (sent < result.length && !_cancelled) {
      final end = math.min(result.length, sent + _fetchRows);
      final stop = budget >= 0 ? math.min(end, budget) : end;
      if (stop > sent) {
        _sendChunk(id, result, sent, stop);
        sent = stop;
      }
      if (budget >= 0 && sent >= budget && sent < result.length) {
        _statements.report();
        replies.send(PausedReply(id, sent));
        final resume = _resume = Completer<int?>();
        final more = await resume.future;
        if (more == null) break;
        budget = more < 0 ? -1 : sent + more;
      }
      await Future<void>.delayed(Duration.zero);
    }
    return sent;
  }

  void _sendChunk(int id, Result result, int from, int to) {
    final builder = PgChunkBuilder(_names(result), [
      for (final c in result.schema.columns) c.typeOid,
    ]);
    for (var r = from; r < to; r++) {
      builder.addRow(result[r]);
    }
    replies.send(RowsReply(id, encodeChunk(builder.build())));
  }
}

List<ColumnKind> _kinds(Result result) => [
  for (final c in result.schema.columns) kindOf(c.typeOid),
];

List<String> _names(Result result) => [
  for (final (i, c) in result.schema.columns.indexed)
    c.columnName ?? '?column$i?',
];

String _withoutSemicolon(String text) {
  final trimmed = text.trimRight();
  return trimmed.endsWith(';')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
}

/// Converts a server error into a [SqlException] positioned in the whole
/// script. PostgreSQL reports a 1-based character position in the text it
/// received: the statement alone, after [shift] characters of DECLARE for a
/// cursor.
SqlException _error(
  ServerException e,
  String sql,
  StatementRange range, {
  required int shift,
}) {
  int? offset;
  final position = e.position;
  if (position != null && position > shift) {
    offset = range.start + position - 1 - shift;
  }
  final message = [
    e.message,
    if (e.detail != null) 'DETAIL: ${e.detail}',
    if (e.hint != null) 'HINT: ${e.hint}',
  ].join('\n');
  return SqlException(
    message,
    offset: offset,
    statementStart: range.start,
    statementEnd: range.end,
  );
}
