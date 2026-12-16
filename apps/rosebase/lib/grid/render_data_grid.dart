import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../core/sorting.dart';
import '../core/table_data.dart';
import '../core/table_edits.dart' show CellChange;
import 'column_fitting.dart';
import 'column_layout.dart';
import 'frame_cache.dart';
import 'grid_paint_stats.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'move_flash.dart';
import 'text/cell_text_run.dart';
import 'text/glyph_atlas.dart';
import 'text/sprite_batch.dart';

/// How cell text is drawn.
enum GridTextMode() {
  /// Sprites from a shared [GlyphAtlas], one draw call per frame; text that
  /// needs shaping falls back to paragraphs.
  atlas,

  /// One `drawParagraph` per cell. Kept for A/B comparisons.
  paragraph,
}

/// A viewport that paints a [TableData] directly onto the canvas.
///
/// There is no widget or render object per cell. On every paint the grid
/// computes the visible row/column range from the two scroll offsets and
/// draws only those cells, so the cost of a frame depends on the viewport
/// size, not on the size of the table.
///
/// Laying out new text is the expensive part of a frame. Text that is not
/// cached yet is built within [textBudgetMicros]; cells over the budget are
/// left blank and painted in the following frames.
///
/// Layout: a pinned header on top, a pinned gutter on the left with the
/// row numbers or the [rowHeaders], and the scrollable body; the first
/// [pinnedColumns] columns stay left of it when it scrolls sideways.
class RenderDataGrid({
  required var TableData _data,
  required ColumnLayout columnLayout,
  required var GridStyle _style,
  required var ViewportOffset _verticalOffset,
  required var ViewportOffset _horizontalOffset,
  required var ValueListenable<GridSelection?> _selection,
  required var double _devicePixelRatio,
  var GridTextMode _textMode = .atlas,

  /// How each cell differs from the database, for tables being edited.
  var CellChange Function(int row, int column)? cellChange,

  /// Optional sink for paint timings, read by the performance overlay.
  var GridPaintStats? stats,
  var int _firstRowNumber = 1,
  var List<ColumnSort?>? _columnSorts,
  var int _pinnedColumns = 0,
  var List<ColumnSpec>? _rowHeaders,
  var double _rowHeaderWidth = 0,
  var List<ColumnSort?>? _rowSorts,
  var ValueListenable<ColumnFlash?>? _columnFlash,
}) extends RenderBox {
  this
    : _layout = columnLayout,
      _rowCount = _data.rowCount,
      _text = _TextStyles(_style) {
    _updatePaints();
  }

  /// Time per frame for laying out text that is not cached yet.
  static const textBudgetMicros = 4000;

  // ---------------------------------------------------------------------------
  // Properties

  TableData get data => _data;
  set data(TableData value) {
    if (identical(value, _data)) return;
    _data = value;
    _rowCount = value.rowCount;
    _clearTextCaches();
    markNeedsLayout();
  }

  /// Rows to show. A [GrowingTableData] gains rows after it was set as
  /// [data]; cells already laid out stay valid, only the scroll range and
  /// possibly the gutter width change.
  int get rowCount => _rowCount;
  int _rowCount;
  set rowCount(int value) {
    if (value == _rowCount) return;
    final oldGutter = gutterWidth;
    _rowCount = value;
    if (gutterWidth != oldGutter) {
      _rowNumberRuns.clear();
      _rowNumberParagraphs.clear();
    }
    markNeedsLayout();
  }

  /// The number shown beside the first row: a table page counts from its
  /// place in the table.
  int get firstRowNumber => _firstRowNumber;
  set firstRowNumber(int value) {
    if (value == _firstRowNumber) return;
    _firstRowNumber = value;
    _rowNumberRuns.clear();
    _rowNumberParagraphs.clear();
    markNeedsLayout();
  }

  /// Names and types of the rows, shown in the gutter in place of their
  /// numbers, as a column's header shows them: the data is a table turned
  /// on its side, whose columns' headers then show their names alone.
  List<ColumnSpec>? get rowHeaders => _rowHeaders;
  set rowHeaders(List<ColumnSpec>? value) {
    if (identical(value, _rowHeaders)) return;
    _rowHeaders = value;
    _rowNumberRuns.clear();
    _rowNumberParagraphs.clear();
    for (final p in _headerCache.values) {
      p.dispose();
    }
    _headerCache.clear();
    markNeedsLayout();
  }

  /// How each row of [rowHeaders] is sorted, null for an unsorted one;
  /// when the list is null, the row headers show no sort icon.
  List<ColumnSort?>? get rowSorts => _rowSorts;
  set rowSorts(List<ColumnSort?>? value) {
    if (listEquals(value, _rowSorts)) return;
    _rowSorts = value;
    _clearRowOrders();
    // A sorted row's header makes room for its order.
    _rowNumberParagraphs.clear();
    markNeedsPaint();
  }

  ColumnSort? _rowSortOf(int row) {
    final sorts = _rowSorts;
    return sorts != null && row < sorts.length ? sorts[row] : null;
  }

  /// The order shown after a row's sort icon when several rows are sorted.
  final Map<int, ui.Paragraph> _rowOrders = {};

  void _clearRowOrders() {
    for (final p in _rowOrders.values) {
      p.dispose();
    }
    _rowOrders.clear();
  }

  ui.Paragraph? _rowOrder(int row) => switch (_rowSortOf(row)?.order) {
    final order? => _rowOrders[row] ??= _buildParagraph(
      _text.left,
      _text.sortOrder,
      '$order',
      40,
    ),
    null => null,
  };

  /// Where [row]'s sort icon starts in the gutter, in local coordinates:
  /// at the right end of its header, before its order.
  double _rowSortIconLeft(int row) =>
      (gutterWidth -
              _style.cellPadding -
              (_rowOrder(row)?.maxIntrinsicWidth.ceilToDouble() ?? 0) -
              sortIconWidth(_style))
          .roundToDouble();

  @visibleForTesting
  double rowSortIconLeft(int row) => _rowSortIconLeft(row);

  /// The gutter's width while it shows [rowHeaders], in logical pixels.
  double get rowHeaderWidth => _rowHeaderWidth;
  set rowHeaderWidth(double value) {
    if (value == _rowHeaderWidth) return;
    _rowHeaderWidth = value;
    _rowNumberParagraphs.clear();
    markNeedsLayout();
  }

  ColumnLayout get columnLayout => _layout;
  ColumnLayout _layout;
  set columnLayout(ColumnLayout value) {
    if (identical(value, _layout)) return;
    final old = _layout;
    _layout = value;
    if (old.length != value.length) {
      _clearTextCaches();
    } else {
      // Text runs are relative to their cell, so only resized columns
      // need new ones.
      final changed = <int>{
        for (var c = 0; c < value.length; c++)
          if (old.widthOf(c) != value.widthOf(c)) c,
      };
      if (changed.isNotEmpty) _forgetColumns(changed);
    }
    markNeedsLayout();
  }

  void _forgetColumns(Set<int> columns) {
    final count = _data.columns.length;
    bool inColumns(int key) => columns.contains(key % count);
    _cellRuns.removeWhere(inColumns);
    _cellParagraphs.removeWhere(inColumns);
    for (final c in columns) {
      _headerCache.remove(c)?.dispose();
    }
  }

  /// How each column is sorted, null for an unsorted one; when the list is
  /// null, headers show no sort icon.
  List<ColumnSort?>? get columnSorts => _columnSorts;
  set columnSorts(List<ColumnSort?>? value) {
    final old = _columnSorts;
    if (listEquals(value, old)) return;
    _columnSorts = value;
    if (value == null || old == null || value.length != old.length) {
      for (final header in _headerCache.values) {
        header.dispose();
      }
      _headerCache.clear();
    } else {
      // A sorted column's header makes room for its order.
      for (var c = 0; c < value.length; c++) {
        if (value[c] != old[c]) _headerCache.remove(c)?.dispose();
      }
    }
    markNeedsPaint();
  }

  /// How many of the first columns stay in place when the body scrolls
  /// sideways.
  int get pinnedColumns => _pinnedColumns;
  set pinnedColumns(int value) {
    if (value == _pinnedColumns) return;
    _pinnedColumns = value;
    markNeedsPaint();
  }

  /// The pinned columns that stay in place: none when they would leave no
  /// room for the others.
  int get pinnedCount {
    final count = math.min(_pinnedColumns, _layout.length);
    if (count <= 0 || _layout.startOf(count) >= bodyWidth) return 0;
    return count;
  }

  /// The width of the columns that stay in place, in logical pixels.
  double get pinnedWidth => _layout.startOf(pinnedCount);

  ColumnSort? _sortOf(int column) {
    final sorts = _columnSorts;
    return sorts != null && column < sorts.length ? sorts[column] : null;
  }

  GridStyle get style => _style;
  set style(GridStyle value) {
    if (value == _style) return;
    _style = value;
    _text = _TextStyles(value);
    _updatePaints();
    _clearTextCaches();
    markNeedsLayout();
  }

  ViewportOffset get verticalOffset => _verticalOffset;
  set verticalOffset(ViewportOffset value) {
    if (value == _verticalOffset) return;
    if (attached) _verticalOffset.removeListener(markNeedsPaint);
    _verticalOffset = value;
    if (attached) _verticalOffset.addListener(markNeedsPaint);
    markNeedsLayout();
  }

  ViewportOffset get horizontalOffset => _horizontalOffset;
  set horizontalOffset(ViewportOffset value) {
    if (value == _horizontalOffset) return;
    if (attached) _horizontalOffset.removeListener(markNeedsPaint);
    _horizontalOffset = value;
    if (attached) _horizontalOffset.addListener(markNeedsPaint);
    markNeedsLayout();
  }

  ValueListenable<GridSelection?> get selection => _selection;

  /// Columns that moved, painted over in the accent for a while.
  ValueListenable<ColumnFlash?>? get columnFlash => _columnFlash;
  set columnFlash(ValueListenable<ColumnFlash?>? value) {
    if (value == _columnFlash) return;
    if (attached) _columnFlash?.removeListener(markNeedsPaint);
    _columnFlash = value;
    if (attached) _columnFlash?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// The grid has the keyboard: the current cell is framed in the accent,
  /// else in a muted colour.
  bool get focused => _focused;
  bool _focused = true;
  set focused(bool value) {
    if (value == _focused) return;
    _focused = value;
    _updatePaints();
    markNeedsPaint();
  }

  set selection(ValueListenable<GridSelection?> value) {
    if (value == _selection) return;
    if (attached) _selection.removeListener(markNeedsPaint);
    _selection = value;
    if (attached) _selection.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  /// Glyph sprites are rasterized for this ratio and snapped to whole
  /// physical pixels.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _clearTextCaches();
    markNeedsPaint();
  }

  GridTextMode get textMode => _textMode;
  set textMode(GridTextMode value) {
    if (value == _textMode) return;
    _textMode = value;
    _clearTextCaches();
    markNeedsPaint();
  }

  /// Changes when values of [data] change in place (edits): the cached
  /// text of its cells is dropped.
  int get dataRevision => _dataRevision;
  int _dataRevision = 0;
  set dataRevision(int value) {
    if (value == _dataRevision) return;
    _dataRevision = value;
    _cellRuns.clear();
    _cellParagraphs.clear();
    markNeedsPaint();
  }

  /// Width of the gutter: [rowHeaderWidth] with [rowHeaders], else wide
  /// enough for the largest row number.
  double get gutterWidth => _rowHeaders == null
      ? gutterWidthFor(_firstRowNumber + _rowCount - 1, _style)
      : _rowHeaderWidth;

  /// The gutter width, in logical pixels, for row numbers up to [largest].
  static double gutterWidthFor(int largest, GridStyle style) {
    final digits = math.max(1, largest).toString().length;
    return digits * 8.0 + 2 * style.cellPadding + 8;
  }

  /// The height of the cells' area, below the header, in logical pixels.
  double get bodyHeight => math.max(0.0, size.height - _style.headerHeight);

  /// The width of the cells' area, right of the gutter, in logical pixels.
  double get bodyWidth => math.max(0.0, size.width - gutterWidth);

  double get contentHeight => _rowCount * _style.rowHeight;

  // ---------------------------------------------------------------------------
  // Paint objects and caches

  final FrameCache<CellTextRun> _cellRuns = FrameCache();
  final FrameCache<ui.Paragraph> _cellParagraphs = FrameCache(
    onEvict: _disposeParagraph,
  );
  final FrameCache<CellTextRun> _rowNumberRuns = FrameCache(capacity: 600);
  final FrameCache<ui.Paragraph> _rowNumberParagraphs = FrameCache(
    capacity: 600,
    onEvict: _disposeParagraph,
  );
  final Map<int, _HeaderText> _headerCache = {};

  _AtlasText? _atlas;

  final SpriteBatch _bodySprites = SpriteBatch();
  final SpriteBatch _pinnedSprites = SpriteBatch();
  final SpriteBatch _gutterSprites = SpriteBatch();
  final _ParagraphList _bodyParagraphs = _ParagraphList();
  final _ParagraphList _pinnedParagraphs = _ParagraphList();
  final _ParagraphList _gutterParagraphs = _ParagraphList();

  final Stopwatch _textStopwatch = Stopwatch();
  int _deferredThisFrame = 0;
  int _builtThisFrame = 0;
  bool _repaintScheduled = false;

  final Paint _fillPaint = Paint();
  final Paint _linePaint = Paint()..strokeWidth = 1;
  final Paint _pinnedEdgePaint = Paint()..strokeWidth = 2;
  final Paint _spritePaint = Paint()..filterQuality = .none;
  final Paint _selectionBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  final Paint _sortIconPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = .round;

  _TextStyles _text;

  static void _disposeParagraph(ui.Paragraph p) => p.dispose();

  void _updatePaints() {
    _selectionBorderPaint.color = _focused
        ? _style.selectionBorder
        : _style.inactiveSelectionBorder;
    _linePaint.color = _style.gridLine;
    _pinnedEdgePaint.color = _style.mutedText.withValues(alpha: 0.5);
  }

  _AtlasText get _glyphs =>
      _atlas ??= _AtlasText(_style, devicePixelRatio: _devicePixelRatio);

  void _clearTextCaches() {
    _clearRowOrders();
    _cellRuns.clear();
    _cellParagraphs.clear();
    _rowNumberRuns.clear();
    _rowNumberParagraphs.clear();
    for (final p in _headerCache.values) {
      p.dispose();
    }
    _headerCache.clear();
    _atlas?.atlas.dispose();
    _atlas = null;
  }

  ui.Paragraph _buildParagraph(
    ui.ParagraphStyle paragraphStyle,
    ui.TextStyle textStyle,
    String text,
    double width,
  ) {
    final visible = text.length > maxCellTextLength
        ? text.substring(0, maxCellTextLength)
        : text;
    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(visible);
    return builder.build()
      ..layout(ui.ParagraphConstraints(width: math.max(0, width)));
  }

  /// A column's name and, after it on the same line, its type in smaller
  /// muted text, in [width]; a narrow column cuts the type first. Both stop
  /// before the sort icon, when headers show one, ending in an ellipsis when
  /// cut.
  _HeaderText _buildHeader(int column, double width) {
    final spec = _data.columns[column];
    final order = switch (_sortOf(column)?.order) {
      final order? => _buildParagraph(
        _text.left,
        _text.sortOrder,
        '$order',
        40,
      ),
      null => null,
    };
    final icon = _columnSorts == null
        ? 0.0
        : sortIconGap +
              sortIconWidth(_style) +
              (order?.maxIntrinsicWidth.ceilToDouble() ?? 0);
    final name = _buildParagraph(
      _text.left,
      _text.headerName,
      spec.name,
      width - icon,
    );
    final room = width - icon - name.longestLine;
    var type = _buildParagraph(
      _text.left,
      _text.headerType,
      _rowHeaders == null ? '$headerTypeGap${headerTypeLabel(spec)}' : '',
      room,
    );
    // Where not even the ellipsis fits, it would be drawn past the room.
    if (type.longestLine > room) {
      type.dispose();
      type = _buildParagraph(_text.left, _text.headerType, '', 0);
    }
    return _HeaderText(name, type, order);
  }

  /// A row's header in the gutter: its name, then its type in smaller
  /// muted text, cut at [width] with an ellipsis.
  ui.Paragraph _buildRowHeader(ColumnSpec spec, double width) {
    final builder = ui.ParagraphBuilder(_text.left)
      ..pushStyle(_text.headerName)
      ..addText(spec.name)
      ..pop()
      ..pushStyle(_text.headerType)
      ..addText('$headerTypeGap${headerTypeLabel(spec)}');
    return builder.build()
      ..layout(ui.ParagraphConstraints(width: math.max(0, width)));
  }

  bool get _overBudget => _textStopwatch.elapsedMicroseconds > textBudgetMicros;

  // ---------------------------------------------------------------------------
  // Render object lifecycle

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _verticalOffset.addListener(markNeedsPaint);
    _horizontalOffset.addListener(markNeedsPaint);
    _selection.addListener(markNeedsPaint);
    _columnFlash?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _verticalOffset.removeListener(markNeedsPaint);
    _horizontalOffset.removeListener(markNeedsPaint);
    _selection.removeListener(markNeedsPaint);
    _columnFlash?.removeListener(markNeedsPaint);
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
    // The viewports are the whole grid, header and gutter included: a
    // scrollbar takes the viewport for the length of its track, and its
    // track spans the grid (`DataGrid` pads it past the header and gutter).
    // The scroll ranges are those of the body.
    _verticalOffset
      ..applyViewportDimension(size.height)
      ..applyContentDimensions(0, math.max(0, contentHeight - bodyHeight));
    _horizontalOffset
      ..applyViewportDimension(size.width)
      ..applyContentDimensions(0, math.max(0, _layout.totalWidth - bodyWidth));
  }

  @override
  bool hitTestSelf(Offset position) => true;

  /// The content x under a local x: the pinned columns do not scroll.
  double _contentX(double localX) {
    final x = localX - gutterWidth;
    return pinnedCount > 0 && x < pinnedWidth
        ? x
        : x + _horizontalOffset.pixels;
  }

  /// What is under a local position.
  GridHit hitAt(Offset local) {
    final gutter = gutterWidth;
    if (_rowHeaders != null &&
        (local.dx - gutter).abs() <= 4 &&
        local.dy >= 0 &&
        local.dy < size.height) {
      return const GutterEdgeHit();
    }
    final x = _contentX(local.dx);
    if (local.dy < _style.headerHeight) {
      if (local.dx < gutter) return const CornerHit();
      final edge = columnEdgeAt(local);
      if (edge != null) return ColumnEdgeHit(edge);
      if (_layout.length == 0 || x >= _layout.totalWidth) return const NoHit();
      final column = _layout.columnAt(x);
      if (_columnSorts != null &&
          x >= _sortIconLeft(column) - sortIconGap / 2 &&
          x < _layout.endOf(column) - _style.cellPadding / 2) {
        return ColumnSortHit(column);
      }
      return ColumnHeaderHit(column);
    }
    final y = local.dy - _style.headerHeight + _verticalOffset.pixels;
    final row = (y / _style.rowHeight).floor();
    if (row < 0 || row >= _rowCount) return const NoHit();
    if (local.dx < gutter) {
      if (_rowSorts != null &&
          row < (_rowHeaders?.length ?? 0) &&
          local.dx >= _rowSortIconLeft(row) - sortIconGap / 2 &&
          local.dx < gutter - _style.cellPadding / 2) {
        return RowSortHit(row);
      }
      return RowHeaderHit(row);
    }
    if (_layout.length == 0 || x >= _layout.totalWidth) return const NoHit();
    return CellHit((row: row, column: _layout.columnAt(x)));
  }

  /// The cell nearest to a local position, also outside the body: dragging
  /// a selection past an edge extends it to the edge row or column.
  CellPosition? cellNear(Offset local) {
    if (_rowCount == 0 || _layout.length == 0) return null;
    final y = local.dy - _style.headerHeight + _verticalOffset.pixels;
    final x = _contentX(local.dx);
    return (
      row: (y / _style.rowHeight).floor().clamp(0, _rowCount - 1),
      column: _layout.columnAt(x),
    );
  }

  /// Column whose right edge in the header is within [slop] logical pixels
  /// of [local], or null. Dragging that edge resizes the column.
  int? columnEdgeAt(Offset local, {double slop = 4}) {
    final gutter = gutterWidth;
    if (local.dy < 0 || local.dy >= _style.headerHeight) return null;
    if (local.dx < gutter || _layout.length == 0) return null;
    final pinned = pinnedCount;
    // The pinned columns' right edge, over the first scrolled column's
    // left one.
    if (pinned > 0 && (local.dx - gutter - pinnedWidth).abs() <= slop) {
      return pinned - 1;
    }
    final x = _contentX(local.dx);
    final column = _layout.columnAt(x);
    if ((x - _layout.endOf(column)).abs() <= slop) return column;
    if (column > pinned && (x - _layout.startOf(column)).abs() <= slop) {
      return column - 1;
    }
    return null;
  }

  /// Rows at least partly visible: `[first, end)`.
  ({int first, int end}) get visibleRows {
    final scrollY = _verticalOffset.pixels;
    return (
      first: (scrollY / _style.rowHeight).floor().clamp(0, _rowCount),
      end: ((scrollY + bodyHeight) / _style.rowHeight).ceil().clamp(
        0,
        _rowCount,
      ),
    );
  }

  /// The leftmost column in view: the first pinned one, if any.
  int get firstVisibleColumn => pinnedCount > 0 || _layout.length == 0
      ? 0
      : _layout.columnAt(_horizontalOffset.pixels);

  // ---------------------------------------------------------------------------
  // Painting

  @override
  void paint(PaintingContext context, Offset offset) {
    final stopwatch = Stopwatch()..start();
    _textStopwatch
      ..reset()
      ..start();
    _deferredThisFrame = 0;
    _builtThisFrame = 0;
    _cellRuns.beginFrame();
    _cellParagraphs.beginFrame();
    _rowNumberRuns.beginFrame();
    _rowNumberParagraphs.beginFrame();
    _bodySprites.clear();
    _pinnedSprites.clear();
    _gutterSprites.clear();
    _bodyParagraphs.clear();
    _pinnedParagraphs.clear();
    _gutterParagraphs.clear();

    final gutter = gutterWidth;
    final header = _style.headerHeight;
    final rowHeight = _style.rowHeight;
    final bodyWidth = math.max(0.0, size.width - gutter);
    final bodyHeight = math.max(0.0, size.height - header);
    final scrollX = _horizontalOffset.pixels;
    final scrollY = _verticalOffset.pixels;

    // Columns show in the header even when there are no rows.
    final hasColumns = _layout.length > 0;
    final hasCells = _rowCount > 0 && hasColumns;
    // Visible range: [firstRow, lastRow) and [firstColumn, lastColumn].
    final firstRow = hasCells
        ? (scrollY / rowHeight).floor().clamp(0, _rowCount)
        : 0;
    final lastRow = hasCells
        ? ((scrollY + bodyHeight) / rowHeight).ceil().clamp(0, _rowCount)
        : 0;
    // The scrolled columns start right of the pinned ones: their area
    // starts there, and its scroll position counts from there too, so
    // that a column's left is the area's left plus its start minus the
    // scroll position in either area.
    final pinned = pinnedCount;
    final pinnedWidth = _layout.startOf(pinned);
    final scrolledX = scrollX + pinnedWidth;
    final scrolled = Rect.fromLTWH(
      gutter + pinnedWidth,
      header,
      bodyWidth - pinnedWidth,
      bodyHeight,
    );
    final pinnedArea = Rect.fromLTWH(gutter, header, pinnedWidth, bodyHeight);
    final firstColumn = hasColumns ? _layout.columnAt(scrolledX) : 0;
    final lastColumn = hasColumns ? _layout.columnAt(scrollX + bodyWidth) : -1;

    // Pass 1: collect the text of every visible cell.
    final origin = _PixelGrid(offset, _devicePixelRatio);
    if (hasCells) {
      _collectBodyText(
        origin,
        scrolled.left,
        header,
        firstRow,
        lastRow,
        firstColumn,
        lastColumn,
        scrolledX,
        scrollY,
        _bodySprites,
        _bodyParagraphs,
      );
      if (pinned > 0) {
        _collectBodyText(
          origin,
          gutter,
          header,
          firstRow,
          lastRow,
          0,
          pinned - 1,
          0,
          scrollY,
          _pinnedSprites,
          _pinnedParagraphs,
        );
      }
      _collectGutterText(origin, gutter, header, firstRow, lastRow, scrollY);
    }
    _atlas?.atlas.flush();

    // Pass 2: draw.
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.clipRect(Offset.zero & size);

    _fillPaint.color = _style.background;
    canvas.drawRect(Offset.zero & size, _fillPaint);
    if (hasCells) {
      _paintBody(
        canvas,
        scrolled,
        firstRow,
        lastRow,
        firstColumn,
        lastColumn,
        scrolledX,
        scrollY,
        _bodySprites,
        _bodyParagraphs,
      );
      if (pinned > 0) {
        _paintBody(
          canvas,
          pinnedArea,
          firstRow,
          lastRow,
          0,
          pinned - 1,
          0,
          scrollY,
          _pinnedSprites,
          _pinnedParagraphs,
        );
      }
    }
    _paintHeader(
      canvas,
      Rect.fromLTWH(scrolled.left, 0, scrolled.width, header),
      firstColumn,
      lastColumn,
      scrolledX,
    );
    if (pinned > 0) {
      _paintHeader(
        canvas,
        Rect.fromLTWH(gutter, 0, pinnedWidth, header),
        0,
        pinned - 1,
        0,
      );
      final edge = (gutter + pinnedWidth).floorToDouble() - 1;
      canvas.drawLine(
        Offset(edge, 0),
        Offset(edge, size.height),
        _pinnedEdgePaint,
      );
    }
    if (_columnFlash?.value case final flash?) {
      _paintFlashOutline(canvas, flash, pinnedArea, scrolled, scrolledX);
    }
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

    _cellRuns.endFrame();
    _cellParagraphs.endFrame();
    _rowNumberRuns.endFrame();
    _rowNumberParagraphs.endFrame();
    _textStopwatch.stop();
    if (_deferredThisFrame > 0) _scheduleDeferredRepaint();

    stats?.record(
      paintMicros: stopwatch.elapsedMicroseconds,
      textBuilt: _builtThisFrame,
      deferredCells: _deferredThisFrame,
      sprites:
          _bodySprites.length + _pinnedSprites.length + _gutterSprites.length,
      paragraphs:
          _bodyParagraphs.length +
          _pinnedParagraphs.length +
          _gutterParagraphs.length,
      cacheSize: _cellRuns.length + _cellParagraphs.length,
      atlasGlyphs: _atlas?.atlas.glyphCount ?? 0,
    );
  }

  void _scheduleDeferredRepaint() {
    if (_repaintScheduled) return;
    _repaintScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _repaintScheduled = false;
      if (attached) markNeedsPaint();
    });
  }

  /// Collects the text of [firstColumn] to [lastColumn] of an area whose
  /// left is [left] into [sprites] and [paragraphs].
  void _collectBodyText(
    _PixelGrid origin,
    double left,
    double header,
    int firstRow,
    int lastRow,
    int firstColumn,
    int lastColumn,
    double scrollX,
    double scrollY,
    SpriteBatch sprites,
    _ParagraphList paragraphs,
  ) {
    final rowHeight = _style.rowHeight;
    final padding = _style.cellPadding;
    final columns = _data.columns.length;
    final useAtlas = _textMode == .atlas;
    final metrics = useAtlas ? _glyphs.atlas.metrics(_glyphs.cell) : null;

    for (var row = firstRow; row < lastRow; row++) {
      final y = header + row * rowHeight - scrollY;
      final baseline = metrics == null
          ? 0.0
          : origin.y(
              y +
                  _style.lineTop(metrics.lineHeight, metrics.baseline) +
                  metrics.baseline,
            );
      for (var column = firstColumn; column <= lastColumn; column++) {
        final x = left + _layout.startOf(column) - scrollX;
        final textWidth = _layout.widthOf(column) - 2 * padding;
        final key = row * columns + column;

        if (useAtlas) {
          var run = _cellRuns.lookup(key);
          if (run == null && _cellParagraphs.lookup(key) == null) {
            if (_overBudget) {
              _deferredThisFrame++;
              continue;
            }
            run = _buildCellRun(row, column, padding, textWidth);
            _builtThisFrame++;
            if (run != null) _cellRuns.store(key, run);
          }
          if (run != null) {
            sprites.addRun(run, origin.x(x), baseline, _devicePixelRatio);
            continue;
          }
        }

        // Paragraph path: the paragraph mode, or text the atlas cannot draw.
        var paragraph = _cellParagraphs.lookup(key);
        if (paragraph == null) {
          if (_overBudget) {
            _deferredThisFrame++;
            continue;
          }
          paragraph = _buildCellParagraph(row, column, textWidth);
          _builtThisFrame++;
          _cellParagraphs.store(key, paragraph);
        }
        paragraphs.add(
          paragraph,
          x + padding,
          y + _style.lineTop(paragraph.height, paragraph.alphabeticBaseline),
        );
      }
    }
  }

  CellTextRun? _buildCellRun(
    int row,
    int column,
    double padding,
    double textWidth,
  ) {
    final isNull = _data.isNull(row, column);
    return buildCellTextRun(
      text: isNull ? nullCellText : _data.format(row, column),
      atlas: _glyphs.atlas,
      style: isNull ? _glyphs.nullText : _glyphs.cell,
      startX: padding,
      maxWidth: textWidth,
      alignRight: !isNull && _data.columns[column].kind.isNumeric,
      color: isNull ? _text.nullColor : _text.color,
    );
  }

  ui.Paragraph _buildCellParagraph(int row, int column, double textWidth) {
    if (_data.isNull(row, column)) {
      return _buildParagraph(
        _text.left,
        _text.nullText,
        nullCellText,
        textWidth,
      );
    }
    final numeric = _data.columns[column].kind.isNumeric;
    return _buildParagraph(
      numeric ? _text.right : _text.left,
      _text.cell,
      _data.format(row, column),
      textWidth,
    );
  }

  void _collectGutterText(
    _PixelGrid origin,
    double gutter,
    double header,
    int firstRow,
    int lastRow,
    double scrollY,
  ) {
    final rowHeight = _style.rowHeight;
    final padding = _style.cellPadding;
    final textWidth = gutter - 2 * padding;
    if (_rowHeaders case final headers?) {
      for (var row = firstRow; row < lastRow && row < headers.length; row++) {
        final y = header + row * rowHeight - scrollY;
        var paragraph = _rowNumberParagraphs.lookup(row);
        if (paragraph == null) {
          final icon = _rowSorts == null
              ? 0.0
              : gutter - _rowSortIconLeft(row) - padding + sortIconGap;
          paragraph = _buildRowHeader(headers[row], textWidth - icon);
          _rowNumberParagraphs.store(row, paragraph);
        }
        _gutterParagraphs.add(
          paragraph,
          padding,
          y + _style.lineTop(paragraph.height, paragraph.alphabeticBaseline),
        );
      }
      return;
    }
    final useAtlas = _textMode == .atlas;
    final metrics = useAtlas ? _glyphs.atlas.metrics(_glyphs.rowNumber) : null;

    for (var row = firstRow; row < lastRow; row++) {
      final y = header + row * rowHeight - scrollY;
      if (metrics != null) {
        var run = _rowNumberRuns.lookup(row);
        run ??= buildCellTextRun(
          text: '${_firstRowNumber + row}',
          atlas: _glyphs.atlas,
          style: _glyphs.rowNumber,
          startX: padding,
          maxWidth: textWidth,
          alignRight: true,
          color: _text.mutedColor,
        );
        if (run != null) {
          _rowNumberRuns.store(row, run);
          final baseline = origin.y(
            y +
                _style.lineTop(metrics.lineHeight, metrics.baseline) +
                metrics.baseline,
          );
          _gutterSprites.addRun(run, origin.x(0), baseline, _devicePixelRatio);
          continue;
        }
      }
      var paragraph = _rowNumberParagraphs.lookup(row);
      if (paragraph == null) {
        paragraph = _buildParagraph(
          _text.right,
          _text.rowNumber,
          '${_firstRowNumber + row}',
          textWidth,
        );
        _rowNumberParagraphs.store(row, paragraph);
      }
      _gutterParagraphs.add(
        paragraph,
        padding,
        y + _style.lineTop(paragraph.height, paragraph.alphabeticBaseline),
      );
    }
  }

  /// Tints changed cells: modified, inserted and deleted.
  void _paintChanges(
    Canvas canvas,
    CellChange Function(int row, int column) change,
    Rect area,
    int firstRow,
    int lastRow,
    int firstColumn,
    int lastColumn,
    double scrollX,
    double scrollY,
  ) {
    final rowHeight = _style.rowHeight;
    for (var row = firstRow; row < lastRow; row++) {
      final y = area.top + row * rowHeight - scrollY;
      for (var column = firstColumn; column <= lastColumn; column++) {
        final fill = _style.changeFill(change(row, column));
        if (fill == null) continue;
        _fillPaint.color = fill;
        canvas.drawRect(
          Rect.fromLTRB(
            area.left + _layout.startOf(column) - scrollX,
            y,
            area.left + _layout.endOf(column) - scrollX,
            y + rowHeight,
          ),
          _fillPaint,
        );
      }
    }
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
    SpriteBatch sprites,
    _ParagraphList paragraphs,
  ) {
    final rowHeight = _style.rowHeight;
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

    final change = cellChange;
    if (change != null) {
      _paintChanges(
        canvas,
        change,
        area,
        firstRow,
        lastRow,
        firstColumn,
        lastColumn,
        scrollX,
        scrollY,
      );
    }

    final selection = _selection.value;
    if (selection != null) {
      final rows = selection.rowRange(_rowCount);
      final columns = selection.columnRange(_layout.length);
      final r0 = math.max(rows.first, firstRow);
      final r1 = math.min(rows.last, lastRow - 1);
      final c0 = math.max(columns.first, firstColumn);
      final c1 = math.min(columns.last, lastColumn);
      if (r0 <= r1 && c0 <= c1) {
        _fillPaint.color = _style.selectionFill;
        canvas.drawRect(
          Rect.fromLTRB(
            area.left + _layout.startOf(c0) - scrollX,
            area.top + r0 * rowHeight - scrollY,
            area.left + _layout.endOf(c1) - scrollX,
            area.top + (r1 + 1) * rowHeight - scrollY,
          ),
          _fillPaint,
        );
      }
    }

    paragraphs.paint(canvas);
    final atlasImage = _atlas?.atlas.image;
    if (atlasImage != null) {
      sprites.draw(canvas, atlasImage, _spritePaint);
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

    // The current cell.
    final focus = selection?.focus;
    if (focus != null &&
        focus.row >= firstRow &&
        focus.row < lastRow &&
        focus.column >= firstColumn &&
        focus.column <= lastColumn) {
      final rect = Rect.fromLTWH(
        area.left + _layout.startOf(focus.column) - scrollX,
        area.top + focus.row * rowHeight - scrollY,
        _layout.widthOf(focus.column),
        rowHeight,
      );
      canvas.drawRect(rect.deflate(1), _selectionBorderPaint);
    }

    canvas.restore();
  }

  /// Where [column]'s name ends in its header, in content coordinates;
  /// null until the header was painted.
  @visibleForTesting
  double? headerNameEnd(int column) => switch (_headerCache[column]) {
    final header? =>
      _layout.startOf(column) + _style.cellPadding + header.name.longestLine,
    null => null,
  };

  /// Where [column]'s type ends in its header, in content coordinates;
  /// null until the header was painted.
  @visibleForTesting
  double? headerTypeEnd(int column) => switch (_headerCache[column]) {
    // An empty paragraph's longest line is negative.
    final header? =>
      headerNameEnd(column)! + math.max(0.0, header.type.longestLine),
    null => null,
  };

  /// Whether [column]'s header was cut to its width; null until it was
  /// painted.
  @visibleForTesting
  bool? headerIsCut(int column) => switch (_headerCache[column]) {
    final header? =>
      header.name.didExceedMaxLines || header.type.didExceedMaxLines,
    null => null,
  };

  @visibleForTesting
  double sortIconLeft(int column) => _sortIconLeft(column);

  /// Where [column]'s sort icon starts, in content coordinates: at the
  /// right end of its header, before its order.
  double _sortIconLeft(int column) =>
      (_layout.endOf(column) -
              _style.cellPadding -
              (_headerCache[column]?.orderWidth ?? 0) -
              sortIconWidth(_style))
          .roundToDouble();

  /// An arrow up or down, or a muted pair of chevrons for an unsorted
  /// column, [size] logical pixels wide, centred on [center].
  void _paintSortIcon(
    Canvas canvas,
    Offset center,
    double size,
    ColumnSort? sort,
  ) {
    final half = size / 2;
    final wing = size * 0.35;
    final path = Path();
    switch (sort?.direction) {
      case null:
        for (final sign in const [-1.0, 1.0]) {
          path
            ..moveTo(center.dx - wing, center.dy + sign * size * 0.12)
            ..lineTo(center.dx, center.dy + sign * half * 0.85)
            ..lineTo(center.dx + wing, center.dy + sign * size * 0.12);
        }
      case final direction:
        // The arrow points the way the values grow.
        final sign = direction == .ascending ? -1.0 : 1.0;
        final tip = center.dy + sign * half;
        path
          ..moveTo(center.dx, center.dy - sign * half)
          ..lineTo(center.dx, tip)
          ..moveTo(center.dx - wing, tip - sign * wing)
          ..lineTo(center.dx, tip)
          ..lineTo(center.dx + wing, tip - sign * wing);
    }
    _sortIconPaint.color = sort == null
        ? _style.mutedText
        : _style.selectionBorder;
    canvas.drawPath(path, _sortIconPaint);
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

    final selected = _selection.value?.columnRange(_layout.length);
    for (var column = firstColumn; column <= lastColumn; column++) {
      final x = area.left + _layout.startOf(column) - scrollX;
      final width = _layout.widthOf(column);
      if (selected != null &&
          column >= selected.first &&
          column <= selected.last) {
        _fillPaint.color = _style.selectionFill;
        canvas.drawRect(Rect.fromLTWH(x, 0, width, area.height), _fillPaint);
      }
      if (_columnFlash?.value case final flash?
          when flash.columns.contains(column)) {
        _fillPaint.color = _style.selectionBorder.withValues(
          alpha: MoveFlash.fillOpacity * flash.strength,
        );
        canvas.drawRect(Rect.fromLTWH(x, 0, width, area.height), _fillPaint);
      }
      final header = _headerCache[column] ??= _buildHeader(
        column,
        width - 2 * padding,
      );
      final sorting = _columnSorts != null;
      final iconLeft = sorting
          ? area.left + _sortIconLeft(column) - scrollX
          : 0.0;
      // An ellipsis that does not fit either is still drawn, past the width.
      if (sorting) {
        canvas.save();
        canvas.clipRect(
          Rect.fromLTRB(x, 0, iconLeft - sortIconGap / 2, area.height),
        );
      }
      final nameTop = ((area.height - header.name.height) / 2).roundToDouble();
      canvas.drawParagraph(header.name, Offset(x + padding, nameTop));
      // On the name's baseline.
      canvas.drawParagraph(
        header.type,
        Offset(
          x + padding + header.name.longestLine,
          nameTop +
              header.name.alphabeticBaseline -
              header.type.alphabeticBaseline,
        ),
      );
      if (sorting) {
        canvas.restore();
        final size = sortIconWidth(_style);
        final sort = _sortOf(column);
        _paintSortIcon(
          canvas,
          Offset(iconLeft + size / 2, (area.height / 2).roundToDouble()),
          size,
          sort,
        );
        if (header.order case final order?) {
          canvas.drawParagraph(
            order,
            Offset(
              iconLeft + size,
              nameTop + header.name.height - order.height,
            ),
          );
        }
      }
      final lineX = (x + width).floorToDouble() - 0.5;
      canvas.drawLine(Offset(lineX, 0), Offset(lineX, area.height), _linePaint);
    }
    canvas.restore();
  }

  /// A frame around each flashing column, from the header's top to the
  /// body's bottom, within the area (pinned or scrolled) it shows in.
  void _paintFlashOutline(
    Canvas canvas,
    ColumnFlash flash,
    Rect pinnedArea,
    Rect scrolled,
    double scrolledX,
  ) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _style.selectionBorder.withValues(alpha: flash.strength);
    for (final column in flash.columns) {
      if (column >= _layout.length) continue;
      final pinned = column < pinnedCount;
      final area = pinned ? pinnedArea : scrolled;
      final x = area.left + _layout.startOf(column) - (pinned ? 0 : scrolledX);
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(area.left, 0, area.right, area.bottom));
      canvas.drawRect(
        Rect.fromLTWH(
          x.floorToDouble() + 0.5,
          0.5,
          _layout.widthOf(column).roundToDouble() - 1,
          area.bottom - 1,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  void _paintGutter(
    Canvas canvas,
    Rect area,
    int firstRow,
    int lastRow,
    double scrollY,
  ) {
    final rowHeight = _style.rowHeight;
    canvas.save();
    canvas.clipRect(area);
    _fillPaint.color = _style.gutter;
    canvas.drawRect(area, _fillPaint);

    final selected = _selection.value?.rowRange(_rowCount);
    if (selected != null) {
      final r0 = math.max(selected.first, firstRow);
      final r1 = math.min(selected.last, lastRow - 1);
      if (r0 <= r1) {
        _fillPaint.color = _style.selectionFill;
        canvas.drawRect(
          Rect.fromLTRB(
            0,
            area.top + r0 * rowHeight - scrollY,
            area.width,
            area.top + (r1 + 1) * rowHeight - scrollY,
          ),
          _fillPaint,
        );
      }
    }
    _gutterParagraphs.paint(canvas);
    final atlasImage = _atlas?.atlas.image;
    if (atlasImage != null) {
      _gutterSprites.draw(canvas, atlasImage, _spritePaint);
    }
    if (_rowSorts != null) {
      final size = sortIconWidth(_style);
      final end = math.min(lastRow, _rowHeaders?.length ?? 0);
      for (var row = firstRow; row < end; row++) {
        final top = area.top + row * rowHeight - scrollY;
        final iconLeft = _rowSortIconLeft(row);
        _paintSortIcon(
          canvas,
          Offset(iconLeft + size / 2, (top + rowHeight / 2).roundToDouble()),
          size,
          _rowSortOf(row),
        );
        if (_rowOrder(row) case final order?) {
          canvas.drawParagraph(
            order,
            Offset(iconLeft + size, top + (rowHeight - order.height) / 2 + 3),
          );
        }
      }
    }
    canvas.restore();
  }
}

/// Converts local logical coordinates to whole physical pixels, taking the
/// paint offset into account so sprites stay crisp on screen.
class _PixelGrid(Offset offset, final double devicePixelRatio) {
  this
    : _originX = offset.dx * devicePixelRatio,
      _originY = offset.dy * devicePixelRatio;

  final double _originX;
  final double _originY;

  /// Local x in logical pixels → local x in physical pixels, snapped.
  double x(double logical) =>
      (_originX + logical * devicePixelRatio).roundToDouble() - _originX;

  double y(double logical) =>
      (_originY + logical * devicePixelRatio).roundToDouble() - _originY;
}

/// Paragraphs to draw in a frame, with their positions.
class _ParagraphList() {
  final List<ui.Paragraph> _paragraphs = [];
  final List<double> _positions = [];

  int get length => _paragraphs.length;

  void clear() {
    _paragraphs.clear();
    _positions.clear();
  }

  void add(ui.Paragraph paragraph, double x, double y) {
    _paragraphs.add(paragraph);
    _positions
      ..add(x)
      ..add(y);
  }

  void paint(Canvas canvas) {
    for (var i = 0; i < _paragraphs.length; i++) {
      canvas.drawParagraph(
        _paragraphs[i],
        Offset(_positions[i * 2], _positions[i * 2 + 1]),
      );
    }
  }
}

/// A column header's text, laid out for the column's width.
class _HeaderText(
  final ui.Paragraph name,
  final ui.Paragraph type,

  /// The column's place among the sorted columns, when there are several.
  final ui.Paragraph? order,
) {
  double get orderWidth => order?.maxIntrinsicWidth.ceilToDouble() ?? 0;

  void dispose() {
    name.dispose();
    type.dispose();
    order?.dispose();
  }
}

const _tabular = [ui.FontFeature.tabularFigures()];

/// The text styles the grid builds paragraphs with, and its text colours
/// as ARGB for the atlas.
final class _TextStyles(GridStyle style) {
  this
    : left = ui.ParagraphStyle(
        textDirection: ui.TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
      ),
      right = ui.ParagraphStyle(
        textDirection: ui.TextDirection.ltr,
        textAlign: .right,
        maxLines: 1,
        ellipsis: '…',
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
      ),
      cell = ui.TextStyle(
        color: style.text,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontFeatures: _tabular,
      ),
      nullText = ui.TextStyle(
        color: style.nullText,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontStyle: ui.FontStyle.italic,
      ),
      headerName = ui.TextStyle(
        color: style.text,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontWeight: FontWeight.w600,
      ),
      headerType = ui.TextStyle(
        color: style.mutedText,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize - 2,
      ),
      sortOrder = ui.TextStyle(
        color: style.selectionBorder,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize - 3,
        fontFeatures: _tabular,
      ),
      rowNumber = ui.TextStyle(
        color: style.mutedText,
        fontFamily: style.fontFamily,
        fontSize: style.fontSize - 1,
        fontFeatures: _tabular,
      ),
      color = style.text.toARGB32(),
      nullColor = style.nullText.toARGB32(),
      mutedColor = style.mutedText.toARGB32();

  final ui.ParagraphStyle left;
  final ui.ParagraphStyle right;
  final ui.TextStyle cell;
  final ui.TextStyle nullText;
  final ui.TextStyle headerName;
  final ui.TextStyle headerType;
  final ui.TextStyle sortOrder;
  final ui.TextStyle rowNumber;
  final int color;
  final int nullColor;
  final int mutedColor;
}

/// The glyph atlas and the ids of the grid's text styles in it.
final class _AtlasText._(
  final GlyphAtlas atlas, {
  required final GlyphStyle cell,
  required final GlyphStyle nullText,
  required final GlyphStyle rowNumber,
}) {
  factory(GridStyle style, {required double devicePixelRatio}) {
    final atlas = GlyphAtlas(devicePixelRatio: devicePixelRatio);
    return _AtlasText._(
      atlas,
      cell: atlas.addStyle(
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontFeatures: _tabular,
      ),
      nullText: atlas.addStyle(
        fontFamily: style.fontFamily,
        fontSize: style.fontSize,
        fontStyle: ui.FontStyle.italic,
      ),
      rowNumber: atlas.addStyle(
        fontFamily: style.fontFamily,
        fontSize: style.fontSize - 1,
        fontFeatures: _tabular,
      ),
    );
  }
}
