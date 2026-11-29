import 'dart:async';
import 'dart:isolate';

import '../../core/chunk_codec.dart';
import '../database_connection.dart';
import 'worker_protocol.dart';

/// The UI side of a connection that lives in a worker isolate.
///
/// The worker owns the database connection and does all the work, so a
/// slow query or a large result never blocks the UI. This class routes
/// replies to the running query's stream; drivers add the schema queries
/// and, if they can, a way to interrupt a query from this isolate.
abstract class WorkerConnection implements DatabaseConnection {
  WorkerConnection(this._worker);

  final SpawnedWorker _worker;

  int _lastId = 0;
  ({int id, StreamController<QueryEvent> events})? _active;
  bool _closed = false;

  /// Starts [entryPoint] in a new isolate with [args] and waits until it
  /// opened the database. Throws the worker's [SqlError] if it could not.
  static Future<SpawnedWorker> spawn<A>(
    void Function((SendPort, A)) entryPoint,
    A args, {
    required String debugName,
  }) async {
    final replies = ReceivePort();
    final exits = ReceivePort();
    final first = Completer<WorkerReply>();
    late final SpawnedWorker worker;
    replies.listen((message) {
      final reply = message as WorkerReply;
      if (!first.isCompleted) {
        first.complete(reply);
      } else {
        worker._handler?.call(reply);
      }
    });
    final isolate = await Isolate.spawn(
      entryPoint,
      (replies.sendPort, args),
      debugName: debugName,
      onExit: exits.sendPort,
      onError: exits.sendPort,
    );
    final reply = await first.future;
    switch (reply) {
      case OpenedReply():
        worker = SpawnedWorker._(isolate, replies, exits, reply);
        return worker;
      case OpenFailedReply(:final error):
        replies.close();
        exits.close();
        isolate.kill();
        throw error;
      default:
        throw StateError('unexpected reply $reply');
    }
  }

  /// Call once the subclass is constructed: from here on replies and the
  /// worker's exit reach this connection.
  void attach() {
    _worker._handler = _handle;
    _worker._exits.listen((_) => _workerStopped());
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
    await Future<void>.delayed(const Duration(milliseconds: 50));
    _worker._isolate.kill();
    _worker._replies.close();
    _finish(const SqlError('connection closed'));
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

/// A started worker isolate that opened its database.
class SpawnedWorker {
  SpawnedWorker._(this._isolate, this._replies, this._exits, this.opened);

  final Isolate _isolate;
  final ReceivePort _replies;
  final ReceivePort _exits;
  final OpenedReply opened;
  void Function(WorkerReply reply)? _handler;

  SendPort get commands => opened.commands;
}
