// Relationships Access enforces between the tables of a file, as
// MSysRelationships keeps them (docs/architecture/008-access.md#relationships).

import 'jet_database.dart';

/// A relationship: the rows of [table] whose [columns] are all set must
/// match a row of [referencedTable] by [referencedColumns].
final class const JetRelationship({
  required final String name,
  required final String table,
  required final List<String> columns,
  required final String referencedTable,
  required final List<String> referencedColumns,

  /// Flags (`grbit`): 0x2 not enforced, 0x100 cascade updates, 0x1000
  /// cascade deletes, 0x2000 cascade to Null.
  required final int flags,
}) {
  bool get enforced => flags & 0x2 == 0;
  bool get cascades => flags & (0x100 | 0x1000 | 0x2000) != 0;
}

/// The relationships of [db], by name.
List<JetRelationship> readRelationships(JetDatabase db) {
  final table = db.table('MSysRelationships');
  if (table == null) return const [];
  int column(String name) => table.columns.indexWhere((c) => c.name == name);
  final (name, flags, ordinal, child, childColumn, parent, parentColumn) = (
    column('szRelationship'),
    column('grbit'),
    column('icolumn'),
    column('szObject'),
    column('szColumn'),
    column('szReferencedObject'),
    column('szReferencedColumn'),
  );
  final parts = <String, List<List<Object?>>>{};
  for (final row in table.rows(db.file)) {
    (parts[row[name] as String? ?? ''] ??= []).add(row);
  }
  return [
    for (final MapEntry(key: relationship, value: rows) in parts.entries)
      () {
        rows.sort(
          (a, b) =>
              (a[ordinal] as int? ?? 0).compareTo(b[ordinal] as int? ?? 0),
        );
        return JetRelationship(
          name: relationship,
          table: rows.first[child] as String? ?? '',
          columns: [for (final r in rows) r[childColumn] as String? ?? ''],
          referencedTable: rows.first[parent] as String? ?? '',
          referencedColumns: [
            for (final r in rows) r[parentColumn] as String? ?? '',
          ],
          flags: rows.first[flags] as int? ?? 0,
        );
      }(),
  ];
}
