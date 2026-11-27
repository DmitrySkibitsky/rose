import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../core/table_data.dart';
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
  late ColumnLayout _layout;
  StreamSubscription<int>? _growth;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= ScrollController());

  ScrollController get _horizontal =>
      widget.horizontalController ?? (_ownHorizontal ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _layout = ColumnLayout.forColumns(widget.data.columns);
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
      _layout = ColumnLayout.forColumns(widget.data.columns);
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

  void _handlePointerDown(PointerDownEvent event) {
    _focusNode.requestFocus();
    final cell = _renderGrid?.cellAt(event.localPosition);
    if (cell != null) _selection.value = cell;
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
                return Listener(
                  onPointerDown: _handlePointerDown,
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
