import '../core/table_data.dart';
import '../core/table_edits.dart';
import 'schema.dart';
import 'sql_dialect.dart';

/// Why a table's rows cannot be edited.
sealed class const EditingBlocked();

/// The data source is read-only (`ConnectionProfile.readOnly`).
final class const ReadOnlySource() extends EditingBlocked;

/// The source can be changed, this table cannot (an Access table with a
/// feature the writer does not handle).
final class const TableNotWritable(final TableWriteBlock reason)
    extends EditingBlocked;

/// The table's definition, with its primary key, is still being read.
final class const DefinitionLoading() extends EditingBlocked;

final class const DefinitionUnreadable(final Object error)
    extends EditingBlocked;

/// Rows cannot be told apart: no primary key, no unique index over NOT
/// NULL columns, and no column whose value can be compared.
final class const NoPrimaryKey() extends EditingBlocked;

/// The result leaves out key [columns], so its rows cannot be found.
final class const KeyColumnsMissing(final List<String> columns)
    extends EditingBlocked;

/// What finds a row again when its changes are written.
enum RowKeyKind() {
  primaryKey,

  /// A unique index over NOT NULL columns.
  uniqueIndex,

  /// Every column whose value can be compared. Duplicate rows match
  /// together, and the one-row check of a submit refuses that.
  allValues,
}

class const RowKey(
  final RowKeyKind kind,

  /// In key order.
  final List<String> columns,
) {}

/// The key that finds rows with [columns] of the table [details] describes:
/// its primary key, else its first unique index over NOT NULL columns,
/// else the values of every comparable column.
RowKey rowKey({
  required TableDetails details,
  required List<ColumnSpec> columns,
}) {
  final primary = details.columns.where((c) => c.isPrimaryKey).toList()
    ..sort((a, b) => a.primaryKeyPosition.compareTo(b.primaryKeyPosition));
  if (primary.isNotEmpty) {
    return RowKey(.primaryKey, [for (final c in primary) c.name]);
  }
  final notNull = {
    for (final c in details.columns)
      if (c.notNull) c.name,
  };
  final names = {for (final c in columns) c.name};
  for (final index in details.indexes) {
    if (index.unique &&
        index.columns.isNotEmpty &&
        index.columns.every((c) => notNull.contains(c) && names.contains(c))) {
      return RowKey(.uniqueIndex, index.columns);
    }
  }
  final declared = {for (final c in details.columns) c.name: c.declaredType};
  return RowKey(.allValues, [
    for (final c in columns)
      if (_comparesByText(c.kind, declared[c.name] ?? '')) c.name,
  ]);
}

/// Whether `column = 'text'` finds a value the grid shows as text. A blob
/// shows a preview, a float may not read back to the same bits, and
/// PostgreSQL has no `=` for json, xml and geometric types.
bool _comparesByText(ColumnKind kind, String declaredType) => switch (kind) {
  .blob || .real => false,
  _ => !_noEquality.hasMatch(declaredType),
};

final _noEquality = RegExp(
  r'^(json|xml|point|line|lseg|box|path|polygon|circle)\b',
  caseSensitive: false,
);

/// Why rows with [columns] cannot be found by [key], or null if they can.
EditingBlocked? editingBlockedReason({
  required RowKey key,
  required List<ColumnSpec> columns,
}) {
  if (key.columns.isEmpty) return const NoPrimaryKey();
  final names = {for (final c in columns) c.name};
  final missing = key.columns.where((k) => !names.contains(k)).toList();
  if (missing.isNotEmpty) return KeyColumnsMissing(missing);
  return null;
}

/// What finds row [row] of [original] again: its [keyColumns] values as
/// they were read.
String rowCondition({
  required SqlDialect dialect,
  required TableData original,
  required List<String> keyColumns,
  required int row,
}) {
  final columns = original.columns;
  return [
    for (final k in keyColumns)
      if (columns.indexWhere((c) => c.name == k) case final c)
        original.isNull(row, c)
            ? '${dialect.quoteIdentifier(k)} IS NULL'
            : '${dialect.quoteIdentifier(k)} = '
                  '${dialect.quoteLiteral(original.format(row, c))}',
  ].join(' AND ');
}

/// The statements that write [edits] of [original] to [table]: deletes,
/// then updates, then inserts. Rows are found by their [keyColumns] values
/// as they were read.
///
/// Values are written as string literals and left to the database to
/// convert (PostgreSQL types unknown literals by the column, SQLite by its
/// affinity), so what the grid shows can be written back as it is.
List<String> editStatements({
  required SqlDialect dialect,
  required String table,
  String? schema,
  required TableData original,
  required List<String> keyColumns,
  required TableEdits edits,
}) {
  final target = dialect.qualifiedName(table, schema: schema);
  final columns = original.columns;

  String literal(String? value) =>
      value == null ? 'NULL' : dialect.quoteLiteral(value);
  String column(int c) => dialect.quoteIdentifier(columns[c].name);
  String where(int row) => rowCondition(
    dialect: dialect,
    original: original,
    keyColumns: keyColumns,
    row: row,
  );

  return [
    for (final row in edits.deleted.toList()..sort())
      'DELETE FROM $target WHERE ${where(row)}',
    for (final MapEntry(key: row, value: changes)
        in (edits.updated.entries
            .where((e) => !edits.deleted.contains(e.key))
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key))))
      'UPDATE $target SET ${[for (final MapEntry(key: c, :value) in changes.entries) '${column(c)} = ${literal(value)}'].join(', ')} '
          'WHERE ${where(row)}',
    for (final values in edits.inserted)
      if (values.isEmpty)
        dialect.insertDefaults(target)
      else
        'INSERT INTO $target (${[for (final c in values.keys) column(c)].join(', ')}) '
            'VALUES (${[for (final v in values.values) literal(v)].join(', ')})',
  ];
}
