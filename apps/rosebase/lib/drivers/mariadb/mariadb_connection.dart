import '../../core/table_data.dart';
import '../database_connection.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../structure/table_structure.dart';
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
class MariaDbConnection._(super._worker, @override final String name)
    extends WorkerConnection {
  this {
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
          rows.format(r, 1).endsWith('VIEW') ? .view : .table,
          schema: schema,
        ),
      for (var r = 0; r < routines.rowCount; r++)
        SchemaObject(
          routines.format(r, 0),
          .routine,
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

  @override
  Future<List<IncomingReference>> referencesTo(
    String name, {
    String? schema,
  }) async {
    // Only the referencing schema keeps information_schema from opening
    // every table of every database (see describeTable): the keys from
    // other databases are not looked for.
    final where =
        'CONSTRAINT_SCHEMA = ${_schema(schema)} '
        'AND REFERENCED_TABLE_NAME = ${dialect.quoteLiteral(name)}';
    final columns = await queryAll(
      this,
      'SELECT TABLE_NAME, CONSTRAINT_NAME, COLUMN_NAME, '
      'REFERENCED_COLUMN_NAME FROM information_schema.KEY_COLUMN_USAGE '
      'WHERE $where AND REFERENCED_TABLE_SCHEMA = ${_schema(schema)} '
      'ORDER BY TABLE_NAME, CONSTRAINT_NAME, ORDINAL_POSITION',
    );
    final rules = await queryAll(
      this,
      'SELECT TABLE_NAME, CONSTRAINT_NAME, UPDATE_RULE, DELETE_RULE '
      'FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE $where',
    );
    final actions = {
      for (var r = 0; r < rules.rowCount; r++)
        (rules.format(r, 0), rules.format(r, 1)): (
          onUpdate: ReferenceAction.parse(rules.format(r, 2)),
          onDelete: ReferenceAction.parse(rules.format(r, 3)),
        ),
    };
    final keys = <(String, String), IncomingReference>{};
    for (var r = 0; r < columns.rowCount; r++) {
      final id = (columns.format(r, 0), columns.format(r, 1));
      final reference = keys[id] ??= IncomingReference(
        table: id.$1,
        key: ForeignKeyDef(
          name: id.$2,
          targetTable: name,
          onUpdate: actions[id]?.onUpdate ?? .noAction,
          onDelete: actions[id]?.onDelete ?? .noAction,
        ),
      );
      keys[id] = IncomingReference(
        table: id.$1,
        key: reference.key.copyWith(
          columns: [...reference.key.columns, columns.format(r, 2)],
          targetColumns: [...reference.key.targetColumns, columns.format(r, 3)],
        ),
      );
    }
    return [...keys.values];
  }

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) async {
    final where =
        'TABLE_SCHEMA = ${_schema(schema)} '
        'AND TABLE_NAME = ${dialect.quoteLiteral(name)}';
    // Every query names the schema and the table with constants: see
    // describeTable.
    final table = await queryAll(
      this,
      'SELECT TABLE_SCHEMA, ENGINE, TABLE_COLLATION, TABLE_COMMENT, '
      'AUTO_INCREMENT FROM information_schema.TABLES WHERE $where',
    );
    if (table.rowCount == 0) throw SqlException('No table named $name');
    final database = table.format(0, 0);
    final owner =
        'CONSTRAINT_SCHEMA = ${dialect.quoteLiteral(database)} '
        'AND TABLE_NAME = ${dialect.quoteLiteral(name)}';
    final tableCollation = table.isNull(0, 2) ? '' : table.format(0, 2);
    String? text(TableData t, int r, int c) =>
        t.isNull(r, c) || t.format(r, c).isEmpty ? null : t.format(r, c);

    final columns = await queryAll(
      this,
      'SELECT COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_DEFAULT, EXTRA, '
      'GENERATION_EXPRESSION, COLUMN_COMMENT, COLLATION_NAME '
      'FROM information_schema.COLUMNS WHERE $where '
      'ORDER BY ORDINAL_POSITION',
    );
    final indexes = await queryAll(
      this,
      'SELECT INDEX_NAME, NON_UNIQUE, COLUMN_NAME '
      'FROM information_schema.STATISTICS WHERE $where '
      'ORDER BY INDEX_NAME, SEQ_IN_INDEX',
    );
    final references = await queryAll(
      this,
      'SELECT CONSTRAINT_NAME, COLUMN_NAME, REFERENCED_TABLE_SCHEMA, '
      'REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME '
      'FROM information_schema.KEY_COLUMN_USAGE WHERE $where '
      'AND REFERENCED_TABLE_NAME IS NOT NULL '
      'ORDER BY CONSTRAINT_NAME, ORDINAL_POSITION',
    );
    final rules = await queryAll(
      this,
      'SELECT CONSTRAINT_NAME, UPDATE_RULE, DELETE_RULE '
      'FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE $owner',
    );
    final checks = await queryAll(
      this,
      'SELECT CONSTRAINT_NAME, CHECK_CLAUSE '
      'FROM information_schema.CHECK_CONSTRAINTS WHERE $owner '
      'ORDER BY CONSTRAINT_NAME',
    );
    final triggers = await queryAll(
      this,
      'SELECT TRIGGER_NAME, ACTION_TIMING, EVENT_MANIPULATION, '
      'ACTION_STATEMENT FROM information_schema.TRIGGERS '
      'WHERE EVENT_OBJECT_SCHEMA = ${dialect.quoteLiteral(database)} '
      'AND EVENT_OBJECT_TABLE = ${dialect.quoteLiteral(name)} '
      'ORDER BY ACTION_ORDER',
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
    final actions = {
      for (var r = 0; r < rules.rowCount; r++)
        rules.format(r, 0): (
          onUpdate: ReferenceAction.parse(rules.format(r, 1)),
          onDelete: ReferenceAction.parse(rules.format(r, 2)),
        ),
    };
    final foreignKeys = <String, ForeignKeyDef>{};
    for (var r = 0; r < references.rowCount; r++) {
      final conname = references.format(r, 0);
      final targetSchema = references.format(r, 2);
      final key = foreignKeys[conname] ??= ForeignKeyDef(
        name: conname,
        targetSchema: targetSchema == database ? null : targetSchema,
        targetTable: references.format(r, 3),
        onUpdate: actions[conname]?.onUpdate ?? .noAction,
        onDelete: actions[conname]?.onDelete ?? .noAction,
      );
      foreignKeys[conname] = key.copyWith(
        columns: [...key.columns, references.format(r, 1)],
        targetColumns: [...key.targetColumns, references.format(r, 4)],
      );
    }

    return TableStructure(
      name: name,
      schema: schema,
      engine: text(table, 0, 1) ?? '',
      collation: tableCollation,
      comment: text(table, 0, 3) ?? '',
      autoIncrement: int.tryParse(text(table, 0, 4) ?? ''),
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          _column(
            columns,
            r,
            tableCollation: tableCollation,
            text: (c) => text(columns, r, c),
          ),
      ],
      keys: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          if (key == 'PRIMARY')
            KeyDef(name: key, primary: true, columns: value.columns),
        for (final MapEntry(:key, :value) in byIndex.entries)
          if (key != 'PRIMARY' && value.unique)
            KeyDef(name: key, columns: value.columns),
      ],
      indexes: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          if (!value.unique) IndexDef(name: key, columns: value.columns),
      ],
      foreignKeys: foreignKeys.values.toList(),
      checks: [
        for (var r = 0; r < checks.rowCount; r++)
          CheckDef(name: checks.format(r, 0), expression: checks.format(r, 1)),
      ],
      triggers: [
        for (var r = 0; r < triggers.rowCount; r++)
          TriggerDef(
            name: triggers.format(r, 0),
            timing: triggers.format(r, 1) == 'AFTER' ? .after : .before,
            events: {
              switch (triggers.format(r, 2)) {
                'UPDATE' => .update,
                'DELETE' => .delete,
                _ => .insert,
              },
            },
            body: triggers.format(r, 3),
          ),
      ],
    );
  }

  static ColumnDef _column(
    TableData columns,
    int r, {
    required String tableCollation,
    required String? Function(int column) text,
  }) {
    final extra = text(4) ?? '';
    final generation = switch (extra.toUpperCase()) {
      final e when e.contains('VIRTUAL') => ColumnGeneration.virtual,
      final e when e.contains('STORED') || e.contains('PERSISTENT') =>
        ColumnGeneration.stored,
      _ => ColumnGeneration.none,
    };
    final onUpdate = RegExp(
      r'on update (\S+)',
      caseSensitive: false,
    ).firstMatch(extra)?.group(1);
    final collation = text(7) ?? '';
    // A nullable column without a default reports the text NULL.
    final defaultValue = text(3);
    return ColumnDef(
      name: columns.format(r, 0),
      type: columns.format(r, 1),
      notNull: columns.format(r, 2) == 'NO',
      expression: generation != ColumnGeneration.none
          ? text(5)
          : defaultValue == 'NULL'
          ? null
          : defaultValue,
      generation: generation,
      autoIncrement: extra.toLowerCase().contains('auto_increment'),
      onUpdate: onUpdate ?? '',
      hidden: extra.toUpperCase().contains('INVISIBLE'),
      comment: text(6) ?? '',
      collation: collation == tableCollation ? '' : collation,
    );
  }
}
