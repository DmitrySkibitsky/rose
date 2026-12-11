import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../core/sorting.dart';
import '../core/table_data.dart';
import '../core/table_edits.dart' show CellChange;
import '../core/temporal.dart';
import '../core/tsv.dart';
import '../l10n/l10n.dart';
import 'column_fitting.dart';
import 'column_layout.dart';
import 'grid_paint_stats.dart';
import 'grid_intents.dart';
import 'grid_selection.dart';
import 'grid_style.dart';
import 'move_flash.dart';
import 'render_data_grid.dart';
import 'text/cap_height.dart';
import 'cell_editor.dart';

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
class const DataGrid({
  super.key,
  required final TableData data,
  final ScrollController? verticalController,
  final ScrollController? horizontalController,
  final GridPaintStats? stats,
  final ValueChanged<GridSelection?>? onSelectionChanged,

  /// Called after Ctrl+C put the selection on the clipboard; tells whether
  /// a large selection was cut.
  final ValueChanged<TsvCopy>? onCopy,

  /// Shift+Enter: show the current cell's value in full.
  final VoidCallback? onOpenValue,

  /// The keys of the grid's commands ([EditCellIntent], select all and
  /// copy), from the app's keymap. Select all and copy also
  /// take the platform's text editing keys.
  final Map<ShortcutActivator, Intent> shortcuts = const {},

  /// Lets the grid's owner focus it, select and edit cells and lay out its
  /// columns.
  final DataGridController? controller,
  final GridTextMode textMode = .atlas,

  /// Cell text size and row height, in logical pixels.
  final double fontSize = 13,

  /// Null is Flutter's default family.
  final String? fontFamily,
  final double rowHeight = 28,

  /// How each cell differs from the database; changed cells are tinted.
  final CellChange Function(int row, int column)? cellChange,

  /// Bumped when [data]'s values change in place, to repaint them.
  final int dataRevision = 0,

  /// Makes cells editable: Enter, F2, a double click or typing opens an
  /// editor over the cell, and Enter or Tab ends it with the new value
  /// (null for a NULL cell left empty).
  final void Function(CellPosition cell, String? value)? onEditCell,

  /// Cells that can be edited; all when null.
  final bool Function(CellPosition cell)? canEditCell,

  /// Date and time cells: their editor opens with a picker under it,
  /// which Escape closes to type the value, and Alt+Down opens again.
  final TemporalKind? Function(CellPosition cell)? temporalKind,

  /// Shown under the header when the data ended without a row; null shows
  /// that there are no rows.
  final String? emptyMessage,

  /// The number shown beside the first row.
  final int firstRowNumber = 1,

  /// How each column is sorted, null for an unsorted one. When set, every
  /// header shows a sort icon at its right end, which [onSort] answers.
  final List<ColumnSort?>? columnSorts,

  /// A click on `column`'s sort icon; `add` when Shift was held, to sort on
  /// the column as well as on the others instead of on it alone.
  final void Function(int column, {required bool add})? onSort,

  /// How many of the first columns stay in place when the grid scrolls
  /// sideways; none when they would leave no room for the others.
  final int pinnedColumns = 0,

  /// A secondary click on `column`'s header, at `position` on the screen.
  final void Function(int column, Offset position)? onColumnMenu,

  /// A secondary click on `cell`, at `position` on the screen, the cell
  /// selected unless the selection holds it; the menu key opens it at the
  /// current cell, unless whole columns are selected.
  final void Function(CellPosition cell, Offset position)? onCellMenu,

  /// A secondary click on `row`'s header in the gutter, at `position` on
  /// the screen: with [rowHeaders], the menu of the result's column the
  /// row shows.
  final void Function(int row, Offset position)? onRowHeaderMenu,

  /// What each column of [data] is across changes of the data: a column
  /// with a key the grid has seen keeps its width, as when it is hidden and
  /// shown again or moved. Without keys, widths stay only while the data
  /// has the same columns.
  final List<Object>? columnKeys,

  /// One per row: the gutter shows each row's name and type instead of its
  /// number, and the columns' headers show their names alone. For [data]
  /// turned on its side, whose rows are the columns of a result.
  final List<ColumnSpec>? rowHeaders,

  /// How each row of [rowHeaders] is sorted, null for an unsorted one. When
  /// set, every row header shows a sort icon at its right end, which
  /// [onRowSort] answers as [onSort] does for a column.
  final List<ColumnSort?>? rowSorts,
  final void Function(int row, {required bool add})? onRowSort,
}) extends StatefulWidget {
  @override
  State<DataGrid> createState() => DataGridState();
}

/// Acts on the [DataGrid] it is given to, once that is built; does nothing
/// before. Its owner keeps it for the grid's whole life.
final class DataGridController() {
  DataGridState? _state;

  /// See [DataGridState.focus].
  void focus() => _state?.focus();

  /// See [DataGridState.select].
  void select(CellPosition cell, {bool keyboard = true}) =>
      _state?.select(cell, keyboard: keyboard);

  /// See [DataGridState.edit].
  void edit(CellPosition cell, {String? typed}) =>
      _state?.edit(cell, typed: typed);

  /// See [DataGridState.flashColumns].
  void flashColumns(Set<int> columns) => _state?.flashColumns(columns);

  /// See [DataGridState.fitToWidth].
  void fitToWidth() => _state?.fitToWidth();

  /// See [DataGridState.resetWidths].
  void resetWidths() => _state?.resetWidths();

  /// See [DataGridState.copySelection].
  void copySelection() => _state?.copySelection();
}

enum _Hover() {
  none,
  edge,
  sort,
}

/// What a pressed mouse button is doing while it moves.
sealed class const _Drag();

/// Extends the selection, keeping a row or column selection whole.
final class const _Selecting(final SelectionKind kind) extends _Drag;

/// Sizes [column]; positions and widths in logical pixels.
final class const _ResizingColumn(
  final int column, {
  required final double startX,
  required final double startWidth,
}) extends _Drag {}

/// Sizes the gutter of row headers; in logical pixels.
final class const _ResizingGutter({
  required final double startX,
  required final double startWidth,
}) extends _Drag {}

class DataGridState()
    extends State<DataGrid>
    with SingleTickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode(debugLabel: 'DataGrid');
  final ValueNotifier<GridSelection?> _selection = ValueNotifier(null);
  final ValueNotifier<ColumnFlash?> _columnFlash = ValueNotifier(null);
  late final _flashing = AnimationController(
    vsync: this,
    duration: MoveFlash.duration,
  )..addListener(_updateFlash);
  Set<int> _flashed = const {};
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

  /// The kinds of the date and time editors the widths were fitted for.
  List<TemporalKind?> _editorKinds = const [];

  _Drag? _drag;

  /// What the pointer is over, for the cursor: a notifier, so that moving
  /// over the grid rebuilds the mouse region only.
  final ValueNotifier<_Hover> _hover = ValueNotifier(_Hover.none);

  /// The cap height of the grid's font, in logical pixels; null until it is
  /// measured.
  double? _capHeight;

  /// The width the user dragged a gutter of row headers to, in logical
  /// pixels; null while it fits the headers.
  double? _gutterSet;
  Duration? _lastGutterEdgeDown;
  ({int column, Duration time})? _lastEdgeDown;
  ({CellPosition cell, Duration time})? _lastCellDown;

  CellPosition? _editing;
  CellEdit? _edit;
  double _editorMinWidth = 0;

  ScrollController get _vertical =>
      widget.verticalController ?? (_ownVertical ??= GlidingScrollController());

  ScrollController get _horizontal =>
      widget.horizontalController ??
      (_ownHorizontal ??= GlidingScrollController());

  RenderDataGrid? get _renderGrid =>
      _viewportKey.currentContext?.findRenderObject() as RenderDataGrid?;

  int get _rowCount => widget.data.rowCount;

  int get _columnCount => widget.data.columns.length;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _selection.addListener(_notifySelection);
    _watchGrowth();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _measureCapHeight();
  }

  void _measureCapHeight() {
    final family = widget.fontFamily;
    final fontSize = widget.fontSize;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    _capHeight = CapHeights.of(family, fontSize, dpr);
    if (_capHeight != null) return;
    unawaited(
      CapHeights.measure(family, fontSize, dpr).then((height) {
        if (height != null &&
            mounted &&
            widget.fontFamily == family &&
            widget.fontSize == fontSize) {
          setState(() => _capHeight = height);
        }
      }),
    );
  }

  @override
  void didUpdateWidget(DataGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller case final old? when old._state == this) {
        old._state = null;
      }
      widget.controller?._state = this;
    }
    if (oldWidget.fontFamily != widget.fontFamily ||
        oldWidget.fontSize != widget.fontSize) {
      _measureCapHeight();
    }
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
    if (widget.controller?._state == this) widget.controller!._state = null;
    unawaited(_growth?.cancel());
    _selection.dispose();
    _hover.dispose();
    _flashing.dispose();
    _columnFlash.dispose();
    _focusNode.dispose();
    _edit?.dispose();
    _ownVertical?.dispose();
    _ownHorizontal?.dispose();
    super.dispose();
  }

  /// Rebuilds when a growing table gains rows, so the scroll range follows.
  void _watchGrowth() {
    unawaited(_growth?.cancel());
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
  List<double> _widthsFor(GridStyle style) {
    final keys = _keys;
    if (keys == null || !keys.any(_knownWidths.containsKey)) {
      _knownWidths.clear();
      final widths = _fitAll(style);
      _remember(widths);
      return widths;
    }
    final widths = [
      for (var c = 0; c < keys.length; c++)
        _knownWidths[keys[c]] ?? _fit(style, c),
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

  /// Flashes [columns] (indexes of [DataGrid.data]) to show where they
  /// moved.
  void flashColumns(Set<int> columns) {
    if (columns.isEmpty) return;
    _flashed = columns;
    _flashing.forward(from: 0);
  }

  void _updateFlash() => _columnFlash.value = _flashing.isAnimating
      ? (columns: _flashed, strength: MoveFlash.strength(_flashing.value))
      : null;

  /// Fits every column to its content, as when the data arrived.
  void resetWidths() {
    final render = _renderGrid;
    if (render == null) return;
    _applyWidths(_fitAll(render.style));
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
    if (_fitter case final fitter?
        when _fitterStyle == style &&
            fitter.sortIcons == sortIcons &&
            fitter.types == types) {
      return fitter;
    }
    _fitterStyle = style;
    return _fitter = ColumnFitter(style, sortIcons: sortIcons, types: types);
  }

  List<double> _fitAll(GridStyle style) => [
    for (var c = 0; c < _columnCount; c++) _fit(style, c),
  ];

  /// [column]'s width for its header and rows `[firstRow, firstRow +
  /// rowCount)`, and no narrower than the editor of a date or time column
  /// needs for them: the editor adds its frame and the picker's icon to
  /// the value where the cell has only its padding.
  double _fit(
    GridStyle style,
    int column, {
    int firstRow = 0,
    int rowCount = ColumnFitter.sampleRows,
  }) {
    final width = _fitterFor(style)
        .fit(widget.data, column, firstRow: firstRow, rowCount: rowCount);
    final kind = widget.onEditCell == null
        ? null
        : widget.temporalKind?.call((row: 0, column: column));
    if (kind == null) return width;
    final chrome = CellEditor.widthFor(
      '',
      kind,
      _editorTextStyle(style),
      _editorInset(style),
    );
    return math.max(width, width - 2 * style.cellPadding + chrome);
  }

  List<TemporalKind?> _currentEditorKinds() => [
    for (var c = 0; c < _columnCount; c++)
      widget.onEditCell == null
          ? null
          : widget.temporalKind?.call((row: 0, column: c)),
  ];

  /// Widens the columns that turned out to hold dates or times after their
  /// widths were fitted (a table's definition can arrive after its rows),
  /// as far as their editor needs; no column gets narrower.
  void _widenForEditors(GridStyle style) {
    final widths = _widths!;
    final kinds = _currentEditorKinds();
    if (kinds.length != widths.length || _editorKinds.length != widths.length) {
      return;
    }
    var changed = false;
    for (var c = 0; c < kinds.length; c++) {
      if (kinds[c] == null || kinds[c] == _editorKinds[c]) continue;
      final width = _fit(style, c);
      if (width > widths[c]) {
        widths[c] = width;
        changed = true;
      }
    }
    if (!changed) return;
    _layout = ColumnLayout(widths);
    _remember(widths);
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
    final visible = render.visibleRows;
    final width = math.max(
      _fit(render.style, column),
      _fit(
        render.style,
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
        _drag = _ResizingGutter(
          startX: event.localPosition.dx,
          startWidth: render.gutterWidth,
        );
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
        _drag = _ResizingColumn(
          column,
          startX: event.localPosition.dx,
          startWidth: _layout.widthOf(column),
        );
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
        _drag = const _Selecting(.cells);
      case RowHeaderHit(:final row):
        final column = current?.focus.column ?? 0;
        _selection.value = GridSelection(
          anchor: shift && current != null
              ? current.anchor
              : (row: row, column: column),
          focus: (row: row, column: column),
          kind: .rows,
        );
        _drag = const _Selecting(.rows);
      case ColumnHeaderHit(:final column):
        final row = current?.focus.row ?? 0;
        _selection.value = GridSelection(
          anchor: shift && current != null
              ? current.anchor
              : (row: row, column: column),
          focus: (row: row, column: column),
          kind: .columns,
        );
        _drag = const _Selecting(.columns);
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
      case CellHit(:final cell):
        if (widget.onCellMenu case final menu?) {
          final selected =
              _selection.value?.contains(
                cell,
                rowCount: _rowCount,
                columnCount: _columnCount,
              ) ??
              false;
          if (!selected) {
            _selection.value = GridSelection.cell(cell);
          }
          menu(cell, event.position);
        }
      case _:
        break;
    }
  }

  void _selectRowFor(int row) {
    final current = _selection.value;
    final rows = current?.rowRange(_rowCount);
    if (current != null &&
        current.kind == .rows &&
        rows != null &&
        row >= rows.first &&
        row <= rows.last) {
      return;
    }
    final column = current?.focus.column ?? 0;
    _selection.value = GridSelection(
      anchor: (row: row, column: column),
      focus: (row: row, column: column),
      kind: .rows,
    );
  }

  void _selectColumnFor(int column) {
    final current = _selection.value;
    final columns = current?.columnRange(_columnCount);
    if (current == null ||
        current.kind != .columns ||
        columns == null ||
        column < columns.first ||
        column > columns.last) {
      final row = current?.focus.row ?? 0;
      _selection.value = GridSelection(
        anchor: (row: row, column: column),
        focus: (row: row, column: column),
        kind: .columns,
      );
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    switch (_drag) {
      case null:
        return;
      case _ResizingGutter(:final startX, :final startWidth):
        final room = (_renderGrid?.size.width ?? 0) - ColumnFitter.minWidth;
        final width = (startWidth + event.localPosition.dx - startX)
            .roundToDouble()
            .clamp(ColumnFitter.minWidth, math.max(ColumnFitter.minWidth, room))
            .toDouble();
        if (width != _gutterSet) setState(() => _gutterSet = width);
      case _ResizingColumn(:final column, :final startX, :final startWidth):
        final width = (startWidth + event.localPosition.dx - startX)
            .roundToDouble()
            .clamp(ColumnFitter.minWidth, double.infinity);
        _setWidth(column, width);
      case _Selecting(:final kind):
        final current = _selection.value;
        final cell = _renderGrid?.cellNear(event.localPosition);
        if (current == null || cell == null) return;
        // Keep the dimension a row or column selection does not vary in.
        final focus = switch (kind) {
          .rows => (row: cell.row, column: current.focus.column),
          .columns => (row: current.focus.row, column: cell.column),
          .cells || .all => cell,
        };
        if (focus == current.focus) return;
        _selection.value = current.extendTo(focus);
        _ensureVisible(focus);
    }
  }

  void _endDrag(PointerEvent event) {
    final wasResizing = _isResizing;
    _drag = null;
    if (wasResizing) setState(() {});
  }

  bool get _isResizing => switch (_drag) {
    _ResizingColumn() || _ResizingGutter() => true,
    _Selecting() || null => false,
  };

  void _handleHover(PointerHoverEvent event) {
    final hit = _renderGrid?.hitAt(event.localPosition);
    _hover.value = switch (hit) {
      ColumnEdgeHit() || GutterEdgeHit() => _Hover.edge,
      ColumnSortHit() || RowSortHit() => _Hover.sort,
      _ => _Hover.none,
    };
  }

  // ---------------------------------------------------------------------------
  // Keyboard

  String? _describe(BuildContext context, CellPosition? cell) {
    if (cell == null || cell.row >= _rowCount || cell.column >= _columnCount) {
      return null;
    }
    final data = widget.data;
    return context.l10n.gridCellSemantics(
      widget.firstRowNumber + cell.row,
      data.columns[cell.column].name,
      data.isNull(cell.row, cell.column)
          ? 'NULL'
          : data.format(cell.row, cell.column),
    );
  }

  void _whenRows(VoidCallback action) {
    if (_rowCount > 0 && _columnCount > 0) action();
  }

  /// Opens the current cell's menu under it, or its column's when whole
  /// columns are selected or there is no cell menu.
  void _showMenu() {
    final menu = widget.onCellMenu;
    final render = _renderGrid;
    final selection = _selection.value;
    if (menu == null ||
        render == null ||
        selection == null ||
        selection.kind == .columns ||
        _rowCount == 0) {
      _showColumnMenu();
      return;
    }
    final cell = selection.focus;
    _ensureVisible(cell);
    final pinned = cell.column < render.pinnedCount;
    final left =
        render.gutterWidth +
        _layout.startOf(cell.column) -
        (pinned ? 0 : render.horizontalOffset.pixels);
    final top =
        render.style.headerHeight +
        (cell.row + 1) * render.style.rowHeight -
        render.verticalOffset.pixels;
    menu(cell, render.localToGlobal(Offset(left, top)));
  }

  /// Opens the focused column's menu under its header, where a secondary
  /// click on the header would.
  void _showColumnMenu() {
    final menu = widget.onColumnMenu;
    final render = _renderGrid;
    final column = _selection.value?.focus.column;
    if (menu == null || render == null || column == null) return;
    _selectColumnFor(column);
    _ensureVisible((row: _selection.value!.focus.row, column: column));
    final layout = render.columnLayout;
    final left =
        render.gutterWidth +
        layout.startOf(column) -
        (column < render.pinnedColumns ? 0 : render.horizontalOffset.pixels);
    menu(column, render.localToGlobal(Offset(left, render.style.headerHeight)));
  }

  void _selectAll() {
    if (_rowCount == 0 || _columnCount == 0) return;
    final focus = _selection.value?.focus ?? (row: 0, column: 0);
    _selection.value = GridSelection(
      anchor: (row: 0, column: 0),
      focus: focus,
      kind: .all,
    );
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return .ignored;
    }
    final rows = _rowCount;
    final columns = _columnCount;
    if (rows == 0 || columns == 0) return .ignored;

    final keyboard = HardwareKeyboard.instance;
    final primary = keyboard.isPrimaryPressed;
    final shift = keyboard.isShiftPressed;
    final key = event.logicalKey;

    // Commands (select all, copy, editing with F2) come as intents from the
    // shortcuts above. Enter and typing edit like a spreadsheet's, and
    // Shift+Enter shows the value: Shift with a key that types is no
    // shortcut the keymap takes.
    if (shift &&
        key == LogicalKeyboardKey.enter &&
        widget.onOpenValue != null) {
      widget.onOpenValue!();
      return .handled;
    }
    if (widget.onEditCell != null &&
        !keyboard.isControlPressed &&
        !primary &&
        !keyboard.isAltPressed) {
      final cell = _selection.value?.focus;
      final character = event.character;
      if (cell != null && !shift && key == LogicalKeyboardKey.enter) {
        edit(cell);
        return .handled;
      }
      if (cell != null &&
          character != null &&
          character.isNotEmpty &&
          character.codeUnitAt(0) >= 0x20 &&
          character.codeUnitAt(0) != 0x7F &&
          !keyboard.isMetaPressed) {
        edit(cell, typed: character);
        return .handled;
      }
    }

    final mac = usesMacKeyboard && primary;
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
      // A Mac's keyboard has no Home and End: Command+arrow goes there.
      LogicalKeyboardKey.arrowDown when mac => (rows - 1, focus.column),
      LogicalKeyboardKey.arrowUp when mac => (0, focus.column),
      LogicalKeyboardKey.arrowRight when mac => (focus.row, columns - 1),
      LogicalKeyboardKey.arrowLeft when mac => (focus.row, 0),
      LogicalKeyboardKey.arrowDown => (focus.row + 1, focus.column),
      LogicalKeyboardKey.arrowUp => (focus.row - 1, focus.column),
      LogicalKeyboardKey.arrowRight => (focus.row, focus.column + 1),
      LogicalKeyboardKey.arrowLeft => (focus.row, focus.column - 1),
      LogicalKeyboardKey.pageDown => (focus.row + page, focus.column),
      LogicalKeyboardKey.pageUp => (focus.row - page, focus.column),
      LogicalKeyboardKey.home => primary ? (0, focus.column) : (focus.row, 0),
      LogicalKeyboardKey.end =>
        primary ? (rows - 1, focus.column) : (focus.row, columns - 1),
      _ => null,
    };
    if (next == null) return .ignored;

    final cell = (
      row: next.$1.clamp(0, rows - 1),
      column: next.$2.clamp(0, columns - 1),
    );
    _selection.value = shift && current != null
        ? current.extendTo(cell)
        : GridSelection.cell(cell);
    _ensureVisible(cell);
    return .handled;
  }

  /// Puts the selected cells on the clipboard as TSV, as the copy command
  /// does.
  void copySelection() => _whenRows(_copySelection);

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
    unawaited(Clipboard.setData(ClipboardData(text: copy.text)));
    widget.onCopy?.call(copy);
  }

  // ---------------------------------------------------------------------------
  // Editing

  /// Takes the keyboard. Without a current cell, the first one in view
  /// becomes current, so that it shows where the keyboard is.
  void focus() {
    _focusNode.requestFocus();
    final render = _renderGrid;
    if (_selection.value != null ||
        render == null ||
        _rowCount == 0 ||
        _columnCount == 0) {
      return;
    }
    _selection.value = GridSelection.cell((
      row: render.visibleRows.first.clamp(0, _rowCount - 1),
      column: render.firstVisibleColumn.clamp(0, _columnCount - 1),
    ));
  }

  /// Selects [cell] and scrolls it into view; takes the keyboard unless
  /// [keyboard] is false, when the caller edits the cell elsewhere.
  void select(CellPosition cell, {bool keyboard = true}) {
    _selection.value = GridSelection.cell(cell);
    _ensureVisible(cell);
    if (keyboard) _focusNode.requestFocus();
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
    final edit = CellEdit.of(
      widget.data,
      cell,
      typed: typed,
      kind: widget.temporalKind?.call(cell),
    );
    _edit?.dispose();
    _edit = edit;
    final gridStyle = _renderGrid?.style;
    _editorMinWidth = gridStyle == null
        ? 0
        : CellEditor.widthFor(
            edit.text.text,
            edit.kind,
            _editorTextStyle(gridStyle),
            _editorInset(gridStyle),
          );
    setState(() => _editing = cell);
  }

  void _finishEdit({required bool commit, bool refocus = true}) {
    final cell = _editing;
    final edit = _edit;
    if (cell == null || edit == null) return;
    setState(() => _editing = null);
    if (commit) widget.onEditCell?.call(cell, edit.value);
    if (refocus) _focusNode.requestFocus();
  }

  void _editEnded(CellPosition cell, CellEditEnd end) {
    if (_editing != cell) return;
    _finishEdit(commit: end.commits, refocus: end != .left);
    if (end case .next || .previous) {
      select((
        row: cell.row,
        column: (cell.column + (end == .previous ? -1 : 1)).clamp(
          0,
          _columnCount - 1,
        ),
      ));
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
        child: CellEditor(
          key: ObjectKey(_edit),
          edit: _edit!,
          style: style,
          textStyle: _editorTextStyle(style),
          textInset: _editorInset(style),
          textTop: _editorTextTop(style),
          onEnd: (end) => _editEnded(cell, end),
        ),
      );
    },
  );

  /// The value starts inside the editor's frame where the cell's text does.
  double _editorInset(GridStyle style) => style.cellPadding - CellEditor.frame;

  /// From the editor's top to its line of text: where the cell's line is.
  /// Kept for the style: the editor rebuilds on every scroll step.
  double _editorTextTop(GridStyle style) {
    if (_textTop case (final cached, final top) when cached == style) {
      return top;
    }
    final painter = TextPainter(
      text: TextSpan(text: 'Hg', style: _editorTextStyle(style)),
      textDirection: .ltr,
    )..layout();
    final top = style.lineTop(
      painter.height,
      painter.computeDistanceToActualBaseline(.alphabetic),
    );
    painter.dispose();
    _textTop = (style, top);
    return top;
  }

  (GridStyle, double)? _textTop;

  /// The cell's text as the grid draws it, so that the value does not move
  /// when the editor opens: nothing from the theme (its line height would
  /// move the baseline, its letter spacing widen the value) and tabular
  /// figures, as in the cells.
  TextStyle _editorTextStyle(GridStyle style) => TextStyle(
    inherit: false,
    color: style.text,
    fontSize: style.fontSize,
    fontFamily: style.fontFamily,
    fontFeatures: const [FontFeature.tabularFigures()],
    textBaseline: .alphabetic,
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
      capHeight: _capHeight,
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
      _widths = _widthsFor(style);
      _layout = ColumnLayout(_widths!);
    } else {
      _widenForEditors(style);
    }
    _editorKinds = _currentEditorKinds();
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
                textAlign: .center,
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
    return Shortcuts(
      shortcuts: widget.shortcuts,
      child: Actions(
        actions: {
          SelectAllTextIntent: CallbackAction<SelectAllTextIntent>(
            onInvoke: (_) => _whenRows(_selectAll),
          ),
          CopySelectionTextIntent: CallbackAction<CopySelectionTextIntent>(
            onInvoke: (_) => _whenRows(_copySelection),
          ),
          EditCellIntent: CallbackAction<EditCellIntent>(
            onInvoke: (_) {
              final cell = _selection.value?.focus;
              if (cell != null && widget.onEditCell != null) edit(cell);
              return null;
            },
          ),
          ShowContextMenuIntent: CallbackAction<ShowContextMenuIntent>(
            onInvoke: (_) => _showMenu(),
          ),
        },
        child: ValueListenableBuilder(
          valueListenable: _selection,
          // The grid paints its text: a screen reader learns of it here.
          builder: (context, selection, child) => Semantics(
            container: true,
            label: context.l10n.gridSemanticsLabel(_rowCount, _columnCount),
            value: _describe(context, selection?.focus),
            child: child,
          ),
          child: Focus(
            focusNode: _focusNode,
            onKeyEvent: _handleKey,
            // The current cell's frame shows whether the grid has the
            // keyboard.
            onFocusChange: (_) => setState(() {}),
            child: ScrollConfiguration(
              // Scrollbars are added explicitly below, one per axis.
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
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
                  notificationPredicate: (n) => n.metrics.axis == .vertical,
                  child: Scrollbar(
                    controller: _horizontal,
                    thumbVisibility: true,
                    notificationPredicate: (n) => n.metrics.axis == .horizontal,
                    child: MediaQuery(
                      data: media,
                      child: TwoDimensionalScrollable(
                        verticalDetails: ScrollableDetails.vertical(
                          controller: _vertical,
                        ),
                        horizontalDetails: ScrollableDetails.horizontal(
                          controller: _horizontal,
                        ),
                        diagonalDragBehavior: .free,
                        viewportBuilder:
                            (context, verticalOffset, horizontalOffset) {
                              return ValueListenableBuilder(
                                valueListenable: _hover,
                                builder: (context, hover, child) => MouseRegion(
                                  cursor: hover == _Hover.edge || _isResizing
                                      ? SystemMouseCursors.resizeColumn
                                      : hover == _Hover.sort
                                      ? SystemMouseCursors.click
                                      : MouseCursor.defer,
                                  onHover: _handleHover,
                                  onExit: (_) => _hover.value = _Hover.none,
                                  child: child,
                                ),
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
                                    columnFlash: _columnFlash,
                                    devicePixelRatio:
                                        MediaQuery.devicePixelRatioOf(context),
                                    textMode: widget.textMode,
                                    stats: widget.stats,
                                    cellChange: widget.cellChange,
                                    dataRevision: widget.dataRevision,
                                    columnSorts: widget.columnSorts,
                                    pinnedColumns: widget.pinnedColumns,
                                    rowHeaders: widget.rowHeaders,
                                    rowHeaderWidth: _gutterWidth(style),
                                    rowSorts: widget.rowSorts,
                                    focused: _focusNode.hasFocus,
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
          ),
        ),
      ),
    );
  }
}

class const _DataGridViewport({
  super.key,
  required final TableData data,
  required final int rowCount,
  required final int firstRowNumber,
  required final ColumnLayout layout,
  required final GridStyle style,
  required final ViewportOffset verticalOffset,
  required final ViewportOffset horizontalOffset,
  required final ValueNotifier<GridSelection?> selection,
  required final ValueNotifier<ColumnFlash?> columnFlash,
  required final double devicePixelRatio,
  required final GridTextMode textMode,
  final GridPaintStats? stats,
  final CellChange Function(int row, int column)? cellChange,
  final int dataRevision = 0,
  final List<ColumnSort?>? columnSorts,
  final int pinnedColumns = 0,
  final List<ColumnSpec>? rowHeaders,
  final double rowHeaderWidth = 0,
  final List<ColumnSort?>? rowSorts,
  final bool focused = true,
}) extends LeafRenderObjectWidget {
  @override
  RenderDataGrid createRenderObject(BuildContext context) {
    return RenderDataGrid(
        data: data,
        columnLayout: layout,
        style: style,
        verticalOffset: verticalOffset,
        horizontalOffset: horizontalOffset,
        selection: selection,
        columnFlash: columnFlash,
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
      )
      ..dataRevision = dataRevision
      ..focused = focused;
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
      ..columnFlash = columnFlash
      ..devicePixelRatio = devicePixelRatio
      ..textMode = textMode
      ..stats = stats
      ..cellChange = cellChange
      ..dataRevision = dataRevision
      ..columnSorts = columnSorts
      ..pinnedColumns = pinnedColumns
      ..rowHeaders = rowHeaders
      ..rowHeaderWidth = rowHeaderWidth
      ..rowSorts = rowSorts
      ..focused = focused;
  }
}
