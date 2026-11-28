import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sorting.dart';
import '../core/table_data.dart';
import '../core/table_edits.dart' show CellChange;
import '../core/tsv.dart';
import 'column_fitting.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'render_data_grid.dart';

export '../core/sorting.dart';
export '../core/tsv.dart' show TsvCopy;
export '../core/table_edits.dart' show CellChange;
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
    this.fontFamily,
    this.rowHeight = 28,
    this.cellChange,
    this.dataRevision = 0,
    this.onEditCell,
    this.canEditColumn,
    this.emptyMessage = 'No rows',
    this.firstRowNumber = 1,
    this.columnSorts,
    this.onSort,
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

  /// Null is Flutter's default family.
  final String? fontFamily;
  final double rowHeight;

  /// How each cell differs from the database; changed cells are tinted.
  final CellChange Function(int row, int column)? cellChange;

  /// Bumped when [data]'s values change in place, to repaint them.
  final int dataRevision;

  /// Makes cells editable: Enter, F2, a double click or typing opens an
  /// editor over the cell, and Enter or Tab ends it with the new value
  /// (null for a NULL cell left empty).
  final void Function(CellPosition cell, String? value)? onEditCell;

  /// Columns that can be edited; all when null.
  final bool Function(int column)? canEditColumn;

  /// Shown under the header when the data ended without a row.
  final String emptyMessage;

  /// The number shown beside the first row.
  final int firstRowNumber;

  /// How each column is sorted, null for an unsorted one. When set, every
  /// header shows a sort icon at its right end, which [onSort] answers.
  final List<ColumnSort?>? columnSorts;

  /// A click on [column]'s sort icon; [add] when Shift was held, to sort on
  /// the column as well as on the others instead of on it alone.
  final void Function(int column, {required bool add})? onSort;

  @override
  State<DataGrid> createState() => DataGridState();
}

/// What a pressed mouse button is doing while it moves.
enum _Drag { none, cells, rows, columns, resize }

class DataGridState extends State<DataGrid> {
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
  bool _hoverSort = false;
  ({int column, double startX, double startWidth})? _resize;
  ({int column, Duration time})? _lastEdgeDown;
  ({CellPosition cell, Duration time})? _lastCellDown;

  CellPosition? _editing;
  TextEditingController? _editText;
  final FocusNode _editFocus = FocusNode(debugLabel: 'Cell editor');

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
    _editFocus.addListener(() {
      if (!_editFocus.hasFocus) _finishEdit(commit: true, refocus: false);
    });
    _watchGrowth();
  }

  @override
  void didUpdateWidget(DataGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) {
      _editing = null;
      // Rows of the same columns (another page of a table) keep the widths,
      // the user's too, so the columns do not jump. Widths fitted to no
      // rows fit only the headers.
      if (oldWidget.data.rowCount == 0 ||
          !_sameColumns(oldWidget.data.columns, widget.data.columns)) {
        _widths = null;
      }
      if (_selection.value != null) {
        // The owner hears of it after the frame: its listener may set state,
        // and this runs while the owner builds.
        _selection
          ..removeListener(_notifySelection)
          ..value = null
          ..addListener(_notifySelection);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _notifySelection();
        });
      }
      _watchGrowth();
    }
  }

  @override
  void dispose() {
    _growth?.cancel();
    _selection.dispose();
    _focusNode.dispose();
    _editFocus.dispose();
    _editText?.dispose();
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

  static bool _sameColumns(List<ColumnSpec> a, List<ColumnSpec> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].name != b[i].name || a[i].kind != b[i].kind) return false;
    }
    return true;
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
          startX: event.localPosition.dx,
          startWidth: _layout.widthOf(column),
        );
        _drag = _Drag.resize;
      case ColumnSortHit(:final column):
        widget.onSort?.call(column, add: shift);
      case CellHit(:final cell):
        final last = _lastCellDown;
        if (!shift &&
            last != null &&
            last.cell == cell &&
            event.timeStamp - last.time < kDoubleTapTimeout) {
          _lastCellDown = null;
          edit(cell);
          return;
        }
        _lastCellDown = (cell: cell, time: event.timeStamp);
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
        final width =
            (resize.startWidth + event.localPosition.dx - resize.startX)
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
    final sort = hit is ColumnSortHit;
    if (edge != _hoverEdge || sort != _hoverSort) {
      setState(() {
        _hoverEdge = edge;
        _hoverSort = sort;
      });
    }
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
    if (widget.onEditCell != null && !ctrl && !keyboard.isAltPressed) {
      final cell = _selection.value?.focus;
      final character = event.character;
      if (cell != null &&
          !shift &&
          (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.f2)) {
        edit(cell);
        return KeyEventResult.handled;
      }
      if (cell != null &&
          character != null &&
          character.isNotEmpty &&
          character.codeUnitAt(0) >= 0x20 &&
          character.codeUnitAt(0) != 0x7F &&
          !keyboard.isMetaPressed) {
        edit(cell, typed: character);
        return KeyEventResult.handled;
      }
    }

    final current = _selection.value;
    final focus = current?.focus ?? (row: 0, column: 0);
    final page = _vertical.hasClients
        ? math.max(
            1,
            ((_renderGrid?.bodyHeight ?? 0) /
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

  // ---------------------------------------------------------------------------
  // Editing

  /// Takes the keyboard.
  void focus() => _focusNode.requestFocus();

  /// Selects [cell] and scrolls it into view.
  void select(CellPosition cell) {
    _selection.value = GridSelection.cell(cell);
    _ensureVisible(cell);
    _focusNode.requestFocus();
  }

  /// Opens the editor over [cell], with its value or with [typed] (the
  /// first character typed into a cell replaces its value).
  void edit(CellPosition cell, {String? typed}) {
    if (widget.onEditCell == null ||
        !(widget.canEditColumn?.call(cell.column) ?? true) ||
        cell.row >= _rowCount ||
        cell.column >= _columnCount) {
      return;
    }
    _finishEdit(commit: true, refocus: false);
    _selection.value = GridSelection.cell(cell);
    _ensureVisible(cell);
    final data = widget.data;
    final text =
        typed ??
        (data.isNull(cell.row, cell.column)
            ? ''
            : data.format(cell.row, cell.column));
    _editText?.dispose();
    _editText = TextEditingController(text: text)
      ..selection = typed != null
          ? TextSelection.collapsed(offset: text.length)
          : TextSelection(baseOffset: 0, extentOffset: text.length);
    setState(() => _editing = cell);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_editing == cell) _editFocus.requestFocus();
    });
  }

  void _finishEdit({required bool commit, bool refocus = true}) {
    final cell = _editing;
    final controller = _editText;
    if (cell == null || controller == null) return;
    setState(() => _editing = null);
    if (commit) {
      final text = controller.text;
      // A NULL cell left empty stays NULL; an empty value is ''.
      final wasNull =
          cell.row < _rowCount && widget.data.isNull(cell.row, cell.column);
      widget.onEditCell?.call(cell, text.isEmpty && wasNull ? null : text);
    }
    if (refocus) _focusNode.requestFocus();
  }

  KeyEventResult _handleEditorKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final cell = _editing;
    if (cell == null) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape:
        _finishEdit(commit: false);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _finishEdit(commit: true);
        // Ctrl+Enter also goes on to the app's commands (submit).
        return keyboard.isControlPressed
            ? KeyEventResult.ignored
            : KeyEventResult.handled;
      case LogicalKeyboardKey.tab:
        _finishEdit(commit: true);
        final next = (
          row: cell.row,
          column: (cell.column + (keyboard.isShiftPressed ? -1 : 1)).clamp(
            0,
            _columnCount - 1,
          ),
        );
        select(next);
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  /// The editor over the cell being edited, following the scroll position.
  Widget _cellEditor(CellPosition cell, GridStyle style) => ListenableBuilder(
    listenable: Listenable.merge([_vertical, _horizontal]),
    builder: (context, _) {
      final render = _renderGrid;
      final gutter = render?.gutterWidth ?? 0;
      final left =
          gutter +
          _layout.startOf(cell.column) -
          (_horizontal.hasClients ? _horizontal.offset : 0);
      final top =
          style.headerHeight +
          cell.row * style.rowHeight -
          (_vertical.hasClients ? _vertical.offset : 0);
      final colors = Theme.of(context).colorScheme;
      return Positioned(
        left: math.max(gutter, left),
        top: math.max(style.headerHeight, top),
        width: math.max(120.0, _layout.widthOf(cell.column)),
        height: style.rowHeight,
        child: Focus(
          onKeyEvent: _handleEditorKey,
          child: Material(
            color: colors.surface,
            child: TextField(
              controller: _editText,
              focusNode: _editFocus,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontFamily: widget.fontFamily,
              ),
              cursorHeight: widget.fontSize + 2,
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: style.cellPadding - 2,
                  vertical: (style.rowHeight - widget.fontSize * 1.4) / 2,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: colors.primary, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: colors.primary, width: 2),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  void _ensureVisible(CellPosition cell) {
    final render = _renderGrid;
    if (render == null) return;
    final rowHeight = render.style.rowHeight;
    if (_vertical.hasClients) {
      final p = _vertical.position;
      final top = cell.row * rowHeight;
      final bottom = top + rowHeight;
      if (top < p.pixels) {
        _vertical.jumpTo(top);
      } else if (bottom > p.pixels + render.bodyHeight) {
        _vertical.jumpTo(bottom - render.bodyHeight);
      }
    }
    if (_horizontal.hasClients) {
      final p = _horizontal.position;
      final left = _layout.startOf(cell.column);
      final right = _layout.endOf(cell.column);
      if (left < p.pixels) {
        _horizontal.jumpTo(left);
      } else if (right > p.pixels + render.bodyWidth) {
        _horizontal.jumpTo(math.min(left, right - render.bodyWidth));
      }
    }
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final style = GridStyle.fromTheme(
      Theme.of(context),
      fontSize: widget.fontSize,
      fontFamily: widget.fontFamily,
      rowHeight: widget.rowHeight,
    );
    // Widths fitted for another font no longer fit.
    if (_widths == null ||
        _fitterStyle?.fontSize != style.fontSize ||
        _fitterStyle?.fontFamily != style.fontFamily) {
      _widths = _fitterFor(style).fitAll(widget.data);
      _layout = ColumnLayout(_widths!);
    }
    final editing = _editing;
    final data = widget.data;
    final empty =
        data.rowCount == 0 &&
        data.columns.isNotEmpty &&
        (data is! GrowingTableData || data.isComplete);
    // The editor sits outside the grid's focus node: key events bubble up
    // the focus chain, and the grid's arrow keys must not reach it.
    return Stack(
      children: [
        Positioned.fill(child: _grid(context, style)),
        if (empty)
          Positioned(
            left: 0,
            right: 0,
            top: style.headerHeight + style.rowHeight / 2,
            child: IgnorePointer(
              child: Text(
                widget.emptyMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: style.fontFamily,
                  fontSize: style.fontSize - 2,
                  color: style.mutedText,
                ),
              ),
            ),
          ),
        if (editing != null) _cellEditor(editing, style),
      ],
    );
  }

  Widget _grid(BuildContext context, GridStyle style) {
    final media = MediaQuery.of(context);
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKey,
      child: ScrollConfiguration(
        // Scrollbars are added explicitly below, one per axis.
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        // A scrollbar's track starts after the media padding: here past the
        // header and the gutter, so it spans the body
        // (`RenderDataGrid.performLayout`).
        child: MediaQuery(
          data: media.copyWith(
            padding: EdgeInsets.only(
              top: style.headerHeight,
              left: RenderDataGrid.gutterWidthFor(
                widget.firstRowNumber + widget.data.rowCount - 1,
                style,
              ),
            ),
          ),
          child: Scrollbar(
            controller: _vertical,
            thumbVisibility: true,
            notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
            child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: true,
              notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
              child: MediaQuery(
                data: media,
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
                          : _hoverSort
                          ? SystemMouseCursors.click
                          : MouseCursor.defer,
                      onHover: _handleHover,
                      onExit: (_) {
                        if (_hoverEdge != null || _hoverSort) {
                          setState(() {
                            _hoverEdge = null;
                            _hoverSort = false;
                          });
                        }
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
                          firstRowNumber: widget.firstRowNumber,
                          layout: _layout,
                          style: style,
                          verticalOffset: verticalOffset,
                          horizontalOffset: horizontalOffset,
                          selection: _selection,
                          devicePixelRatio: MediaQuery.devicePixelRatioOf(
                            context,
                          ),
                          textMode: widget.textMode,
                          stats: widget.stats,
                          cellChange: widget.cellChange,
                          dataRevision: widget.dataRevision,
                          columnSorts: widget.columnSorts,
                        ),
                      ),
                    );
                  },
                ),
              ),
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
    required this.firstRowNumber,
    required this.layout,
    required this.style,
    required this.verticalOffset,
    required this.horizontalOffset,
    required this.selection,
    required this.devicePixelRatio,
    required this.textMode,
    this.stats,
    this.cellChange,
    this.dataRevision = 0,
    this.columnSorts,
  });

  final TableData data;
  final int rowCount;
  final int firstRowNumber;
  final ColumnLayout layout;
  final GridStyle style;
  final ViewportOffset verticalOffset;
  final ViewportOffset horizontalOffset;
  final ValueNotifier<GridSelection?> selection;
  final double devicePixelRatio;
  final GridTextMode textMode;
  final GridPaintStats? stats;
  final CellChange Function(int row, int column)? cellChange;
  final int dataRevision;
  final List<ColumnSort?>? columnSorts;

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
      cellChange: cellChange,
      firstRowNumber: firstRowNumber,
      columnSorts: columnSorts,
    )..dataRevision = dataRevision;
  }

  @override
  void updateRenderObject(BuildContext context, RenderDataGrid renderObject) {
    renderObject
      ..data = data
      ..rowCount = rowCount
      ..firstRowNumber = firstRowNumber
      ..columnLayout = layout
      ..style = style
      ..verticalOffset = verticalOffset
      ..horizontalOffset = horizontalOffset
      ..selection = selection
      ..devicePixelRatio = devicePixelRatio
      ..textMode = textMode
      ..stats = stats
      ..cellChange = cellChange
      ..dataRevision = dataRevision
      ..columnSorts = columnSorts;
  }
}
