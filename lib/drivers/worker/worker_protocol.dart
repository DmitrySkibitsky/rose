import 'dart:isolate';

import '../../core/chunk_codec.dart';
import '../../core/table_data.dart';
import '../database_connection.dart';
import 'worker_connection.dart';

/// Messages between a [WorkerConnection] (UI isolate) and the worker
/// isolate that owns the database connection.
sealed class WorkerCommand {
  const WorkerCommand();
}

final class ExecuteCommand extends WorkerCommand {
  const ExecuteCommand(this.id, this.sql, this.fetchLimit);

  final int id;
  final String sql;
  final int fetchLimit;
}

final class FetchMoreCommand extends WorkerCommand {
  const FetchMoreCommand(this.id, this.limit);

  final int id;
  final int? limit;
}

/// Stops the running query; the worker also stops a query paused between
/// chunks. Drivers that can interrupt from the UI isolate do so before
/// sending this.
final class CancelCommand extends WorkerCommand {
  const CancelCommand(this.id);

  final int id;
}

final class CloseCommand extends WorkerCommand {
  const CloseCommand();
}

sealed class WorkerReply {
  const WorkerReply();
}

final class OpenedReply extends WorkerReply {
  const OpenedReply(this.commands, {this.handleAddress = 0});

  final SendPort commands;

  /// Address of a native connection handle the UI isolate may use to
  /// interrupt a query (SQLite); 0 if there is none.
  final int handleAddress;
}

final class OpenFailedReply extends WorkerReply {
  const OpenFailedReply(this.error);

  final SqlError error;
}

/// Replies about query [id].
sealed class QueryReply extends WorkerReply {
  const QueryReply(this.id);

  final int id;
}

final class ColumnsReply extends QueryReply {
  const ColumnsReply(super.id, this.names, [this.kinds]);

  final List<String> names;

  /// See [QueryColumns.kinds].
  final List<ColumnKind>? kinds;
}

final class RowsReply extends QueryReply {
  const RowsReply(super.id, this.chunk);

  final EncodedChunk chunk;
}

final class PausedReply extends QueryReply {
  const PausedReply(super.id, this.rows);

  final int rows;
}

final class FinishedReply extends QueryReply {
  const FinishedReply(
    super.id, {
    required this.rows,
    required this.affectedRows,
    required this.statements,
    required this.elapsedMicros,
    required this.cancelled,
  });

  final int rows;
  final int affectedRows;
  final int statements;
  final int elapsedMicros;
  final bool cancelled;
}

final class FailedReply extends QueryReply {
  const FailedReply(super.id, this.error);

  final SqlError error;
}
