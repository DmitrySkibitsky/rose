import 'dart:math' as math;

import 'table_data.dart';

/// The first [limit] rows of [base].
///
/// A table page reads one row more than it shows, to know whether another
/// page follows; this hides that row.
class FirstRows implements GrowingTableData {
  FirstRows(this.base, this.limit);

  final GrowingTableData base;
  final int limit;

  /// Whether [base] has rows past the first [limit].
  bool get hasMore => base.rowCount > limit;

  @override
  int get rowCount => math.min(base.rowCount, limit);

  @override
  List<ColumnSpec> get columns => base.columns;

  @override
  bool isNull(int row, int column) => base.isNull(row, column);

  @override
  String format(int row, int column) => base.format(row, column);

  @override
  Stream<int> get rowCountChanges =>
      base.rowCountChanges.map((rows) => math.min(rows, limit));

  @override
  bool get isComplete => base.isComplete;

  @override
  Object? get error => base.error;
}
