import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/table_data.dart';
import 'column_fitting.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_style.dart';
import 'render_data_grid.dart';

export 'render_data_grid.dart' show CellPosition, GridTextMode;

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
    this.textMode = GridTextMode.atlas,
  });

  final TableData data;
  final ScrollController? verticalController;
  final ScrollController? horizontalController;
  final GridPaintStats? stats;
  final ValueChanged<CellPosition?>? onSelectionChanged;
  final GridTextMode textMode;

  @override
  State<DataGrid> createState() => _DataGridState();
}

class _DataGridState extends State<DataGrid> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'DataGrid');
  final ValueNotifier<CellPosition?> _selection = ValueNotifier(null);
  final GlobalKey _viewportKey = GlobalKey();

  ScrollController? _ownVertical;
  ScrollController? _ownHorizontal;
  // Column widths: fitted to the content when the data arrives, then
  // changed by the user. Null until the first build has a theme.
  List<double>? _widths;
  ColumnLayout _layout = ColumnLayout(const []);
  ColumnFitter? _fitter;
  GridStyle? _fitterStyle;

  // Column resizing by dragging a header edge.
  int? _hoverEdge;
  ({int column, double startX, double startWidth})? _resize;
  ({int column, Duration time})? _lastEdgeDown;
  StreamSubscription<int>? _growth;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= ScrollController());

  ScrollController get _horizontal =>
      widget.horizontalController ?? (_ownHorizontal ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _selection.addListener(_notifySelection);
    _watchGrowth();
  }

  /// Rebuilds when a growing table gains rows, so the scroll range follows.
  void _watchGrowth() {
    _growth?.cancel();
    final data = widget.data;
    _growth = data is GrowingTableData
        ? data.rowCountChanges.listen((_) => setState(() {}))
        : null;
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

  void _notifySelection() => widget.onSelectionChanged?.call(_selection.value);

  RenderDataGrid? get _renderGrid =>
      _viewportKey.currentContext?.findRenderObject() as RenderDataGrid?;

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
    final width = [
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
    ].reduce(math.max);
    _setWidth(column, width);
  }

  void _handlePointerDown(PointerDownEvent event) {
    _focusNode.requestFocus();
    final render = _renderGrid;
    if (render == null) return;
    final edge = render.columnEdgeAt(event.localPosition);
    if (edge != null) {
      final last = _lastEdgeDown;
      if (last != null &&
          last.column == edge &&
          event.timeStamp - last.time < kDoubleTapTimeout) {
        _lastEdgeDown = null;
        _autoFit(edge);
        return;
      }
      _lastEdgeDown = (column: edge, time: event.timeStamp);
      _resize = (
        column: edge,
        startX: event.position.dx,
        startWidth: _layout.widthOf(edge),
      );
      return;
    }
    final cell = render.cellAt(event.localPosition);
    if (cell != null) _selection.value = cell;
  }

  void _handlePointerMove(PointerMoveEvent event) {
    final resize = _resize;
    if (resize == null) return;
    final width = (resize.startWidth + event.position.dx - resize.startX)
        .roundToDouble()
        .clamp(ColumnFitter.minWidth, double.infinity);
    _setWidth(resize.column, width);
  }

  void _endResize(PointerEvent event) {
    if (_resize == null) return;
    setState(() => _resize = null);
  }

  void _handleHover(PointerHoverEvent event) {
    final edge = _renderGrid?.columnEdgeAt(event.localPosition);
    if (edge != _hoverEdge) setState(() => _hoverEdge = edge);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final rows = widget.data.rowCount;
    final columns = _layout.length;
    if (rows == 0 || columns == 0) return KeyEventResult.ignored;

    final current = _selection.value ?? (row: 0, column: 0);
    final style = GridStyle.fromTheme(Theme.of(context));
    final page = _vertical.hasClients
        ? math.max(
            1,
            (_vertical.position.viewportDimension / style.rowHeight).floor(),
          )
        : 20;
    final ctrl = HardwareKeyboard.instance.isControlPressed;

    final (int row, int column)? next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => (current.row + 1, current.column),
      LogicalKeyboardKey.arrowUp => (current.row - 1, current.column),
      LogicalKeyboardKey.arrowRight => (current.row, current.column + 1),
      LogicalKeyboardKey.arrowLeft => (current.row, current.column - 1),
      LogicalKeyboardKey.pageDown => (current.row + page, current.column),
      LogicalKeyboardKey.pageUp => (current.row - page, current.column),
      LogicalKeyboardKey.home => ctrl ? (0, current.column) : (current.row, 0),
      LogicalKeyboardKey.end =>
        ctrl ? (rows - 1, current.column) : (current.row, columns - 1),
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;

    final cell = (
      row: next.$1.clamp(0, rows - 1),
      column: next.$2.clamp(0, columns - 1),
    );
    _selection.value = cell;
    _ensureVisible(cell, style);
    return KeyEventResult.handled;
  }

  void _ensureVisible(CellPosition cell, GridStyle style) {
    if (_vertical.hasClients) {
      final p = _vertical.position;
      final top = cell.row * style.rowHeight;
      final bottom = top + style.rowHeight;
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

  @override
  Widget build(BuildContext context) {
    final style = GridStyle.fromTheme(Theme.of(context));
    if (_widths == null) {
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
                  cursor: _hoverEdge != null || _resize != null
                      ? SystemMouseCursors.resizeColumn
                      : MouseCursor.defer,
                  onHover: _handleHover,
                  onExit: (_) {
                    if (_hoverEdge != null) setState(() => _hoverEdge = null);
                  },
                  child: Listener(
                    onPointerDown: _handlePointerDown,
                    onPointerMove: _handlePointerMove,
                    onPointerUp: _endResize,
                    onPointerCancel: _endResize,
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
  final ValueNotifier<CellPosition?> selection;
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
