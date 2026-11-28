import '../core/table_data.dart';
import '../core/table_edits.dart';
import 'sql_dialect.dart';

/// Why a table cannot be edited, or null if it can.
String? editingBlockedReason({
  required List<String> keyColumns,
  required List<ColumnSpec> columns,
}) {
  if (keyColumns.isEmpty) {
    return 'The table has no primary key: rows cannot be told apart, so '
        'editing is off.';
  }
  final names = {for (final c in columns) c.name};
  final missing = keyColumns.where((k) => !names.contains(k)).toList();
  if (missing.isNotEmpty) {
    return 'The result lacks the key column ${missing.join(', ')}.';
  }
  return null;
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
  final keyIndexes = [
    for (final k in keyColumns) columns.indexWhere((c) => c.name == k),
  ];

  String literal(String? value) =>
      value == null ? 'NULL' : dialect.quoteLiteral(value);
  String column(int c) => dialect.quoteIdentifier(columns[c].name);
  String where(int row) => keyIndexes
      .map(
        (c) => original.isNull(row, c)
            ? '${column(c)} IS NULL'
            : '${column(c)} = ${literal(original.format(row, c))}',
      )
      .join(' AND ');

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
        'INSERT INTO $target DEFAULT VALUES'
      else
        'INSERT INTO $target (${[for (final c in values.keys) column(c)].join(', ')}) '
            'VALUES (${[for (final v in values.values) literal(v)].join(', ')})',
  ];
}
