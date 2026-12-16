import '../core/columnar_table.dart';
import '../core/table_data.dart';
import 'schema.dart';
import 'sql_dialect.dart';
import 'structure/table_structure.dart';

/// Rows fetched before a query pauses and waits for
/// [DatabaseConnection.fetchMore]. Large results stay bounded until the user
/// asks for more.
const defaultFetchLimit = 100000;

/// An error reported by the database, with where it happened in the SQL.
class const SqlException(
  final String message, {

  /// Character index in the executed text where the error was found.
  final int? offset,

  /// The statement that failed, as a character range `[start, end)` of the
  /// executed text.
  final int? statementStart,
  final int? statementEnd,

  /// Database-specific error code.
  final int? code,
}) implements Exception {
  @override
  String toString() => offset == null ? message : '$message (at $offset)';
}

/// The connection to the database is gone: the server closed it, the
/// network or the SSH session dropped, or the worker stopped. The statement
/// it was running may or may not have taken effect; a transaction it left
/// open was rolled back by the server. The connection stays closed: the
/// next query needs a new one
/// (`docs/architecture/005-editing.md#broken-connections`).
final class const ConnectionLost(
  super.message, {
  super.statementStart,
  super.statementEnd,
}) extends SqlException;

/// A data source that opens only with a password (an encrypted Access
/// file): none was given, or the one given is [wrong].
final class const PasswordRequired({required final bool wrong})
    extends SqlException {
  this
    : super(
        wrong
            ? 'The password is not the database\'s'
            : 'The database is encrypted with a password',
      );
}

/// Progress of a query, in order: [QueryColumns], any number of
/// [QueryRows] and [QueryPaused], then [QueryFinished]. A
/// [QueryStatementFinished] follows each statement that succeeds, or comes
/// before its result's first [QueryPaused]. A failure
/// arrives as a [SqlException] on the stream instead of [QueryFinished].
sealed class const QueryEvent();

/// The result's columns, sent before its rows, also when there are none.
/// A script sends this for its last statement that returns rows.
final class const QueryColumns(
  final List<String> names, {

  /// How the columns show, when the driver knows before any row arrives
  /// (an empty result keeps its types); null when it does not (SQLite
  /// types values, not columns).
  final List<ColumnKind>? kinds,
}) extends QueryEvent {}

final class const QueryRows(final ColumnarTable chunk) extends QueryEvent;

/// The fetch limit was reached after [rows] rows and more may follow:
/// call [DatabaseConnection.fetchMore] to continue.
final class const QueryPaused(final int rows) extends QueryEvent;

/// A statement of the executed text ran to its end, or to its result's first
/// pause: the rest of its rows wait for [DatabaseConnection.fetchMore].
final class const QueryStatementFinished({
  /// The statement's range `[start, end)` in the executed text, its
  /// delimiter included.
  required final int start,
  required final int end,

  /// To its end, or to its first page when its result paused.
  required final Duration elapsed,
}) extends QueryEvent {}

final class const QueryFinished({
  /// Rows returned by the last statement that returns rows.
  required final int rows,

  /// Rows changed by INSERT, UPDATE and DELETE statements.
  required final int affectedRows,

  /// Statements executed.
  required final int statements,
  required final Duration elapsed,

  /// Whether [DatabaseConnection.cancel] stopped the query early.
  final bool cancelled = false,
}) extends QueryEvent {}

/// An open connection to a database. It runs one query at a time.
abstract interface class DatabaseConnection() {
  /// What the connection points at, e.g. a file name.
  String get name;

  SqlDialect get dialect;

  /// Schemas to show in the tree, sorted; empty for databases without
  /// schemas (SQLite), whose objects are listed directly. Like [execute],
  /// reading the schema uses the connection: do it on one that runs no
  /// queries.
  Future<List<String>> listSchemas();

  /// Tables and views of [schema] (or of the database) sorted by name,
  /// then its routines sorted by name.
  Future<List<SchemaObject>> listObjects({String? schema});

  /// Columns and indexes of a table or view.
  Future<TableDetails> describeTable(String name, {String? schema});

  /// The statements that create a table or view and its indexes, each
  /// ending with a semicolon.
  Future<String> tableDdl(String name, {String? schema});

  /// A table's full definition, as the structure editor changes it.
  Future<TableStructure> tableStructure(String name, {String? schema});

  /// The foreign keys that point at table [name], its own included, sorted
  /// by schema, table and key. One catalog query, filtered by the
  /// referenced table: no table's definition is read whole.
  Future<List<IncomingReference>> referencesTo(String name, {String? schema});

  /// Runs [sql], one or more statements in order. Rows of the last
  /// statement that returns rows are streamed in chunks; after
  /// [fetchLimit] rows the query pauses (see [QueryPaused]).
  ///
  /// Cancelling the stream subscription cancels the query.
  Stream<QueryEvent> execute(String sql, {int fetchLimit = defaultFetchLimit});

  /// Continues a paused query with up to [limit] more rows, or all of them
  /// when [limit] is null.
  void fetchMore({int? limit});

  /// Stops the running query as soon as possible, also in the middle of a
  /// long step. The stream then ends with a cancelled [QueryFinished].
  void cancel();

  /// Completes when the connection is lost, also between queries; never
  /// after [close]. A query running then ends with the same error.
  Future<ConnectionLost> get lost;

  Future<void> close();
}
