import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/gliding_scroll.dart';
import 'package:rose_ui/panel.dart';

import '../../core/column_view.dart';
import '../../core/first_rows.dart';
import '../../core/order_by.dart';
import '../../core/table_data.dart';
import '../../core/transposed_table.dart';
import '../../drivers/database_connection.dart';
import '../../grid/cell_editor.dart';
import '../../grid/data_grid.dart';
import '../../grid/grid_style.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/pane_sizes.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../state/table_editor.dart';
import '../results/result_side_panel.dart';

/// What a table tab's toolbar asks of the result panel under it.
abstract interface class ResultPanelControls {
  void addRow();
  void deleteSelectedRows();
  bool get showValue;
  void toggleValue();

  /// The rows show as columns and the columns as rows.
  bool get transposed;
  void toggleTransposed();

  /// Gives the keyboard to the grid.
  void focusGrid();
}

/// The result of a tab's last query: a status line, then the grid (with
/// the value panel) or the error.
class ResultPanel extends ConsumerStatefulWidget {
  const ResultPanel({
    super.key,
    required this.tabId,
    required this.toolbar,
    this.sql,
    this.editor,
    this.onSort,
    this.filter,
    this.window,
    this.onModifyColumn,
  });

  final String tabId;

  /// The controls over the grid.
  final Widget Function(ResultPanelControls controls) toolbar;

  /// Makes the rows editable: a table tab's pending changes.
  final TableEditorKey? editor;

  /// The executed text, to show an error's line and column.
  final String Function()? sql;

  /// Sorts on a column from its header's sort icon: the icons show how the
  /// applied ORDER BY ([filter], or the tab's) sorts each column. A
  /// `direction` comes from the header's menu; without one the icon's next
  /// direction applies.
  final void Function(
    String column, {
    required bool add,
    SortDirection? direction,
  })?
  onSort;

  /// The applied WHERE and ORDER BY when they are not the tab's
  /// [QueryTabState.filter]: a console keeps its own.
  final TableFilter? filter;

  /// Shows only these rows of the result, numbered from their place in
  /// it ([RowWindow]): a console's page.
  final ({int offset, int? size})? window;

  /// Opens the structure of the table the rows come from at `column`;
  /// null when they come from no table whose structure can change.
  final void Function(String column)? onModifyColumn;

  @override
  ConsumerState<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends ConsumerState<ResultPanel>
    implements ResultPanelControls {
  GridSelection? _selection;
  bool _showValue = false;
  SidePanelTab _sideTab = SidePanelTab.record;
  final GlobalKey<DataGridState> _grid = GlobalKey();
  final ScrollController _vertical = GlidingScrollController();

  @override
  void didUpdateWidget(ResultPanel old) {
    super.didUpdateWidget(old);
    // Another page starts at its top.
    if (old.window?.offset != widget.window?.offset && _vertical.hasClients) {
      _vertical.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _vertical.dispose();
    super.dispose();
  }

  RowWindow? _rows;

  @override
  bool transposed = false;
  TransposedTable? _transposedView;

  /// What the grid shows: the result's rows in the window, its columns
  /// arranged, turned on their side when [transposed].
  TableData? _shown;

  /// [transposed] and there are rows to turn: without any, the grid shows
  /// the columns and that there are no rows.
  bool _turned = false;

  /// Which columns the grid shows, set from a header's menu; kept while
  /// the result has the same columns.
  ColumnArrangement _arrangement = ColumnArrangement.none;
  List<String>? _arrangedNames;
  ColumnView? _view;

  /// Bumped when the result's columns change: a column of another result
  /// does not take the width of the one at its place.
  int _columnsGeneration = 0;

  /// The result's column each column of the grid shows; null while the
  /// grid shows them all in order.
  List<int>? _toResult;

  int _resultColumn(int column) => _toResult?[column] ?? column;

  /// The cell of the arranged rows that the grid's [cell] shows.
  CellPosition _unturned(CellPosition cell) =>
      _turned ? (row: cell.column, column: cell.row) : cell;

  /// [table] turned on its side, the same object while it has the same
  /// rows: the grid keeps its widths and selection for it.
  TableData _turn(TableData table, int firstRowNumber) {
    final view = _transposedView;
    if (view != null &&
        identical(view.base, table) &&
        view.columns.length == table.rowCount &&
        view.firstRowNumber == firstRowNumber) {
      return view;
    }
    return _transposedView = TransposedTable(
      table,
      firstRowNumber: firstRowNumber,
    );
  }

  /// [table] as [_arrangement] shows it, the same object while both stay.
  TableData _arranged(TableData table) {
    final names = [for (final c in table.columns) c.name];
    if (!listEquals(names, _arrangedNames)) {
      _arrangedNames = names;
      _arrangement = ColumnArrangement.none;
      _columnsGeneration++;
    }
    if (_arrangement.isEmpty) {
      _toResult = null;
      return table;
    }
    final order = _arrangement.order(names.length);
    var view = _view;
    if (view == null ||
        !identical(view.base, table) ||
        !listEquals(view.columnsOfBase, order)) {
      view = _view = ColumnView(table, order);
    }
    _toResult = view.columnsOfBase;
    return view;
  }

  /// The menu of [shown]'s [column]: from its header, or from its row's
  /// header in the gutter when turned, where the grid pins no rows.
  Future<void> _columnMenu(TableData shown, int column, Offset at) async {
    final result = _resultColumn(column);
    final arrangement = _arrangement;
    final pinned = arrangement.isPinned(result);
    await _menu(shown, column, at, [
      _ColumnAction.copyName,
      if (!_turned) ...[
        pinned ? _ColumnAction.unpin : _ColumnAction.pin,
        _ColumnAction.pinUpTo,
        if (arrangement.pinned.isNotEmpty) _ColumnAction.unpinAll,
      ],
      _ColumnAction.hide,
      _ColumnAction.hideOthers,
      if (arrangement.hidden.isNotEmpty) _ColumnAction.showAll,
      _ColumnAction.fitToWindow,
      _ColumnAction.resetWidths,
      if (widget.onSort != null) ...[
        _ColumnAction.sortAscending,
        _ColumnAction.sortDescending,
      ],
      if (widget.onModifyColumn != null) _ColumnAction.modifyColumn,
    ]);
  }

  /// The menu of a turned grid's column, a row of the result: its widths.
  Future<void> _recordMenu(TableData shown, int column, Offset at) => _menu(
    shown,
    column,
    at,
    const [_ColumnAction.fitToWindow, _ColumnAction.resetWidths],
  );

  Future<void> _menu(
    TableData shown,
    int column,
    Offset at,
    List<_ColumnAction> actions,
  ) async {
    final l = context.l10n;
    final result = _resultColumn(column);
    final arrangement = _arrangement;
    final count = shown.columns.length;
    final choice = await showChoiceMenu<_ColumnAction>(
      context,
      position: at,
      choices: [
        for (final action in actions)
          Choice(
            action,
            action.label(l),
            leading: Icon(
              action.icon,
              size: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            startsGroup: action.startsGroup,
            alsoMatches: action.label(englishStrings),
            enabled: switch (action) {
              _ColumnAction.hide || _ColumnAction.hideOthers => count > 1,
              _ => true,
            },
          ),
      ],
    );
    if (!mounted || choice == null) return;
    final name = shown.columns[column].name;
    final resultCount = _arrangedNames?.length ?? count;
    void arrange(ColumnArrangement next) => setState(() => _arrangement = next);
    // Pinning moves columns: they flash where they went, once the grid
    // shows them there.
    void pinning(ColumnArrangement next, Iterable<int> moved) {
      arrange(next);
      final order = next.order(resultCount);
      final shownAt = {for (final c in moved) order.indexOf(c)}..remove(-1);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _grid.currentState?.flashColumns(shownAt),
      );
    }

    switch (choice.value) {
      case _ColumnAction.copyName:
        await Clipboard.setData(ClipboardData(text: name));
      case _ColumnAction.pin:
        pinning(arrangement.pin(result), [result]);
      case _ColumnAction.unpin:
        pinning(arrangement.unpin(result), [result]);
      case _ColumnAction.pinUpTo:
        final next = arrangement.pinUpTo(
          arrangement.order(resultCount),
          column,
        );
        pinning(next, next.pinned.where((c) => !arrangement.isPinned(c)));
      case _ColumnAction.unpinAll:
        pinning(arrangement.unpinAll(), arrangement.pinned);
      case _ColumnAction.hide:
        arrange(arrangement.hide(result));
      case _ColumnAction.hideOthers:
        arrange(arrangement.hideAllBut(result, resultCount));
      case _ColumnAction.showAll:
        arrange(arrangement.showAll());
      case _ColumnAction.fitToWindow:
        _grid.currentState?.fitToWidth();
      case _ColumnAction.resetWidths:
        _grid.currentState?.resetWidths();
      case _ColumnAction.sortAscending:
        widget.onSort?.call(
          name,
          add: false,
          direction: SortDirection.ascending,
        );
      case _ColumnAction.sortDescending:
        widget.onSort?.call(
          name,
          add: false,
          direction: SortDirection.descending,
        );
      case _ColumnAction.modifyColumn:
        widget.onModifyColumn?.call(name);
    }
  }

  /// [table]'s rows in [ResultPanel.window], the same object while they
  /// stay: the grid keeps its column widths and selection for it.
  TableData _windowed(TableData table) {
    final window = widget.window;
    if (window == null || table is! GrowingTableData) return table;
    final rows = _rows;
    if (rows != null &&
        identical(rows.base, table) &&
        rows.offset == window.offset &&
        rows.size == window.size) {
      return rows;
    }
    return _rows = RowWindow(table, window.offset, window.size);
  }

  TableEditorNotifier? get _editor {
    final key = widget.editor;
    return key == null ? null : ref.read(tableEditorProvider(key).notifier);
  }

  @override
  void focusGrid() => _grid.currentState?.focus();

  @override
  bool get showValue => _showValue;

  @override
  void toggleValue() => setState(() => _showValue = !_showValue);

  /// Shows the current cell's value, or hides the panel showing it.
  void _openValue() => setState(() {
    final shown = _showValue && _sideTab == SidePanelTab.value;
    _showValue = !shown;
    _sideTab = SidePanelTab.value;
  });

  /// Goes to [column] of the result in the focused row; the grid takes
  /// the keyboard when [keyboard].
  void _selectColumn(int column, {required bool keyboard}) {
    final row = _selection?.focus;
    if (row == null) return;
    final at = _unturned(row);
    _grid.currentState?.select(
      _unturned((row: at.row, column: column)),
      keyboard: keyboard,
    );
  }

  /// How the result's cells are edited, in its coordinates (the arranged
  /// columns, not turned): the grid and the record's fields both edit by
  /// these rules.
  CellEditing? _cellEditing(TableEditorState? editing) {
    final editor = _editor;
    if (editor == null || editing == null || !editing.canEdit) return null;
    return CellEditing(
      setValue: (cell, value) =>
          editor.setValue(cell.row, _resultColumn(cell.column), value),
      canEdit: (cell) => editor.canEditColumn(_resultColumn(cell.column)),
      temporalKind: (cell) => editor.temporalKind(_resultColumn(cell.column)),
    );
  }

  @override
  void toggleTransposed() => setState(() => transposed = !transposed);

  void _showCopied(TsvCopy copy) {
    final size = '${copy.rows} × ${copy.columns}';
    showAlert(
      ScaffoldMessenger.of(context),
      copy.truncated ? AlertKind.warning : AlertKind.info,
      copy.truncated
          ? context.l10n.copiedTruncated(size, copy.requestedRows)
          : context.l10n.copiedCells(size),
    );
  }

  /// Rows of the result under the selection, or none without one: its
  /// columns when turned.
  Iterable<int> _selectedRows(int rowCount) {
    final selection = _selection;
    if (selection == null || rowCount == 0) return const [];
    final rows = _turned
        ? selection.columnRange(rowCount)
        : selection.rowRange(rowCount);
    return [for (var r = rows.first; r <= rows.last; r++) r];
  }

  @override
  void addRow() {
    final row = _editor?.addRow();
    if (row == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _grid.currentState?.edit(
        _turned ? (row: 0, column: row) : (row: row, column: 0),
      ),
    );
  }

  @override
  void deleteSelectedRows() {
    final key = widget.editor;
    if (key == null) return;
    final rows = ref.read(tableEditorProvider(key)).table?.rowCount ?? 0;
    _editor?.toggleDeleted(_selectedRows(rows));
  }

  void _setNull() {
    final shown = _shown;
    final selection = _selection;
    if (shown == null || selection == null || shown.rowCount == 0) return;
    final rows = selection.rowRange(shown.rowCount);
    final columns = selection.columnRange(shown.columns.length);
    for (var r = rows.first; r <= rows.last; r++) {
      for (var c = columns.first; c <= columns.last; c++) {
        final cell = _unturned((row: r, column: c));
        _editor?.setValue(cell.row, _resultColumn(cell.column), null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(queryTabProvider(widget.tabId));
    // Another page starts at its top; a reload of the same page stays put.
    ref.listen(queryTabProvider(widget.tabId).select((s) => s.page?.offset), (
      _,
      _,
    ) {
      if (_vertical.hasClients) _vertical.jumpTo(0);
    });
    final key = widget.editor;
    final editing = key == null ? null : ref.watch(tableEditorProvider(key));
    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.toolbar(this),
        const Divider(height: 1),
        Expanded(
          child: WindowEdge(
            atTop: false,
            child: _body(context, state, editing),
          ),
        ),
      ],
    );
    if (editing == null) return panel;
    return Shortcuts(
      shortcuts: ref.watch(keymapProvider).shortcutsOf(DbScope.tableEditing),
      child: Actions(
        actions: {
          AddRowIntent: CallbackAction<AddRowIntent>(onInvoke: (_) => addRow()),
          DeleteRowsIntent: CallbackAction<DeleteRowsIntent>(
            onInvoke: (_) => deleteSelectedRows(),
          ),
          SetNullIntent: CallbackAction<SetNullIntent>(
            onInvoke: (_) => _setNull(),
          ),
          RevertChangesIntent: CallbackAction<RevertChangesIntent>(
            onInvoke: (_) => _editor?.revert(),
          ),
        },
        child: panel,
      ),
    );
  }

  Widget _body(
    BuildContext context,
    QueryTabState state,
    TableEditorState? editing,
  ) {
    final error = state.error;
    if (error != null) {
      return _ErrorPanel(error: error, sql: widget.sql?.call() ?? '');
    }
    final filter = widget.filter ?? state.filter;
    final fontSize = ref.watch(dbSettingsProvider.select((s) => s.fontSize));
    final edited = editing?.table;
    final table = switch (edited ?? state.table) {
      final table? => _arranged(_windowed(table)),
      null => null,
    };
    final l = context.l10n;
    if (table == null) {
      if (state.openError case final openError? when !state.opening) {
        return GlidingScroll(
          builder: (context, scroll) => SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.all(Panel.inset + 4),
            child: Alert(
              kind: AlertKind.error,
              message: l.cannotOpen(state.profile?.name ?? '', openError),
            ),
          ),
        );
      }
      final message = state.opening
          ? l.connecting
          : state.isRunning
          ? l.running
          : (state.finished?.affectedRows ?? 0) > 0
          ? l.rowsAffected(
              state.finished!.affectedRows,
              groupDigits(state.finished!.affectedRows),
            )
          : state.finished != null
          ? l.noResultSet
          : switch (ref.watch(keymapProvider).primary(DbCommand.runQuery)) {
              final combo? => l.runQueryHint(combo.label),
              null => l.runQueryHintNoShortcut,
            };
      return Center(
        child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    final firstRowNumber =
        (widget.window?.offset ?? state.page?.offset ?? 0) + 1;
    final turned = _turned = transposed && table.rowCount > 0;
    final shown = _shown = turned ? _turn(table, firstRowNumber) : table;
    final focus = _selection?.focus;
    final cells = _cellEditing(editing);
    final CellChange Function(CellPosition)? change = switch (edited) {
      final edited? => (cell) => edited.changeAt(
        cell.row,
        _resultColumn(cell.column),
      ),
      null => null,
    };
    final grid = DataGrid(
      shortcuts: ref.watch(keymapProvider).shortcutsOf(DbScope.grid),
      key: _grid,
      data: shown,
      verticalController: _vertical,
      cellChange: switch (change) {
        final change? => (row, column) => change(
          _unturned((row: row, column: column)),
        ),
        null => null,
      },
      dataRevision: editing?.revision ?? 0,
      onEditCell: switch (cells) {
        final cells? => (cell, value) => cells.setValue(_unturned(cell), value),
        null => null,
      },
      canEditCell: switch (cells) {
        final cells? => (cell) => cells.canEditCell(_unturned(cell)),
        null => null,
      },
      temporalKind: switch (cells?.temporalKind) {
        final kind? => (cell) => kind(_unturned(cell)),
        null => null,
      },
      rowHeaders: turned ? table.columns : null,
      rowSorts: widget.onSort == null || !turned
          ? null
          : columnSorts(filter.orderBy, [
              for (final c in table.columns) c.name,
            ]),
      onRowSort: switch (widget.onSort) {
        final sort? when turned => (row, {required add}) => sort(
          table.columns[row].name,
          add: add,
        ),
        _ => null,
      },
      // Pinning, hiding and sorting act on the result's columns,
      // which are the rows of a transposed grid.
      pinnedColumns: turned
          ? 0
          : _arrangement.pinnedCount(_arrangedNames?.length ?? 0),
      onColumnMenu: turned
          ? (column, at) => _recordMenu(shown, column, at)
          : (column, at) => _columnMenu(table, column, at),
      onRowHeaderMenu: turned ? (row, at) => _columnMenu(table, row, at) : null,
      columnKeys: turned
          ? [
              for (var c = 0; c < shown.columns.length; c++)
                (record: firstRowNumber + c),
            ]
          : [
              for (var c = 0; c < table.columns.length; c++)
                (_columnsGeneration, _resultColumn(c)),
            ],
      firstRowNumber: firstRowNumber,
      columnSorts: widget.onSort == null || turned
          ? null
          : columnSorts(filter.orderBy, [
              for (final c in table.columns) c.name,
            ]),
      onSort: switch (widget.onSort) {
        final sort? when !turned => (column, {required add}) => sort(
          table.columns[column].name,
          add: add,
        ),
        _ => null,
      },
      emptyMessage: filter.where.trim().isEmpty
          ? l.noRows
          : l.noRowsMatchFilter,
      fontSize: fontSize,
      fontFamily: AppFonts.of(context).grid,
      rowHeight: ref.watch(dbSettingsProvider.select((s) => s.rowHeight)),
      onSelectionChanged: (s) => setState(() => _selection = s),
      onCopy: _showCopied,
      onOpenValue: _openValue,
    );
    if (!_showValue) return grid;
    // The grid keeps its state across the split through its global key.
    return SplitView(
      pane: Pane.resultSidePanel,
      axis: Axis.horizontal,
      fixedSecond: true,
      initialSize: 380,
      minSize: 220,
      minRestSize: 200,
      first: grid,
      second: ResultSidePanel(
        data: table,
        cell: focus == null ? null : _unturned(focus),
        tab: _sideTab,
        onTab: (tab) => setState(() => _sideTab = tab),
        onSelectColumn: _selectColumn,
        editing: cells,
        change: change,
        onClose: toggleValue,
        headerHeight: GridStyle.headerHeightFor(fontSize),
      ),
    );
  }
}

/// An item of a column header's menu.
enum _ColumnAction {
  copyName,
  pin,
  unpin,
  pinUpTo,
  unpinAll,
  hide,
  hideOthers,
  showAll,
  fitToWindow,
  resetWidths,
  sortAscending,
  sortDescending,
  modifyColumn;

  String label(AppLocalizations l) => switch (this) {
    copyName => l.columnMenuCopyName,
    pin => l.columnMenuPin,
    unpin => l.columnMenuUnpin,
    pinUpTo => l.columnMenuPinUpTo,
    unpinAll => l.columnMenuUnpinAll,
    hide => l.columnMenuHide,
    hideOthers => l.columnMenuHideOthers,
    showAll => l.columnMenuShowAll,
    fitToWindow => l.columnMenuFitToWindow,
    resetWidths => l.columnMenuResetWidths,
    sortAscending => l.columnMenuSortAscending,
    sortDescending => l.columnMenuSortDescending,
    modifyColumn => l.actionModifyColumn,
  };

  IconData get icon => switch (this) {
    copyName => Icons.content_copy,
    pin => Icons.push_pin_outlined,
    unpin => Icons.push_pin,
    pinUpTo => Icons.vertical_split_outlined,
    unpinAll => Icons.layers_clear_outlined,
    hide => Icons.visibility_off_outlined,
    hideOthers => Icons.hide_source_outlined,
    showAll => Icons.visibility_outlined,
    fitToWindow => Icons.fit_screen_outlined,
    resetWidths => Icons.restart_alt,
    // As the header's sort icon points: the way the values grow.
    sortAscending => Icons.arrow_upward,
    sortDescending => Icons.arrow_downward,
    modifyColumn => Icons.edit_note,
  };

  /// The first item of its group in the menu: name, pinning, hiding,
  /// widths, sorting, structure.
  bool get startsGroup => switch (this) {
    pin ||
    unpin ||
    hide ||
    fitToWindow ||
    sortAscending ||
    modifyColumn => true,
    copyName ||
    pinUpTo ||
    unpinAll ||
    hideOthers ||
    showAll ||
    resetWidths ||
    sortDescending => false,
  };
}

/// [n] with thousands separated by commas.
String groupDigits(int n) {
  final digits = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error, required this.sql});

  final SqlError error;
  final String sql;

  @override
  Widget build(BuildContext context) {
    final offset = error.offset ?? error.statementStart;
    String? position;
    if (offset != null && offset <= sql.length) {
      final before = sql.substring(0, offset);
      final line = '\n'.allMatches(before).length + 1;
      final column = offset - (before.lastIndexOf('\n') + 1) + 1;
      position = context.l10n.errorPosition(line, column);
    }
    // Scrolls: a long message does not fit a low result, such as a
    // console's in a table tab's panel.
    return GlidingScroll(
      builder: (context, scroll) => SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.all(Panel.inset + 4),
        child: Alert(
          kind: AlertKind.error,
          title: position == null
              ? context.l10n.error
              : context.l10n.errorAt(position),
          message: error.message,
          code: true,
        ),
      ),
    );
  }
}
