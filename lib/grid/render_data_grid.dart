import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../data/table_data.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_style.dart';
import 'paragraph_cache.dart';

/// Position of a cell in the grid.
typedef CellPosition = ({int row, int column});

/// A viewport that paints a [TableData] directly onto the canvas.
///
/// There is no widget or render object per cell. On every paint the grid
/// computes the visible row/column range from the two scroll offsets and
/// draws only those cells; text is drawn from a [ParagraphCache]. This keeps
/// the cost of a frame proportional to the viewport size, not to the size
/// of the table (300 or 3000 columns cost the same).
///
/// Layout: a pinned header on top, a pinned row-number gutter on the left
/// and the scrollable body.
class RenderDataGrid extends RenderBox {
  RenderDataGrid({
    required this._data,
    required ColumnLayout columnLayout,
    required this._style,
    required this._verticalOffset,
    required this._horizontalOffset,
    required this._selection,
    this.stats,
  }) : _layout = columnLayout {
    _updateStyleObjects();
  }

  // ---------------------------------------------------------------------------
  // Properties

  TableData get data => _data;
  TableData _data;
  set data(TableData value) {
    if (identical(value, _data)) return;
    _data = value;
    _clearTextCaches();
    markNeedsLayout();
  }

  ColumnLayout get columnLayout => _layout;
  ColumnLayout _layout;
  set columnLayout(ColumnLayout value) {
    if (identical(value, _layout)) return;
    _layout = value;
    _clearTextCaches();
    markNeedsLayout();
  }

  GridStyle get style => _style;
  GridStyle _style;
  set style(GridStyle value) {
    if (value == _style) return;
    _style = value;
    _updateStyleObjects();
    _clearTextCaches();
    markNeedsLayout();
  }

  ViewportOffset get verticalOffset => _verticalOffset;
  ViewportOffset _verticalOffset;
  set verticalOffset(ViewportOffset value) {
    if (value == _verticalOffset) return;
    if (attached) _verticalOffset.removeListener(markNeedsPaint);
    _verticalOffset = value;
    if (attached) _verticalOffset.addListener(markNeedsPaint);
    markNeedsLayout();
  }

  ViewportOffset get horizontalOffset => _horizontalOffset;
  ViewportOffset _horizontalOffset;
  set horizontalOffset(ViewportOffset value) {
    if (value == _horizontalOffset) return;
    if (attached) _horizontalOffset.removeListener(markNeedsPaint);
    _horizontalOffset = value;
    if (attached) _horizontalOffset.addListener(markNeedsPaint);
    markNeedsLayout();
  }

  ValueListenable<CellPosition?> get selection => _selection;
  ValueListenable<CellPosition?> _selection;
  set selection(ValueListenable<CellPosition?> value) {
    if (value == _selection) return;
    if (attached) _selection.removeListener(markNeedsPaint);
    _selection = value;
    if (attached) _selection.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// Optional sink for paint timings, read by the performance overlay.
  GridPaintStats? stats;

  /// Width of the row-number gutter, wide enough for the largest number.
  double get gutterWidth {
    final digits = math.max(1, _data.rowCount).toString().length;
    return digits * 8.0 + 2 * _style.cellPadding + 8;
  }

  double get contentHeight => _data.rowCount * _style.rowHeight;

  // ---------------------------------------------------------------------------
  // Paint objects and caches

  final ParagraphCache _cellCache = ParagraphCache();
  final ParagraphCache _rowNumberCache = ParagraphCache(capacity: 600);
  final Map<int, ui.Paragraph> _headerNameCache = {};
  final Map<int, ui.Paragraph> _headerTypeCache = {};

  final Paint _fillPaint = Paint();
  final Paint _linePaint = Paint()..strokeWidth = 1;
  final Paint _selectionBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  late ui.ParagraphStyle _leftStyle;
  late ui.ParagraphStyle _rightStyle;
  late ui.TextStyle _cellText;
  late ui.TextStyle _nullText;
  late ui.TextStyle _headerNameText;
  late ui.TextStyle _headerTypeText;
  late ui.TextStyle _rowNumberText;

  void _updateStyleObjects() {
    const tabular = [ui.FontFeature.tabularFigures()];
    _leftStyle = ui.ParagraphStyle(
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
      fontSize: _style.fontSize,
    );
    _rightStyle = ui.ParagraphStyle(
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.right,
      maxLines: 1,
      ellipsis: '…',
      fontSize: _style.fontSize,
    );
    _cellText = ui.TextStyle(
      color: _style.text,
      fontSize: _style.fontSize,
      fontFeatures: tabular,
    );
    _nullText = ui.TextStyle(
      color: _style.nullText,
      fontSize: _style.fontSize,
      fontStyle: FontStyle.italic,
    );
    _headerNameText = ui.TextStyle(
      color: _style.text,
      fontSize: _style.fontSize,
      fontWeight: FontWeight.w600,
    );
    _headerTypeText = ui.TextStyle(
      color: _style.mutedText,
      fontSize: _style.fontSize - 2,
    );
    _rowNumberText = ui.TextStyle(
      color: _style.mutedText,
      fontSize: _style.fontSize - 1,
      fontFeatures: tabular,
    );
    _selectionBorderPaint.color = _style.selectionBorder;
    _linePaint.color = _style.gridLine;
  }

  void _clearTextCaches() {
    _cellCache.clear();
    _rowNumberCache.clear();
    for (final p in _headerNameCache.values) {
      p.dispose();
    }
    for (final p in _headerTypeCache.values) {
      p.dispose();
    }
    _headerNameCache.clear();
    _headerTypeCache.clear();
  }

  ui.Paragraph _buildParagraph(
    ui.ParagraphStyle paragraphStyle,
    ui.TextStyle textStyle,
    String text,
    double width,
  ) {
    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(text);
    return builder.build()
      ..layout(ui.ParagraphConstraints(width: math.max(0, width)));
  }

  ui.Paragraph _cellParagraph(int row, int column, double textWidth) {
    final key = row * _data.columns.length + column;
    final cached = _cellCache.lookup(key);
    if (cached != null) return cached;
    final ui.Paragraph paragraph;
    if (_data.isNull(row, column)) {
      paragraph = _buildParagraph(_leftStyle, _nullText, 'NULL', textWidth);
    } else {
      final numeric = _data.columns[column].kind.isNumeric;
      paragraph = _buildParagraph(
        numeric ? _rightStyle : _leftStyle,
        _cellText,
        _data.format(row, column),
        textWidth,
      );
    }
    _cellCache.store(key, paragraph);
    return paragraph;
  }

  // ---------------------------------------------------------------------------
  // Render object lifecycle

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _verticalOffset.addListener(markNeedsPaint);
    _horizontalOffset.addListener(markNeedsPaint);
    _selection.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _verticalOffset.removeListener(markNeedsPaint);
    _horizontalOffset.removeListener(markNeedsPaint);
    _selection.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _clearTextCaches();
    super.dispose();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    assert(constraints.hasBoundedWidth && constraints.hasBoundedHeight);
    return constraints.biggest;
  }

  @override
  void performLayout() {
    final bodyHeight = math.max(0.0, size.height - _style.headerHeight);
    final bodyWidth = math.max(0.0, size.width - gutterWidth);
    _verticalOffset
      ..applyViewportDimension(bodyHeight)
      ..applyContentDimensions(0, math.max(0, contentHeight - bodyHeight));
    _horizontalOffset
      ..applyViewportDimension(bodyWidth)
      ..applyContentDimensions(0, math.max(0, _layout.totalWidth - bodyWidth));
  }

  @override
  bool hitTestSelf(Offset position) => true;

  /// Cell under a local position, or null for header/gutter/empty space.
  CellPosition? cellAt(Offset local) {
    final gutter = gutterWidth;
    if (local.dx < gutter || local.dy < _style.headerHeight) return null;
    final y = local.dy - _style.headerHeight + _verticalOffset.pixels;
    final x = local.dx - gutter + _horizontalOffset.pixels;
    final row = (y / _style.rowHeight).floor();
    if (row < 0 || row >= _data.rowCount) return null;
    if (x < 0 || x >= _layout.totalWidth) return null;
    return (row: row, column: _layout.columnAt(x));
  }

  // ---------------------------------------------------------------------------
  // Painting

  @override
  void paint(PaintingContext context, Offset offset) {
    final stopwatch = Stopwatch()..start();
    _cellCache.beginFrame();
    _rowNumberCache.beginFrame();

    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.clipRect(Offset.zero & size);

    final gutter = gutterWidth;
    final header = _style.headerHeight;
    final rowHeight = _style.rowHeight;
    final bodyWidth = math.max(0.0, size.width - gutter);
    final bodyHeight = math.max(0.0, size.height - header);
    final scrollX = _horizontalOffset.pixels;
    final scrollY = _verticalOffset.pixels;

    _fillPaint.color = _style.background;
    canvas.drawRect(Offset.zero & size, _fillPaint);

    final hasCells = _data.rowCount > 0 && _layout.length > 0;
    // Visible range: [firstRow, lastRow) and [firstColumn, lastColumn].
    final firstRow = hasCells
        ? (scrollY / rowHeight).floor().clamp(0, _data.rowCount)
        : 0;
    final lastRow = hasCells
        ? ((scrollY + bodyHeight) / rowHeight).ceil().clamp(0, _data.rowCount)
        : 0;
    final firstColumn = hasCells ? _layout.columnAt(scrollX) : 0;
    final lastColumn = hasCells ? _layout.columnAt(scrollX + bodyWidth) : -1;

    if (hasCells) {
      _paintBody(
        canvas,
        Rect.fromLTWH(gutter, header, bodyWidth, bodyHeight),
        firstRow,
        lastRow,
        firstColumn,
        lastColumn,
        scrollX,
        scrollY,
      );
    }
    _paintHeader(
      canvas,
      Rect.fromLTWH(gutter, 0, bodyWidth, header),
      firstColumn,
      lastColumn,
      scrollX,
    );
    _paintGutter(
      canvas,
      Rect.fromLTWH(0, header, gutter, bodyHeight),
      firstRow,
      lastRow,
      scrollY,
    );

    // Corner and pinned-area borders.
    _fillPaint.color = _style.header;
    canvas.drawRect(Rect.fromLTWH(0, 0, gutter, header), _fillPaint);
    canvas.drawLine(
      Offset(0, header - 0.5),
      Offset(size.width, header - 0.5),
      _linePaint,
    );
    canvas.drawLine(
      Offset(gutter - 0.5, 0),
      Offset(gutter - 0.5, size.height),
      _linePaint,
    );

    canvas.restore();

    _cellCache.endFrame();
    _rowNumberCache.endFrame();
    stats?.record(
      paintMicros: stopwatch.elapsedMicroseconds,
      paragraphsBuilt: _cellCache.builtThisFrame,
      cacheSize: _cellCache.length,
    );
  }

  void _paintBody(
    Canvas canvas,
    Rect area,
    int firstRow,
    int lastRow,
    int firstColumn,
    int lastColumn,
    double scrollX,
    double scrollY,
  ) {
    final rowHeight = _style.rowHeight;
    final padding = _style.cellPadding;
    canvas.save();
    canvas.clipRect(area);

    // Zebra stripes.
    _fillPaint.color = _style.alternateRow;
    for (var row = firstRow; row < lastRow; row++) {
      if (row.isOdd) {
        final y = area.top + row * rowHeight - scrollY;
        canvas.drawRect(
          Rect.fromLTWH(area.left, y, area.width, rowHeight),
          _fillPaint,
        );
      }
    }

    // Cell text.
    for (var row = firstRow; row < lastRow; row++) {
      final y = area.top + row * rowHeight - scrollY;
      for (var column = firstColumn; column <= lastColumn; column++) {
        final x = area.left + _layout.startOf(column) - scrollX;
        final textWidth = _layout.widthOf(column) - 2 * padding;
        final paragraph = _cellParagraph(row, column, textWidth);
        canvas.drawParagraph(
          paragraph,
          Offset(x + padding, y + (rowHeight - paragraph.height) / 2),
        );
      }
    }

    // Grid lines, batched into a single draw call.
    final rows = lastRow - firstRow;
    final columns = lastColumn - firstColumn + 1;
    final points = Float32List((rows + columns) * 4);
    var i = 0;
    final right = math.min(
      area.right,
      area.left + _layout.totalWidth - scrollX,
    );
    final bottom = math.min(area.bottom, area.top + contentHeight - scrollY);
    for (var row = firstRow; row < lastRow; row++) {
      final y =
          (area.top + (row + 1) * rowHeight - scrollY).floorToDouble() - 0.5;
      points[i++] = area.left;
      points[i++] = y;
      points[i++] = right;
      points[i++] = y;
    }
    for (var column = firstColumn; column <= lastColumn; column++) {
      final x =
          (area.left + _layout.endOf(column) - scrollX).floorToDouble() - 0.5;
      points[i++] = x;
      points[i++] = area.top;
      points[i++] = x;
      points[i++] = bottom;
    }
    canvas.drawRawPoints(ui.PointMode.lines, points, _linePaint);

    // Selection.
    final selected = _selection.value;
    if (selected != null &&
        selected.row >= firstRow &&
        selected.row < lastRow &&
        selected.column >= firstColumn &&
        selected.column <= lastColumn) {
      final rect = Rect.fromLTWH(
        area.left + _layout.startOf(selected.column) - scrollX,
        area.top + selected.row * rowHeight - scrollY,
        _layout.widthOf(selected.column),
        rowHeight,
      );
      _fillPaint.color = _style.selectionFill;
      canvas.drawRect(rect, _fillPaint);
      canvas.drawRect(rect.deflate(1), _selectionBorderPaint);
    }

    canvas.restore();
  }

  void _paintHeader(
    Canvas canvas,
    Rect area,
    int firstColumn,
    int lastColumn,
    double scrollX,
  ) {
    final padding = _style.cellPadding;
    canvas.save();
    canvas.clipRect(area);
    _fillPaint.color = _style.header;
    canvas.drawRect(area, _fillPaint);

    final selectedColumn = _selection.value?.column;
    for (var column = firstColumn; column <= lastColumn; column++) {
      final x = area.left + _layout.startOf(column) - scrollX;
      final width = _layout.widthOf(column);
      if (column == selectedColumn) {
        _fillPaint.color = _style.selectionFill;
        canvas.drawRect(Rect.fromLTWH(x, 0, width, area.height), _fillPaint);
      }
      final spec = _data.columns[column];
      final textWidth = width - 2 * padding;
      final name = _headerNameCache[column] ??= _buildParagraph(
        _leftStyle,
        _headerNameText,
        spec.name,
        textWidth,
      );
      final type = _headerTypeCache[column] ??= _buildParagraph(
        _leftStyle,
        _headerTypeText,
        spec.nullable ? '${spec.kind.label} · null' : spec.kind.label,
        textWidth,
      );
      canvas.drawParagraph(name, Offset(x + padding, 5));
      canvas.drawParagraph(type, Offset(x + padding, 5 + name.height + 1));
      final lineX = (x + width).floorToDouble() - 0.5;
      canvas.drawLine(Offset(lineX, 0), Offset(lineX, area.height), _linePaint);
    }
    canvas.restore();
  }

  void _paintGutter(
    Canvas canvas,
    Rect area,
    int firstRow,
    int lastRow,
    double scrollY,
  ) {
    final rowHeight = _style.rowHeight;
    final padding = _style.cellPadding;
    canvas.save();
    canvas.clipRect(area);
    _fillPaint.color = _style.gutter;
    canvas.drawRect(area, _fillPaint);

    final selectedRow = _selection.value?.row;
    for (var row = firstRow; row < lastRow; row++) {
      final y = area.top + row * rowHeight - scrollY;
      if (row == selectedRow) {
        _fillPaint.color = _style.selectionFill;
        canvas.drawRect(Rect.fromLTWH(0, y, area.width, rowHeight), _fillPaint);
      }
      var paragraph = _rowNumberCache.lookup(row);
      if (paragraph == null) {
        paragraph = _buildParagraph(
          _rightStyle,
          _rowNumberText,
          '${row + 1}',
          area.width - 2 * padding,
        );
        _rowNumberCache.store(row, paragraph);
      }
      canvas.drawParagraph(
        paragraph,
        Offset(padding, y + (rowHeight - paragraph.height) / 2),
      );
    }
    canvas.restore();
  }
}
