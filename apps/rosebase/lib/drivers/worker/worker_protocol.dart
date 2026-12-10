import 'dart:isolate';

import 'package:rose_log/rose_log.dart';

import '../../core/chunk_codec.dart';
import '../../core/table_data.dart';
import '../database_connection.dart';
import 'worker_connection.dart';

/// Messages between a [WorkerConnection] (UI isolate) and the worker
/// isolate that owns the database connection.
sealed class const WorkerCommand();

final class const ExecuteCommand(
  final int id,
  final String sql,
  final int fetchLimit,
) extends WorkerCommand;

final class const FetchMoreCommand(final int id, final int? limit)
    extends WorkerCommand;

/// Stops the running query; the worker also stops a query paused between
/// chunks. Drivers that can interrupt from the UI isolate do so before
/// sending this.
final class const CancelCommand(final int id) extends WorkerCommand;

final class const CloseCommand() extends WorkerCommand;

sealed class const WorkerReply();

final class const OpenedReply(
  final SendPort commands, {

  /// Address of a native connection handle the UI isolate may use to
  /// interrupt a query (SQLite); 0 if there is none.
  final int handleAddress = 0,
}) extends WorkerReply {}

final class const OpenFailedReply(final SqlException error) extends WorkerReply;

/// The worker's connection broke while no query ran; the worker then
/// waits for [CloseCommand]. A query that was running ends with a
/// [FailedReply] carrying a [ConnectionLost] instead.
final class const LostReply(final ConnectionLost error) extends WorkerReply;

/// Replies about query [id].
sealed class const QueryReply(final int id) extends WorkerReply;

final class const ColumnsReply(
  super.id,
  final List<String> names, [

  /// See [QueryColumns.kinds].
  final List<ColumnKind>? kinds,
]) extends QueryReply {}

final class const RowsReply(super.id, final EncodedChunk chunk)
    extends QueryReply;

final class const PausedReply(super.id, final int rows) extends QueryReply;

final class const StatementFinishedReply(
  super.id, {
  required final int start,
  required final int end,
  required final int elapsedMicros,
}) extends QueryReply {}

final class const FinishedReply(
  super.id, {
  required final int rows,
  required final int affectedRows,
  required final int statements,
  required final int elapsedMicros,
  required final bool cancelled,
}) extends QueryReply {}

final class const FailedReply(super.id, final SqlException error)
    extends QueryReply {
  /// [error] got past the driver's own handling: it ends the query, but
  /// the worker and its connection stay. Logged with [stack], which the
  /// reply cannot carry.
  factory unexpected(int id, Object error, StackTrace stack) {
    if (error is SqlException) return FailedReply(id, error);
    Log.error('query failed unexpectedly', error, stack);
    return FailedReply(id, SqlException('$error'));
  }
}

/// Reports each statement of a script once, as a [StatementFinishedReply]:
/// when it ends, or at its result's first pause, timed to its first page,
/// so that a result waiting for more rows already shows how long it took.
class StatementReporter(final SendPort _replies) {
  final _watch = Stopwatch();
  var _id = 0;
  var _start = 0;
  var _end = 0;
  var _reported = true;

  /// The statement at `[start, end)` of query [id] starts running.
  void start(int id, int start, int end) {
    _id = id;
    _start = start;
    _end = end;
    _reported = false;
    _watch
      ..reset()
      ..start();
  }

  void report() {
    if (_reported) return;
    _reported = true;
    _replies.send(
      StatementFinishedReply(
        _id,
        start: _start,
        end: _end,
        elapsedMicros: _watch.elapsedMicroseconds,
      ),
    );
  }
}
