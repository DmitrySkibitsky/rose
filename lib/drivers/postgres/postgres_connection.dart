import '../../core/table_data.dart';
import '../database_connection.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../worker/worker_connection.dart';
import 'pg_worker.dart';

export 'pg_worker.dart' show PgTarget;

/// A PostgreSQL database, connected from a background isolate.
///
/// The worker reads messages while a statement runs on the server, so
/// cancelling needs nothing from this isolate: the worker asks the server
/// to stop the statement.
class PostgresConnection extends WorkerConnection {
  PostgresConnection._(super.worker, this.name) {
    attach();
  }

  static Future<PostgresConnection> open(PgTarget target) async {
    final worker = await WorkerConnection.spawn(
      postgresWorkerMain,
      target,
      debugName: 'postgres ${target.host}/${target.database}',
    );
    return PostgresConnection._(
      worker,
      '${target.user}@${target.host}/${target.database}',
    );
  }

  @override
  final String name;

  @override
  SqlDialect get dialect => const PostgresDialect();

  String _literal(String value) => dialect.quoteLiteral(value);

  @override
  Future<List<String>> listSchemas() async {
    final rows = await queryAll(
      this,
      'SELECT nspname FROM pg_namespace '
      "WHERE nspname NOT IN ('pg_catalog', 'information_schema') "
      r"AND nspname NOT LIKE 'pg\_toast%' AND nspname NOT LIKE 'pg\_temp\_%' "
      'ORDER BY nspname',
    );
    return [for (var r = 0; r < rows.rowCount; r++) rows.format(r, 0)];
  }

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) async {
    final namespace = _literal(schema ?? 'public');
    final rows = await queryAll(
      this,
      'SELECT c.relname, c.relkind FROM pg_class c '
      'JOIN pg_namespace n ON n.oid = c.relnamespace '
      'WHERE n.nspname = $namespace '
      "AND c.relkind IN ('r', 'p', 'v', 'm', 'f') ORDER BY c.relname",
    );
    // Functions an extension installed belong to the extension, not to the
    // schema's own code.
    final routines = await queryAll(
      this,
      'SELECT p.proname, pg_get_function_identity_arguments(p.oid) '
      'FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace '
      "WHERE n.nspname = $namespace AND p.prokind IN ('f', 'p') "
      'AND NOT EXISTS (SELECT 1 FROM pg_depend d '
      "WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid "
      "AND d.deptype = 'e') ORDER BY 1, 2",
    );
    return [
      for (var r = 0; r < rows.rowCount; r++)
        SchemaObject(
          rows.format(r, 0),
          const {'v', 'm'}.contains(rows.format(r, 1))
              ? SchemaObjectKind.view
              : SchemaObjectKind.table,
          schema: schema,
        ),
      for (var r = 0; r < routines.rowCount; r++)
        SchemaObject(
          routines.format(r, 0),
          SchemaObjectKind.routine,
          schema: schema,
          detail: '(${routines.format(r, 1)})',
        ),
    ];
  }

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async {
    final relation =
        "(SELECT c.oid FROM pg_class c JOIN pg_namespace n "
        "ON n.oid = c.relnamespace WHERE n.nspname = "
        "${_literal(schema ?? 'public')} AND c.relname = ${_literal(name)})";
    final columns = await queryAll(
      this,
      'SELECT a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull, '
      'pg_get_expr(d.adbin, d.adrelid), '
      // indkey is an int2vector, numbered from 0; ORDINALITY counts from 1.
      '(SELECT coalesce(min(k.ord), 0) FROM unnest(i.indkey) '
      'WITH ORDINALITY AS k(attnum, ord) WHERE k.attnum = a.attnum) '
      'FROM pg_attribute a '
      'LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum '
      'LEFT JOIN pg_index i ON i.indrelid = a.attrelid AND i.indisprimary '
      'WHERE a.attrelid = $relation AND a.attnum > 0 AND NOT a.attisdropped '
      'ORDER BY a.attnum',
    );
    final indexes = await queryAll(
      this,
      'SELECT ic.relname, ix.indisunique, '
      'coalesce(a.attname, pg_get_indexdef(ix.indexrelid, k.ord::int, true)) '
      'FROM pg_index ix JOIN pg_class ic ON ic.oid = ix.indexrelid '
      'CROSS JOIN LATERAL unnest(ix.indkey) WITH ORDINALITY AS k(attnum, ord) '
      'LEFT JOIN pg_attribute a ON a.attrelid = ix.indrelid '
      'AND a.attnum = k.attnum AND k.attnum > 0 '
      'WHERE ix.indrelid = $relation ORDER BY ic.relname, k.ord',
    );
    final byIndex = <String, ({bool unique, List<String> columns})>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      byIndex
          .putIfAbsent(
            indexes.format(r, 0),
            () => (unique: indexes.format(r, 1) == 'true', columns: <String>[]),
          )
          .columns
          .add(indexes.format(r, 2));
    }
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.format(r, 1),
            notNull: columns.format(r, 2) == 'true',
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

  /// PostgreSQL keeps no DDL text: it is put together from the catalog.
  @override
  Future<String> tableDdl(String name, {String? schema}) async {
    final namespace = schema ?? 'public';
    final target = dialect.qualifiedName(name, schema: namespace);
    final relation =
        '(SELECT c.oid FROM pg_class c JOIN pg_namespace n '
        'ON n.oid = c.relnamespace WHERE n.nspname = ${_literal(namespace)} '
        'AND c.relname = ${_literal(name)})';
    final kind = await queryAll(
      this,
      "SELECT relkind, CASE WHEN relkind IN ('v', 'm') "
      'THEN pg_get_viewdef(oid, true) END FROM pg_class WHERE oid = $relation',
    );
    if (kind.rowCount == 0) throw SqlError('No table named $name');
    if (!kind.isNull(0, 1)) {
      var body = kind.format(0, 1).trim();
      if (body.endsWith(';')) body = body.substring(0, body.length - 1);
      final materialized = kind.format(0, 0) == 'm' ? 'MATERIALIZED ' : '';
      return 'CREATE ${materialized}VIEW $target AS\n$body;';
    }
    final columns = await queryAll(
      this,
      'SELECT a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull, '
      'pg_get_expr(d.adbin, d.adrelid), a.attidentity, a.attgenerated '
      'FROM pg_attribute a LEFT JOIN pg_attrdef d '
      'ON d.adrelid = a.attrelid AND d.adnum = a.attnum '
      'WHERE a.attrelid = $relation AND a.attnum > 0 AND NOT a.attisdropped '
      'ORDER BY a.attnum',
    );
    final constraints = await queryAll(
      this,
      'SELECT conname, pg_get_constraintdef(oid, true) FROM pg_constraint '
      "WHERE conrelid = $relation AND contype IN ('p', 'u', 'f', 'c', 'x') "
      "ORDER BY CASE contype WHEN 'p' THEN 0 WHEN 'u' THEN 1 "
      "WHEN 'f' THEN 2 ELSE 3 END, conname",
    );
    // Indexes behind constraints are part of the constraints above.
    final indexes = await queryAll(
      this,
      'SELECT pg_get_indexdef(i.indexrelid) FROM pg_index i '
      'WHERE i.indrelid = $relation AND NOT EXISTS (SELECT 1 '
      'FROM pg_constraint c WHERE c.conindid = i.indexrelid '
      'AND c.conrelid = i.indrelid) ORDER BY 1',
    );
    String? value(TableData t, int r, int c) =>
        t.isNull(r, c) || t.format(r, c).isEmpty ? null : t.format(r, c);
    final lines = [
      for (var r = 0; r < columns.rowCount; r++)
        [
          '  ${dialect.quoteIdentifier(columns.format(r, 0))}',
          columns.format(r, 1),
          ...switch ((
            value(columns, r, 5),
            value(columns, r, 4),
            value(columns, r, 3),
          )) {
            ('s', _, final expression?) => [
              'GENERATED ALWAYS AS ($expression) STORED',
            ],
            (_, 'a', _) => ['GENERATED ALWAYS AS IDENTITY'],
            (_, 'd', _) => ['GENERATED BY DEFAULT AS IDENTITY'],
            (_, _, final expression?) => ['DEFAULT $expression'],
            _ => const <String>[],
          },
          if (columns.format(r, 2) == 'true') 'NOT NULL',
        ].join(' '),
      for (var r = 0; r < constraints.rowCount; r++)
        '  CONSTRAINT ${dialect.quoteIdentifier(constraints.format(r, 0))} '
            '${constraints.format(r, 1)}',
    ];
    return [
      'CREATE TABLE $target (\n${lines.join(',\n')}\n);',
      for (var r = 0; r < indexes.rowCount; r++) '${indexes.format(r, 0)};',
    ].join('\n\n');
  }
}
