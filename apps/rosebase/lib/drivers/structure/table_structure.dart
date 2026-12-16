/// A table's definition as the structure editor shows and changes it:
/// its columns, keys, foreign keys, indexes, checks and triggers.
///
/// Every item carries an [StructureItem.origin]: the number it had in the
/// structure read from the database, null for one added since. Changes are
/// found by origin, not by name, so a renamed column is a rename and not a
/// drop and an add, and unnamed constraints (SQLite's) are told apart.
library;

/// The kinds of items a table holds, in the order the editor lists them.
enum StructureKind() {
  column,
  key,
  foreignKey,
  tableIndex,
  check,
  trigger,
}

/// What fills a column: what is written into it, or an expression of the
/// row's other columns.
enum ColumnGeneration() {
  none,

  /// Computed when read.
  virtual,

  /// Computed when the row is written, and stored.
  stored,
}

/// What a foreign key does to the referencing rows when the referenced
/// row changes or goes.
enum ReferenceAction(final String sql) {
  noAction('NO ACTION'),
  restrict('RESTRICT'),
  cascade('CASCADE'),
  setNull('SET NULL'),
  setDefault('SET DEFAULT');

  /// The action [text] names, as catalogs report it; [noAction] for none.
  static ReferenceAction parse(String? text) {
    final normalized = (text ?? '').trim().toUpperCase().replaceAll('_', ' ');
    return values.where((a) => a.sql == normalized).firstOrNull ?? noAction;
  }
}

enum TriggerTiming(final String sql) {
  before('BEFORE'),
  after('AFTER'),
}

enum TriggerEvent(final String sql) {
  insert('INSERT'),
  update('UPDATE'),
  delete('DELETE'),
}

/// An item of a table: a column, a key, a foreign key, an index, a check or
/// a trigger.
sealed class const StructureItem({
  /// Empty for an unnamed constraint.
  required final String name,

  /// The item's number in the structure as read, null for one added since.
  final int? origin,
}) {
  StructureKind get kind;

  StructureItem withOrigin(int? origin);

  StructureItem renamed(String name);

  /// Whether [other] defines the same thing, the origin aside.
  bool sameDefinition(StructureItem other);
}

final class const ColumnDef({
  required super.name,
  super.origin,

  /// The type as written in a definition, e.g. `varchar(255)`; empty for
  /// none (SQLite allows it).
  final String type = '',
  final bool notNull = false,

  /// The default value as SQL, or the expression of a generated column;
  /// null for none.
  final String? expression,
  final ColumnGeneration generation = .none,

  /// AUTO_INCREMENT, an identity column, or SQLite's AUTOINCREMENT.
  final bool autoIncrement = false,
  final String comment = '',

  /// Empty for the type's or the table's default.
  final String collation = '',

  /// What the column is set to when its row is updated (MariaDB's
  /// `ON UPDATE`); empty for nothing.
  final String onUpdate = '',

  /// Left out of `SELECT *` (MariaDB's `INVISIBLE`).
  final bool hidden = false,
}) extends StructureItem {
  bool get isGenerated => generation != .none;

  @override
  StructureKind get kind => .column;

  ColumnDef copyWith({
    String? name,
    String? type,
    bool? notNull,
    String? Function()? expression,
    ColumnGeneration? generation,
    bool? autoIncrement,
    String? comment,
    String? collation,
    String? onUpdate,
    bool? hidden,
  }) => ColumnDef(
    name: name ?? this.name,
    origin: origin,
    type: type ?? this.type,
    notNull: notNull ?? this.notNull,
    expression: expression == null ? this.expression : expression(),
    generation: generation ?? this.generation,
    autoIncrement: autoIncrement ?? this.autoIncrement,
    comment: comment ?? this.comment,
    collation: collation ?? this.collation,
    onUpdate: onUpdate ?? this.onUpdate,
    hidden: hidden ?? this.hidden,
  );

  @override
  ColumnDef withOrigin(int? origin) => ColumnDef(
    name: name,
    origin: origin,
    type: type,
    notNull: notNull,
    expression: expression,
    generation: generation,
    autoIncrement: autoIncrement,
    comment: comment,
    collation: collation,
    onUpdate: onUpdate,
    hidden: hidden,
  );

  @override
  ColumnDef renamed(String name) => copyWith(name: name);

  /// Whether [other] differs only in its name.
  bool sameAttributes(ColumnDef other) =>
      other.type == type &&
      other.notNull == notNull &&
      other.expression == expression &&
      other.generation == generation &&
      other.autoIncrement == autoIncrement &&
      other.comment == comment &&
      other.collation == collation &&
      other.onUpdate == onUpdate &&
      other.hidden == hidden;

  @override
  bool sameDefinition(StructureItem other) =>
      other is ColumnDef && other.name == name && sameAttributes(other);

  @override
  String toString() => 'column $name $type';
}

/// A primary key or a unique constraint.
final class const KeyDef({
  required super.name,
  super.origin,
  final List<String> columns = const [],
  final bool primary = false,
}) extends StructureItem {
  @override
  StructureKind get kind => .key;

  KeyDef copyWith({String? name, List<String>? columns, bool? primary}) =>
      KeyDef(
        name: name ?? this.name,
        origin: origin,
        columns: columns ?? this.columns,
        primary: primary ?? this.primary,
      );

  @override
  KeyDef withOrigin(int? origin) =>
      KeyDef(name: name, origin: origin, columns: columns, primary: primary);

  @override
  KeyDef renamed(String name) => copyWith(name: name);

  @override
  bool sameDefinition(StructureItem other) =>
      other is KeyDef &&
      other.name == name &&
      other.primary == primary &&
      _sameList(other.columns, columns);

  @override
  String toString() => '${primary ? 'primary' : 'unique'} key $name $columns';
}

/// A foreign key of [table] that points at another table, or at its own.
final class const IncomingReference({
  /// Null for the referenced table's schema.
  final String? schema,
  required final String table,

  /// The key as [table] declares it: its target is the referenced table.
  required final ForeignKeyDef key,
}) {
  @override
  bool operator ==(Object other) =>
      other is IncomingReference &&
      other.schema == schema &&
      other.table == table &&
      other.key.name == key.name &&
      other.key.sameDefinition(key);

  @override
  int get hashCode => Object.hash(schema, table, key.name);

  @override
  String toString() => 'reference from $schema.$table ${key.columns}';
}

final class const ForeignKeyDef({
  required super.name,
  super.origin,
  final List<String> columns = const [],

  /// Null for the table's own schema.
  final String? targetSchema,
  final String targetTable = '',
  final List<String> targetColumns = const [],
  final ReferenceAction onUpdate = .noAction,
  final ReferenceAction onDelete = .noAction,
}) extends StructureItem {
  @override
  StructureKind get kind => .foreignKey;

  ForeignKeyDef copyWith({
    String? name,
    List<String>? columns,
    String? Function()? targetSchema,
    String? targetTable,
    List<String>? targetColumns,
    ReferenceAction? onUpdate,
    ReferenceAction? onDelete,
  }) => ForeignKeyDef(
    name: name ?? this.name,
    origin: origin,
    columns: columns ?? this.columns,
    targetSchema: targetSchema == null ? this.targetSchema : targetSchema(),
    targetTable: targetTable ?? this.targetTable,
    targetColumns: targetColumns ?? this.targetColumns,
    onUpdate: onUpdate ?? this.onUpdate,
    onDelete: onDelete ?? this.onDelete,
  );

  @override
  ForeignKeyDef withOrigin(int? origin) => ForeignKeyDef(
    name: name,
    origin: origin,
    columns: columns,
    targetSchema: targetSchema,
    targetTable: targetTable,
    targetColumns: targetColumns,
    onUpdate: onUpdate,
    onDelete: onDelete,
  );

  @override
  ForeignKeyDef renamed(String name) => copyWith(name: name);

  @override
  bool sameDefinition(StructureItem other) =>
      other is ForeignKeyDef &&
      other.name == name &&
      _sameList(other.columns, columns) &&
      other.targetSchema == targetSchema &&
      other.targetTable == targetTable &&
      _sameList(other.targetColumns, targetColumns) &&
      other.onUpdate == onUpdate &&
      other.onDelete == onDelete;

  @override
  String toString() =>
      'foreign key $name $columns -> $targetTable $targetColumns';
}

final class const IndexDef({
  required super.name,
  super.origin,

  /// Column names; an expression is kept in parentheses, as SQL.
  final List<String> columns = const [],
  final bool unique = false,

  /// The statement that created the index as read, for what [columns] and
  /// [unique] do not say (a partial index's WHERE, the method): it is
  /// written again as it is while the index is unchanged. Null for an
  /// index added or changed in the editor.
  final String? definition,
}) extends StructureItem {
  @override
  StructureKind get kind => .tableIndex;

  IndexDef copyWith({String? name, List<String>? columns, bool? unique}) =>
      IndexDef(
        name: name ?? this.name,
        origin: origin,
        columns: columns ?? this.columns,
        unique: unique ?? this.unique,
      );

  /// Keeps [definition]: renaming a column keeps the index as it is.
  IndexDef withColumns(List<String> columns) => IndexDef(
    name: name,
    origin: origin,
    columns: columns,
    unique: unique,
    definition: definition,
  );

  @override
  IndexDef withOrigin(int? origin) => IndexDef(
    name: name,
    origin: origin,
    columns: columns,
    unique: unique,
    definition: definition,
  );

  @override
  IndexDef renamed(String name) => IndexDef(
    name: name,
    origin: origin,
    columns: columns,
    unique: unique,
    definition: definition,
  );

  @override
  bool sameDefinition(StructureItem other) =>
      other is IndexDef &&
      other.name == name &&
      other.unique == unique &&
      _sameList(other.columns, columns) &&
      other.definition == definition;

  @override
  String toString() => '${unique ? 'unique ' : ''}index $name $columns';
}

final class const CheckDef({
  required super.name,
  super.origin,
  final String expression = '',
}) extends StructureItem {
  @override
  StructureKind get kind => .check;

  CheckDef copyWith({String? name, String? expression}) => CheckDef(
    name: name ?? this.name,
    origin: origin,
    expression: expression ?? this.expression,
  );

  @override
  CheckDef withOrigin(int? origin) =>
      CheckDef(name: name, origin: origin, expression: expression);

  @override
  CheckDef renamed(String name) => copyWith(name: name);

  @override
  bool sameDefinition(StructureItem other) =>
      other is CheckDef && other.name == name && other.expression == expression;

  @override
  String toString() => 'check $name ($expression)';
}

final class const TriggerDef({
  required super.name,
  super.origin,
  final TriggerTiming timing = .before,
  final Set<TriggerEvent> events = const {.insert},

  /// Fires once per row rather than once per statement.
  final bool forEachRow = true,

  /// The WHEN condition, empty for none.
  final String condition = '',

  /// What the trigger does, in the database's own syntax: a SQLite
  /// `BEGIN … END` block, a MariaDB statement, a PostgreSQL
  /// `EXECUTE FUNCTION …`.
  final String body = '',

  /// The statement that created the trigger as read, for what the fields
  /// do not say (SQLite's `UPDATE OF` columns): it is written again as it
  /// is while the trigger is unchanged. Null for a trigger added or
  /// changed in the editor.
  final String? definition,
}) extends StructureItem {
  @override
  StructureKind get kind => .trigger;

  TriggerDef copyWith({
    String? name,
    TriggerTiming? timing,
    Set<TriggerEvent>? events,
    bool? forEachRow,
    String? condition,
    String? body,
  }) => TriggerDef(
    name: name ?? this.name,
    origin: origin,
    timing: timing ?? this.timing,
    events: events ?? this.events,
    forEachRow: forEachRow ?? this.forEachRow,
    condition: condition ?? this.condition,
    body: body ?? this.body,
  );

  @override
  TriggerDef withOrigin(int? origin) => TriggerDef(
    name: name,
    origin: origin,
    timing: timing,
    events: events,
    forEachRow: forEachRow,
    condition: condition,
    body: body,
    definition: definition,
  );

  @override
  TriggerDef renamed(String name) => TriggerDef(
    name: name,
    origin: origin,
    timing: timing,
    events: events,
    forEachRow: forEachRow,
    condition: condition,
    body: body,
    definition: definition,
  );

  @override
  bool sameDefinition(StructureItem other) =>
      other is TriggerDef &&
      other.name == name &&
      other.timing == timing &&
      other.events.length == events.length &&
      other.events.containsAll(events) &&
      other.forEachRow == forEachRow &&
      other.condition == condition &&
      other.body == body &&
      other.definition == definition;

  @override
  String toString() => 'trigger $name';
}

class const TableStructure({
  required final String name,
  final String? schema,
  final String comment = '',

  /// MariaDB's storage engine; empty elsewhere.
  final String engine = '',

  /// The table's default collation (MariaDB); empty for the database's.
  final String collation = '',

  /// The next AUTO_INCREMENT value (MariaDB); null when not known.
  final int? autoIncrement,

  /// What follows the column list in SQLite's CREATE TABLE, such as
  /// `WITHOUT ROWID` or `STRICT`; kept as it is when the table is rebuilt.
  final String options = '',
  final List<ColumnDef> columns = const [],
  final List<KeyDef> keys = const [],
  final List<ForeignKeyDef> foreignKeys = const [],
  final List<IndexDef> indexes = const [],
  final List<CheckDef> checks = const [],
  final List<TriggerDef> triggers = const [],
}) {
  KeyDef? get primaryKey => keys.where((k) => k.primary).firstOrNull;

  /// The items of [kind], in order.
  List<StructureItem> itemsOf(StructureKind kind) => switch (kind) {
    .column => columns,
    .key => keys,
    .foreignKey => foreignKeys,
    .tableIndex => indexes,
    .check => checks,
    .trigger => triggers,
  };

  /// This structure with the items of [kind] replaced by [items], which
  /// must all be of that kind.
  TableStructure withItems(StructureKind kind, List<StructureItem> items) =>
      switch (kind) {
        .column => copyWith(columns: items.cast<ColumnDef>()),
        .key => copyWith(keys: items.cast<KeyDef>()),
        .foreignKey => copyWith(foreignKeys: items.cast<ForeignKeyDef>()),
        .tableIndex => copyWith(indexes: items.cast<IndexDef>()),
        .check => copyWith(checks: items.cast<CheckDef>()),
        .trigger => copyWith(triggers: items.cast<TriggerDef>()),
      };

  /// This structure as read, every item numbered in order: what the
  /// editor's changes are compared with.
  TableStructure numbered() {
    var next = 0;
    List<T> number<T extends StructureItem>(List<T> items) => [
      for (final item in items) item.withOrigin(next++) as T,
    ];
    return copyWith(
      columns: number(columns),
      keys: number(keys),
      foreignKeys: number(foreignKeys),
      indexes: number(indexes),
      checks: number(checks),
      triggers: number(triggers),
    );
  }

  /// The item of [kind] numbered [origin], if it is still here.
  T? byOrigin<T extends StructureItem>(StructureKind kind, int origin) =>
      itemsOf(kind).where((i) => i.origin == origin).firstOrNull as T?;

  /// Whether the table's own properties are the same as [other]'s.
  bool sameTableProperties(TableStructure other) =>
      other.name == name &&
      other.comment == comment &&
      other.engine == engine &&
      other.collation == collation &&
      other.autoIncrement == autoIncrement &&
      other.options == options;

  /// Whether [other] defines the same table, item by item in order.
  bool sameDefinition(TableStructure other) {
    if (!sameTableProperties(other)) return false;
    for (final kind in StructureKind.values) {
      final a = itemsOf(kind);
      final b = other.itemsOf(kind);
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i].origin != b[i].origin || !a[i].sameDefinition(b[i])) {
          return false;
        }
      }
    }
    return true;
  }

  /// This structure with the columns named in [names] renamed where keys,
  /// foreign keys and indexes refer to them, as databases do when a column
  /// is renamed. The columns themselves are left as they are.
  TableStructure withColumnReferencesRenamed(Map<String, String> names) {
    if (names.isEmpty) return this;
    List<String> rename(List<String> columns) => [
      for (final c in columns) names[c] ?? c,
    ];
    return copyWith(
      keys: [for (final k in keys) k.copyWith(columns: rename(k.columns))],
      indexes: [for (final i in indexes) i.withColumns(rename(i.columns))],
      foreignKeys: [
        for (final k in foreignKeys)
          k.copyWith(
            columns: rename(k.columns),
            targetColumns: k.targetTable == name && k.targetSchema == null
                ? rename(k.targetColumns)
                : k.targetColumns,
          ),
      ],
    );
  }

  TableStructure copyWith({
    String? name,
    String? comment,
    String? engine,
    String? collation,
    int? Function()? autoIncrement,
    String? options,
    List<ColumnDef>? columns,
    List<KeyDef>? keys,
    List<ForeignKeyDef>? foreignKeys,
    List<IndexDef>? indexes,
    List<CheckDef>? checks,
    List<TriggerDef>? triggers,
  }) => TableStructure(
    name: name ?? this.name,
    schema: schema,
    comment: comment ?? this.comment,
    engine: engine ?? this.engine,
    collation: collation ?? this.collation,
    autoIncrement: autoIncrement == null ? this.autoIncrement : autoIncrement(),
    options: options ?? this.options,
    columns: columns ?? this.columns,
    keys: keys ?? this.keys,
    foreignKeys: foreignKeys ?? this.foreignKeys,
    indexes: indexes ?? this.indexes,
    checks: checks ?? this.checks,
    triggers: triggers ?? this.triggers,
  );
}

bool _sameList(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
