import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sorting.dart';
import '../core/table_data.dart';
import '../core/table_edits.dart' show CellChange;
import '../core/temporal.dart';
import '../core/tsv.dart';
import '../l10n/l10n.dart';
import 'column_fitting.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'render_data_grid.dart';
import 'temporal_picker.dart';

export '../core/sorting.dart';
export '../core/tsv.dart' show TsvCopy;
export '../core/table_edits.dart' show CellChange;
export '../core/temporal.dart' show TemporalKind;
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
    this.canEditCell,
    this.temporalKind,
    this.emptyMessage,
    this.firstRowNumber = 1,
    this.columnSorts,
    this.onSort,
    this.pinnedColumns = 0,
    this.onColumnMenu,
    this.onRowHeaderMenu,
    this.columnKeys,
    this.rowHeaders,
    this.rowSorts,
    this.onRowSort,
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

  /// Cells that can be edited; all when null.
  final bool Function(CellPosition cell)? canEditCell;

  /// Date and time cells: their editor opens with a picker under it,
  /// which Escape closes to type the value, and Alt+Down opens again.
  final TemporalKind? Function(CellPosition cell)? temporalKind;

  /// Shown under the header when the data ended without a row; null shows
  /// that there are no rows.
  final String? emptyMessage;

  /// The number shown beside the first row.
  final int firstRowNumber;

  /// How each column is sorted, null for an unsorted one. When set, every
  /// header shows a sort icon at its right end, which [onSort] answers.
  final List<ColumnSort?>? columnSorts;

  /// A click on [column]'s sort icon; [add] when Shift was held, to sort on
  /// the column as well as on the others instead of on it alone.
  final void Function(int column, {required bool add})? onSort;

  /// How many of the first columns stay in place when the grid scrolls
  /// sideways; none when they would leave no room for the others.
  final int pinnedColumns;

  /// A secondary click on [column]'s header, at [position] on the screen.
  final void Function(int column, Offset position)? onColumnMenu;

  /// A secondary click on [row]'s header in the gutter, at [position] on
  /// the screen: with [rowHeaders], the menu of the result's column the
  /// row shows.
  final void Function(int row, Offset position)? onRowHeaderMenu;

  /// What each column of [data] is across changes of the data: a column
  /// with a key the grid has seen keeps its width, as when it is hidden and
  /// shown again or moved. Without keys, widths stay only while the data
  /// has the same columns.
  final List<Object>? columnKeys;

  /// One per row: the gutter shows each row's name and type instead of its
  /// number, and the columns' headers show their names alone. For [data]
  /// turned on its side, whose rows are the columns of a result.
  final List<ColumnSpec>? rowHeaders;

  /// How each row of [rowHeaders] is sorted, null for an unsorted one. When
  /// set, every row header shows a sort icon at its right end, which
  /// [onRowSort] answers as [onSort] does for a column.
  final List<ColumnSort?>? rowSorts;

  final void Function(int row, {required bool add})? onRowSort;

  @override
  State<DataGrid> createState() => DataGridState();
}

/// What a pressed mouse button is doing while it moves.
enum _Drag { none, cells, rows, columns, resize, gutter }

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

  /// The widths of the columns shown, by [DataGrid.columnKeys].
  final Map<Object, double> _knownWidths = {};
  ColumnLayout _layout = ColumnLayout(const []);
  ColumnFitter? _fitter;
  GridStyle? _fitterStyle;

  _Drag _drag = _Drag.none;
  int? _hoverEdge;
  bool _hoverGutterEdge = false;
  bool _hoverSort = false;

  /// The width the user dragged a gutter of row headers to, in logical
  /// pixels; null while it fits the headers.
  double? _gutterSet;
  ({double startX, double startWidth})? _gutterDrag;
  Duration? _lastGutterEdgeDown;
  ({int column, double startX, double startWidth})? _resize;
  ({int column, Duration time})? _lastEdgeDown;
  ({CellPosition cell, Duration time})? _lastCellDown;

  CellPosition? _editing;
  TextEditingController? _editText;
  final FocusNode _editFocus = FocusNode(debugLabel: 'Cell editor');

  /// Around the picker, whose time fields take the keyboard from the editor
  /// without ending the edit.
  final FocusNode _pickerFocus = FocusNode(
    debugLabel: 'Cell editor picker',
    canRequestFocus: false,
    skipTraversal: true,
  );
  TemporalKind? _editKind;
  double _editorMinWidth = 0;
  // One per edit: a controller hidden before its portal is attached fails
  // an assertion, and a new edit starts with the picker open or closed.
  OverlayPortalController _picker = OverlayPortalController();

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
    _editFocus.addListener(_editorFocusChanged);
    _pickerFocus.addListener(_editorFocusChanged);
    _watchGrowth();
  }

  @override
  void didUpdateWidget(DataGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) {
      _editing = null;
      // Rows of the same columns (another page of a table) keep the widths,
      // the user's too, so the columns do not jump, and so do the columns
      // with known keys. Widths fitted to no rows fit only the headers.
      if (oldWidget.data.rowCount == 0) {
        _knownWidths.clear();
        _widths = null;
      } else if (!_sameColumns(oldWidget.data.columns, widget.data.columns)) {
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
    _pickerFocus.dispose();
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

  /// [DataGrid.columnKeys] when there is one per column.
  List<Object>? get _keys => switch (widget.columnKeys) {
    final keys? when keys.length == _columnCount => keys,
    _ => null,
  };

  /// Widths for the data's columns: the known ones keep theirs, the others
  /// are fitted; all are fitted when none is known.
  List<double> _widthsFor(ColumnFitter fitter) {
    final data = widget.data;
    final keys = _keys;
    if (keys == null || !keys.any(_knownWidths.containsKey)) {
      _knownWidths.clear();
      final widths = fitter.fitAll(data);
      _remember(widths);
      return widths;
    }
    final widths = [
      for (var c = 0; c < keys.length; c++)
        _knownWidths[keys[c]] ??
            fitter.fit(data, c, firstRow: 0, rowCount: ColumnFitter.sampleRows),
    ];
    _remember(widths);
    return widths;
  }

  void _remember(List<double> widths) {
    final keys = _keys;
    if (keys == null) return;
    for (var c = 0; c < widths.length; c++) {
      _knownWidths[keys[c]] = widths[c];
    }
  }

  void _applyWidths(List<double> widths) {
    setState(() {
      _widths = widths;
      _layout = ColumnLayout(widths);
      _remember(widths);
    });
  }

  /// Fits every column to its content, as when the data arrived.
  void resetWidths() {
    final render = _renderGrid;
    if (render == null) return;
    _applyWidths(_fitterFor(render.style).fitAll(widget.data));
  }

  /// Sets the widths so that every column fits the grid's width, keeping
  /// their proportions; no column gets narrower than
  /// [ColumnFitter.minWidth].
  void fitToWidth() {
    final render = _renderGrid;
    final widths = _widths;
    if (render == null || widths == null || widths.isEmpty) return;
    final room = render.bodyWidth;
    final total = widths.fold(0.0, (a, b) => a + b);
    if (room <= 0 || total <= 0) return;
    final scale = room / total;
    final fitted = [
      for (final w in widths)
        (w * scale).floorToDouble().clamp(
          ColumnFitter.minWidth,
          double.infinity,
        ),
    ];
    // Rounding down leaves a few pixels: the last column takes them.
    final rest = room - fitted.fold(0.0, (a, b) => a + b);
    if (rest > 0) fitted[fitted.length - 1] += rest.floorToDouble();
    _applyWidths(fitted);
    if (_horizontal.hasClients) _horizontal.jumpTo(0);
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
    final sortIcons = widget.columnSorts != null;
    final types = widget.rowHeaders == null;
    if (_fitter == null ||
        _fitterStyle != style ||
        _fitter!.sortIcons != sortIcons ||
        _fitter!.types != types) {
      _fitter = ColumnFitter(style, sortIcons: sortIcons, types: types);
      _fitterStyle = style;
    }
    return _fitter!;
  }

  /// The gutter's width, as [RenderDataGrid.gutterWidth] has it.
  double _gutterWidth(GridStyle style) {
    final headers = widget.rowHeaders;
    if (headers == null) {
      return RenderDataGrid.gutterWidthFor(
        widget.firstRowNumber + widget.data.rowCount - 1,
        style,
      );
    }
    if (_gutterSet case final width?) return width;
    final fitter = _fitterFor(style);
    final sortIcons = widget.rowSorts != null;
    if (_rowHeadersFit case final fit?
        when identical(fit.headers, headers) &&
            identical(fit.fitter, fitter) &&
            fit.sortIcons == sortIcons) {
      return fit.width;
    }
    final width = fitter.fitRowHeaders(headers, sortIcons: sortIcons);
    _rowHeadersFit = (
      headers: headers,
      fitter: fitter,
      sortIcons: sortIcons,
      width: width,
    );
    return width;
  }

  /// Measuring every row's header on each build would be wasted: they
  /// change with the data.
  ({
    List<ColumnSpec> headers,
    ColumnFitter fitter,
    bool sortIcons,
    double width,
  })?
  _rowHeadersFit;

  void _setWidth(int column, double width) {
    final widths = _widths!;
    if (widths[column] == width) return;
    setState(() {
      widths[column] = width;
      _layout = ColumnLayout(widths);
      _remember(widths);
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
    if (render == null) return;
    if (event.buttons == kSecondaryButton) {
      _secondaryDown(render, event);
      return;
    }
    if (event.buttons != kPrimaryButton) return;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final current = _selection.value;

    switch (render.hitAt(event.localPosition)) {
      case GutterEdgeHit():
        final last = _lastGutterEdgeDown;
        if (last != null && event.timeStamp - last < kDoubleTapTimeout) {
          _lastGutterEdgeDown = null;
          setState(() => _gutterSet = null);
          return;
        }
        _lastGutterEdgeDown = event.timeStamp;
        _gutterDrag = (
          startX: event.localPosition.dx,
          startWidth: render.gutterWidth,
        );
        _drag = _Drag.gutter;
      case RowSortHit(:final row):
        widget.onRowSort?.call(row, add: shift);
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

  /// Opens a header's menu, with its column or row selected unless the
  /// selection has it already.
  void _secondaryDown(RenderDataGrid render, PointerDownEvent event) {
    switch (render.hitAt(event.localPosition)) {
      case ColumnHeaderHit(:final column) || ColumnSortHit(:final column):
        if (widget.onColumnMenu case final menu?) {
          _selectColumnFor(column);
          menu(column, event.position);
        }
      case RowHeaderHit(:final row):
        if (widget.onRowHeaderMenu case final menu?) {
          _selectRowFor(row);
          menu(row, event.position);
        }
      case _:
        break;
    }
  }

  void _selectRowFor(int row) {
    final current = _selection.value;
    final rows = current?.rowRange(_rowCount);
    if (current != null &&
        current.kind == SelectionKind.rows &&
        rows != null &&
        row >= rows.first &&
        row <= rows.last) {
      return;
    }
    final column = current?.focus.column ?? 0;
    _selection.value = GridSelection(
      anchor: (row: row, column: column),
      focus: (row: row, column: column),
      kind: SelectionKind.rows,
    );
  }

  void _selectColumnFor(int column) {
    final current = _selection.value;
    final columns = current?.columnRange(_columnCount);
    if (current == null ||
        current.kind != SelectionKind.columns ||
        columns == null ||
        column < columns.first ||
        column > columns.last) {
      final row = current?.focus.row ?? 0;
      _selection.value = GridSelection(
        anchor: (row: row, column: column),
        focus: (row: row, column: column),
        kind: SelectionKind.columns,
      );
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    switch (_drag) {
      case _Drag.none:
        return;
      case _Drag.gutter:
        final drag = _gutterDrag!;
        final room = (_renderGrid?.size.width ?? 0) - ColumnFitter.minWidth;
        final width = (drag.startWidth + event.localPosition.dx - drag.startX)
            .roundToDouble()
            .clamp(ColumnFitter.minWidth, math.max(ColumnFitter.minWidth, room))
            .toDouble();
        if (width != _gutterSet) setState(() => _gutterSet = width);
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
    final wasResizing = _drag == _Drag.resize || _drag == _Drag.gutter;
    _drag = _Drag.none;
    _resize = null;
    _gutterDrag = null;
    if (wasResizing) setState(() {});
  }

  void _handleHover(PointerHoverEvent event) {
    final hit = _renderGrid?.hitAt(event.localPosition);
    final edge = hit is ColumnEdgeHit ? hit.column : null;
    final gutterEdge = hit is GutterEdgeHit;
    final sort = hit is ColumnSortHit || hit is RowSortHit;
    if (edge != _hoverEdge ||
        gutterEdge != _hoverGutterEdge ||
        sort != _hoverSort) {
      setState(() {
        _hoverEdge = edge;
        _hoverGutterEdge = gutterEdge;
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
        !(widget.canEditCell?.call(cell) ?? true) ||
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
    _editKind = widget.temporalKind?.call(cell);
    final gridStyle = _renderGrid?.style;
    _editorMinWidth = gridStyle == null ? 0 : _editorWidthFor(text, gridStyle);
    _picker = OverlayPortalController();
    // Typing into the cell is entering the value by hand.
    if (_editKind != null && typed == null) _picker.show();
    setState(() => _editing = cell);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_editing == cell) _editFocus.requestFocus();
    });
  }

  void _finishEdit({required bool commit, bool refocus = true}) {
    final cell = _editing;
    final controller = _editText;
    if (cell == null || controller == null) return;
    if (_picker.isShowing) _picker.hide();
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
      case LogicalKeyboardKey.escape when _picker.isShowing:
        _hidePicker();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.escape:
        _finishEdit(commit: false);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowDown
          when keyboard.isAltPressed && _editKind != null:
        _picker.show();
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
      final pinned = cell.column < (render?.pinnedCount ?? 0);
      final scrolledLeft = gutter + (pinned ? 0 : render?.pinnedWidth ?? 0);
      final left =
          gutter +
          _layout.startOf(cell.column) -
          (_horizontal.hasClients && !pinned ? _horizontal.offset : 0);
      final top =
          style.headerHeight +
          cell.row * style.rowHeight -
          (_vertical.hasClients ? _vertical.offset : 0);
      return Positioned(
        left: math.max(scrolledLeft, left),
        top: math.max(style.headerHeight, top),
        width: math.max(
          math.max(120.0, _layout.widthOf(cell.column)),
          _editorMinWidth,
        ),
        height: style.rowHeight,
        child: Focus(
          onKeyEvent: _handleEditorKey,
          // Placed in the layout phase, where the editor's position is
          // known, not with a CompositedTransformFollower: the picker's
          // tooltips cannot place themselves inside one.
          child: OverlayPortal.overlayChildLayoutBuilder(
            controller: _picker,
            overlayChildBuilder: (context, info) => _temporalPicker(
              context,
              style,
              MatrixUtils.transformRect(
                info.childPaintTransform,
                Offset.zero & info.childSize,
              ),
            ),
            child: _editorField(context, style),
          ),
        ),
      );
    },
  );

  /// Width of the editor's frame, in logical pixels.
  static const _editorFrame = 2.0;

  double get _editorIconWidth => widget.fontSize + 12;

  /// How wide the editor must be for its value and the picker's icon: the
  /// icon never covers the value, and the editor is no wider than the cell
  /// when both fit. Zero without the icon.
  double _editorWidthFor(String text, GridStyle style) {
    if (_editKind == null) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: _editorTextStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    // The value starts where the cell's text does, the caret takes a few
    // pixels after it, then the icon and the frame.
    return (style.cellPadding + width + 4 + _editorIconWidth + _editorFrame)
        .ceilToDouble();
  }

  /// The cell's text as the grid draws it: without the theme's letter
  /// spacing, which makes the value wider in the editor than in the cell.
  TextStyle get _editorTextStyle => TextStyle(
    fontSize: widget.fontSize,
    fontFamily: widget.fontFamily,
    letterSpacing: 0,
  );

  /// A frame filling the cell, with the value where the cell shows it.
  Widget _editorField(BuildContext context, GridStyle style) {
    final colors = Theme.of(context).colorScheme;
    final kind = _editKind;
    return Material(
      color: colors.surface,
      shape: Border.all(color: colors.primary, width: _editorFrame),
      child: Padding(
        padding: const EdgeInsets.all(_editorFrame),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _editText,
                focusNode: _editFocus,
                style: _editorTextStyle,
                cursorHeight: widget.fontSize + 2,
                decoration: InputDecoration(
                  isCollapsed: true,
                  contentPadding: EdgeInsets.only(
                    left: style.cellPadding - _editorFrame,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            if (kind != null)
              // Not an IconButton: its minimum size takes more room than
              // the icon.
              Tooltip(
                message: context.l10n.pickerToggleTooltip,
                child: InkWell(
                  canRequestFocus: false,
                  onTap: () =>
                      _picker.isShowing ? _hidePicker() : _picker.show(),
                  child: SizedBox(
                    width: _editorIconWidth,
                    height: double.infinity,
                    child: Icon(
                      switch (kind) {
                        TemporalKind.date ||
                        TemporalKind.dateTime => Icons.calendar_today_outlined,
                        TemporalKind.time => Icons.schedule,
                      },
                      size: widget.fontSize + 2,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The picker under [editor] (in the overlay's coordinates), or over it
  /// when the overlay has more room there.
  Widget _temporalPicker(BuildContext context, GridStyle style, Rect editor) {
    final kind = _editKind;
    final controller = _editText;
    if (kind == null || controller == null) return const SizedBox.shrink();
    return CustomSingleChildLayout(
      delegate: _PickerLayout(editor),
      // A press on the picker is not outside the editor: it keeps the
      // keyboard and the edit stays open.
      child: Focus(
        focusNode: _pickerFocus,
        child: TextFieldTapRegion(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => TemporalPicker(
              kind: kind,
              value: TemporalValue.parse(controller.text, kind),
              style: style,
              onChanged: (value) {
                final text = value.format(kind);
                controller.value = TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
              },
              onClose: _hidePicker,
            ),
          ),
        ),
      ),
    );
  }

  /// The edit ends when the keyboard leaves both the editor and the picker.
  void _editorFocusChanged() {
    if (!_editFocus.hasFocus && !_pickerFocus.hasFocus) {
      _finishEdit(commit: true, refocus: false);
    }
  }

  /// Closes the picker; a time field that had the keyboard hands it back to
  /// the editor first, so the edit goes on.
  void _hidePicker() {
    if (_pickerFocus.hasFocus) _editFocus.requestFocus();
    if (_picker.isShowing) _picker.hide();
  }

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
    // A pinned column is always in view; the others scroll from the
    // pinned ones' right edge.
    if (_horizontal.hasClients && cell.column >= render.pinnedCount) {
      final p = _horizontal.position;
      final pinned = render.pinnedWidth;
      final left = _layout.startOf(cell.column) - pinned;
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
    // Widths fitted for another font, with or without sort icons or types,
    // no longer fit.
    if (_widths == null ||
        _fitterStyle?.fontSize != style.fontSize ||
        _fitterStyle?.fontFamily != style.fontFamily ||
        _fitter?.sortIcons != (widget.columnSorts != null) ||
        _fitter?.types != (widget.rowHeaders == null)) {
      final refit = _widths != null;
      if (refit) _knownWidths.clear();
      _widths = _widthsFor(_fitterFor(style));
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
                widget.emptyMessage ?? context.l10n.noRows,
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
              left: _gutterWidth(style),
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
                      cursor:
                          _hoverEdge != null ||
                              _hoverGutterEdge ||
                              _drag == _Drag.resize ||
                              _drag == _Drag.gutter
                          ? SystemMouseCursors.resizeColumn
                          : _hoverSort
                          ? SystemMouseCursors.click
                          : MouseCursor.defer,
                      onHover: _handleHover,
                      onExit: (_) {
                        if (_hoverEdge != null ||
                            _hoverGutterEdge ||
                            _hoverSort) {
                          setState(() {
                            _hoverEdge = null;
                            _hoverGutterEdge = false;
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
                          pinnedColumns: widget.pinnedColumns,
                          rowHeaders: widget.rowHeaders,
                          rowHeaderWidth: _gutterWidth(style),
                          rowSorts: widget.rowSorts,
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
    this.pinnedColumns = 0,
    this.rowHeaders,
    this.rowHeaderWidth = 0,
    this.rowSorts,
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
  final int pinnedColumns;
  final List<ColumnSpec>? rowHeaders;
  final double rowHeaderWidth;
  final List<ColumnSort?>? rowSorts;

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
      pinnedColumns: pinnedColumns,
      rowHeaders: rowHeaders,
      rowHeaderWidth: rowHeaderWidth,
      rowSorts: rowSorts,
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
      ..columnSorts = columnSorts
      ..pinnedColumns = pinnedColumns
      ..rowHeaders = rowHeaders
      ..rowHeaderWidth = rowHeaderWidth
      ..rowSorts = rowSorts;
  }
}

/// Puts the picker 2 pixels under the editor, or over it when there is
/// more room there, and moves it left to stay inside the overlay.
class _PickerLayout extends SingleChildLayoutDelegate {
  _PickerLayout(this.editor);

  /// The editor in the overlay's coordinates.
  final Rect editor;

  static const _gap = 2.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = size.height - editor.bottom - _gap;
    final above = editor.top - _gap;
    final top = below >= childSize.height || below >= above
        ? editor.bottom + _gap
        : editor.top - _gap - childSize.height;
    final left = math.min(editor.left, size.width - childSize.width);
    return Offset(math.max(0, left), math.max(0, top));
  }

  @override
  bool shouldRelayout(_PickerLayout oldDelegate) =>
      oldDelegate.editor != editor;
}
