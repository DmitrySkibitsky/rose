import 'table_data.dart';

/// [base]'s rows `[firstRow, firstRow + rowCount)` and its columns
/// [columnsOfBase], in that order: the cells a selection copies.
class TableSlice(
  final TableData base, {
  required final int firstRow,
  @override required final int rowCount,
  required final List<int> columnsOfBase,
}) implements TableData {
  this : columns = [for (final c in columnsOfBase) base.columns[c]];

  @override
  final List<ColumnSpec> columns;

  @override
  bool isNull(int row, int column) =>
      base.isNull(firstRow + row, columnsOfBase[column]);

  @override
  String format(int row, int column) =>
      base.format(firstRow + row, columnsOfBase[column]);
}
