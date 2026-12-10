import 'table_data.dart';

/// Changes made to a table's rows in the grid, not yet written to the
/// database. Values are text as the grid shows them; null means NULL.
class TableEdits() {
  /// New values of existing rows: row → column → value.
  final Map<int, Map<int, String?>> updated = {};

  /// Existing rows to delete.
  final Set<int> deleted = {};

  /// New rows; a column without an entry is left to its default.
  final List<Map<int, String?>> inserted = [];

  /// Grows with every change, so views know to redraw.
  int revision = 0;

  bool get isEmpty => updated.isEmpty && deleted.isEmpty && inserted.isEmpty;

  int get count =>
      updated.values.fold(0, (n, row) => n + row.length) +
      deleted.length +
      inserted.length;

  void clear() {
    updated.clear();
    deleted.clear();
    inserted.clear();
    revision++;
  }
}

/// How a cell differs from the database.
enum CellChange() {
  none,
  modified,
  inserted,
  deleted,
}

/// [base] with [edits] applied, as the grid shows it while editing: new
/// values in place, new rows after the existing ones, deleted rows still
/// there (so they can be shown tinted and restored).
class EditedTable(final TableData base, final TableEdits edits)
    implements GrowingTableData {
  int get baseRows => base.rowCount;

  @override
  int get rowCount => base.rowCount + edits.inserted.length;

  @override
  List<ColumnSpec> get columns => base.columns;

  @override
  Stream<int> get rowCountChanges => switch (base) {
    GrowingTableData(:final rowCountChanges) => rowCountChanges,
    _ => const Stream.empty(),
  };

  @override
  bool get isComplete => switch (base) {
    GrowingTableData(:final isComplete) => isComplete,
    _ => true,
  };

  @override
  Object? get error => switch (base) {
    GrowingTableData(:final error) => error,
    _ => null,
  };

  bool isInserted(int row) => row >= baseRows;

  /// The value shown for a cell: edited, inserted or from the database.
  String? valueAt(int row, int column) {
    if (isInserted(row)) return edits.inserted[row - baseRows][column];
    final changed = edits.updated[row];
    if (changed != null && changed.containsKey(column)) return changed[column];
    return base.isNull(row, column) ? null : base.format(row, column);
  }

  CellChange changeAt(int row, int column) {
    if (isInserted(row)) return .inserted;
    if (edits.deleted.contains(row)) return .deleted;
    return edits.updated[row]?.containsKey(column) ?? false ? .modified : .none;
  }

  @override
  bool isNull(int row, int column) => valueAt(row, column) == null;

  @override
  String format(int row, int column) => valueAt(row, column) ?? '';

  /// Sets a cell; setting it back to the database's value drops the edit.
  void setValue(int row, int column, String? value) {
    if (isInserted(row)) {
      edits.inserted[row - baseRows][column] = value;
    } else {
      final original = base.isNull(row, column)
          ? null
          : base.format(row, column);
      final changes = edits.updated.putIfAbsent(row, () => {});
      if (value == original) {
        changes.remove(column);
        if (changes.isEmpty) edits.updated.remove(row);
      } else {
        changes[column] = value;
      }
    }
    edits.revision++;
  }

  /// Drops the edit of a cell of a row read from the database.
  void revertValue(int row, int column) {
    if (isInserted(row)) return;
    final changes = edits.updated[row];
    if (changes == null || !changes.containsKey(column)) return;
    changes.remove(column);
    if (changes.isEmpty) edits.updated.remove(row);
    edits.revision++;
  }

  /// Adds an empty row at the end and returns its index.
  int insertRow() {
    edits.inserted.add({});
    edits.revision++;
    return rowCount - 1;
  }

  /// Marks rows for deletion; new rows are simply dropped. Deleting a
  /// row already marked restores it.
  void toggleDeleted(Iterable<int> rows) {
    final inserted = rows.where(isInserted).map((r) => r - baseRows).toList()
      ..sort();
    for (final i in inserted.reversed) {
      edits.inserted.removeAt(i);
    }
    for (final row in rows.where((r) => !isInserted(r))) {
      if (!edits.deleted.remove(row)) edits.deleted.add(row);
    }
    edits.revision++;
  }
}
