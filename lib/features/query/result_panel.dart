import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/database_connection.dart';
import '../../grid/data_grid.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../app/commands.dart';
import '../../state/table_editor.dart';
import '../results/value_viewer.dart';
import 'changes_preview_dialog.dart';

/// The result of a tab's last query: a status line, then the grid (with
/// the value panel) or the error.
class ResultPanel extends ConsumerStatefulWidget {
  const ResultPanel({super.key, required this.tabId, this.sql, this.editor});

  final String tabId;

  /// Makes the rows editable: a table tab's pending changes.
  final TableEditorKey? editor;

  /// The executed text, to show an error's line and column.
  final String Function()? sql;

  @override
  ConsumerState<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends ConsumerState<ResultPanel> {
  GridSelection? _selection;
  bool _showValue = false;
  final GlobalKey<DataGridState> _grid = GlobalKey();

  TableEditorNotifier? get _editor {
    final key = widget.editor;
    return key == null ? null : ref.read(tableEditorProvider(key).notifier);
  }

  void _toggleValue() => setState(() => _showValue = !_showValue);

  void _showCopied(TsvCopy copy) {
    final size = '${copy.rows} × ${copy.columns}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copy.truncated
              ? 'Copied the first $size cells of ${copy.requestedRows} rows: '
                    'the selection is larger than the copy limit'
              : 'Copied $size cells',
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

  void _addRow() {
    final row = _editor?.addRow();
    if (row == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _grid.currentState?.edit((row: row, column: 0)),
    );
  }

  void _deleteRows(TableEditorState editing) {
    _editor?.toggleDeleted(_selectedRows(editing.table?.rowCount ?? 0));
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

  Future<void> _preview(TableEditorState editing) async {
    final editor = _editor;
    if (editor == null) return;
    final statements = editor.statements();
    if (statements.isEmpty) return;
    final submit = await showChangesPreview(
      context,
      statements: statements,
      mode: editing.mode,
    );
    if (submit) await editor.submit();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(queryTabProvider(widget.tabId));
    final notifier = ref.read(queryTabProvider(widget.tabId).notifier);
    final key = widget.editor;
    final editing = key == null ? null : ref.watch(tableEditorProvider(key));
    final panel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusLine(
          state: state,
          onFetchMore: notifier.fetchMore,
          showValue: _showValue,
          onToggleValue: _toggleValue,
        ),
        if (editing != null) ...[
          const Divider(height: 1),
          _EditBar(
            state: editing,
            onAddRow: _addRow,
            onDeleteRows: () => _deleteRows(editing),
            onRevert: () => _editor?.revert(),
            onPreview: () => _preview(editing),
            onSubmit: () => _editor?.submit(),
            onMode: (m) => _editor?.setMode(m),
            onFinish: ({required commit}) =>
                _editor?.finishTransaction(commit: commit),
          ),
        ],
        const Divider(height: 1),
        Expanded(child: _body(context, state, editing)),
      ],
    );
    if (editing == null) return panel;
    return Shortcuts(
      shortcuts: tableEditingShortcuts,
      child: Actions(
        actions: {
          AddRowIntent: CallbackAction<AddRowIntent>(
            onInvoke: (_) => _addRow(),
          ),
          DeleteRowsIntent: CallbackAction<DeleteRowsIntent>(
            onInvoke: (_) => _deleteRows(editing),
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
    if (table == null) {
      final message = state.opening
          ? 'Connecting…'
          : state.openError != null
          ? 'Cannot open ${state.profile?.name}: ${state.openError}'
          : state.isRunning
          ? 'Running…'
          : state.finished != null
          ? 'The query returned no result set'
          : 'Run a query with Ctrl+Enter';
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
            cellChange: edited?.changeAt,
            dataRevision: editing?.revision ?? 0,
            onEditCell: editing != null && editing.canEdit
                ? (cell, value) =>
                      _editor?.setValue(cell.row, cell.column, value)
                : null,
            canEditColumn: _editor?.canEditColumn,
            fontSize: ref.watch(settingsProvider.select((s) => s.fontSize)),
            rowHeight: ref.watch(settingsProvider.select((s) => s.rowHeight)),
            onSelectionChanged: (s) => setState(() => _selection = s),
            onCopy: _showCopied,
            onOpenValue: _toggleValue,
          ),
        ),
        if (_showValue) ...[
          const VerticalDivider(width: 1),
          SizedBox(
            width: 380,
            child: ValueViewer(
              data: table,
              cell: _selection?.focus,
              onClose: _toggleValue,
            ),
          ),
        ],
      ],
    );
  }
}

/// Editing controls of a table tab: rows, pending changes, transaction.
class _EditBar extends StatelessWidget {
  const _EditBar({
    required this.state,
    required this.onAddRow,
    required this.onDeleteRows,
    required this.onRevert,
    required this.onPreview,
    required this.onSubmit,
    required this.onMode,
    required this.onFinish,
  });

  final TableEditorState state;
  final VoidCallback onAddRow;
  final VoidCallback onDeleteRows;
  final VoidCallback onRevert;
  final VoidCallback onPreview;
  final VoidCallback onSubmit;
  final ValueChanged<TransactionMode> onMode;
  final void Function({required bool commit}) onFinish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final blocked = state.blocked;
    final error = state.error;
    final edit = state.canEdit;
    final pending = state.hasChanges && !state.busy;
    final count = state.table?.edits.count ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SizedBox(
        height: 32,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Add row (Alt+Insert)',
              iconSize: 18,
              onPressed: edit ? onAddRow : null,
              icon: const Icon(Icons.add),
            ),
            IconButton(
              tooltip: 'Delete or restore the selected rows (Ctrl+Y)',
              iconSize: 18,
              onPressed: edit ? onDeleteRows : null,
              icon: const Icon(Icons.remove),
            ),
            IconButton(
              tooltip: 'Revert the changes (Ctrl+Alt+Z)',
              iconSize: 18,
              onPressed: pending ? onRevert : null,
              icon: const Icon(Icons.undo),
            ),
            TextButton(
              onPressed: pending ? onPreview : null,
              child: const Text('Preview'),
            ),
            TextButton(
              onPressed: pending ? onSubmit : null,
              child: Text(count == 0 ? 'Submit' : 'Submit ($count)'),
            ),
            const SizedBox(width: 8),
            DropdownButton<TransactionMode>(
              value: state.mode,
              isDense: true,
              underline: const SizedBox(),
              style: theme.textTheme.bodySmall,
              items: const [
                DropdownMenuItem(
                  value: TransactionMode.auto,
                  child: Text('Auto-commit'),
                ),
                DropdownMenuItem(
                  value: TransactionMode.manual,
                  child: Text('Manual commit'),
                ),
              ],
              onChanged: state.inTransaction || state.busy
                  ? null
                  : (m) => onMode(m!),
            ),
            if (state.inTransaction) ...[
              const SizedBox(width: 8),
              Text(
                'Transaction open',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.tertiary,
                ),
              ),
              TextButton(
                onPressed: state.busy ? null : () => onFinish(commit: true),
                child: const Text('Commit'),
              ),
              TextButton(
                onPressed: state.busy ? null : () => onFinish(commit: false),
                child: const Text('Rollback'),
              ),
            ],
            const SizedBox(width: 12),
            if (error != null || blocked != null)
              Expanded(
                child: Tooltip(
                  message: error ?? blocked!,
                  child: Text(
                    error ?? blocked!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: error != null ? colors.error : colors.outline,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.state,
    required this.onFetchMore,
    required this.showValue,
    required this.onToggleValue,
  });

  final QueryTabState state;
  final void Function({bool all}) onFetchMore;
  final bool showValue;
  final VoidCallback onToggleValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finished = state.finished;
    final rows = _count(state.rowsFetched);
    final parts = <String>[
      switch (state.status) {
        QueryStatus.idle => '',
        QueryStatus.running => 'Running… $rows rows',
        QueryStatus.paused => '$rows rows fetched, more available',
        QueryStatus.finished || QueryStatus.cancelled =>
          state.table != null
              ? '$rows rows'
              : '${_count(finished?.affectedRows ?? 0)} rows affected',
        QueryStatus.failed => 'Failed',
      },
      if (state.status == QueryStatus.cancelled) 'cancelled',
      if (finished != null && finished.statements > 1)
        '${finished.statements} statements',
      if (finished != null) '${finished.elapsed.inMilliseconds} ms',
    ].where((p) => p.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: SizedBox(
        height: 32,
        child: Row(
          children: [
            Text(parts.join(' · '), style: theme.textTheme.bodySmall),
            if (state.isPaused) ...[
              const SizedBox(width: 12),
              TextButton(
                onPressed: onFetchMore,
                child: const Text('Fetch more'),
              ),
              TextButton(
                onPressed: () => onFetchMore(all: true),
                child: const Text('Fetch all'),
              ),
            ],
            const Spacer(),
            IconButton(
              tooltip: 'Value panel (Shift+Enter)',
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

  static String _count(int n) {
    final digits = n.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }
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
      position = 'line $line, column $column';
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
                position == null ? 'Error' : 'Error at $position',
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            error.message,
            style: TextStyle(
              fontFamily: 'monospace',
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
