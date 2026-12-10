import 'dart:async';
import 'dart:isolate';

import 'package:rose_log/rose_log.dart';

import '../../core/chunk_codec.dart';
import '../database_connection.dart';
import 'worker_protocol.dart';

/// How long [WorkerConnection.close] waits for the worker to exit.
const _closeTimeout = Duration(seconds: 2);

/// The UI side of a connection that lives in a worker isolate.
///
/// The worker owns the database connection and does all the work, so a
/// slow query or a large result never blocks the UI. This class routes
/// replies to the running query's stream; drivers add the schema queries
/// and, if they can, a way to interrupt a query from this isolate.
abstract class WorkerConnection(final SpawnedWorker _worker)
    implements DatabaseConnection {
  int _lastId = 0;
  ({int id, StreamController<QueryEvent> events})? _active;
  bool _closed = false;

  /// Starts [entryPoint] in a new isolate with [args] and waits until it
  /// opened the database. Throws the worker's [SqlException] if it could not,
  /// or an [SqlException] with the worker's uncaught error if it died first.
  static Future<SpawnedWorker> spawn<A>(
    void Function((SendPort, A)) entryPoint,
    A args, {
    required String debugName,
  }) async {
    final replies = ReceivePort();
    final exits = ReceivePort();
    final first = Completer<WorkerReply>();
    SpawnedWorker? worker;
    Object? crash;
    replies.listen((message) {
      final reply = message as WorkerReply;
      if (!first.isCompleted) {
        first.complete(reply);
      } else {
        worker?._handler?.call(reply);
      }
    });
    // An uncaught error arrives as [error, stack trace] before the exit
    // notice, which is null.
    exits.listen((message) {
      if (message case [final Object error, final String? stack]) {
        crash = error;
        // Its text may quote what the worker was working on.
        Log.error(
          'database worker stopped',
          RemoteError('', stack ?? ''),
          StackTrace.fromString(stack ?? ''),
        );
        return;
      }
      exits.close();
      final stopped = SqlException(
        crash == null
            ? 'the database worker stopped'
            : 'the database worker stopped: $crash',
      );
      if (!first.isCompleted) {
        first.completeError(stopped);
      } else {
        worker?._stop(stopped);
      }
    });
    final Isolate isolate;
    try {
      isolate = await Isolate.spawn(
        _logging(entryPoint, Log.isolatePort),
        (replies.sendPort, args),
        debugName: debugName,
        onExit: exits.sendPort,
        onError: exits.sendPort,
      );
    } on Object {
      replies.close();
      exits.close();
      rethrow;
    }
    final WorkerReply reply;
    try {
      reply = await first.future;
    } on Object {
      replies.close();
      isolate.kill();
      rethrow;
    }
    switch (reply) {
      case OpenedReply():
        return worker = SpawnedWorker._(isolate, replies, reply);
      case OpenFailedReply(:final error):
        replies.close();
        isolate.kill();
        throw error;
      case QueryReply():
        replies.close();
        isolate.kill();
        throw StateError('unexpected reply $reply');
    }
  }

  /// Call once the subclass is constructed: from here on replies and the
  /// worker's exit reach this connection.
  void attach() {
    _worker._handler = _handle;
    _worker._onStopped = _workerStopped;
    if (_worker._stopped case final error?) _workerStopped(error);
  }

  /// Stops a running step from this isolate, before [CancelCommand] is
  /// sent. Drivers whose worker can read messages while a query runs need
  /// nothing here.
  void interruptRunning() {}

  bool get isClosed => _closed;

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
    _worker.commands.send(ExecuteCommand(id, sql, fetchLimit));
    return events.stream;
  }

  @override
  void fetchMore({int? limit}) {
    final active = _active;
    if (active != null) {
      _worker.commands.send(FetchMoreCommand(active.id, limit));
    }
  }

  @override
  void cancel() {
    final active = _active;
    if (active == null || _closed) return;
    interruptRunning();
    _worker.commands.send(CancelCommand(active.id));
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    cancel();
    // From here on native handles may be freed: never interrupt again.
    _closed = true;
    _worker.commands.send(const CloseCommand());
    // The worker exits once it closed its database; one stuck in a native
    // call is killed.
    await _worker.exited.timeout(_closeTimeout, onTimeout: _worker._kill);
    _worker._replies.close();
    _finish(const SqlException('connection closed'));
  }

  void _handle(WorkerReply reply) {
    final active = _active;
    if (reply is! QueryReply || active == null || reply.id != active.id) {
      return;
    }
    final events = active.events;
    switch (reply) {
      case ColumnsReply(:final names, :final kinds):
        events.add(QueryColumns(names, kinds: kinds));
      case RowsReply(:final chunk):
        events.add(QueryRows(decodeChunk(chunk)));
      case PausedReply(:final rows):
        events.add(QueryPaused(rows));
      case StatementFinishedReply(:final start, :final end):
        events.add(
          QueryStatementFinished(
            start: start,
            end: end,
            elapsed: Duration(microseconds: reply.elapsedMicros),
          ),
        );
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
        unawaited(events.close());
      case FailedReply(:final error):
        _finish(error);
    }
  }

  void _workerStopped(SqlException error) {
    // After close() the exit is expected, and close() ends the query.
    if (_closed) return;
    _closed = true;
    _finish(error);
  }

  /// Ends the running query, if any, with [error].
  void _finish(SqlException error) {
    final active = _active;
    if (active == null) return;
    _active = null;
    active.events.addError(error);
    unawaited(active.events.close());
  }
}

/// A started worker isolate that opened its database.
final class SpawnedWorker._(
  final Isolate _isolate,
  final ReceivePort _replies,
  final OpenedReply opened,
) {
  final _exited = Completer<void>();
  void Function(WorkerReply reply)? _handler;
  void Function(SqlException error)? _onStopped;
  SqlException? _stopped;

  SendPort get commands => opened.commands;

  /// Completes when the isolate has exited.
  Future<void> get exited => _exited.future;

  bool get hasExited => _exited.isCompleted;

  void _stop(SqlException error) {
    _stopped = error;
    if (!hasExited) _exited.complete();
    _onStopped?.call(error);
  }

  void _kill() {
    _isolate.kill(priority: Isolate.immediate);
    if (!hasExited) _exited.complete();
  }
}

/// [entryPoint], with the worker's log records sent to [log]. Captures only
/// what it is given, so that it can be sent to the new isolate.
void Function(M message) _logging<M>(
  void Function(M message) entryPoint,
  SendPort? log,
) => (message) {
  Log.forwardTo(log);
  entryPoint(message);
};
