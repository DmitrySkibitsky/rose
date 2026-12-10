import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/commands.dart';
import '../../core/table_export.dart';
import '../../drivers/edit_statements.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../state/table_editor.dart';
import '../editor/completion_field.dart';
import '../editor/sql_completion.dart';
import '../results/export_result.dart';
import 'result_panel.dart';

/// The page of rows a [RowsToolbar] shows: from row `offset`, at most
/// `size` (null: every row), `shown` of them so far. `hasNext` tells that
/// rows follow; `atLeast` how many there are at least while they do.
typedef RowsPage = ({
  int offset,
  int? size,
  int shown,
  bool hasNext,
  int atLeast,
});

/// What a table tab adds to its [RowsToolbar]: editing, the DDL, import.
class const RowsEditing({
  required final TableEditorState state,
  required final VoidCallback onRevert,
  required final VoidCallback onSubmit,
  required final ValueChanged<TransactionMode> onMode,
  required final void Function({required bool commit}) onFinish,
  required final VoidCallback onPreview,
  required final VoidCallback onDdl,
  required final VoidCallback onImport,
}) {}

/// The toolbar over a grid of rows read page by page: pages and their
/// size, the count, reload, auto-refresh, stop, export, the value panel,
/// and for a table tab [editing].
class const RowsToolbar({
  super.key,
  required final QueryTabState query,
  required final RowsPage page,
  required final ResultPanelControls controls,
  required final int? total,
  required final bool counting,
  required final Duration? refreshEvery,
  required final ValueChanged<int?> onPageSize,

  /// Shows the page that starts at the given row.
  required final ValueChanged<int> onPage,
  required final VoidCallback onLastPage,

  /// Null when the rows cannot be counted.
  required final VoidCallback? onCount,

  /// Null, with [onAutoRefresh], when the rows cannot be read again.
  required final VoidCallback? onReload,
  required final ValueChanged<Duration?>? onAutoRefresh,
  required final VoidCallback onStop,
  required final ValueChanged<ExportFormat> onExport,

  /// The command whose shortcut reloads, named in the tooltip.
  final CommandSpec? reloadCommand,

  /// The table's columns, listed by a button that goes to one; null for
  /// rows from no table.
  final List<ListedColumn>? columns,
  final RowsEditing? editing,

  /// Shows the queries the tab ran; null leaves the button out.
  final VoidCallback? onHistory,
}) extends ConsumerWidget {
  static const _refreshIntervals = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];

  int get _offset => page.offset;

  int get _shown => page.shown;

  /// The shown rows' numbers: "1-500".
  String _range(AppLocalizations l) {
    final more = query.isRunning ? '…' : '';
    if (_shown == 0) return query.isRunning ? '…' : l.zeroRows;
    return '${groupDigits(_offset + 1)}-${groupDigits(_offset + _shown)}$more';
  }

  /// How many rows there are, as far as known: "of 742", or "of 501+"
  /// while pages follow; null while unknown.
  String? _of(AppLocalizations l) {
    if (counting) return l.ofCounting;
    if (total case final total?) return l.ofTotal(groupDigits(total));
    if (page.hasNext) return l.ofAtLeast(groupDigits(page.atLeast));
    if (query.isRunning || _shown == 0) return null;
    return l.ofTotal(groupDigits(_offset + _shown));
  }

  static String _blocked(AppLocalizations l, EditingBlocked blocked) =>
      switch (blocked) {
        ReadOnlySource() => l.readOnlySourceBlocked,
        DefinitionLoading() => l.blockedDefinitionLoading,
        DefinitionUnreadable(:final error) => l.blockedDefinitionUnreadable(
          '$error',
        ),
        NoPrimaryKey() => l.blockedNoPrimaryKey,
        KeyColumnsMissing(:final columns) => l.blockedKeyColumnsMissing(
          columns.join(', '),
        ),
      };

  /// What the user should know about how rows are found, if anything.
  static String? _keyNotice(AppLocalizations l, RowKey? key) =>
      switch (key?.kind) {
        null || .primaryKey || .uniqueIndex => null,
        .allValues => l.rowsFoundByValues,
      };

  static String _failure(AppLocalizations l, EditFailure failure) =>
      switch (failure) {
        EditRejected(:final message) => message,
        RowCountMismatch(:final statement, :final changed) =>
          l.rowCountMismatch(statement, changed),
        EditRefused(:final reason) => switch (reason) {
          .notConnected => l.refusedNotConnected,
          .queryRunning => l.refusedQueryRunning,
        },
        NothingWritten(:final error) => l.lostBeforeCommit(error.message),
        CommitUnknown(:final error) => l.lostDuringCommit(error.message),
        TransactionLost(:final error) => l.lostTransaction(error.message),
      };

  static String _failureTitle(AppLocalizations l, EditFailure failure) =>
      switch (failure) {
        CommitUnknown() => l.changesMayBeWritten,
        TransactionLost() => l.transactionRolledBack,
        EditRejected() ||
        RowCountMismatch() ||
        EditRefused() ||
        NothingWritten() => l.changesNotWritten,
      };

  static Future<void> _showError(BuildContext context, EditFailure failure) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_failureTitle(context.l10n, failure)),
          content: Alert(
            kind: .error,
            message: _failure(context.l10n, failure),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.close),
            ),
          ],
        ),
      );

  static String _modeLabel(AppLocalizations l, TransactionMode mode) =>
      switch (mode) {
        .auto => l.transactionAuto,
        .manual => l.transactionManual,
      };

  static String _interval(AppLocalizations l, Duration d) => d.inMinutes > 0
      ? l.intervalMinutes(d.inMinutes)
      : l.intervalSeconds(d.inSeconds);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final keymap = ref.watch(keymapProvider);
    final idle = query.connected && !query.isRunning;
    final edits = editing;
    final l = context.l10n;
    // Another page would drop the pending changes.
    final canPage = idle && !(edits?.state.hasChanges ?? false) && !counting;

    return FocusBlock(
      kind: WorkspaceBlock.toolbar,
      child: PanelHeader(
        padding: EdgeInsets.zero,
        child: GlidingScroll(
          builder: (context, scroll) => SingleChildScrollView(
            controller: scroll,
            scrollDirection: .horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                _Paging(toolbar: this, canPage: canPage),
                const _Separator(),
                _ToolbarButton(
                  switch (reloadCommand) {
                    final command? => l.withShortcut(
                      l.reloadTooltip,
                      keymap.primary(command),
                    ),
                    null => l.reloadTooltip,
                  },
                  Icons.refresh,
                  idle ? onReload : null,
                ),
                MenuButton<Duration?>(
                  enabled: onAutoRefresh != null,
                  tooltip: refreshEvery == null
                      ? l.autoRefresh
                      : l.autoRefreshEvery(_interval(l, refreshEvery!)),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.schedule,
                    color: refreshEvery == null ? null : colors.primary,
                  ),
                  selected: refreshEvery,
                  onSelected: (every) => onAutoRefresh?.call(every),
                  choices: () => [
                    Choice(null, l.autoRefreshOff),
                    for (final d in _refreshIntervals)
                      Choice(d, l.everyInterval(_interval(l, d))),
                  ],
                ),
                _ToolbarButton(
                  l.withShortcut(
                    l.stopTooltip,
                    keymap.primary(DbCommand.stopQuery),
                  ),
                  Icons.stop,
                  query.isRunning || query.isPaused ? onStop : null,
                ),
                if (edits != null)
                  _EditingControls(toolbar: this, editing: edits),
                if (onHistory case final onHistory?) ...[
                  const _Separator(),
                  _ToolbarButton(
                    l.withShortcut(
                      l.historyTooltip,
                      keymap.primary(DbCommand.openHistory),
                    ),
                    Icons.history,
                    onHistory,
                  ),
                ],
                const _Separator(),
                ExportButton(
                  enabled: query.table != null && !query.isRunning,
                  onExport: onExport,
                ),
                if (edits != null)
                  _ToolbarButton(
                    l.importTooltip,
                    Icons.upload,
                    edits.state.canEdit ? edits.onImport : null,
                  ),
                const _Separator(),
                IconButton(
                  tooltip: l.valuePanelTooltip,
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  isSelected: controls.showValue,
                  onPressed: controls.toggleValue,
                  icon: const Icon(Icons.vertical_split_outlined),
                ),
                if (columns case final columns?)
                  MenuButton<String>(
                    tooltip: l.columnListTooltip,
                    searchHint: l.columnListSearchHint,
                    visualDensity: VisualDensity.compact,
                    enabled: query.table != null,
                    icon: const Icon(Icons.view_column_outlined),
                    choices: () => [
                      for (final column in columns)
                        Choice(column.name, column.name, detail: column.detail),
                    ],
                    onSelected: controls.goToColumn,
                  ),
                MenuButton<_ViewOption>(
                  tooltip: l.viewOptionsTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.visibility_outlined),
                  selected: controls.transposed ? _ViewOption.transpose : null,
                  choices: () => [
                    for (final option in _ViewOption.values)
                      Choice(
                        option,
                        option.label(l),
                        alsoMatches: option.label(englishStrings),
                      ),
                  ],
                  onSelected: (option) => switch (option) {
                    _ViewOption.transpose => controls.toggleTransposed(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A column as the toolbar's list shows it: its name, then its type and
/// keys.
typedef ListedColumn = ({String name, String detail});

/// WHERE and ORDER BY of the rows' query, completing the column names;
/// Enter applies both.
class const FilterBar({
  super.key,
  required final TextEditingController where,
  required final TextEditingController orderBy,
  required final List<({String name, String type})> columns,
  required final String Function(Suggestion column) insertText,
  required final VoidCallback onApply,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget field(
      TextEditingController controller,
      String hint,
      IconData icon,
    ) => Expanded(
      child: CompletionField(
        controller: controller,
        suggest: (text, caret) => suggestColumns(text, caret, columns),
        insertText: insertText,
        onSubmitted: (_) => onApply(),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontFamily: AppFonts.of(context).code,
        ),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          prefixIcon: Icon(icon, size: 16),
          prefixIconConstraints: const BoxConstraints(minWidth: 32),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
    return FocusBlock(
      kind: WorkspaceBlock.editor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        child: SizedBox(
          height: UiFont.of(context).scale(32),
          child: Row(
            spacing: 8,
            children: [
              field(where, 'WHERE', Icons.filter_alt_outlined),
              field(orderBy, 'ORDER BY', Icons.sort),
            ],
          ),
        ),
      ),
    );
  }
}

/// A way to show the rows, ticked in the view menu while it applies.
enum _ViewOption() {
  /// The rows as columns and the columns as rows.
  transpose;

  String label(AppLocalizations l) => switch (this) {
    transpose => l.viewTranspose,
  };
}

/// The table tab's controls: the edit state, add, delete, revert,
/// preview, submit, the transaction mode, the DDL.
class const _EditingControls({
  required final RowsToolbar toolbar,
  required final RowsEditing editing,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = editing;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final keymap = ref.watch(keymapProvider);
    final l = context.l10n;
    final state = e.state;
    final edit = state.canEdit;
    final pending = state.hasChanges && !state.busy;
    final count = state.table?.edits.count ?? 0;
    final RowsEditing(
      :onRevert,
      :onPreview,
      :onSubmit,
      :onMode,
      :onFinish,
      :onDdl,
    ) = e;
    return Row(
      mainAxisSize: .min,
      children: [
        const _Separator(),
        _EditStatus(state),
        _ToolbarButton(
          l.withShortcut(l.addRowTooltip, keymap.primary(DbCommand.addRow)),
          Icons.add,
          edit ? toolbar.controls.addRow : null,
        ),
        _ToolbarButton(
          l.withShortcut(
            l.deleteRowsTooltip,
            keymap.primary(DbCommand.deleteRows),
          ),
          Icons.remove,
          edit ? toolbar.controls.deleteSelectedRows : null,
        ),
        _ToolbarButton(
          l.withShortcut(
            l.revertTooltip,
            keymap.primary(DbCommand.revertChanges),
          ),
          Icons.undo,
          pending ? onRevert : null,
        ),
        _ToolbarButton(
          l.previewChangesTooltip,
          Icons.preview_outlined,
          pending ? onPreview : null,
        ),
        IconButton(
          tooltip: l.withShortcut(
            l.submitTooltip,
            keymap.primary(DbCommand.runQuery),
          ),
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: pending ? onSubmit : null,
          // Small and past the icon's top right corner: the default
          // badge covers most of an 18-pixel icon.
          icon: Badge(
            isLabelVisible: count > 0,
            largeSize: 11,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            textStyle: const TextStyle(fontSize: 8, height: 1),
            offset: const Offset(6, -13),
            label: Text('$count'),
            child: const Icon(Icons.arrow_upward),
          ),
        ),
        const _Separator(),
        _TransactionControls(state: state, onMode: onMode, onFinish: onFinish),
        const _Separator(),
        TextButton(
          onPressed: onDdl,
          // The colour of the toolbar's icons, not the accent.
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: colors.onSurfaceVariant,
          ),
          child: const Text('DDL'),
        ),
      ],
    );
  }
}

/// The pages: first, previous, the range shown with the page size, the
/// count, next and last.
class const _Paging({
  required final RowsToolbar toolbar,
  required final bool canPage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final size = toolbar.page.size;
    final total = toolbar.total;
    return Row(
      mainAxisSize: .min,
      children: [
        _ToolbarButton(
          l.firstPage,
          Icons.first_page,
          canPage && toolbar._offset > 0 ? () => toolbar.onPage(0) : null,
        ),
        _ToolbarButton(
          l.previousPage,
          Icons.chevron_left,
          canPage && toolbar._offset > 0 && size != null
              ? () => toolbar.onPage(toolbar._offset - size)
              : null,
        ),
        MenuButton<int?>(
          tooltip: l.pageSize,
          selected: toolbar.query.pageSize,
          onSelected: toolbar.onPageSize,
          choices: () => [
            for (final rows in DbSettings.pageSizes)
              Choice(rows, rows == null ? l.pageSizeAll : groupDigits(rows)),
          ],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
            child: Row(
              children: [
                Text(toolbar._range(l), style: theme.textTheme.bodySmall),
                const Icon(Icons.arrow_drop_down, size: 18),
              ],
            ),
          ),
        ),
        if (toolbar._of(l) case final of?)
          Tooltip(
            message: l.countRows,
            child: InkWell(
              onTap: toolbar.query.connected && !toolbar.counting
                  ? toolbar.onCount
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Text(of, style: theme.textTheme.bodySmall),
              ),
            ),
          ),
        _ToolbarButton(
          l.nextPage,
          Icons.chevron_right,
          canPage && toolbar.page.hasNext && size != null
              ? () => toolbar.onPage(toolbar._offset + size)
              : null,
        ),
        _ToolbarButton(
          l.lastPage,
          Icons.last_page,
          canPage &&
                  size != null &&
                  (toolbar.page.hasNext ||
                      (total != null && toolbar._offset + size < total))
              ? toolbar.onLastPage
              : null,
        ),
      ],
    );
  }
}

class const _ToolbarButton(
  final String tooltip,
  final IconData icon,
  final VoidCallback? onPressed,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: 18,
    visualDensity: VisualDensity.compact,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class const _Separator() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 20, child: VerticalDivider(width: 12));
}

/// Why the rows cannot be edited, or how they are found: an icon, since the
/// toolbar has no room for a sentence.
class const _EditStatus(final TableEditorState state) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Row(
      mainAxisSize: .min,
      children: [
        // An icon: the toolbar has no room for a sentence, which would
        // be cut off on a narrow window.
        if (state.error case final error?)
          IconButton(
            tooltip: RowsToolbar._failure(l, error),
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            color: colors.error,
            onPressed: () => RowsToolbar._showError(context, error),
            icon: const Icon(Icons.error_outline),
          )
        else if (state.blocked case final blocked?)
          Tooltip(
            message: RowsToolbar._blocked(l, blocked),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                blocked is ReadOnlySource
                    ? Icons.lock_outline
                    : Icons.edit_off_outlined,
                size: 18,
                color: colors.outline,
              ),
            ),
          )
        else if (RowsToolbar._keyNotice(l, state.key) case final notice?)
          Tooltip(
            message: notice,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.info_outline, size: 18, color: colors.outline),
            ),
          ),
      ],
    );
  }
}

/// The transaction mode, and in a transaction its commit and rollback.
class const _TransactionControls({
  required final TableEditorState state,
  required final ValueChanged<TransactionMode> onMode,
  required final void Function({required bool commit}) onFinish,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    const gap = SizedBox(width: 4);
    return Row(
      mainAxisSize: .min,
      children: [
        MenuButton<TransactionMode>(
          selected: state.mode,
          enabled: !state.inTransaction && !state.busy,
          onSelected: onMode,
          choices: () => [
            for (final mode in TransactionMode.values)
              Choice(mode, RowsToolbar._modeLabel(l, mode)),
          ],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
            child: Row(
              children: [
                Text(
                  RowsToolbar._modeLabel(l, state.mode),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: state.inTransaction || state.busy
                        ? theme.disabledColor
                        : null,
                  ),
                ),
                const Icon(Icons.arrow_drop_down, size: 18),
              ],
            ),
          ),
        ),
        if (state.inTransaction) ...[
          gap,
          TextButton(
            onPressed: state.busy ? null : () => onFinish(commit: true),
            child: Text(l.commit),
          ),
          TextButton(
            onPressed: state.busy ? null : () => onFinish(commit: false),
            child: Text(l.rollback),
          ),
        ],
      ],
    );
  }
}
