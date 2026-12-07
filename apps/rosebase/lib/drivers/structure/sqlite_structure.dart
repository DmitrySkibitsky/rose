import '../sql_dialect.dart';
import 'structure_dialect.dart';
import 'table_structure.dart';

/// SQLite's ALTER TABLE only renames and adds columns: any other change
/// rebuilds the table, as SQLite's documentation describes — a new table
/// with the new definition, the rows copied over, the old table dropped
/// and the new one renamed.
class SqliteStructure extends StructureDialect {
  const SqliteStructure();

  @override
  SqlDialect get sql => const SqliteDialect();

  @override
  Set<StructureFeature> get features => const {
    StructureFeature.columnCollation,
    StructureFeature.virtualColumns,
    StructureFeature.columnOrder,
    StructureFeature.tableOptions,
    StructureFeature.triggerCondition,
  };

  /// SQLite has no TRUNCATE; a DELETE without WHERE is its fast form.
  @override
  String truncate(String target) => 'DELETE FROM $target';

  @override
  List<String> get dataTypes => const [
    'INTEGER',
    'TEXT',
    'REAL',
    'NUMERIC',
    'BLOB',
    'BOOLEAN',
    'DATE',
    'DATETIME',
    'VARCHAR(255)',
    'JSON',
  ];

  @override
  List<String> get collations => const ['BINARY', 'NOCASE', 'RTRIM'];

  @override
  bool get transactionalDdl => true;

  /// The column that is the table's AUTOINCREMENT key: SQLite writes
  /// AUTOINCREMENT only after a one-column INTEGER PRIMARY KEY.
  ColumnDef? _autoIncrementKey(TableStructure table) {
    final key = table.primaryKey;
    if (key == null || key.columns.length != 1) return null;
    return table.columns
        .where((c) => c.name == key.columns.single && c.autoIncrement)
        .firstOrNull;
  }

  String _column(ColumnDef c, {bool autoIncrementKey = false}) => [
    quote(c.name),
    if (c.type.isNotEmpty) c.type,
    if (autoIncrementKey) 'PRIMARY KEY AUTOINCREMENT',
    if (c.notNull) 'NOT NULL',
    if (c.isGenerated)
      'GENERATED ALWAYS AS (${c.expression ?? 'NULL'}) '
          '${c.generation == ColumnGeneration.stored ? 'STORED' : 'VIRTUAL'}'
    else if (c.expression case final e?)
      'DEFAULT ${isPlainDefault(e) || e.startsWith('(') ? e : '($e)'}',
    if (c.collation.isNotEmpty) 'COLLATE ${c.collation}',
  ].join(' ');

  String _create(TableStructure table, String name) {
    final auto = _autoIncrementKey(table);
    final lines = [
      for (final c in table.columns)
        _column(c, autoIncrementKey: identical(c, auto)),
      for (final k in table.keys)
        if (!(k.primary && auto != null))
          '${constraintName(k.name)}'
              '${k.primary ? 'PRIMARY KEY' : 'UNIQUE'} (${columnList(k.columns)})',
      for (final k in table.foreignKeys)
        '${constraintName(k.name)}FOREIGN KEY (${columnList(k.columns)}) '
            '${references(table, k)}',
      for (final c in table.checks)
        '${constraintName(c.name)}CHECK (${c.expression})',
    ];
    final options = table.options.isEmpty ? '' : ' ${table.options}';
    return 'CREATE TABLE ${quote(name)}\n(\n    ${lines.join(',\n    ')}\n)$options';
  }

  String _index(TableStructure table, IndexDef i, {required bool keep}) =>
      keep && i.definition != null
      ? i.definition!
      : 'CREATE ${i.unique ? 'UNIQUE ' : ''}INDEX ${quote(i.name)} '
            'ON ${quote(table.name)} (${columnList(i.columns)})';

  String _trigger(TableStructure table, TriggerDef t, {required bool keep}) =>
      keep && t.definition != null
      ? t.definition!
      : [
          'CREATE TRIGGER ${quote(t.name)} ${t.timing.sql}',
          (t.events.firstOrNull ?? TriggerEvent.insert).sql,
          'ON ${quote(table.name)} FOR EACH ROW',
          if (t.condition.trim().isNotEmpty) 'WHEN ${t.condition.trim()}',
          t.body.trim(),
        ].join('\n');

  /// Whether [c] can be added with ALTER TABLE: SQLite refuses a key, a
  /// stored generated column and NOT NULL without a default.
  bool _addable(TableStructure to, ColumnDef c) =>
      c.generation != ColumnGeneration.stored &&
      !c.autoIncrement &&
      !(c.notNull && c.expression == null) &&
      !(c.expression?.startsWith('(') ?? false) &&
      !to.keys.any((k) => k.columns.contains(c.name));

  @override
  List<String> alter(TableStructure from, TableStructure to) {
    final refs = withRenamedColumns(from, to);
    final columns = ItemChanges(from.columns, to.columns);
    final indexes = ItemChanges(refs.indexes, to.indexes);
    final triggers = ItemChanges(from.triggers, to.triggers);
    final kept = [
      for (final c in to.columns)
        if (c.origin != null) c.origin,
    ];
    final keptBefore = [
      for (final c in from.columns)
        if (kept.contains(c.origin)) c.origin,
    ];
    final addedAtEnd = to.columns
        .skip(to.columns.length - columns.added.length)
        .every((c) => c.origin == null);
    final rebuild =
        columns.removed.isNotEmpty ||
        columns.changed.any((c) => !c.from.sameAttributes(c.to)) ||
        !_sameOrder(kept, keptBefore) ||
        !addedAtEnd ||
        columns.added.any((c) => !_addable(to, c)) ||
        !ItemChanges(refs.keys, to.keys).isEmpty ||
        !ItemChanges(refs.foreignKeys, to.foreignKeys).isEmpty ||
        !ItemChanges(refs.checks, to.checks).isEmpty ||
        to.options != from.options;
    return rebuild
        ? _rebuild(from, to, columns)
        : _alter(from, to, columns, indexes, triggers);
  }

  List<String> _alter(
    TableStructure from,
    TableStructure to,
    ItemChanges<ColumnDef> columns,
    ItemChanges<IndexDef> indexes,
    ItemChanges<TriggerDef> triggers,
  ) {
    final out = <String>[
      for (final t in [
        ...triggers.removed,
        ...triggers.changed.map((c) => c.from),
      ])
        'DROP TRIGGER ${quote(t.name)}',
      for (final i in [
        ...indexes.removed,
        ...indexes.changed.map((c) => c.from),
      ])
        'DROP INDEX ${quote(i.name)}',
    ];
    var table = quote(from.name);
    if (to.name != from.name) {
      out.add('ALTER TABLE $table RENAME TO ${quote(to.name)}');
      table = quote(to.name);
    }
    for (final change in columns.changed) {
      out.add(
        'ALTER TABLE $table RENAME COLUMN ${quote(change.from.name)} '
        'TO ${quote(change.to.name)}',
      );
    }
    for (final c in columns.added) {
      out.add('ALTER TABLE $table ADD COLUMN ${_column(c)}');
    }
    for (final i in [...indexes.changed.map((c) => c.to), ...indexes.added]) {
      out.add(_index(to, i, keep: false));
    }
    for (final t in [...triggers.changed.map((c) => c.to), ...triggers.added]) {
      out.add(_trigger(to, t, keep: false));
    }
    return out;
  }

  List<String> _rebuild(
    TableStructure from,
    TableStructure to,
    ItemChanges<ColumnDef> columns,
  ) {
    final temporary = '${to.name}_tmp';
    final old = {for (final c in from.columns) c.origin: c};
    final copied = [
      for (final c in to.columns)
        if (c.origin != null && !c.isGenerated && !old[c.origin]!.isGenerated)
          (from: old[c.origin]!.name, to: c.name),
    ];
    // An index or trigger as read names the old table and columns: it is
    // written again as read only when neither changed.
    final keep =
        to.name == from.name &&
        columns.changed.every((c) => c.from.name == c.to.name);
    final indexes = {for (final i in from.indexes) i.origin: i};
    final triggers = {for (final t in from.triggers) t.origin: t};
    return [
      _create(to, temporary),
      if (copied.isNotEmpty)
        'INSERT INTO ${quote(temporary)} '
            '(${copied.map((c) => quote(c.to)).join(', ')})\n'
            'SELECT ${copied.map((c) => quote(c.from)).join(', ')} '
            'FROM ${quote(from.name)}',
      'DROP TABLE ${quote(from.name)}',
      // Views on the table name it while it does not exist: without the
      // legacy behaviour the rename checks them and fails.
      'PRAGMA legacy_alter_table = ON',
      'ALTER TABLE ${quote(temporary)} RENAME TO ${quote(to.name)}',
      'PRAGMA legacy_alter_table = OFF',
      for (final i in to.indexes)
        _index(
          to,
          i,
          keep: keep && (indexes[i.origin]?.sameDefinition(i) ?? false),
        ),
      for (final t in to.triggers)
        _trigger(
          to,
          t,
          keep: keep && (triggers[t.origin]?.sameDefinition(t) ?? false),
        ),
    ];
  }

  static bool _sameOrder(List<int?> a, List<int?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
