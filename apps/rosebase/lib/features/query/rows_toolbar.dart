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
        TableNotWritable(:final reason) => l.tableNotWritable(reason.name),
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
    final colors = Theme.of(context).colorScheme;
    final keymap = ref.watch(keymapProvider);
    final idle = query.connected && !query.isRunning;
    final edits = editing;
    final l = context.l10n;
    String? keys(CommandSpec command) => keymap.primary(command)?.label;
    // Another page would drop the pending changes.
    final canPage = idle && !(edits?.state.hasChanges ?? false) && !counting;
    final canExport = query.table != null && !query.isRunning;
    final listed = columns;

    return FocusBlock(
      kind: WorkspaceBlock.toolbar,
      child: PanelHeader(
        padding: EdgeInsets.zero,
        child: ToolbarRow(
          actions: [
            ..._pagingActions(context, canPage: canPage),
            ToolbarAction(
              label: l.reloadTooltip,
              icon: Icons.refresh,
              detail: switch (reloadCommand) {
                final command? => keys(command),
                null => null,
              },
              onPressed: idle ? onReload : null,
              startsGroup: true,
              child: _ToolbarButton(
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
            ),
            ToolbarAction(
              label: l.autoRefresh,
              icon: Icons.schedule,
              detail: switch (refreshEvery) {
                final every? => _interval(l, every),
                null => l.autoRefreshOff,
              },
              choices: switch (onAutoRefresh) {
                final onAutoRefresh? => () => [
                  Choice(() => onAutoRefresh(null), l.autoRefreshOff),
                  for (final d in _refreshIntervals)
                    Choice(
                      () => onAutoRefresh(d),
                      l.everyInterval(_interval(l, d)),
                    ),
                ],
                null => null,
              },
              child: MenuButton<Duration?>(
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
            ),
            ToolbarAction(
              label: l.stopTooltip,
              icon: Icons.stop,
              detail: keys(DbCommand.stopQuery),
              onPressed: query.isRunning || query.isPaused ? onStop : null,
              child: _ToolbarButton(
                l.withShortcut(
                  l.stopTooltip,
                  keymap.primary(DbCommand.stopQuery),
                ),
                Icons.stop,
                query.isRunning || query.isPaused ? onStop : null,
              ),
            ),
            if (edits != null) ..._editingActions(context, keymap, edits),
            if (onHistory case final onHistory?)
              ToolbarAction(
                label: l.historyTooltip,
                icon: Icons.history,
                detail: keys(DbCommand.openHistory),
                onPressed: onHistory,
                startsGroup: true,
                child: _ToolbarButton(
                  l.withShortcut(
                    l.historyTooltip,
                    keymap.primary(DbCommand.openHistory),
                  ),
                  Icons.history,
                  onHistory,
                ),
              ),
            ToolbarAction(
              label: l.export,
              icon: Icons.download,
              choices: canExport
                  ? () => [
                      for (final f in ExportFormat.values)
                        Choice(() => onExport(f), exportFormatLabel(l, f)),
                    ]
                  : null,
              startsGroup: true,
              child: ExportButton(enabled: canExport, onExport: onExport),
            ),
            if (edits != null)
              ToolbarAction(
                label: l.importTooltip,
                icon: Icons.upload,
                onPressed: edits.state.canEdit ? edits.onImport : null,
                child: _ToolbarButton(
                  l.importTooltip,
                  Icons.upload,
                  edits.state.canEdit ? edits.onImport : null,
                ),
              ),
            ToolbarAction(
              label: l.valuePanelTooltip,
              icon: Icons.vertical_split_outlined,
              onPressed: controls.toggleValue,
              startsGroup: true,
              child: IconButton(
                tooltip: l.valuePanelTooltip,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                isSelected: controls.showValue,
                onPressed: controls.toggleValue,
                icon: const Icon(Icons.vertical_split_outlined),
              ),
            ),
            if (listed != null)
              ToolbarAction(
                label: l.columnListTooltip,
                icon: Icons.view_column_outlined,
                choices: query.table != null && listed.isNotEmpty
                    ? () => [
                        for (final column in listed)
                          Choice(
                            () => controls.goToColumn(column.name),
                            column.name,
                            detail: column.detail,
                          ),
                      ]
                    : null,
                child: MenuButton<String>(
                  tooltip: l.columnListTooltip,
                  searchHint: l.columnListSearchHint,
                  visualDensity: VisualDensity.compact,
                  enabled: query.table != null,
                  icon: const Icon(Icons.view_column_outlined),
                  choices: () => [
                    for (final column in listed)
                      Choice(column.name, column.name, detail: column.detail),
                  ],
                  onSelected: controls.goToColumn,
                ),
              ),
            ToolbarAction(
              label: l.viewOptionsTooltip,
              icon: Icons.visibility_outlined,
              choices: () => [
                for (final option in _ViewOption.values)
                  Choice(
                    () => _apply(option),
                    option.label(l),
                    alsoMatches: option.label(englishStrings),
                  ),
              ],
              child: MenuButton<_ViewOption>(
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
                onSelected: _apply,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _apply(_ViewOption option) => switch (option) {
    _ViewOption.transpose => controls.toggleTransposed(),
  };

  /// The pages: first, previous, the range shown with the page size, the
  /// count, next and last.
  List<ToolbarAction> _pagingActions(
    BuildContext context, {
    required bool canPage,
  }) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final size = page.size;
    final first = canPage && _offset > 0 ? () => onPage(0) : null;
    final previous = canPage && _offset > 0 && size != null
        ? () => onPage(_offset - size)
        : null;
    final next = canPage && page.hasNext && size != null
        ? () => onPage(_offset + size)
        : null;
    final last =
        canPage &&
            size != null &&
            (page.hasNext || (total != null && _offset + size < total!))
        ? onLastPage
        : null;
    final count = query.connected && !counting ? onCount : null;
    return [
      ToolbarAction(
        label: l.firstPage,
        icon: Icons.first_page,
        onPressed: first,
        child: _ToolbarButton(l.firstPage, Icons.first_page, first),
      ),
      ToolbarAction(
        label: l.previousPage,
        icon: Icons.chevron_left,
        onPressed: previous,
        child: _ToolbarButton(l.previousPage, Icons.chevron_left, previous),
      ),
      ToolbarAction(
        label: l.pageSize,
        icon: Icons.format_list_numbered,
        detail: _range(l),
        choices: () => [
          for (final rows in DbSettings.pageSizes)
            Choice(
              () => onPageSize(rows),
              rows == null ? l.pageSizeAll : groupDigits(rows),
            ),
        ],
        child: MenuButton<int?>(
          tooltip: l.pageSize,
          selected: query.pageSize,
          onSelected: onPageSize,
          choices: () => [
            for (final rows in DbSettings.pageSizes)
              Choice(rows, rows == null ? l.pageSizeAll : groupDigits(rows)),
          ],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
            child: Row(
              children: [
                Text(_range(l), style: theme.textTheme.bodySmall),
                const Icon(Icons.arrow_drop_down, size: 18),
              ],
            ),
          ),
        ),
      ),
      if (_of(l) case final of?)
        ToolbarAction(
          label: l.countRows,
          icon: Icons.numbers,
          detail: of,
          onPressed: count,
          child: Tooltip(
            message: l.countRows,
            child: InkWell(
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: count,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Text(of, style: theme.textTheme.bodySmall),
              ),
            ),
          ),
        ),
      ToolbarAction(
        label: l.nextPage,
        icon: Icons.chevron_right,
        onPressed: next,
        child: _ToolbarButton(l.nextPage, Icons.chevron_right, next),
      ),
      ToolbarAction(
        label: l.lastPage,
        icon: Icons.last_page,
        onPressed: last,
        child: _ToolbarButton(l.lastPage, Icons.last_page, last),
      ),
    ];
  }

  /// The table tab's actions: the edit state, add, delete, revert,
  /// preview, submit, the transaction mode, the DDL.
  List<ToolbarAction> _editingActions(
    BuildContext context,
    Keymap keymap,
    RowsEditing e,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = context.l10n;
    String? keys(CommandSpec command) => keymap.primary(command)?.label;
    final state = e.state;
    final edit = state.canEdit;
    final pending = state.hasChanges && !state.busy;
    final count = state.table?.edits.count ?? 0;
    final canChooseMode = !state.inTransaction && !state.busy;
    final finishing = state.busy ? null : e.onFinish;
    final status = _EditStatus.of(l, state);
    final addRow = edit ? controls.addRow : null;
    final deleteRows = edit ? controls.deleteSelectedRows : null;
    return [
      if (status != null)
        ToolbarAction(
          label: status.message,
          icon: status.icon,
          onPressed: switch (state.error) {
            final error? => () => _showError(context, error),
            null => null,
          },
          startsGroup: true,
          child: _EditStatus(state),
        ),
      ToolbarAction(
        label: l.addRowTooltip,
        icon: Icons.add,
        detail: keys(DbCommand.addRow),
        onPressed: addRow,
        startsGroup: status == null,
        child: _ToolbarButton(
          l.withShortcut(l.addRowTooltip, keymap.primary(DbCommand.addRow)),
          Icons.add,
          addRow,
        ),
      ),
      ToolbarAction(
        label: l.deleteRowsTooltip,
        icon: Icons.remove,
        detail: keys(DbCommand.deleteRows),
        onPressed: deleteRows,
        child: _ToolbarButton(
          l.withShortcut(
            l.deleteRowsTooltip,
            keymap.primary(DbCommand.deleteRows),
          ),
          Icons.remove,
          deleteRows,
        ),
      ),
      ToolbarAction(
        label: l.revertTooltip,
        icon: Icons.undo,
        detail: keys(DbCommand.revertChanges),
        onPressed: pending ? e.onRevert : null,
        child: _ToolbarButton(
          l.withShortcut(
            l.revertTooltip,
            keymap.primary(DbCommand.revertChanges),
          ),
          Icons.undo,
          pending ? e.onRevert : null,
        ),
      ),
      ToolbarAction(
        label: l.previewChangesTooltip,
        icon: Icons.preview_outlined,
        onPressed: pending ? e.onPreview : null,
        child: _ToolbarButton(
          l.previewChangesTooltip,
          Icons.preview_outlined,
          pending ? e.onPreview : null,
        ),
      ),
      ToolbarAction(
        label: l.submitTooltip,
        icon: Icons.arrow_upward,
        detail: count > 0 ? '$count' : null,
        onPressed: pending ? e.onSubmit : null,
        child: IconButton(
          tooltip: l.withShortcut(
            l.submitTooltip,
            keymap.primary(DbCommand.runQuery),
          ),
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: pending ? e.onSubmit : null,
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
      ),
      ToolbarAction(
        label: _modeLabel(l, state.mode),
        icon: Icons.swap_horiz,
        choices: canChooseMode
            ? () => [
                for (final mode in TransactionMode.values)
                  Choice(() => e.onMode(mode), _modeLabel(l, mode)),
              ]
            : null,
        startsGroup: true,
        child: MenuButton<TransactionMode>(
          selected: state.mode,
          enabled: canChooseMode,
          onSelected: e.onMode,
          choices: () => [
            for (final mode in TransactionMode.values)
              Choice(mode, _modeLabel(l, mode)),
          ],
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
            child: Row(
              children: [
                Text(
                  _modeLabel(l, state.mode),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: canChooseMode ? null : theme.disabledColor,
                  ),
                ),
                const Icon(Icons.arrow_drop_down, size: 18),
              ],
            ),
          ),
        ),
      ),
      if (state.inTransaction) ...[
        ToolbarAction(
          label: l.commit,
          icon: Icons.check,
          onPressed: finishing == null ? null : () => finishing(commit: true),
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: TextButton(
              onPressed: finishing == null
                  ? null
                  : () => finishing(commit: true),
              child: Text(l.commit),
            ),
          ),
        ),
        ToolbarAction(
          label: l.rollback,
          icon: Icons.close,
          onPressed: finishing == null ? null : () => finishing(commit: false),
          child: TextButton(
            onPressed: finishing == null
                ? null
                : () => finishing(commit: false),
            child: Text(l.rollback),
          ),
        ),
      ],
      ToolbarAction(
        label: 'DDL',
        icon: Icons.code,
        onPressed: e.onDdl,
        startsGroup: true,
        child: TextButton(
          onPressed: e.onDdl,
          // The colour of the toolbar's icons, not the accent.
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: colors.onSurfaceVariant,
          ),
          child: const Text('DDL'),
        ),
      ),
    ];
  }
}

/// A column as the toolbar's list shows it: its name, then its type and
/// keys.
typedef ListedColumn = ({String name, String detail});

/// WHERE and ORDER BY of the rows' query in one frame, each after its
/// keyword, completing the column names; Enter applies both.
class const FilterBar({
  super.key,
  required final TextEditingController where,
  required final TextEditingController orderBy,
  required final List<({String name, String type})> columns,
  required final String Function(Suggestion column) insertText,
  required final VoidCallback onApply,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState() extends ConsumerState<FilterBar> {
  /// One of the fields has the keyboard: the frame turns the accent colour.
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final code = AppFonts.of(context).code;
    final keys = ref.watch(
      keymapProvider.select((k) => k.primary(DbCommand.runQuery)?.label),
    );
    Widget keyword(String text) => Text(
      text,
      style: TextStyle(
        fontFamily: code,
        fontSize: font.text(11),
        fontWeight: .w600,
        color: shades.keyword,
      ),
    );
    // The keyword stands before its field, inside it: a click on it puts
    // the caret there, and it names the field.
    Widget field(TextEditingController controller, String label) =>
        CompletionField(
          controller: controller,
          suggest: (text, caret) => suggestColumns(text, caret, widget.columns),
          insertText: widget.insertText,
          onSubmitted: (_) => widget.onApply(),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontFamily: code,
            fontSize: font.text(12.5),
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: keyword(label),
            ),
            prefixIconConstraints: const BoxConstraints(),
          ),
        );
    return FocusBlock(
      kind: WorkspaceBlock.editor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: Container(
            height: font.scale(32),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: shades.panel,
              border: Border.all(color: _focused ? shades.accent : shades.line),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              spacing: 8,
              children: [
                Icon(Icons.filter_alt_outlined, size: 16, color: shades.muted),
                Expanded(flex: 2, child: field(widget.where, 'WHERE')),
                Container(width: 1, height: 16, color: shades.line),
                Expanded(child: field(widget.orderBy, 'ORDER BY')),
                if (keys != null) KeyHint(keys),
              ],
            ),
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

/// Why the rows cannot be edited, or how they are found: an icon, since the
/// toolbar has no room for a sentence.
class const _EditStatus(final TableEditorState state) extends StatelessWidget {
  /// What the status says and its icon; null when there is nothing to say.
  static ({String message, IconData icon})? of(
    AppLocalizations l,
    TableEditorState state,
  ) {
    if (state.error case final error?) {
      return (
        message: RowsToolbar._failure(l, error),
        icon: Icons.error_outline,
      );
    }
    if (state.blocked case final blocked?) {
      return (
        message: RowsToolbar._blocked(l, blocked),
        icon: blocked is ReadOnlySource || blocked is TableNotWritable
            ? Icons.lock_outline
            : Icons.edit_off_outlined,
      );
    }
    if (RowsToolbar._keyNotice(l, state.key) case final notice?) {
      return (message: notice, icon: Icons.info_outline);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final status = of(context.l10n, state);
    if (status == null) return const SizedBox.shrink();
    // An icon: the toolbar has no room for a sentence, which would be cut
    // off on a narrow window.
    if (state.error case final error?) {
      return IconButton(
        tooltip: status.message,
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        color: colors.error,
        onPressed: () => RowsToolbar._showError(context, error),
        icon: Icon(status.icon),
      );
    }
    return Tooltip(
      message: status.message,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Icon(status.icon, size: 18, color: colors.outline),
      ),
    );
  }
}
