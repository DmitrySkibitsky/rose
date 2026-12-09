import 'column_vector.dart';
import 'table_data.dart';

/// In-memory result set stored column by column.
class ColumnarTable({
  @override required final int rowCount,
  @override required final List<ColumnSpec> columns,
  required final List<ColumnVector> vectors,

  /// Memory shared between columns (e.g. a text dictionary).
  final int sharedBytes = 0,
}) implements TableData {
  this
    : assert(columns.length == vectors.length),
      assert(vectors.every((v) => v.length == rowCount));

  int get cellCount => rowCount * columns.length;

  int get sizeInBytes =>
      vectors.fold(sharedBytes, (sum, v) => sum + v.sizeInBytes);

  @override
  bool isNull(int row, int column) => vectors[column].isNull(row);

  @override
  String format(int row, int column) => vectors[column].format(row);
}
