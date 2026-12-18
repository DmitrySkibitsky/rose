import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/file_dialogs.dart';
import '../../core/order_by.dart';
import '../../core/sorting.dart';
import '../../core/table_data.dart';
import '../../core/table_export.dart';
import '../../core/value_filter.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
import '../../drivers/schema.dart';
import '../../drivers/sql_dialect.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/profiles.dart';
import '../explorer/source_color.dart';
import '../../state/connection_providers.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/requests.dart';
import '../../state/schema_providers.dart';
import '../../state/settings.dart';
import '../../state/table_editor.dart';
import '../../state/workspace.dart';
import '../editor/sql_completion.dart';
import '../editor/sql_highlight.dart';
import '../results/export_result.dart';
import 'result_panel.dart';
import 'pending_changes_bar.dart';
import 'rows_toolbar.dart';
import 'table_panel.dart';

/// A table's rows in their own tab, fetched page by page, with a toolbar
/// to page, filter, sort, edit, export and import them.
class const TableDataView({super.key, required final TableTab tab})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<TableDataView> createState() => _TableDataViewState();
}

class _TableDataViewState() extends ConsumerState<TableDataView> {
  late final _where = SqlHighlightController(widget.tab.profile.driver);
  late final _orderBy = SqlHighlightController(widget.tab.profile.driver);

  /// Reloads while it is set; see [_autoRefresh].
  Timer? _refreshTimer;
  Duration? _refreshEvery;

  /// Rows that pass the filter, once counted or once the last page was
  /// read; reset by a reload.
  int? _total;
  bool _counting = false;

  QueryTabState get _queryState => ref.read(queryTabProvider(widget.tab.id));

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  TableEditorNotifier get _editor =>
      ref.read(tableEditorProvider(_editorKey).notifier);

  late final _editorKey = tableEditorKeyOf(widget.tab);

  @override
  void initState() {
    super.initState();
    // The filter applied in the last session
    // (`docs/architecture/003-state.md#session`).
    final filter = ref.read(queryTabProvider(widget.tab.id)).filter;
    _where.text = filter.where;
    _orderBy.text = filter.orderBy;
    // Providers cannot change while the tree builds: load after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(workspaceProvider).activeId == widget.tab.id) {
        unawaited(_load());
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
    _historySearch.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    if (!ref.read(queryTabProvider(widget.tab.id)).connected) {
      await _query.open(widget.tab.profile, schema: widget.tab.schema);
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

  /// What the panel over the grid shows; null while it is closed.
  TablePanel? _panel;
  final _historySearch = FocusNode(debugLabel: 'history search');

  void _showPanel(TablePanel? panel) {
    setState(() => _panel = panel);
    _syncChanges();
  }

  /// Shows the queries this tab ran, the keyboard in their search.
  void _openHistory() {
    _showPanel(.history);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _historySearch.requestFocus();
    });
  }

  void _previewChanges() => _showPanel(.changes);

  /// The script the changes console last got.
  String? _changesScript;

  /// Keeps the changes console's text the statements of the pending
  /// changes while the panel is open: it is a preview of them, so each
  /// change to them replaces it, also with nothing once none are pending.
  void _syncChanges() {
    if (_panel == null) {
      // A panel opened again starts its consoles anew.
      _changesScript = null;
      return;
    }
    final script = _editor.statements().map((s) => '$s;').join('\n');
    if (script == _changesScript) return;
    _changesScript = script;
    ref
        .read(consoleInboxProvider(panelQueryTabId(widget.tab.id, .changes)))
        .replace(script);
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
      _submit();
    } else {
      unawaited(_reload());
    }
  }

  /// Writes the pending changes, first showing their statements to confirm
  /// when the settings ask for it.
  void _submit() {
    if (!ref.read(dbSettingsProvider).confirmSubmit) {
      unawaited(_editor.submit());
      return;
    }
    final l = context.l10n;
    final statements = _editor.statements();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialog) => ConfirmDialog(
          title: l.confirmSubmitTitle(statements.length),
          warning: l.confirmSubmitWarning,
          content: SelectableText(
            statements.map((s) => '$s;').join('\n'),
            style: TextStyle(
              fontFamily: AppFonts.of(dialog).code,
              fontSize: UiFont.of(dialog).text(12.5),
            ),
          ),
          confirmLabel: l.submitTooltip,
          onConfirm: () {
            Navigator.of(dialog).pop();
            unawaited(_editor.submit());
          },
        ),
      ),
    );
  }

  /// A new page size keeps the first shown row on the shown page.
  void _setPageSize(int? rows) {
    final offset = _offset;
    _query.setPageSize(rows);
    unawaited(_showPage(rows == null ? 0 : offset ~/ rows * rows));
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
              unawaited(_reload());
            }
          });
    setState(() => _refreshEvery = every);
  }

  /// Counts the rows on a connection of its own: the tab's connection may
  /// hold a paused result, and a count of a large table takes a while.
  Future<void> _countRows() async {
    final dialect = _queryState.dialect;
    if (dialect == null || _counting) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _counting = true);
    final sql = dialect.countAll(
      TableSource(widget.tab.table, schema: widget.tab.schema),
      where: ref.read(queryTabProvider(widget.tab.id)).filter.where,
    );
    DatabaseConnection? connection;
    final watch = Stopwatch()..start();
    try {
      connection = await ref.read(connectionOpenerProvider)(widget.tab.profile);
      if (!mounted) return;
      final count = await queryAll(connection, sql);
      _query.recordHistory(sql, rows: 1, duration: watch.elapsed);
      if (mounted) setState(() => _total = int.tryParse(count.format(0, 0)));
    } on SqlException catch (e) {
      _query.recordHistory(sql, error: e.message);
      if (!mounted) return;
      showAlert(messenger, .error, context.l10n.cannotCount('$e'));
    } finally {
      await connection?.close();
      if (mounted) setState(() => _counting = false);
    }
  }

  Future<void> _export(ExportFormat format) =>
      exportTabResult(context, ref, widget.tab, format);

  /// Adds the rows of a CSV or TSV file as new rows, matched to columns by
  /// the header; they are written on Submit like rows added by hand.
  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    void fail(String message) => showAlert(messenger, .error, message);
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
      return fail(l.cannotRead(path, e.message));
    } on DelimitedFormatException catch (e) {
      return fail(
        l.cannotRead(path, switch (e.problem) {
          .unclosedQuote => l.csvUnclosedQuote,
          .quoteInUnquotedField => l.csvQuoteInUnquotedField,
          .textAfterQuote => l.csvTextAfterQuotedField,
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
      return fail(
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
        return fail(
          l.importFieldCountMismatch(i + 1, fields.length, columns.length),
        );
      }
      rows.add({
        for (var c = 0; c < columns.length; c++) columns[c]: fields[c],
      });
    }
    final added = _editor.importRows(rows);
    if (added != null) {
      showAlert(messenger, .success, l.importedRows(added));
    }
  }

  /// The tab shows a table, not a view: only a table's structure opens
  /// for a change. Watches the schema's objects, so call it from build.
  bool _isTable() {
    final objects = ref.watch(
      schemaObjectsProvider((
        profileId: widget.tab.profile.id,
        schema: widget.tab.schema,
      )),
    );
    return objects.value?.any(
          (o) => o.name == widget.tab.table && o.kind == .table,
        ) ??
        false;
  }

  void _modifyColumn(String column) => ref
      .read(workspaceProvider.notifier)
      .openStructure(
        widget.tab.profile,
        widget.tab.table,
        schema: widget.tab.schema,
        target: (kind: .column, name: column),
      );

  /// A click on [column]'s sort icon: the column's next direction (or
  /// [direction], from its header's menu) goes into ORDER BY, alone or,
  /// with [add], after the columns sorted already, and the first page is
  /// read again. The WHERE stays the applied one. Waits while changes are
  /// pending.
  Future<void> _sort(
    String column, {
    required bool add,
    SortDirection? direction,
  }) async {
    final query = ref.read(queryTabProvider(widget.tab.id));
    if (query.isRunning) return;
    // The rows read again would drop the pending changes, as paging would.
    if (ref.read(tableEditorProvider(_editorKey)).hasChanges) {
      showAlert(
        ScaffoldMessenger.of(context),
        .warning,
        context.l10n.submitBeforeSorting,
      );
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
      written: switch (_queryState.dialect) {
        final dialect? => typedName(column, dialect),
        null => column,
      },
      direction: direction ?? SortDirection.after(current),
      keepOthers: add,
    );
    _orderBy.text = orderBy;
    _query.setFilter((where: applied.where, orderBy: orderBy));
    await _showPage(0);
  }

  void _showRequestedColumn() {
    final query = _queryState;
    if (query.table == null || query.isRunning) return;
    final column = ref.read(columnRequestProvider.notifier).take(widget.tab.id);
    if (column == null) return;
    // Once the grid shows the rows.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controls?.goToColumn(column);
    });
  }

  /// Adds [condition], from a cell's menu, to the applied filter and reads
  /// the first page again.
  void _filterBy(String condition) {
    _where.text = addCondition(_queryState.filter.where, condition);
    unawaited(_reload(offset: 0));
  }

  /// A column name as the filter fields insert it.
  String _typedColumn(Suggestion column) => switch (_queryState.dialect) {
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
        unawaited(_showPage(_offset));
      },
    );
    ref.listen(
      tableEditorProvider(_editorKey).select((e) => e.revision),
      (_, _) => _syncChanges(),
    );
    final details = ref.watch(
      tableDetailsProvider((
        profileId: widget.tab.profile.id,
        schema: widget.tab.schema,
        table: widget.tab.table,
      )),
    );
    final columns = <({String name, String type})>[
      for (final c in details.value?.columns ?? const <ColumnInfo>[])
        (name: c.name, type: c.declaredType),
    ];
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_load());
        });
      }
    });
    // A column asked for (from the global search) is shown once the rows
    // are there.
    ref.listen(
      columnRequestProvider.select((r) => r[widget.tab.id]),
      (_, column) => _showRequestedColumn(),
    );
    ref.listen(
      queryTabProvider(widget.tab.id).select((s) => s.status),
      (_, _) => _showRequestedColumn(),
    );
    // A page with nothing after it tells how many rows there are.
    ref.listen(queryTabProvider(widget.tab.id), (_, query) {
      final page = query.page;
      if (_total == null &&
          page != null &&
          query.status == .finished &&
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
        OpenHistoryIntent: CallbackAction<OpenHistoryIntent>(
          onInvoke: (_) => _openHistory(),
        ),
      },
      child: Stack(
        children: [
          Positioned.fill(child: _rows(context, columns)),
          if (_panel case final panel?)
            // Only the panel depends on the tab's size: a LayoutBuilder over
            // the rows would build them again on every step of a resize,
            // in every table tab, the hidden ones too.
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) => Align(
                  alignment: Alignment.bottomCenter,
                  child: TableToolPanel(
                    tab: widget.tab,
                    shown: panel,
                    // The toolbar and the filter stay in view.
                    maxHeight: constraints.maxHeight - 120,
                    historySearch: _historySearch,
                    onShow: _showPanel,
                    onClose: () => _showPanel(null),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The table's columns for the toolbar's list, in the definition's order,
  /// each with its type and keys.
  List<ListedColumn> _listedColumns(
    BuildContext context,
    WidgetRef ref,
    QueryTabState query,
  ) {
    final key = (
      profileId: widget.tab.profile.id,
      schema: widget.tab.schema,
      table: widget.tab.table,
    );
    final details = ref.watch(tableDetailsProvider(key)).value;
    // Only the shown tab reads the keys: hidden tabs are built too.
    final shown = ref.watch(
      workspaceProvider.select((w) => w.activeId == widget.tab.id),
    );
    final structure = shown
        ? ref.watch(tableStructureProvider(key)).value
        : null;
    final l = context.l10n;
    final columns = <({String name, String type, bool primary})>[
      if (details != null)
        for (final c in details.columns)
          (name: c.name, type: c.declaredType, primary: c.isPrimaryKey)
      else
        for (final c in query.table?.columns ?? const <ColumnSpec>[])
          (name: c.name, type: '', primary: false),
    ];
    bool unique(String name) =>
        (structure?.keys ?? const <KeyDef>[]).any(
          (k) => !k.primary && k.columns.length == 1 && k.columns[0] == name,
        ) ||
        (details?.indexes ?? const <IndexInfo>[]).any(
          (i) => i.unique && i.columns.length == 1 && i.columns[0] == name,
        );
    Iterable<String> references(String name) sync* {
      for (final fk in structure?.foreignKeys ?? const <ForeignKeyDef>[]) {
        final at = fk.columns.indexOf(name);
        if (at < 0) continue;
        final table = switch (fk.targetSchema) {
          final schema? => '$schema.${fk.targetTable}',
          null => fk.targetTable,
        };
        yield at < fk.targetColumns.length
            ? '→ $table.${fk.targetColumns[at]}'
            : '→ $table';
      }
    }

    return [
      for (final c in columns)
        (
          name: c.name,
          detail: [
            if (c.type.isNotEmpty) c.type,
            if (c.primary) l.columnListPrimaryKey,
            if (!c.primary && unique(c.name)) l.treeUniqueIndex,
            ...references(c.name),
          ].join(' · '),
        ),
    ];
  }

  /// The toolbar, the filter and the grid.
  Widget _rows(
    BuildContext context,
    List<({String name, String type})> columns,
  ) => ResultPanel(
    tabId: widget.tab.id,
    editor: _editorKey,
    onSort: _sort,
    onModifyColumn: _isTable() ? _modifyColumn : null,
    onFilter: _filterBy,
    insertTable: _queryState.dialect?.qualifiedName(
      widget.tab.table,
      schema: widget.tab.schema,
    ),
    toolbar: (controls) {
      _controls = controls;
      // Its own consumer: the toolbar is built inside the result panel's
      // build, and a watch through this state's ref there would rebuild
      // the whole tab.
      return Consumer(
        builder: (context, ref, _) {
          final query = ref.watch(queryTabProvider(widget.tab.id));
          final editing = RowsEditing(
            state: ref.watch(tableEditorProvider(_editorKey)),
            onRevert: _editor.revert,
            onSubmit: _submit,
            onMode: _editor.setMode,
            onFinish: _editor.finishTransaction,
            onPreview: _previewChanges,
            onDdl: () => _showPanel(.ddl),
            onImport: _import,
          );
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              _TableHeading(tab: widget.tab, total: _total),
              RowsToolbar(
                query: query,
                page: (
                  offset: query.page?.offset ?? 0,
                  size: query.page?.size,
                  shown: query.table?.rowCount ?? 0,
                  hasNext: query.hasNextPage,
                  atLeast: (query.page?.offset ?? 0) + query.rowsFetched,
                ),
                controls: controls,
                total: _total,
                counting: _counting,
                refreshEvery: _refreshEvery,
                onPageSize: _setPageSize,
                onPage: _showPage,
                onLastPage: _lastPage,
                onCount: _countRows,
                onReload: _reload,
                reloadCommand: DbCommand.runQuery,
                columns: _listedColumns(context, ref, query),
                onAutoRefresh: _autoRefresh,
                onStop: _query.cancel,
                onExport: _export,
                onHistory: _openHistory,
                editing: editing,
              ),
              const Divider(height: 1),
              FilterBar(
                where: _where,
                orderBy: _orderBy,
                columns: columns,
                insertText: _typedColumn,
                onApply: () => _reload(offset: 0),
              ),
              PendingChangesBar(editing),
            ],
          );
        },
      );
    },
  );
}

/// The table's name over its toolbar, after its data source's (as the tab
/// column titles it), with how many rows it has once they are counted.
class const _TableHeading({required final TableTab tab, final int? total})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shades = Shades.of(context);
    final mark = ref.watch(profileColorProvider(tab.profile.id));
    final font = UiFont.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    // On the toolbar's band, as part of it.
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        spacing: 8,
        children: [
          SourceLabel(tab.profile),
          const SizedBox(width: 4),
          // In the data source's colour, as its tab's icon.
          Icon(
            Icons.table_chart_outlined,
            size: 15,
            color: mark == null ? shades.muted : sourceColor(context, mark),
          ),
          Flexible(
            child: Text(
              tab.title,
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: font.text(14),
                fontWeight: .w600,
                color: shades.text,
              ),
            ),
          ),
          if (total case final total?)
            DecoratedBox(
              decoration: BoxDecoration(
                color: shades.chrome,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                child: Text(
                  context.l10n.rowCount(total, '$total'),
                  style: small?.copyWith(color: shades.secondary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
