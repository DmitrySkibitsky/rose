import 'dart:typed_data';

import '../core/table_data.dart';

/// Horizontal geometry of grid columns.
///
/// Column start offsets are kept as a prefix sum, so finding the column
/// under an x coordinate is a binary search: O(log n) even for thousands
/// of columns.
class ColumnLayout {
  ColumnLayout(List<double> widths) : _starts = Float64List(widths.length + 1) {
    for (var i = 0; i < widths.length; i++) {
      assert(widths[i] > 0, 'column width must be positive');
      _starts[i + 1] = _starts[i] + widths[i];
    }
  }

  /// Default widths derived from column types.
  factory ColumnLayout.forColumns(List<ColumnSpec> columns) {
    return ColumnLayout([for (final c in columns) defaultWidthFor(c)]);
  }

  final Float64List _starts;

  int get length => _starts.length - 1;

  double get totalWidth => _starts[length];

  double startOf(int column) => _starts[column];

  double endOf(int column) => _starts[column + 1];

  double widthOf(int column) => _starts[column + 1] - _starts[column];

  /// Index of the column containing content coordinate [x], clamped to
  /// the valid range. Returns -1 when there are no columns.
  int columnAt(double x) {
    if (length == 0) return -1;
    if (x <= 0) return 0;
    if (x >= totalWidth) return length - 1;
    var lo = 0;
    var hi = length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_starts[mid] <= x) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  static double defaultWidthFor(ColumnSpec column) {
    if (column.name == 'id') return 80;
    return switch (column.kind) {
      ColumnKind.integer => 110,
      ColumnKind.decimal || ColumnKind.real => 120,
      ColumnKind.text => 200,
      ColumnKind.boolean => 90,
      ColumnKind.timestamp => 170,
      ColumnKind.blob => 160,
    };
  }
}
