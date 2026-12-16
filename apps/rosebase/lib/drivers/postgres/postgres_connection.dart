import '../../core/table_data.dart';
import '../database_connection.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../structure/table_structure.dart';
import '../worker/worker_connection.dart';
import 'pg_worker.dart';

export 'pg_worker.dart' show PgTarget;

/// A PostgreSQL database, connected from a background isolate.
///
/// The worker reads messages while a statement runs on the server, so
/// cancelling needs nothing from this isolate: the worker asks the server
/// to stop the statement.
class PostgresConnection._(super._worker, @override final String name)
    extends WorkerConnection {
  this {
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
          const {'v', 'm'}.contains(rows.format(r, 1)) ? .view : .table,
          schema: schema,
          variant: switch (rows.format(r, 1)) {
            'm' => .materialized,
            'f' => .foreign,
            _ => .plain,
          },
        ),
      for (var r = 0; r < routines.rowCount; r++)
        SchemaObject(
          routines.format(r, 0),
          .routine,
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
    if (kind.rowCount == 0) throw SqlException('No table named $name');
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

  @override
  Future<List<IncomingReference>> referencesTo(
    String name, {
    String? schema,
  }) async {
    final namespace = schema ?? 'public';
    // A key to a partitioned table is also copied onto its partitions, and
    // one of a partitioned table onto the partitions that declare it:
    // only the declared one counts.
    final rows = await queryAll(
      this,
      'SELECT sn.nspname, sc.relname, con.conname, a.attname, fa.attname, '
      'con.confupdtype, con.confdeltype '
      'FROM pg_constraint con '
      'JOIN pg_class sc ON sc.oid = con.conrelid '
      'JOIN pg_namespace sn ON sn.oid = sc.relnamespace '
      'CROSS JOIN LATERAL unnest(con.conkey, con.confkey) '
      'WITH ORDINALITY AS k(attnum, fattnum, ord) '
      'JOIN pg_attribute a ON a.attrelid = con.conrelid '
      'AND a.attnum = k.attnum '
      'JOIN pg_attribute fa ON fa.attrelid = con.confrelid '
      'AND fa.attnum = k.fattnum '
      "WHERE con.contype = 'f' AND con.conparentid = 0 "
      'AND con.confrelid = (SELECT c.oid FROM pg_class c '
      'JOIN pg_namespace n ON n.oid = c.relnamespace '
      'WHERE n.nspname = ${_literal(namespace)} '
      'AND c.relname = ${_literal(name)}) '
      'ORDER BY sn.nspname, sc.relname, con.conname, k.ord',
    );
    final keys = <(String, String, String), IncomingReference>{};
    for (var r = 0; r < rows.rowCount; r++) {
      final id = (rows.format(r, 0), rows.format(r, 1), rows.format(r, 2));
      final reference = keys[id] ??= IncomingReference(
        schema: id.$1 == namespace ? null : id.$1,
        table: id.$2,
        key: ForeignKeyDef(
          name: id.$3,
          targetTable: name,
          onUpdate: _referenceAction(rows.format(r, 5)),
          onDelete: _referenceAction(rows.format(r, 6)),
        ),
      );
      keys[id] = IncomingReference(
        schema: reference.schema,
        table: reference.table,
        key: reference.key.copyWith(
          columns: [...reference.key.columns, rows.format(r, 3)],
          targetColumns: [...reference.key.targetColumns, rows.format(r, 4)],
        ),
      );
    }
    return [...keys.values];
  }

  /// What `pg_constraint.confupdtype` or `confdeltype` [code] stands for.
  static ReferenceAction _referenceAction(String code) => switch (code) {
    'r' => .restrict,
    'c' => .cascade,
    'n' => .setNull,
    'd' => .setDefault,
    _ => .noAction,
  };

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) async {
    final namespace = schema ?? 'public';
    final table = await queryAll(
      this,
      "SELECT c.oid, coalesce(obj_description(c.oid, 'pg_class'), '') "
      'FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace '
      'WHERE n.nspname = ${_literal(namespace)} '
      "AND c.relname = ${_literal(name)} AND c.relkind IN ('r', 'p')",
    );
    if (table.rowCount == 0) throw SqlException('No table named $name');
    final relation = table.format(0, 0);
    String? text(TableData t, int r, int c) =>
        t.isNull(r, c) || t.format(r, c).isEmpty ? null : t.format(r, c);

    final columns = await queryAll(
      this,
      'SELECT a.attname, format_type(a.atttypid, a.atttypmod), a.attnotnull, '
      'pg_get_expr(d.adbin, d.adrelid), a.attidentity, a.attgenerated, '
      'col_description(a.attrelid, a.attnum), '
      'CASE WHEN a.attcollation <> t.typcollation THEN co.collname END '
      'FROM pg_attribute a JOIN pg_type t ON t.oid = a.atttypid '
      'LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum '
      'LEFT JOIN pg_collation co ON co.oid = a.attcollation '
      'WHERE a.attrelid = $relation AND a.attnum > 0 AND NOT a.attisdropped '
      'ORDER BY a.attnum',
    );

    // One row per constraint column, in the key's order.
    final constraints = await queryAll(
      this,
      'SELECT con.conname, con.contype, a.attname, fn.nspname, fc.relname, '
      'fa.attname, con.confupdtype, con.confdeltype, '
      "CASE WHEN con.contype = 'c' "
      'THEN pg_get_expr(con.conbin, con.conrelid) END '
      'FROM pg_constraint con '
      'LEFT JOIN LATERAL unnest(con.conkey) WITH ORDINALITY AS k(attnum, ord) '
      'ON true '
      'LEFT JOIN pg_attribute a ON a.attrelid = con.conrelid '
      'AND a.attnum = k.attnum '
      'LEFT JOIN pg_class fc ON fc.oid = con.confrelid '
      'LEFT JOIN pg_namespace fn ON fn.oid = fc.relnamespace '
      'LEFT JOIN pg_attribute fa ON fa.attrelid = con.confrelid '
      'AND fa.attnum = con.confkey[k.ord] '
      "WHERE con.conrelid = $relation AND con.contype IN ('p', 'u', 'f', 'c') "
      'ORDER BY con.conname, k.ord',
    );
    final keys = <String, KeyDef>{};
    final foreignKeys = <String, ForeignKeyDef>{};
    final checks = <CheckDef>[];
    for (var r = 0; r < constraints.rowCount; r++) {
      final conname = constraints.format(r, 0);
      final column = text(constraints, r, 2);
      switch (constraints.format(r, 1)) {
        case 'p' || 'u':
          final key = keys[conname] ??= KeyDef(
            name: conname,
            primary: constraints.format(r, 1) == 'p',
          );
          keys[conname] = key.copyWith(columns: [...key.columns, ?column]);
        case 'f':
          final targetSchema = constraints.format(r, 3);
          final key = foreignKeys[conname] ??= ForeignKeyDef(
            name: conname,
            targetSchema: targetSchema == namespace ? null : targetSchema,
            targetTable: constraints.format(r, 4),
            onUpdate: _referenceAction(constraints.format(r, 6)),
            onDelete: _referenceAction(constraints.format(r, 7)),
          );
          foreignKeys[conname] = key.copyWith(
            columns: [...key.columns, ?column],
            targetColumns: [...key.targetColumns, ?text(constraints, r, 5)],
          );
        case 'c' when !checks.any((c) => c.name == conname):
          checks.add(
            CheckDef(name: conname, expression: constraints.format(r, 8)),
          );
      }
    }

    // Indexes behind constraints are the keys above.
    final indexes = await queryAll(
      this,
      'SELECT ic.relname, ix.indisunique, pg_get_indexdef(ix.indexrelid), '
      'a.attname, pg_get_indexdef(ix.indexrelid, k.ord::int, true) '
      'FROM pg_index ix JOIN pg_class ic ON ic.oid = ix.indexrelid '
      'CROSS JOIN LATERAL unnest(ix.indkey) WITH ORDINALITY AS k(attnum, ord) '
      'LEFT JOIN pg_attribute a ON a.attrelid = ix.indrelid '
      'AND a.attnum = k.attnum AND k.attnum > 0 '
      'WHERE ix.indrelid = $relation AND k.ord <= ix.indnkeyatts '
      'AND NOT EXISTS (SELECT 1 FROM pg_constraint c '
      'WHERE c.conindid = ix.indexrelid AND c.conrelid = ix.indrelid) '
      'ORDER BY ic.relname, k.ord',
    );
    final byIndex = <String, IndexDef>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      final index = byIndex[indexes.format(r, 0)] ??= IndexDef(
        name: indexes.format(r, 0),
        unique: indexes.format(r, 1) == 'true',
        definition: indexes.format(r, 2),
      );
      final column = text(indexes, r, 3) ?? '(${indexes.format(r, 4)})';
      byIndex[index.name] = IndexDef(
        name: index.name,
        unique: index.unique,
        definition: index.definition,
        columns: [...index.columns, column],
      );
    }

    final triggers = await queryAll(
      this,
      'SELECT tgname, tgtype, pg_get_triggerdef(oid, true) FROM pg_trigger '
      'WHERE tgrelid = $relation AND NOT tgisinternal ORDER BY tgname',
    );

    return TableStructure(
      name: name,
      schema: namespace,
      comment: table.format(0, 1),
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnDef(
            name: columns.format(r, 0),
            type: columns.format(r, 1),
            notNull: columns.format(r, 2) == 'true',
            expression: text(columns, r, 3),
            autoIncrement: text(columns, r, 4) != null,
            generation: text(columns, r, 5) == null
                ? .none
                : text(columns, r, 5) == 'v'
                ? .virtual
                : .stored,
            comment: text(columns, r, 6) ?? '',
            collation: text(columns, r, 7) ?? '',
          ),
      ],
      keys: [
        ...keys.values.where((k) => k.primary),
        ...keys.values.where((k) => !k.primary),
      ],
      foreignKeys: foreignKeys.values.toList(),
      checks: checks,
      indexes: byIndex.values.toList(),
      triggers: [
        for (var r = 0; r < triggers.rowCount; r++)
          _trigger(
            triggers.format(r, 0),
            int.parse(triggers.format(r, 1)),
            triggers.format(r, 2),
          ),
      ],
    );
  }

  /// A trigger from its `tgtype` bits and `pg_get_triggerdef` text.
  static TriggerDef _trigger(String name, int type, String definition) {
    final execute = definition.indexOf(' EXECUTE ');
    final when = definition.indexOf(' WHEN (');
    return TriggerDef(
      name: name,
      timing: type & 2 != 0 ? .before : .after,
      events: {
        if (type & 4 != 0) .insert,
        if (type & 16 != 0) .update,
        if (type & 8 != 0) .delete,
      },
      forEachRow: type & 1 != 0,
      condition: when < 0 || execute < when
          ? ''
          : definition.substring(when + 7, execute - 1).trim(),
      body: execute < 0 ? '' : definition.substring(execute + 1).trim(),
    );
  }
}
