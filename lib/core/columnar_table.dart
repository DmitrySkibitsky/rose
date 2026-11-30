import 'column_vector.dart';
import 'table_data.dart';

/// In-memory result set stored column by column.
class ColumnarTable implements TableData {
  ColumnarTable({
    required this.rowCount,
    required this.columns,
    required this.vectors,
    this.sharedBytes = 0,
  }) : assert(columns.length == vectors.length),
       assert(vectors.every((v) => v.length == rowCount));

  @override
  final int rowCount;

  @override
  final List<ColumnSpec> columns;

  final List<ColumnVector> vectors;

  /// Memory shared between columns (e.g. a text dictionary).
  final int sharedBytes;

  int get cellCount => rowCount * columns.length;

  int get sizeInBytes =>
      vectors.fold(sharedBytes, (sum, v) => sum + v.sizeInBytes);

  @override
  bool isNull(int row, int column) => vectors[column].isNull(row);

  @override
  String format(int row, int column) => vectors[column].format(row);
}
