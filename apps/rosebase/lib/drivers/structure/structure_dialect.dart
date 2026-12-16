import '../schema.dart';
import '../sql_dialect.dart';
import 'table_structure.dart';

/// What a database lets the structure editor show and change beyond what
/// every database has.
enum StructureFeature() {
  tableComment,
  columnComment,

  /// MariaDB's storage engine.
  engine,
  tableCollation,

  /// The table's next AUTO_INCREMENT value.
  autoIncrementValue,
  columnCollation,

  /// MariaDB's `ON UPDATE` of a column.
  onUpdate,

  /// MariaDB's `INVISIBLE` columns.
  hidden,

  /// Generated columns computed when read; every database has stored ones.
  virtualColumns,

  /// Columns can be put in another order.
  columnOrder,

  /// What follows the column list (SQLite's `STRICT`, `WITHOUT ROWID`).
  tableOptions,

  /// A trigger's WHEN condition.
  triggerCondition,

  /// Triggers that fire once per statement.
  statementTriggers,

  /// A trigger that fires on several events.
  triggerEvents,

  /// An index created without a name gets one from the database.
  unnamedIndexes,

  /// An [ObjectChange] can take what depends on the object with it.
  cascade,

  /// An [ObjectChange] names several objects in one statement, which is
  /// made to all of them or to none.
  severalAtOnce,
}

/// What is done to a whole table, view or schema, at once and for good.
enum ObjectChange() {
  drop,

  /// Deletes every row of a table.
  truncate,
}

/// What an [ObjectChange] is made to.
sealed class const ChangeTarget();

/// A table or a view.
final class const ObjectTarget(final SchemaObject object) extends ChangeTarget {
  @override
  bool operator ==(Object other) =>
      other is ObjectTarget && other.object == object;

  @override
  int get hashCode => object.hashCode;
}

/// A schema, or a database of a server whose databases are its schemas,
/// with everything in it. It can only be dropped.
final class const SchemaTarget(final String name) extends ChangeTarget {
  @override
  bool operator ==(Object other) => other is SchemaTarget && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// A statement, without its closing semicolon, and what it changes.
typedef TargetChange = ({String sql, List<ChangeTarget> targets});

/// How one database's tables are changed: the statements that turn one
/// [TableStructure] into another.
abstract class const StructureDialect() {
  SqlDialect get sql;

  Set<StructureFeature> get features;

  /// The driver changes table definitions; one that does not keeps them
  /// read-only even where it writes rows.
  bool get altersTables => true;

  /// Types offered for a column, most used first; any other may be typed.
  List<String> get dataTypes;

  /// Collations offered, when the database has a short list of its own;
  /// any other may be typed.
  List<String> get collations => const [];

  /// Storage engines offered for a table ([StructureFeature.engine]).
  List<String> get engines => const [];

  /// DDL runs in a transaction, which a failure rolls back whole.
  bool get transactionalDdl;

  bool has(StructureFeature feature) => features.contains(feature);

  /// The statements that turn [from], the table as read and numbered
  /// ([TableStructure.numbered]), into [to]; empty when they define the
  /// same table. Each statement is without its closing semicolon.
  List<String> alter(TableStructure from, TableStructure to);

  /// The statements that make [change] to [targets]: one for each, or for
  /// all of a kind ([StructureFeature.severalAtOnce]). Views come before
  /// the tables they read. [cascade] needs [StructureFeature.cascade].
  List<TargetChange> changes(
    List<ChangeTarget> targets,
    ObjectChange change, {
    bool cascade = false,
  }) {
    assert(!cascade || has(.cascade));
    final kinds = <String, List<ChangeTarget>>{};
    for (final target in targets) {
      // TRUNCATE takes every kind of table alike.
      final keyword = change == .truncate ? 'TABLE' : _keyword(target);
      (kinds[keyword] ??= []).add(target);
    }
    TargetChange statement(String keyword, List<ChangeTarget> targets) {
      final names = targets.map(_name).join(', ');
      final sql = switch (change) {
        .drop => 'DROP $keyword $names',
        .truncate => truncate(names),
      };
      return (sql: cascade ? '$sql CASCADE' : sql, targets: targets);
    }

    return [
      for (final views in [true, false])
        for (final MapEntry(key: keyword, value: targets) in kinds.entries)
          if (keyword.endsWith('VIEW') == views)
            if (has(.severalAtOnce))
              statement(keyword, targets)
            else
              for (final target in targets) statement(keyword, [target]),
    ];
  }

  String _name(ChangeTarget target) => switch (target) {
    ObjectTarget(:final object) => sql.qualifiedName(
      object.name,
      schema: object.schema,
    ),
    SchemaTarget(:final name) => quote(name),
  };

  String _keyword(ChangeTarget target) => switch (target) {
    SchemaTarget() => schemaKeyword,
    ObjectTarget(:final object) => switch ((object.kind, object.variant)) {
      (.view, .materialized) => 'MATERIALIZED VIEW',
      (.view, _) => 'VIEW',
      (.table, .foreign) => 'FOREIGN TABLE',
      (.table, _) => 'TABLE',
      (.routine || .form || .module || .report, _) => throw ArgumentError.value(
        object,
      ),
    },
  };

  /// What a DROP calls a schema.
  String get schemaKeyword => 'SCHEMA';

  /// Deletes every row of [target], names already quoted.
  String truncate(String target) => 'TRUNCATE TABLE $target';

  /// [statements] as a script for a console.
  String script(List<String> statements) =>
      statements.map((s) => '$s;').join('\n');

  /// What a new item of [kind] is called in [table] by default: the
  /// database's own naming, made unique among the names in use.
  String defaultName(TableStructure table, StructureKind kind, {String? base}) {
    final stem = switch (kind) {
      .column => 'column',
      .key => '${table.name}_${base ?? 'key'}',
      .foreignKey => '${table.name}_${base ?? 'fk'}',
      .tableIndex => '${table.name}_${base ?? 'index'}',
      .check => '${table.name}_check',
      .trigger => '${table.name}_trigger',
    };
    final taken = {
      for (final item in table.itemsOf(kind)) item.name.toLowerCase(),
    };
    if (!taken.contains(stem.toLowerCase())) return stem;
    for (var n = 2; ; n++) {
      if (!taken.contains('${stem}_$n'.toLowerCase())) return '${stem}_$n';
    }
  }

  /// [from] as it is after its columns get the names they have in [to]:
  /// what the other items are compared with, since renaming a column
  /// renames it in the keys and indexes that use it.
  TableStructure withRenamedColumns(TableStructure from, TableStructure to) {
    final now = {for (final c in to.columns) ?c.origin: c.name};
    return from.withColumnReferencesRenamed({
      for (final c in from.columns)
        if (now[c.origin] case final name? when name != c.name) c.name: name,
    });
  }

  String quote(String name) => sql.quoteIdentifier(name);

  String target(TableStructure table) =>
      sql.qualifiedName(table.name, schema: table.schema);

  /// An index's or a key's column: a name, quoted, or an expression in
  /// parentheses, as it is.
  String indexColumn(String column) =>
      column.startsWith('(') ? column : quote(column);

  String columnList(List<String> columns) =>
      columns.map(indexColumn).join(', ');

  /// The referenced table of [key] in [table]'s schema unless it names one.
  String referenced(TableStructure table, ForeignKeyDef key) => sql
      .qualifiedName(key.targetTable, schema: key.targetSchema ?? table.schema);

  /// `REFERENCES …` with the actions that are not the default.
  String references(TableStructure table, ForeignKeyDef key) => [
    'REFERENCES ${referenced(table, key)} (${columnList(key.targetColumns)})',
    if (key.onDelete != .noAction) 'ON DELETE ${key.onDelete.sql}',
    if (key.onUpdate != .noAction) 'ON UPDATE ${key.onUpdate.sql}',
  ].join(' ');

  /// `CONSTRAINT name ` for a named constraint, nothing for an unnamed one.
  String constraintName(String name) =>
      name.isEmpty ? '' : 'CONSTRAINT ${quote(name)} ';
}

/// How the items of one kind changed between two structures.
class ItemChanges<T extends StructureItem>(List<T> from, List<T> to) {
  this {
    final kept = {for (final item in to) ?item.origin: item};
    for (final old in from) {
      final now = kept[old.origin];
      if (now == null) {
        removed.add(old);
      } else if (!old.sameDefinition(now)) {
        changed.add((from: old, to: now));
      }
    }
    added.addAll(to.where((i) => i.origin == null));
  }

  final removed = <T>[];
  final added = <T>[];
  final changed = <({T from, T to})>[];

  /// Changed items that differ only in their name.
  Iterable<({T from, T to})> get renamed =>
      changed.where((c) => c.from.renamed(c.to.name).sameDefinition(c.to));

  /// Changed items that differ in more than their name.
  Iterable<({T from, T to})> get redefined =>
      changed.where((c) => !c.from.renamed(c.to.name).sameDefinition(c.to));

  bool get isEmpty => removed.isEmpty && added.isEmpty && changed.isEmpty;
}

/// Whether SQL [text] is a literal a DEFAULT may hold without parentheses:
/// a number, a string, a blob, or a keyword value.
bool isPlainDefault(String text) {
  final t = text.trim();
  return RegExp(
        r"^([+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?|'([^']|'')*'|[xX]'[0-9a-fA-F]*')$",
      ).hasMatch(t) ||
      const {
        'NULL',
        'TRUE',
        'FALSE',
        'CURRENT_TIME',
        'CURRENT_DATE',
        'CURRENT_TIMESTAMP',
      }.contains(t.toUpperCase());
}
