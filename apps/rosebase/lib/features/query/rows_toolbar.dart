import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/gliding_scroll.dart';
import 'package:rose_ui/panel.dart';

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
class RowsEditing {
  const RowsEditing({
    required this.state,
    required this.onRevert,
    required this.onSubmit,
    required this.onMode,
    required this.onFinish,
    required this.onPreview,
    required this.onDdl,
    required this.onImport,
  });

  final TableEditorState state;
  final VoidCallback onRevert;
  final VoidCallback onSubmit;
  final ValueChanged<TransactionMode> onMode;
  final void Function({required bool commit}) onFinish;
  final VoidCallback onPreview;
  final VoidCallback onDdl;
  final VoidCallback onImport;
}

/// The toolbar over a grid of rows read page by page: pages and their
/// size, the count, reload, auto-refresh, stop, export, the value panel,
/// and for a table tab [editing].
class RowsToolbar extends ConsumerWidget {
  const RowsToolbar({
    super.key,
    required this.query,
    required this.page,
    required this.controls,
    required this.total,
    required this.counting,
    required this.refreshEvery,
    required this.onPageSize,
    required this.onPage,
    required this.onLastPage,
    required this.onCount,
    required this.onReload,
    required this.onAutoRefresh,
    required this.onStop,
    required this.onExport,
    this.reloadCommand,
    this.editing,
    this.onHistory,
  });

  final QueryTabState query;
  final RowsPage page;
  final ResultPanelControls controls;
  final int? total;
  final bool counting;
  final Duration? refreshEvery;
  final ValueChanged<int?> onPageSize;

  /// Shows the page that starts at the given row.
  final ValueChanged<int> onPage;
  final VoidCallback onLastPage;

  /// Null when the rows cannot be counted.
  final VoidCallback? onCount;

  /// Null, with [onAutoRefresh], when the rows cannot be read again.
  final VoidCallback? onReload;
  final ValueChanged<Duration?>? onAutoRefresh;

  /// The command whose shortcut reloads, named in the tooltip.
  final CommandSpec? reloadCommand;
  final VoidCallback onStop;
  final ValueChanged<ExportFormat> onExport;
  final RowsEditing? editing;

  /// Shows the queries the tab ran; null leaves the button out.
  final VoidCallback? onHistory;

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
        null || RowKeyKind.primaryKey || RowKeyKind.uniqueIndex => null,
        RowKeyKind.allValues => l.rowsFoundByValues,
      };

  static String _failure(AppLocalizations l, EditFailure failure) =>
      switch (failure) {
        EditRejected(:final message) => message,
        RowCountMismatch(:final statement, :final changed) =>
          l.rowCountMismatch(statement, changed),
        EditRefused(:final reason) => switch (reason) {
          ExecuteRefusal.notConnected => l.refusedNotConnected,
          ExecuteRefusal.queryRunning => l.refusedQueryRunning,
        },
      };

  static Future<void> _showError(BuildContext context, String error) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.changesNotWritten),
          content: Alert(kind: AlertKind.error, message: error),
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
        TransactionMode.auto => l.transactionAuto,
        TransactionMode.manual => l.transactionManual,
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
    final size = page.size;
    final total = this.total;
    // Another page would drop the pending changes.
    final canPage = idle && !(edits?.state.hasChanges ?? false) && !counting;
    Widget separator() =>
        const SizedBox(height: 20, child: VerticalDivider(width: 12));
    Widget button(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
          icon: Icon(icon),
        );

    return PanelHeader(
      padding: EdgeInsets.zero,
      child: GlidingScroll(
        builder: (context, scroll) => SingleChildScrollView(
          controller: scroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              button(
                l.firstPage,
                Icons.first_page,
                canPage && _offset > 0 ? () => onPage(0) : null,
              ),
              button(
                l.previousPage,
                Icons.chevron_left,
                canPage && _offset > 0 && size != null
                    ? () => onPage(_offset - size)
                    : null,
              ),
              MenuButton<int?>(
                tooltip: l.pageSize,
                selected: query.pageSize,
                onSelected: onPageSize,
                choices: () => [
                  for (final rows in DbSettings.pageSizes)
                    Choice(
                      rows,
                      rows == null ? l.pageSizeAll : groupDigits(rows),
                    ),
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
              if (_of(l) case final of?)
                Tooltip(
                  message: l.countRows,
                  child: InkWell(
                    onTap: query.connected && !counting ? onCount : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Text(of, style: theme.textTheme.bodySmall),
                    ),
                  ),
                ),
              button(
                l.nextPage,
                Icons.chevron_right,
                canPage && page.hasNext && size != null
                    ? () => onPage(_offset + size)
                    : null,
              ),
              button(
                l.lastPage,
                Icons.last_page,
                canPage &&
                        size != null &&
                        (page.hasNext ||
                            (total != null && _offset + size < total))
                    ? onLastPage
                    : null,
              ),
              separator(),
              button(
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
              button(
                l.withShortcut(
                  l.stopTooltip,
                  keymap.primary(DbCommand.stopQuery),
                ),
                Icons.stop,
                query.isRunning || query.isPaused ? onStop : null,
              ),
              if (edits != null) ..._editing(context, ref, edits),
              if (onHistory case final onHistory?) ...[
                separator(),
                button(
                  l.withShortcut(
                    l.historyTooltip,
                    keymap.primary(DbCommand.openHistory),
                  ),
                  Icons.history,
                  onHistory,
                ),
              ],
              separator(),
              ExportButton(
                enabled: query.table != null && !query.isRunning,
                onExport: onExport,
              ),
              if (edits != null)
                button(
                  l.importTooltip,
                  Icons.upload,
                  edits.state.canEdit ? edits.onImport : null,
                ),
              separator(),
              IconButton(
                tooltip: l.valuePanelTooltip,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                isSelected: controls.showValue,
                onPressed: controls.toggleValue,
                icon: const Icon(Icons.vertical_split_outlined),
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
    );
  }

  /// The table tab's controls: the edit state, add, delete, revert,
  /// preview, submit, the transaction mode, the DDL.
  List<Widget> _editing(BuildContext context, WidgetRef ref, RowsEditing e) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final keymap = ref.watch(keymapProvider);
    final l = context.l10n;
    final editing = e.state;
    final edit = editing.canEdit;
    final pending = editing.hasChanges && !editing.busy;
    final count = editing.table?.edits.count ?? 0;
    const gap = SizedBox(width: 4);
    Widget separator() =>
        const SizedBox(height: 20, child: VerticalDivider(width: 12));
    Widget button(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
          icon: Icon(icon),
        );
    final RowsEditing(
      :onRevert,
      :onPreview,
      :onSubmit,
      :onMode,
      :onFinish,
      :onDdl,
    ) = e;
    return [
      separator(),
      // An icon: the toolbar has no room for a sentence, which would
      // be cut off on a narrow window.
      if (editing.error case final error?)
        IconButton(
          tooltip: _failure(l, error),
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          color: colors.error,
          onPressed: () => _showError(context, _failure(l, error)),
          icon: const Icon(Icons.error_outline),
        )
      else if (editing.blocked case final blocked?)
        Tooltip(
          message: _blocked(l, blocked),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.edit_off_outlined,
              size: 18,
              color: colors.outline,
            ),
          ),
        )
      else if (_keyNotice(l, editing.key) case final notice?)
        Tooltip(
          message: notice,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.info_outline, size: 18, color: colors.outline),
          ),
        ),
      button(
        l.withShortcut(l.addRowTooltip, keymap.primary(DbCommand.addRow)),
        Icons.add,
        edit ? controls.addRow : null,
      ),
      button(
        l.withShortcut(
          l.deleteRowsTooltip,
          keymap.primary(DbCommand.deleteRows),
        ),
        Icons.remove,
        edit ? controls.deleteSelectedRows : null,
      ),
      button(
        l.withShortcut(
          l.revertTooltip,
          keymap.primary(DbCommand.revertChanges),
        ),
        Icons.undo,
        pending ? onRevert : null,
      ),
      button(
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
      separator(),
      MenuButton<TransactionMode>(
        selected: editing.mode,
        enabled: !editing.inTransaction && !editing.busy,
        onSelected: onMode,
        choices: () => [
          for (final mode in TransactionMode.values)
            Choice(mode, _modeLabel(l, mode)),
        ],
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 0, 6),
          child: Row(
            children: [
              Text(
                _modeLabel(l, editing.mode),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: editing.inTransaction || editing.busy
                      ? theme.disabledColor
                      : null,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
      if (editing.inTransaction) ...[
        gap,
        TextButton(
          onPressed: editing.busy ? null : () => onFinish(commit: true),
          child: Text(l.commit),
        ),
        TextButton(
          onPressed: editing.busy ? null : () => onFinish(commit: false),
          child: Text(l.rollback),
        ),
      ],
      separator(),
      TextButton(
        onPressed: onDdl,
        // The colour of the toolbar's icons, not the accent.
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          foregroundColor: colors.onSurfaceVariant,
        ),
        child: const Text('DDL'),
      ),
    ];
  }
}

/// WHERE and ORDER BY of the rows' query, completing the column names;
/// Enter applies both.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.where,
    required this.orderBy,
    required this.columns,
    required this.insertText,
    required this.onApply,
  });

  final TextEditingController where;
  final TextEditingController orderBy;
  final List<({String name, String type})> columns;
  final String Function(Suggestion column) insertText;
  final VoidCallback onApply;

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
    return Padding(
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
    );
  }
}

/// A way to show the rows, ticked in the view menu while it applies.
enum _ViewOption {
  /// The rows as columns and the columns as rows.
  transpose;

  String label(AppLocalizations l) => switch (this) {
    transpose => l.viewTranspose,
  };
}
