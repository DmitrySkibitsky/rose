import 'dart:isolate';

import '../../core/chunk_codec.dart';
import '../database_connection.dart';

/// Messages between [SqliteConnection] (UI isolate) and the worker isolate
/// that owns the SQLite connection.
sealed class SqliteCommand {
  const SqliteCommand();
}

final class ExecuteCommand extends SqliteCommand {
  const ExecuteCommand(this.id, this.sql, this.fetchLimit);

  final int id;
  final String sql;
  final int fetchLimit;
}

final class FetchMoreCommand extends SqliteCommand {
  const FetchMoreCommand(this.id, this.limit);

  final int id;
  final int? limit;
}

/// Sent after `sqlite3_interrupt`, which stops a running step; this also
/// stops a query paused between chunks.
final class CancelCommand extends SqliteCommand {
  const CancelCommand(this.id);

  final int id;
}

final class CloseCommand extends SqliteCommand {
  const CloseCommand();
}

sealed class SqliteReply {
  const SqliteReply();
}

final class OpenedReply extends SqliteReply {
  const OpenedReply(this.handleAddress, this.commands);

  /// Address of the `sqlite3*` handle, for interrupting from another
  /// isolate.
  final int handleAddress;
  final SendPort commands;
}

final class OpenFailedReply extends SqliteReply {
  const OpenFailedReply(this.error);

  final SqlError error;
}

/// Replies about query [id].
sealed class QueryReply extends SqliteReply {
  const QueryReply(this.id);

  final int id;
}

final class ColumnsReply extends QueryReply {
  const ColumnsReply(super.id, this.names);

  final List<String> names;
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
