import 'table_data.dart';

/// [base] with its rows and columns swapped: each of its columns is a row,
/// each of its rows a column named by its number, counted from
/// [firstRowNumber].
///
/// The columns are the rows [base] had when the view was made: a view of a
/// table that grows is made again for the rows it gained.
class TransposedTable implements TableData {
  TransposedTable(this.base, {this.firstRowNumber = 1})
    : columns = [
        for (var r = 0; r < base.rowCount; r++)
          ColumnSpec(name: '${firstRowNumber + r}', kind: ColumnKind.text),
      ];

  final TableData base;
  final int firstRowNumber;

  /// Values of the base's columns differ in kind: all read as text, from
  /// the left.
  @override
  final List<ColumnSpec> columns;

  @override
  int get rowCount => base.columns.length;

  @override
  bool isNull(int row, int column) => base.isNull(column, row);

  @override
  String format(int row, int column) => base.format(column, row);
}
