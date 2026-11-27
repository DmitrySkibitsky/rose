import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/table_data.dart';
import '../core/tsv.dart';
import 'column_fitting.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'render_data_grid.dart';

export '../core/tsv.dart' show TsvCopy;
export 'grid_selection.dart' show CellPosition, GridSelection, SelectionKind;
export 'render_data_grid.dart' show GridTextMode;

/// Scrollable, virtualized grid for large result sets.
///
/// Scrolling in both axes is handled by [TwoDimensionalScrollable] (mouse
/// wheel, Shift+wheel, trackpad, scrollbars); painting is done by
/// [RenderDataGrid], which draws only the visible cells.
class DataGrid extends StatefulWidget {
  const DataGrid({
    super.key,
    required this.data,
    this.verticalController,
    this.horizontalController,
    this.stats,
    this.onSelectionChanged,
    this.onCopy,
    this.onOpenValue,
    this.textMode = GridTextMode.atlas,
    this.fontSize = 13,
    this.rowHeight = 28,
  });

  final TableData data;
  final ScrollController? verticalController;
  final ScrollController? horizontalController;
  final GridPaintStats? stats;
  final ValueChanged<GridSelection?>? onSelectionChanged;

  /// Called after Ctrl+C put the selection on the clipboard; tells whether
  /// a large selection was cut.
  final ValueChanged<TsvCopy>? onCopy;

  /// Shift+Enter: show the current cell's value in full.
  final VoidCallback? onOpenValue;
  final GridTextMode textMode;

  /// Cell text size and row height, in logical pixels.
  final double fontSize;
  final double rowHeight;

  @override
  State<DataGrid> createState() => _DataGridState();
}

/// What a pressed mouse button is doing while it moves.
enum _Drag { none, cells, rows, columns, resize }

class _DataGridState extends State<DataGrid> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'DataGrid');
  final ValueNotifier<GridSelection?> _selection = ValueNotifier(null);
  final GlobalKey _viewportKey = GlobalKey();

  ScrollController? _ownVertical;
  ScrollController? _ownHorizontal;
  StreamSubscription<int>? _growth;

  // Column widths: fitted to the content when the data arrives, then
  // changed by the user. Null until the first build has a theme.
  List<double>? _widths;
  ColumnLayout _layout = ColumnLayout(const []);
  ColumnFitter? _fitter;
  GridStyle? _fitterStyle;

  _Drag _drag = _Drag.none;
  int? _hoverEdge;
  ({int column, double startX, double startWidth})? _resize;
  ({int column, Duration time})? _lastEdgeDown;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= ScrollController());

  ScrollController get _horizontal =>
      widget.horizontalController ?? (_ownHorizontal ??= ScrollController());

  RenderDataGrid? get _renderGrid =>
      _viewportKey.currentContext?.findRenderObject() as RenderDataGrid?;

  int get _rowCount => widget.data.rowCount;

  int get _columnCount => widget.data.columns.length;

  @override
  void initState() {
    super.initState();
    _selection.addListener(_notifySelection);
    _watchGrowth();
  }

  @override
  void didUpdateWidget(DataGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) {
      _widths = null;
      _selection.value = null;
      _watchGrowth();
    }
  }

  @override
  void dispose() {
    _growth?.cancel();
    _selection.dispose();
    _focusNode.dispose();
    _ownVertical?.dispose();
    _ownHorizontal?.dispose();
    super.dispose();
  }

  /// Rebuilds when a growing table gains rows, so the scroll range follows.
  void _watchGrowth() {
    _growth?.cancel();
    final data = widget.data;
    _growth = data is GrowingTableData
        ? data.rowCountChanges.listen((_) => setState(() {}))
        : null;
  }

  void _notifySelection() => widget.onSelectionChanged?.call(_selection.value);

  // ---------------------------------------------------------------------------
  // Column widths

  ColumnFitter _fitterFor(GridStyle style) {
    if (_fitter == null || _fitterStyle != style) {
      _fitter = ColumnFitter(style);
      _fitterStyle = style;
    }
    return _fitter!;
  }

  void _setWidth(int column, double width) {
    final widths = _widths!;
    if (widths[column] == width) return;
    setState(() {
      widths[column] = width;
      _layout = ColumnLayout(widths);
    });
  }

  /// Fits [column] to the sampled rows and the rows on screen.
  void _autoFit(int column) {
    final render = _renderGrid;
    if (render == null) return;
    final fitter = _fitterFor(render.style);
    final visible = render.visibleRows;
    final width = math.max(
      fitter.fit(
        widget.data,
        column,
        firstRow: 0,
        rowCount: ColumnFitter.sampleRows,
      ),
      fitter.fit(
        widget.data,
        column,
        firstRow: visible.first,
        rowCount: visible.end - visible.first,
      ),
    );
    _setWidth(column, width);
  }

  // ---------------------------------------------------------------------------
  // Mouse

  void _handlePointerDown(PointerDownEvent event) {
    _focusNode.requestFocus();
    final render = _renderGrid;
    if (render == null || event.buttons != kPrimaryButton) return;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final current = _selection.value;

    switch (render.hitAt(event.localPosition)) {
      case ColumnEdgeHit(:final column):
        final last = _lastEdgeDown;
        if (last != null &&
            last.column == column &&
            event.timeStamp - last.time < kDoubleTapTimeout) {
          _lastEdgeDown = null;
          _autoFit(column);
          return;
        }
        _lastEdgeDown = (column: column, time: event.timeStamp);
        _resize = (
          column: column,
          startX: event.position.dx,
          startWidth: _layout.widthOf(column),
        );
        _drag = _Drag.resize;
      case CellHit(:final cell):
        _selection.value = shift && current != null
            ? GridSelection(anchor: current.anchor, focus: cell)
            : GridSelection.cell(cell);
        _drag = _Drag.cells;
      case RowHeaderHit(:final row):
        final column = current?.focus.column ?? 0;
        _selection.value = GridSelection(
          anchor: shift && current != null
              ? current.anchor
              : (row: row, column: column),
          focus: (row: row, column: column),
          kind: SelectionKind.rows,
        );
        _drag = _Drag.rows;
      case ColumnHeaderHit(:final column):
        final row = current?.focus.row ?? 0;
        _selection.value = GridSelection(
          anchor: shift && current != null
              ? current.anchor
              : (row: row, column: column),
          focus: (row: row, column: column),
          kind: SelectionKind.columns,
        );
        _drag = _Drag.columns;
      case CornerHit():
        _selectAll();
      case NoHit():
        break;
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    switch (_drag) {
      case _Drag.none:
        return;
      case _Drag.resize:
        final resize = _resize!;
        final width = (resize.startWidth + event.position.dx - resize.startX)
            .roundToDouble()
            .clamp(ColumnFitter.minWidth, double.infinity);
        _setWidth(resize.column, width);
      case _Drag.cells || _Drag.rows || _Drag.columns:
        final current = _selection.value;
        final cell = _renderGrid?.cellNear(event.localPosition);
        if (current == null || cell == null) return;
        // Keep the dimension a row or column selection does not vary in.
        final focus = switch (_drag) {
          _Drag.rows => (row: cell.row, column: current.focus.column),
          _Drag.columns => (row: current.focus.row, column: cell.column),
          _ => cell,
        };
        if (focus == current.focus) return;
        _selection.value = current.extendTo(focus);
        _ensureVisible(focus);
    }
  }

  void _endDrag(PointerEvent event) {
    final wasResizing = _drag == _Drag.resize;
    _drag = _Drag.none;
    _resize = null;
    if (wasResizing) setState(() {});
  }

  void _handleHover(PointerHoverEvent event) {
    final hit = _renderGrid?.hitAt(event.localPosition);
    final edge = hit is ColumnEdgeHit ? hit.column : null;
    if (edge != _hoverEdge) setState(() => _hoverEdge = edge);
  }

  // ---------------------------------------------------------------------------
  // Keyboard

  void _selectAll() {
    if (_rowCount == 0 || _columnCount == 0) return;
    final focus = _selection.value?.focus ?? (row: 0, column: 0);
    _selection.value = GridSelection(
      anchor: (row: 0, column: 0),
      focus: focus,
      kind: SelectionKind.all,
    );
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final rows = _rowCount;
    final columns = _columnCount;
    if (rows == 0 || columns == 0) return KeyEventResult.ignored;

    final keyboard = HardwareKeyboard.instance;
    final ctrl = keyboard.isControlPressed;
    final shift = keyboard.isShiftPressed;
    final key = event.logicalKey;

    if (ctrl && key == LogicalKeyboardKey.keyA) {
      _selectAll();
      return KeyEventResult.handled;
    }
    if (shift &&
        key == LogicalKeyboardKey.enter &&
        widget.onOpenValue != null) {
      widget.onOpenValue!();
      return KeyEventResult.handled;
    }
    if (ctrl &&
        (key == LogicalKeyboardKey.keyC || key == LogicalKeyboardKey.insert)) {
      _copySelection();
      return KeyEventResult.handled;
    }

    final current = _selection.value;
    final focus = current?.focus ?? (row: 0, column: 0);
    final page = _vertical.hasClients
        ? math.max(
            1,
            (_vertical.position.viewportDimension /
                    (_renderGrid?.style.rowHeight ?? 28))
                .floor(),
          )
        : 20;

    final (int row, int column)? next = switch (key) {
      LogicalKeyboardKey.arrowDown => (focus.row + 1, focus.column),
      LogicalKeyboardKey.arrowUp => (focus.row - 1, focus.column),
      LogicalKeyboardKey.arrowRight => (focus.row, focus.column + 1),
      LogicalKeyboardKey.arrowLeft => (focus.row, focus.column - 1),
      LogicalKeyboardKey.pageDown => (focus.row + page, focus.column),
      LogicalKeyboardKey.pageUp => (focus.row - page, focus.column),
      LogicalKeyboardKey.home => ctrl ? (0, focus.column) : (focus.row, 0),
      LogicalKeyboardKey.end =>
        ctrl ? (rows - 1, focus.column) : (focus.row, columns - 1),
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;

    final cell = (
      row: next.$1.clamp(0, rows - 1),
      column: next.$2.clamp(0, columns - 1),
    );
    _selection.value = shift && current != null
        ? current.extendTo(cell)
        : GridSelection.cell(cell);
    _ensureVisible(cell);
    return KeyEventResult.handled;
  }

  void _copySelection() {
    final selection = _selection.value;
    if (selection == null) return;
    final rows = selection.rowRange(_rowCount);
    final columns = selection.columnRange(_columnCount);
    final copy = copyAsTsv(
      widget.data,
      firstRow: rows.first,
      lastRow: rows.last,
      firstColumn: columns.first,
      lastColumn: columns.last,
    );
    Clipboard.setData(ClipboardData(text: copy.text));
    widget.onCopy?.call(copy);
  }

  void _ensureVisible(CellPosition cell) {
    final rowHeight = _renderGrid?.style.rowHeight ?? 28;
    if (_vertical.hasClients) {
      final p = _vertical.position;
      final top = cell.row * rowHeight;
      final bottom = top + rowHeight;
      if (top < p.pixels) {
        _vertical.jumpTo(top);
      } else if (bottom > p.pixels + p.viewportDimension) {
        _vertical.jumpTo(bottom - p.viewportDimension);
      }
    }
    if (_horizontal.hasClients) {
      final p = _horizontal.position;
      final left = _layout.startOf(cell.column);
      final right = _layout.endOf(cell.column);
      if (left < p.pixels) {
        _horizontal.jumpTo(left);
      } else if (right > p.pixels + p.viewportDimension) {
        _horizontal.jumpTo(math.min(left, right - p.viewportDimension));
      }
    }
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final style = GridStyle.fromTheme(
      Theme.of(context),
      fontSize: widget.fontSize,
      rowHeight: widget.rowHeight,
    );
    // Widths fitted for another font size no longer fit.
    if (_widths == null || _fitterStyle?.fontSize != style.fontSize) {
      _widths = _fitterFor(style).fitAll(widget.data);
      _layout = ColumnLayout(_widths!);
    }
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKey,
      child: ScrollConfiguration(
        // Scrollbars are added explicitly below, one per axis.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: Scrollbar(
          controller: _vertical,
          thumbVisibility: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
          child: Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
            child: TwoDimensionalScrollable(
              verticalDetails: ScrollableDetails.vertical(
                controller: _vertical,
              ),
              horizontalDetails: ScrollableDetails.horizontal(
                controller: _horizontal,
              ),
              diagonalDragBehavior: DiagonalDragBehavior.free,
              viewportBuilder: (context, verticalOffset, horizontalOffset) {
                return MouseRegion(
                  cursor: _hoverEdge != null || _drag == _Drag.resize
                      ? SystemMouseCursors.resizeColumn
                      : MouseCursor.defer,
                  onHover: _handleHover,
                  onExit: (_) {
                    if (_hoverEdge != null) setState(() => _hoverEdge = null);
                  },
                  child: Listener(
                    onPointerDown: _handlePointerDown,
                    onPointerMove: _handlePointerMove,
                    onPointerUp: _endDrag,
                    onPointerCancel: _endDrag,
                    child: _DataGridViewport(
                      key: _viewportKey,
                      data: widget.data,
                      rowCount: widget.data.rowCount,
                      layout: _layout,
                      style: style,
                      verticalOffset: verticalOffset,
                      horizontalOffset: horizontalOffset,
                      selection: _selection,
                      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                      textMode: widget.textMode,
                      stats: widget.stats,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DataGridViewport extends LeafRenderObjectWidget {
  const _DataGridViewport({
    super.key,
    required this.data,
    required this.rowCount,
    required this.layout,
    required this.style,
    required this.verticalOffset,
    required this.horizontalOffset,
    required this.selection,
    required this.devicePixelRatio,
    required this.textMode,
    this.stats,
  });

  final TableData data;
  final int rowCount;
  final ColumnLayout layout;
  final GridStyle style;
  final ViewportOffset verticalOffset;
  final ViewportOffset horizontalOffset;
  final ValueNotifier<GridSelection?> selection;
  final double devicePixelRatio;
  final GridTextMode textMode;
  final GridPaintStats? stats;

  @override
  RenderDataGrid createRenderObject(BuildContext context) {
    return RenderDataGrid(
      data: data,
      columnLayout: layout,
      style: style,
      verticalOffset: verticalOffset,
      horizontalOffset: horizontalOffset,
      selection: selection,
      devicePixelRatio: devicePixelRatio,
      textMode: textMode,
      stats: stats,
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderDataGrid renderObject) {
    renderObject
      ..data = data
      ..rowCount = rowCount
      ..columnLayout = layout
      ..style = style
      ..verticalOffset = verticalOffset
      ..horizontalOffset = horizontalOffset
      ..selection = selection
      ..devicePixelRatio = devicePixelRatio
      ..textMode = textMode
      ..stats = stats;
  }
}
