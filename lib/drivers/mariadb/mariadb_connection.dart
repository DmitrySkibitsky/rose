import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../worker/worker_connection.dart';
import 'mariadb_protocol.dart';
import 'mariadb_worker.dart';

export 'mariadb_protocol.dart' show MariaDbTarget;

/// A MariaDB (or MySQL) server, connected from a background isolate.
/// Databases are its schemas.
///
/// The worker reads messages while a statement runs on the server, so
/// cancelling needs nothing from this isolate: the worker asks the server
/// to stop the statement.
class MariaDbConnection extends WorkerConnection {
  MariaDbConnection._(super.worker, this.name) {
    attach();
  }

  static Future<MariaDbConnection> open(MariaDbTarget target) async {
    final worker = await WorkerConnection.spawn(
      mariaDbWorkerMain,
      target,
      debugName: 'mariadb ${target.host}/${target.database}',
    );
    return MariaDbConnection._(
      worker,
      '${target.user}@${target.host}/${target.database ?? ''}',
    );
  }

  @override
  final String name;

  @override
  SqlDialect get dialect => const MariaDbDialect();

  /// [schema] as a literal, or the session's default database.
  String _schema(String? schema) =>
      schema == null ? 'DATABASE()' : dialect.quoteLiteral(schema);

  @override
  Future<List<String>> listSchemas() async {
    final rows = await queryAll(
      this,
      'SELECT SCHEMA_NAME FROM information_schema.SCHEMATA '
      "WHERE SCHEMA_NAME NOT IN ('information_schema', 'performance_schema', "
      "'mysql', 'sys') ORDER BY SCHEMA_NAME",
    );
    return [for (var r = 0; r < rows.rowCount; r++) rows.format(r, 0)];
  }

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) async {
    final rows = await queryAll(
      this,
      'SELECT TABLE_NAME, TABLE_TYPE FROM information_schema.TABLES '
      'WHERE TABLE_SCHEMA = ${_schema(schema)} ORDER BY TABLE_NAME',
    );
    final routines = await queryAll(
      this,
      'SELECT ROUTINE_NAME, ROUTINE_TYPE FROM information_schema.ROUTINES '
      'WHERE ROUTINE_SCHEMA = ${_schema(schema)} '
      'ORDER BY ROUTINE_NAME, ROUTINE_TYPE',
    );
    return [
      for (var r = 0; r < rows.rowCount; r++)
        SchemaObject(
          rows.format(r, 0),
          rows.format(r, 1).endsWith('VIEW')
              ? SchemaObjectKind.view
              : SchemaObjectKind.table,
          schema: schema,
        ),
      for (var r = 0; r < routines.rowCount; r++)
        SchemaObject(
          routines.format(r, 0),
          SchemaObjectKind.routine,
          schema: schema,
          detail: routines.format(r, 1).toLowerCase(),
        ),
    ];
  }

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async {
    final where =
        'TABLE_SCHEMA = ${_schema(schema)} '
        'AND TABLE_NAME = ${dialect.quoteLiteral(name)}';
    // information_schema is read quickly only when a query names the
    // schema and table with constants; a condition on another column (a
    // join, a correlated subquery) opens every table of every database.
    // So the primary key comes from the index query, not from a join.
    final columns = await queryAll(
      this,
      'SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT '
      'FROM information_schema.COLUMNS WHERE $where '
      'ORDER BY ORDINAL_POSITION',
    );
    final indexes = await queryAll(
      this,
      'SELECT INDEX_NAME, NON_UNIQUE, COLUMN_NAME '
      'FROM information_schema.STATISTICS WHERE $where '
      'ORDER BY INDEX_NAME, SEQ_IN_INDEX',
    );
    final byIndex = <String, ({bool unique, List<String> columns})>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      byIndex
          .putIfAbsent(
            indexes.format(r, 0),
            () => (unique: indexes.format(r, 1) == '0', columns: <String>[]),
          )
          .columns
          .add(indexes.format(r, 2));
    }
    final primaryKey = byIndex['PRIMARY']?.columns ?? const <String>[];
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.format(r, 1),
            notNull: columns.format(r, 2) == 'NO',
            // A nullable column without a default reports the text NULL.
            defaultValue: columns.isNull(r, 3) || columns.format(r, 3) == 'NULL'
                ? null
                : columns.format(r, 3),
            primaryKeyPosition: primaryKey.indexOf(columns.format(r, 0)) + 1,
          ),
      ],
      indexes: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          IndexInfo(name: key, unique: value.unique, columns: value.columns),
      ],
    );
  }

  @override
  Future<String> tableDdl(String name, {String? schema}) async {
    // Column 1 is "Create Table" or, for a view, "Create View".
    final rows = await queryAll(
      this,
      'SHOW CREATE TABLE ${dialect.qualifiedName(name, schema: schema)}',
    );
    return '${rows.format(0, 1)};';
  }
}
