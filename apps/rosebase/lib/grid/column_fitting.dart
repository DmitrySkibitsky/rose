import 'dart:math' as math;
import 'dart:ui' as ui;

import '../core/table_data.dart';
import 'grid_style.dart';
import 'text/text_measurer.dart';

/// How a NULL cell reads in the grid: muted and in italics, which tells it
/// from the text 'NULL'.
const nullCellText = 'NULL';

/// What separates a column's name from its type in the header.
const headerTypeGap = '  ';

/// The type part of a column header, after the name.
String headerTypeLabel(ColumnSpec spec) =>
    spec.nullable ? '${spec.kind.label} · null' : spec.kind.label;

/// The width of a header's sort icon, in logical pixels.
double sortIconWidth(GridStyle style) =>
    (style.fontSize * 0.85).roundToDouble();

/// The space between a column's name and its sort icon, in logical pixels.
const sortIconGap = 4.0;

/// Sizes columns to their content: the widest of the header and the sampled
/// values, within [minWidth] and [maxWidth]. With [sortIcons], a header
/// makes room for its sort icon, so that a fitted header is not cut; the
/// order shown beside the icon of one of several sorted columns is not
/// counted, as columns are not refitted when the sorting changes. Without
/// [types], headers show their names alone.
class ColumnFitter(
  GridStyle style, {
  final bool sortIcons = false,
  final bool types = true,
}) {
  this
    : _padding = style.cellPadding,
      _sortIconSpace = sortIconGap + sortIconWidth(style),
      _sortIcon = sortIcons ? sortIconGap + sortIconWidth(style) : 0,
      _cell = TextMeasurer(
        fontSize: style.fontSize,
        fontFamily: style.fontFamily,
        fontFeatures: const [ui.FontFeature.tabularFigures()],
      ),
      _null = TextMeasurer(
        fontSize: style.fontSize,
        fontFamily: style.fontFamily,
        fontStyle: ui.FontStyle.italic,
      ),
      _headerName = TextMeasurer(
        fontSize: style.fontSize,
        fontFamily: style.fontFamily,
        fontWeight: ui.FontWeight.w600,
      ),
      _headerType = TextMeasurer(
        fontSize: style.fontSize - 2,
        fontFamily: style.fontFamily,
      );

  static const minWidth = 48.0;
  static const maxWidth = 400.0;

  /// The widest a gutter of row headers gets, in logical pixels: it stays
  /// in place while the columns scroll.
  static const maxRowHeaderWidth = 300.0;

  /// Rows sampled per column when sizing a whole table.
  static const sampleRows = 200;

  final double _padding;
  final double _sortIconSpace;
  final double _sortIcon;
  final TextMeasurer _cell;
  final TextMeasurer _null;
  final TextMeasurer _headerName;
  final TextMeasurer _headerType;

  /// Widths for every column, sampling the first [sampleRows] rows.
  List<double> fitAll(TableData data) => [
    for (var c = 0; c < data.columns.length; c++)
      fit(data, c, firstRow: 0, rowCount: sampleRows),
  ];

  /// Width for [column] from its header and rows
  /// `[firstRow, firstRow + rowCount)` that exist.
  double fit(
    TableData data,
    int column, {
    required int firstRow,
    required int rowCount,
  }) {
    final spec = data.columns[column];
    final limit = maxWidth - 2 * _padding;
    var widest = math.min(limit, _headerWidth(spec, limit) + _sortIcon);
    final end = math.min(data.rowCount, firstRow + rowCount);
    for (var row = math.max(0, firstRow); row < end && widest < limit; row++) {
      final width = data.isNull(row, column)
          ? _null.measure(nullCellText, limit: limit)
          : _cell.measure(data.format(row, column), limit: limit);
      if (width > widest) widest = width;
    }
    // +1: advances are fractional and the ellipsis must not kick in.
    return (widest + 2 * _padding + 1).ceilToDouble().clamp(minWidth, maxWidth);
  }

  /// The gutter's width for rows headed by [headers], each a name and a
  /// type as a column's header shows them, and with [sortIcons] a sort
  /// icon after them, within [maxRowHeaderWidth].
  double fitRowHeaders(List<ColumnSpec> headers, {bool sortIcons = false}) {
    final limit = maxRowHeaderWidth - 2 * _padding;
    var widest = 0.0;
    for (final spec in headers) {
      final width =
          _headerName.measure(spec.name, limit: limit) +
          _headerType.measure(
            '$headerTypeGap${headerTypeLabel(spec)}',
            limit: limit,
          );
      if (width > widest) widest = width;
      if (widest >= limit) break;
    }
    if (sortIcons) widest += _sortIconSpace;
    return (widest + 2 * _padding + 1).ceilToDouble().clamp(
      minWidth,
      maxRowHeaderWidth,
    );
  }

  double _headerWidth(ColumnSpec spec, double limit) {
    final name = _headerName.measure(spec.name, limit: limit);
    if (!types) return name;
    return name +
        _headerType.measure(
          '$headerTypeGap${headerTypeLabel(spec)}',
          limit: limit,
        );
  }
}
