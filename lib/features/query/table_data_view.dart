import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/choice_menu.dart';
import '../../app/commands.dart';
import '../../app/file_dialogs.dart';
import '../../app/panel.dart';
import '../../app/tab_focus.dart';
import '../../core/order_by.dart';
import '../../core/sorting.dart';
import '../../core/table_export.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/edit_statements.dart';
import '../../drivers/query_all.dart';
import '../../l10n/l10n.dart';
import '../../state/connection_providers.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/schema_providers.dart';
import '../../state/settings.dart';
import '../../state/table_editor.dart';
import '../../state/workspace.dart';
import '../editor/completion_field.dart';
import '../editor/sql_completion.dart';
import '../editor/sql_highlight.dart';
import '../results/export_result.dart';
import 'result_panel.dart';

/// A table's rows in their own tab, fetched page by page, with a toolbar
/// to page, filter, sort, edit, export and import them.
class TableDataView extends ConsumerStatefulWidget {
  const TableDataView({super.key, required this.tab});

  final TableTab tab;

  @override
  ConsumerState<TableDataView> createState() => _TableDataViewState();
}

class _TableDataViewState extends ConsumerState<TableDataView> {
  late final _where = SqlHighlightController(widget.tab.profile.driver);
  late final _orderBy = SqlHighlightController(widget.tab.profile.driver);

  /// Reloads while it is set; see [_autoRefresh].
  Timer? _refreshTimer;
  Duration? _refreshEvery;

  /// Rows that pass the filter, once counted or once the last page was
  /// read; reset by a reload.
  int? _total;
  bool _counting = false;

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  TableEditorNotifier get _editor =>
      ref.read(tableEditorProvider(_editorKey).notifier);

  late final TableEditorKey _editorKey = (
    tabId: widget.tab.id,
    profileId: widget.tab.profile.id,
    schema: widget.tab.schema,
    table: widget.tab.table,
  );

  @override
  void initState() {
    super.initState();
    // The filter applied in the last session (`docs/architecture.md#session`).
    final filter = ref.read(queryTabProvider(widget.tab.id)).filter;
    _where.text = filter.where;
    _orderBy.text = filter.orderBy;
    // Providers cannot change while the tree builds: load after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(workspaceProvider).activeId == widget.tab.id) {
        _load();
      }
    });
  }

  /// The rows are read when the tab is first shown: tabs opened again on
  /// start do not all query their tables at once.
  bool _loaded = false;

  /// The result panel's controls, from its last build.
  ResultPanelControls? _controls;
  ValueNotifier<int>? _focusRequests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requests = TabFocusScope.of(context)?.contentFocusRequests;
    if (requests != _focusRequests) {
      _focusRequests?.removeListener(_takeFocusIfActive);
      _focusRequests = requests?..addListener(_takeFocusIfActive);
    }
  }

  /// Enter in the tab list gives the keyboard to the grid.
  void _takeFocusIfActive() {
    if (ref.read(workspaceProvider).activeId == widget.tab.id) {
      _controls?.focusGrid();
    }
  }

  @override
  void dispose() {
    _focusRequests?.removeListener(_takeFocusIfActive);
    _refreshTimer?.cancel();
    _where.dispose();
    _orderBy.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    if (!ref.read(queryTabProvider(widget.tab.id)).connected) {
      await _query.open(widget.tab.profile);
      // The tab may close while it connects.
      if (!mounted) return;
    }
    await _reload();
  }

  /// Where the shown page starts.
  int get _offset =>
      ref.read(queryTabProvider(widget.tab.id)).page?.offset ?? 0;

  /// Reads the rows again with the WHERE and ORDER BY as typed, from
  /// [offset] (the shown page's by default).
  Future<void> _reload({int? offset}) {
    _query.setFilter((where: _where.text, orderBy: _orderBy.text));
    setState(() => _total = null);
    return _showPage(offset ?? _offset);
  }

  /// Opens the console for this table that holds [kind]'s statements.
  void _openConsole(TableConsole kind, {String? sql}) => ref
      .read(workspaceProvider.notifier)
      .openTableConsole(
        widget.tab.profile,
        kind,
        widget.tab.table,
        schema: widget.tab.schema,
        sql: sql,
      );

  void _previewChanges() {
    final statements = _editor.statements();
    if (statements.isEmpty) return;
    _openConsole(
      TableConsole.changes,
      sql: statements.map((s) => '$s;').join('\n'),
    );
  }

  /// Shows the page at [offset] with the applied filter; the count stays.
  Future<void> _showPage(int offset) => _query.showTable(
    widget.tab.table,
    schema: widget.tab.schema,
    offset: math.max(0, offset),
  );

  /// Counts the rows if needed, then shows the page that holds the last.
  Future<void> _lastPage() async {
    final size = ref.read(queryTabProvider(widget.tab.id)).pageSize;
    if (size == null) return;
    if (_total == null) await _countRows();
    final total = _total;
    if (total == null || !mounted) return;
    await _showPage(total == 0 ? 0 : (total - 1) ~/ size * size);
  }

  /// Ctrl+Enter writes pending changes; without any it reloads.
  void _submitOrReload() {
    if (ref.read(tableEditorProvider(_editorKey)).hasChanges) {
      _editor.submit();
    } else {
      _reload();
    }
  }

  /// A new page size keeps the first shown row on the shown page.
  void _setPageSize(int? rows) {
    final offset = _offset;
    _query.setPageSize(rows);
    _showPage(rows == null ? 0 : offset ~/ rows * rows);
  }

  /// Reloads every [every] while the rows are idle and unchanged; null
  /// stops.
  void _autoRefresh(Duration? every) {
    _refreshTimer?.cancel();
    _refreshTimer = every == null
        ? null
        : Timer.periodic(every, (_) {
            final state = ref.read(queryTabProvider(widget.tab.id));
            final editing = ref.read(tableEditorProvider(_editorKey));
            if (state.connected &&
                !state.isRunning &&
                !editing.hasChanges &&
                !editing.busy) {
              _reload();
            }
          });
    setState(() => _refreshEvery = every);
  }

  /// Counts the rows on a connection of its own: the tab's connection may
  /// hold a paused result, and a count of a large table takes a while.
  Future<void> _countRows() async {
    final dialect = _query.dialect;
    if (dialect == null || _counting) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _counting = true);
    DatabaseConnection? connection;
    try {
      connection = await ref.read(connectionOpenerProvider)(widget.tab.profile);
      if (!mounted) return;
      final count = await queryAll(
        connection,
        dialect.countAll(
          widget.tab.table,
          schema: widget.tab.schema,
          where: ref.read(queryTabProvider(widget.tab.id)).filter.where,
        ),
      );
      if (mounted) setState(() => _total = int.tryParse(count.format(0, 0)));
    } on SqlError catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.cannotCount('$e'))),
      );
    } finally {
      await connection?.close();
      if (mounted) setState(() => _counting = false);
    }
  }

  Future<void> _export(ExportFormat format) => exportResult(
    context,
    ref,
    tabId: widget.tab.id,
    name: widget.tab.table,
    format: format,
    insertTable:
        _query.dialect?.qualifiedName(
          widget.tab.table,
          schema: widget.tab.schema,
        ) ??
        widget.tab.table,
  );

  /// Adds the rows of a CSV or TSV file as new rows, matched to columns by
  /// the header; they are written on Submit like rows added by hand.
  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));
    final l = context.l10n;
    final path = await ref.read(openFileChooserProvider)(
      label: l.fileTypeDelimited,
      extensions: const ['csv', 'tsv', 'txt'],
      allFilesLabel: l.fileTypeAll,
    );
    if (path == null || !mounted) return;
    final table = ref.read(tableEditorProvider(_editorKey)).table;
    if (table == null) return;
    final DelimitedRows parsed;
    try {
      parsed = parseDelimited(
        await File(path).readAsString(),
        separator: path.toLowerCase().endsWith('.tsv') ? '\t' : ',',
      );
    } on FileSystemException catch (e) {
      return say(l.cannotRead(path, e.message));
    } on DelimitedFormatException catch (e) {
      return say(
        l.cannotRead(path, switch (e.problem) {
          DelimitedProblem.unclosedQuote => l.csvUnclosedQuote,
          DelimitedProblem.quoteInUnquotedField => l.csvQuoteInUnquotedField,
          DelimitedProblem.textAfterQuote => l.csvTextAfterQuotedField,
        }),
      );
    }
    if (!mounted) return;
    final byName = {
      for (var c = 0; c < table.columns.length; c++)
        table.columns[c].name.toLowerCase(): c,
    };
    final unknown = [
      for (final name in parsed.header)
        if (!byName.containsKey(name.toLowerCase())) name,
    ];
    if (parsed.header.isEmpty || unknown.isNotEmpty) {
      return say(
        parsed.header.isEmpty
            ? l.fileIsEmpty(path)
            : l.noSuchColumns(widget.tab.table, unknown.join(', ')),
      );
    }
    final columns = [for (final n in parsed.header) byName[n.toLowerCase()]!];
    final rows = <Map<int, String?>>[];
    for (var i = 0; i < parsed.rows.length; i++) {
      final fields = parsed.rows[i];
      if (fields.length != columns.length) {
        return say(
          l.importFieldCountMismatch(i + 1, fields.length, columns.length),
        );
      }
      rows.add({
        for (var c = 0; c < columns.length; c++) columns[c]: fields[c],
      });
    }
    final added = _editor.importRows(rows);
    if (added != null) {
      say(l.importedRows(added));
    }
  }

  /// A click on [column]'s sort icon: the column's next direction goes into
  /// ORDER BY, alone or, with [add], after the columns sorted already, and
  /// the first page is read again. The WHERE stays the applied one. Waits
  /// while changes are pending.
  Future<void> _sort(String column, {required bool add}) async {
    final query = ref.read(queryTabProvider(widget.tab.id));
    if (query.isRunning) return;
    // The rows read again would drop the pending changes, as paging would.
    if (ref.read(tableEditorProvider(_editorKey)).hasChanges) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.submitBeforeSorting)));
      return;
    }
    final applied = query.filter;
    final current = parseOrderBy(applied.orderBy)
        .where((t) => t.sorts(column))
        .firstOrNull
        ?.direction;
    final orderBy = sortColumn(
      applied.orderBy,
      column,
      written: switch (_query.dialect) {
        final dialect? => typedName(column, dialect),
        null => column,
      },
      direction: SortDirection.after(current),
      keepOthers: add,
    );
    _orderBy.text = orderBy;
    _query.setFilter((where: applied.where, orderBy: orderBy));
    await _showPage(0);
  }

  /// A column name as the filter fields insert it.
  String _typedColumn(Suggestion column) => switch (_query.dialect) {
    final dialect? => typedName(column.word, dialect),
    null => column.word,
  };

  @override
  Widget build(BuildContext context) {
    // A console wrote to the table: the shown page, with the applied
    // filter, is read again.
    ref.listen(
      tableWritesProvider((
        profileId: widget.tab.profile.id,
        schema: widget.tab.schema,
        table: widget.tab.table,
      )),
      (_, _) {
        if (!_loaded) return;
        setState(() => _total = null);
        _showPage(_offset);
      },
    );
    final details = ref.watch(
      tableDetailsProvider((
        profileId: widget.tab.profile.id,
        schema: widget.tab.schema,
        table: widget.tab.table,
      )),
    );
    final columns = <({String name, String type})>[
      for (final c in details.value?.columns ?? const [])
        (name: c.name, type: c.declaredType),
    ];
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _load();
        });
      }
    });
    // A page with nothing after it tells how many rows there are.
    ref.listen(queryTabProvider(widget.tab.id), (_, query) {
      final page = query.page;
      if (_total == null &&
          page != null &&
          query.status == QueryStatus.finished &&
          !query.hasNextPage) {
        setState(() => _total = page.offset + (query.table?.rowCount ?? 0));
      }
    });
    return Actions(
      actions: {
        RunQueryIntent: CallbackAction<RunQueryIntent>(
          onInvoke: (_) => _submitOrReload(),
        ),
        StopQueryIntent: CallbackAction<StopQueryIntent>(
          onInvoke: (_) => _query.cancel(),
        ),
      },
      child: ResultPanel(
        tabId: widget.tab.id,
        editor: _editorKey,
        onSort: _sort,
        toolbar: (controls) {
          _controls = controls;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Toolbar(
                query: ref.watch(queryTabProvider(widget.tab.id)),
                editing: ref.watch(tableEditorProvider(_editorKey)),
                controls: controls,
                total: _total,
                counting: _counting,
                refreshEvery: _refreshEvery,
                onPageSize: _setPageSize,
                onPage: _showPage,
                onLastPage: _lastPage,
                onCount: _countRows,
                onReload: _reload,
                onAutoRefresh: _autoRefresh,
                onStop: _query.cancel,
                onRevert: _editor.revert,
                onSubmit: _editor.submit,
                onMode: _editor.setMode,
                onFinish: _editor.finishTransaction,
                onPreview: _previewChanges,
                onDdl: () => _openConsole(TableConsole.ddl),
                onExport: _export,
                onImport: _import,
              ),
              const Divider(height: 1),
              _FilterBar(
                where: _where,
                orderBy: _orderBy,
                columns: columns,
                insertText: _typedColumn,
                onApply: () => _reload(offset: 0),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({
    required this.query,
    required this.editing,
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
    required this.onRevert,
    required this.onSubmit,
    required this.onMode,
    required this.onFinish,
    required this.onPreview,
    required this.onDdl,
    required this.onExport,
    required this.onImport,
  });

  final QueryTabState query;
  final TableEditorState editing;
  final ResultPanelControls controls;
  final int? total;
  final bool counting;
  final Duration? refreshEvery;
  final ValueChanged<int?> onPageSize;

  /// Shows the page that starts at the given row.
  final ValueChanged<int> onPage;
  final VoidCallback onLastPage;
  final VoidCallback onCount;
  final VoidCallback onReload;
  final ValueChanged<Duration?> onAutoRefresh;
  final VoidCallback onStop;
  final VoidCallback onRevert;
  final VoidCallback onSubmit;
  final ValueChanged<TransactionMode> onMode;
  final void Function({required bool commit}) onFinish;
  final VoidCallback onPreview;
  final VoidCallback onDdl;
  final ValueChanged<ExportFormat> onExport;
  final VoidCallback onImport;

  static const _refreshIntervals = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];

  int get _offset => query.page?.offset ?? 0;

  int get _shown => query.table?.rowCount ?? 0;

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
    if (query.hasNextPage) {
      return l.ofAtLeast(groupDigits(_offset + query.rowsFetched));
    }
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
          content: SelectableText(error),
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
    final edit = editing.canEdit;
    final pending = editing.hasChanges && !editing.busy;
    final l = context.l10n;
    final count = editing.table?.edits.count ?? 0;
    final size = query.page?.size;
    final total = this.total;
    // Another page would drop the pending changes.
    final canPage = idle && !editing.hasChanges && !counting;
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

    return PanelHeader(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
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
                for (final rows in AppSettings.pageSizes)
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
              canPage && query.hasNextPage && size != null
                  ? () => onPage(_offset + size)
                  : null,
            ),
            button(
              l.lastPage,
              Icons.last_page,
              canPage &&
                      size != null &&
                      (query.hasNextPage ||
                          (total != null && _offset + size < total))
                  ? onLastPage
                  : null,
            ),
            separator(),
            button(
              l.withShortcut(l.reloadTooltip, keymap.primary(Command.runQuery)),
              Icons.refresh,
              idle ? onReload : null,
            ),
            MenuButton<Duration?>(
              tooltip: refreshEvery == null
                  ? l.autoRefresh
                  : l.autoRefreshEvery(_interval(l, refreshEvery!)),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.schedule,
                color: refreshEvery == null ? null : colors.primary,
              ),
              selected: refreshEvery,
              onSelected: onAutoRefresh,
              choices: () => [
                Choice(null, l.autoRefreshOff),
                for (final d in _refreshIntervals)
                  Choice(d, l.everyInterval(_interval(l, d))),
              ],
            ),
            button(
              l.withShortcut(l.stopTooltip, keymap.primary(Command.stopQuery)),
              Icons.stop,
              query.isRunning || query.isPaused ? onStop : null,
            ),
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
              ),
            button(
              l.withShortcut(l.addRowTooltip, keymap.primary(Command.addRow)),
              Icons.add,
              edit ? controls.addRow : null,
            ),
            button(
              l.withShortcut(
                l.deleteRowsTooltip,
                keymap.primary(Command.deleteRows),
              ),
              Icons.remove,
              edit ? controls.deleteSelectedRows : null,
            ),
            button(
              l.withShortcut(
                l.revertTooltip,
                keymap.primary(Command.revertChanges),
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
                keymap.primary(Command.runQuery),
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
            separator(),
            ExportButton(
              enabled: query.table != null && !query.isRunning,
              onExport: onExport,
            ),
            button(l.importTooltip, Icons.upload, edit ? onImport : null),
            separator(),
            IconButton(
              tooltip: l.valuePanelTooltip,
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              isSelected: controls.showValue,
              onPressed: controls.toggleValue,
              icon: const Icon(Icons.vertical_split_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

/// WHERE and ORDER BY of the table's query, completing the table's
/// column names; Enter applies both.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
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
