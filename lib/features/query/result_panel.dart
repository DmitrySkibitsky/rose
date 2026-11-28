import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/order_by.dart';
import '../../core/table_export.dart';
import '../../drivers/database_connection.dart';
import '../../grid/data_grid.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../app/app_theme.dart';
import '../../app/commands.dart';
import '../../state/table_editor.dart';
import '../results/export_result.dart';
import '../results/value_viewer.dart';
import 'changes_preview_dialog.dart';

/// What a table tab's toolbar asks of the result panel under it.
abstract interface class ResultPanelControls {
  void addRow();
  void deleteSelectedRows();
  Future<void> previewChanges();
  bool get showValue;
  void toggleValue();

  /// Gives the keyboard to the grid.
  void focusGrid();
}

/// The result of a tab's last query: a status line, then the grid (with
/// the value panel) or the error.
class ResultPanel extends ConsumerStatefulWidget {
  const ResultPanel({
    super.key,
    required this.tabId,
    this.sql,
    this.editor,
    this.toolbar,
    this.onSort,
  });

  final String tabId;

  /// Replaces the status line: a table tab's own controls.
  final Widget Function(ResultPanelControls controls)? toolbar;

  /// Makes the rows editable: a table tab's pending changes.
  final TableEditorKey? editor;

  /// The executed text, to show an error's line and column.
  final String Function()? sql;

  /// Sorts on a column from its header's sort icon, for a table tab: the
  /// icons show how the applied ORDER BY sorts each column.
  final void Function(String column, {required bool add})? onSort;

  @override
  ConsumerState<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends ConsumerState<ResultPanel>
    implements ResultPanelControls {
  GridSelection? _selection;
  bool _showValue = false;
  final GlobalKey<DataGridState> _grid = GlobalKey();
  final ScrollController _vertical = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    super.dispose();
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

  void _showCopied(TsvCopy copy) {
    final size = '${copy.rows} × ${copy.columns}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copy.truncated
              ? context.l10n.copiedTruncated(size, copy.requestedRows)
              : context.l10n.copiedCells(size),
        ),
      ),
    );
  }

  /// Rows of the selection, or none without one.
  Iterable<int> _selectedRows(int rowCount) {
    final selection = _selection;
    if (selection == null || rowCount == 0) return const [];
    final rows = selection.rowRange(rowCount);
    return [for (var r = rows.first; r <= rows.last; r++) r];
  }

  @override
  void addRow() {
    final row = _editor?.addRow();
    if (row == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _grid.currentState?.edit((row: row, column: 0)),
    );
  }

  @override
  void deleteSelectedRows() {
    final key = widget.editor;
    if (key == null) return;
    final rows = ref.read(tableEditorProvider(key)).table?.rowCount ?? 0;
    _editor?.toggleDeleted(_selectedRows(rows));
  }

  void _setNull(TableEditorState editing) {
    final table = editing.table;
    final selection = _selection;
    if (table == null || selection == null) return;
    final columns = selection.columnRange(table.columns.length);
    for (final row in _selectedRows(table.rowCount)) {
      for (var c = columns.first; c <= columns.last; c++) {
        _editor?.setValue(row, c, null);
      }
    }
  }

  @override
  Future<void> previewChanges() async {
    final editor = _editor;
    final key = widget.editor;
    if (editor == null || key == null) return;
    final statements = editor.statements();
    if (statements.isEmpty) return;
    final submit = await showChangesPreview(
      context,
      statements: statements,
      mode: ref.read(tableEditorProvider(key)).mode,
    );
    if (submit) await editor.submit();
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
    final notifier = ref.read(queryTabProvider(widget.tabId).notifier);
    final key = widget.editor;
    final editing = key == null ? null : ref.watch(tableEditorProvider(key));
    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.toolbar?.call(this) ??
            _StatusLine(
              state: state,
              onFetchMore: notifier.fetchMore,
              showValue: _showValue,
              onToggleValue: toggleValue,
              onExport: (format) => exportResult(
                context,
                ref,
                tabId: widget.tabId,
                name: 'result',
                format: format,
                insertTable:
                    notifier.dialect?.quoteIdentifier('result') ?? 'result',
              ),
            ),
        const Divider(height: 1),
        Expanded(child: _body(context, state, editing)),
      ],
    );
    if (editing == null) return panel;
    return Shortcuts(
      shortcuts: shortcutsOf(
        ref.watch(keymapProvider),
        CommandScope.tableEditing,
      ),
      child: Actions(
        actions: {
          AddRowIntent: CallbackAction<AddRowIntent>(onInvoke: (_) => addRow()),
          DeleteRowsIntent: CallbackAction<DeleteRowsIntent>(
            onInvoke: (_) => deleteSelectedRows(),
          ),
          SetNullIntent: CallbackAction<SetNullIntent>(
            onInvoke: (_) => _setNull(editing),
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
    final edited = editing?.table;
    final table = edited ?? state.table;
    final l = context.l10n;
    if (table == null) {
      final message = state.opening
          ? l.connecting
          : state.openError != null
          ? l.cannotOpen(state.profile?.name ?? '', state.openError!)
          : state.isRunning
          ? l.running
          : state.finished != null
          ? l.noResultSet
          : switch (ref.watch(keymapProvider).primary(Command.runQuery)) {
              final combo? => l.runQueryHint(combo.label),
              null => l.runQueryHintNoShortcut,
            };
      return Center(
        child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DataGrid(
            key: _grid,
            data: table,
            verticalController: _vertical,
            cellChange: edited?.changeAt,
            dataRevision: editing?.revision ?? 0,
            onEditCell: editing != null && editing.canEdit
                ? (cell, value) =>
                      _editor?.setValue(cell.row, cell.column, value)
                : null,
            canEditColumn: _editor?.canEditColumn,
            temporalKind: _editor?.temporalKind,
            firstRowNumber: (state.page?.offset ?? 0) + 1,
            columnSorts: widget.onSort == null
                ? null
                : columnSorts(state.filter.orderBy, [
                    for (final c in table.columns) c.name,
                  ]),
            onSort: switch (widget.onSort) {
              final sort? => (column, {required add}) => sort(
                table.columns[column].name,
                add: add,
              ),
              null => null,
            },
            emptyMessage: state.filter.where.trim().isEmpty
                ? l.noRows
                : l.noRowsMatchFilter,
            fontSize: ref.watch(settingsProvider.select((s) => s.fontSize)),
            fontFamily: AppFonts.of(context).grid,
            rowHeight: ref.watch(settingsProvider.select((s) => s.rowHeight)),
            onSelectionChanged: (s) => setState(() => _selection = s),
            onCopy: _showCopied,
            onOpenValue: toggleValue,
          ),
        ),
        if (_showValue) ...[
          const VerticalDivider(width: 1),
          SizedBox(
            width: 380,
            child: ValueViewer(
              data: table,
              cell: _selection?.focus,
              onClose: toggleValue,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.state,
    required this.onFetchMore,
    required this.showValue,
    required this.onToggleValue,
    required this.onExport,
  });

  final QueryTabState state;
  final void Function({bool all}) onFetchMore;
  final bool showValue;
  final VoidCallback onToggleValue;
  final ValueChanged<ExportFormat> onExport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finished = state.finished;
    final l = context.l10n;
    final count = state.rowsFetched;
    final rows = groupDigits(count);
    final affected = finished?.affectedRows ?? 0;
    final parts = <String>[
      switch (state.status) {
        QueryStatus.idle => '',
        QueryStatus.running => l.runningRows(count, rows),
        QueryStatus.paused => l.rowsFetchedMore(count, rows),
        QueryStatus.finished || QueryStatus.cancelled =>
          state.table != null
              ? l.rowCount(count, rows)
              : l.rowsAffected(affected, groupDigits(affected)),
        QueryStatus.failed => l.queryFailed,
      },
      if (state.status == QueryStatus.cancelled) l.queryCancelled,
      if (finished != null && finished.statements > 1)
        l.statementCount(finished.statements),
      if (finished != null) l.milliseconds(finished.elapsed.inMilliseconds),
    ].where((p) => p.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: SizedBox(
        height: UiFont.of(context).scale(32),
        child: Row(
          children: [
            Text(parts.join(' · '), style: theme.textTheme.bodySmall),
            if (state.isPaused) ...[
              const SizedBox(width: 12),
              TextButton(onPressed: onFetchMore, child: Text(l.fetchMore)),
              TextButton(
                onPressed: () => onFetchMore(all: true),
                child: Text(l.fetchAll),
              ),
            ],
            const Spacer(),
            ExportButton(
              enabled: state.table != null && !state.isRunning,
              onExport: onExport,
            ),
            IconButton(
              tooltip: l.valuePanelTooltip,
              iconSize: 18,
              isSelected: showValue,
              onPressed: onToggleValue,
              icon: const Icon(Icons.vertical_split_outlined),
            ),
          ],
        ),
      ),
    );
  }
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
    final theme = Theme.of(context);
    final offset = error.offset ?? error.statementStart;
    String? position;
    if (offset != null && offset <= sql.length) {
      final before = sql.substring(0, offset);
      final line = '\n'.allMatches(before).length + 1;
      final column = offset - (before.lastIndexOf('\n') + 1) + 1;
      position = context.l10n.errorPosition(line, column);
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Text(
                position == null
                    ? context.l10n.error
                    : context.l10n.errorAt(position),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            error.message,
            style: TextStyle(
              fontFamily: AppFonts.of(context).code,
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
