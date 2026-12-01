import '../sql_dialect.dart';
import 'structure_dialect.dart';
import 'table_structure.dart';

class MariaDbStructure extends StructureDialect {
  const MariaDbStructure();

  @override
  SqlDialect get sql => const MariaDbDialect();

  @override
  Set<StructureFeature> get features => const {
    StructureFeature.tableComment,
    StructureFeature.columnComment,
    StructureFeature.engine,
    StructureFeature.tableCollation,
    StructureFeature.autoIncrementValue,
    StructureFeature.columnCollation,
    StructureFeature.onUpdate,
    StructureFeature.hidden,
    StructureFeature.virtualColumns,
    StructureFeature.columnOrder,
  };

  @override
  List<String> get dataTypes => const [
    'int',
    'int unsigned',
    'bigint',
    'bigint unsigned',
    'tinyint(1)',
    'smallint',
    'mediumint',
    'decimal(10, 2)',
    'float',
    'double',
    'varchar(255)',
    'char(1)',
    'text',
    'mediumtext',
    'longtext',
    'date',
    'time',
    'datetime',
    'timestamp',
    'year',
    'json',
    'blob',
    'longblob',
    'binary(16)',
    'varbinary(255)',
    'uuid',
    "enum('a', 'b')",
  ];

  @override
  List<String> get collations => const [
    'utf8mb4_general_ci',
    'utf8mb4_unicode_ci',
    'utf8mb4_bin',
    'utf8mb4_uca1400_ai_ci',
    'utf8mb3_general_ci',
    'latin1_swedish_ci',
    'binary',
  ];

  /// Every DDL statement commits.
  @override
  bool get transactionalDdl => false;

  @override
  List<String> get engines => const [
    'InnoDB',
    'Aria',
    'MyISAM',
    'MEMORY',
    'CSV',
  ];

  String _column(ColumnDef c) => [
    quote(c.name),
    c.type,
    if (c.collation.isNotEmpty) 'COLLATE ${c.collation}',
    if (c.isGenerated)
      'AS (${c.expression ?? 'NULL'}) '
          '${c.generation == ColumnGeneration.virtual ? 'VIRTUAL' : 'STORED'}'
    else ...[
      // Explicitly: without it a TIMESTAMP column may become NOT NULL.
      if (c.notNull) 'NOT NULL' else 'NULL',
      if (c.expression case final e?) 'DEFAULT $e',
      if (c.onUpdate.isNotEmpty) 'ON UPDATE ${c.onUpdate}',
      if (c.autoIncrement) 'AUTO_INCREMENT',
    ],
    if (c.comment.isNotEmpty) 'COMMENT ${sql.quoteLiteral(c.comment)}',
    if (c.hidden) 'INVISIBLE',
  ].join(' ');

  String _index(String table, IndexDef i) =>
      'CREATE ${i.unique ? 'UNIQUE ' : ''}INDEX ${quote(i.name)} '
      'ON $table (${columnList(i.columns)})';

  String _trigger(String table, TriggerDef t) => [
    'CREATE TRIGGER ${quote(t.name)} ${t.timing.sql}',
    (t.events.firstOrNull ?? TriggerEvent.insert).sql,
    'ON $table FOR EACH ROW',
    t.body.trim(),
  ].join(' ');

  /// Statements whose body has semicolons run between DELIMITER lines,
  /// which the console's splitter and the mysql client read.
  @override
  String script(List<String> statements) {
    final out = StringBuffer();
    for (final s in statements) {
      if (s.contains(';')) {
        out.writeln('DELIMITER \$\$');
        out.writeln('$s\$\$');
        out.writeln('DELIMITER ;');
      } else {
        out.writeln('$s;');
      }
    }
    return out.toString().trimRight();
  }

  @override
  List<String> alter(TableStructure from, TableStructure to) {
    final out = <String>[];
    var table = target(from);
    final refs = withRenamedColumns(from, to);
    final keys = ItemChanges(refs.keys, to.keys);
    final foreignKeys = ItemChanges(refs.foreignKeys, to.foreignKeys);
    final indexes = ItemChanges(refs.indexes, to.indexes);
    final checks = ItemChanges(refs.checks, to.checks);
    final triggers = ItemChanges(from.triggers, to.triggers);

    String triggerName(String name) =>
        sql.qualifiedName(name, schema: from.schema);
    for (final t in [
      ...triggers.removed,
      ...triggers.changed.map((c) => c.from),
    ]) {
      out.add('DROP TRIGGER ${triggerName(t.name)}');
    }
    for (final k in [
      ...foreignKeys.removed,
      ...foreignKeys.changed.map((c) => c.from),
    ]) {
      out.add('ALTER TABLE $table DROP FOREIGN KEY ${quote(k.name)}');
    }
    for (final c in [...checks.removed, ...checks.changed.map((c) => c.from)]) {
      out.add('ALTER TABLE $table DROP CONSTRAINT ${quote(c.name)}');
    }
    for (final i in [
      ...indexes.removed,
      ...indexes.changed.map((c) => c.from),
    ]) {
      out.add('DROP INDEX ${quote(i.name)} ON $table');
    }
    for (final k in [...keys.removed, ...keys.changed.map((c) => c.from)]) {
      out.add(
        k.primary
            ? 'ALTER TABLE $table DROP PRIMARY KEY'
            : 'DROP INDEX ${quote(k.name)} ON $table',
      );
    }

    if (to.name != from.name) {
      out.add('ALTER TABLE $table RENAME TO ${target(to)}');
      table = target(to);
    }
    for (final option in [
      if (to.engine != from.engine && to.engine.isNotEmpty)
        'ENGINE = ${to.engine}',
      if (to.collation != from.collation && to.collation.isNotEmpty)
        'COLLATE = ${to.collation}',
      if (to.comment != from.comment)
        'COMMENT = ${sql.quoteLiteral(to.comment)}',
    ]) {
      out.add('ALTER TABLE $table $option');
    }

    out.addAll(_columns(table, from.columns, to.columns));

    for (final k in [...keys.changed.map((c) => c.to), ...keys.added]) {
      out.add(
        k.primary
            ? 'ALTER TABLE $table ADD PRIMARY KEY (${columnList(k.columns)})'
            : 'ALTER TABLE $table ADD ${constraintName(k.name)}'
                  'UNIQUE (${columnList(k.columns)})',
      );
    }
    for (final c in [...checks.changed.map((c) => c.to), ...checks.added]) {
      out.add(
        'ALTER TABLE $table ADD ${constraintName(c.name)}'
        'CHECK (${c.expression})',
      );
    }
    for (final i in [...indexes.changed.map((c) => c.to), ...indexes.added]) {
      out.add(_index(table, i));
    }
    for (final k in [
      ...foreignKeys.changed.map((c) => c.to),
      ...foreignKeys.added,
    ]) {
      out.add(
        'ALTER TABLE $table ADD ${constraintName(k.name)}'
        'FOREIGN KEY (${columnList(k.columns)}) ${references(to, k)}',
      );
    }
    for (final t in [...triggers.changed.map((c) => c.to), ...triggers.added]) {
      out.add(_trigger(table, t));
    }
    if (to.autoIncrement != from.autoIncrement && to.autoIncrement != null) {
      out.add('ALTER TABLE $table AUTO_INCREMENT = ${to.autoIncrement}');
    }
    return out;
  }

  /// Drops, changes, adds and moves columns, one statement each. A column
  /// is placed with FIRST or AFTER when it is not where [to] puts it in
  /// the order the earlier statements leave.
  List<String> _columns(
    String table,
    List<ColumnDef> from,
    List<ColumnDef> to,
  ) {
    final out = <String>[];
    final changes = ItemChanges(from, to);
    for (final c in changes.removed) {
      out.add('ALTER TABLE $table DROP COLUMN ${quote(c.name)}');
    }
    // The table's columns by origin, in their order after each statement;
    // null stands for an added column.
    final order = [
      for (final c in from)
        if (!changes.removed.contains(c)) c.origin,
    ];
    final old = {for (final c in from) c.origin: c};
    for (final (index, c) in to.indexed) {
      final position = switch (index) {
        0 => ' FIRST',
        _ => ' AFTER ${quote(to[index - 1].name)}',
      };
      if (c.origin == null) {
        out.add('ALTER TABLE $table ADD COLUMN ${_column(c)}$position');
        order.insert(index, null);
        continue;
      }
      final at = order.indexOf(c.origin);
      final moved = at != index;
      final before = old[c.origin]!;
      if (!moved && before.sameDefinition(c)) continue;
      if (moved) {
        order
          ..removeAt(at)
          ..insert(index, c.origin);
      }
      out.add(
        'ALTER TABLE $table CHANGE COLUMN ${quote(before.name)} '
        '${_column(c)}${moved ? position : ''}',
      );
    }
    return out;
  }
}
