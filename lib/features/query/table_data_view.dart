import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/commands.dart';
import '../../app/file_dialogs.dart';
import '../../app/tab_focus.dart';
import '../../core/table_export.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
import '../../state/connection_providers.dart';
import '../../state/query_tab.dart';
import '../../state/schema_providers.dart';
import '../../state/settings.dart';
import '../../state/table_editor.dart';
import '../../state/workspace.dart';
import '../editor/completion_field.dart';
import '../editor/sql_completion.dart';
import '../editor/sql_highlight.dart';
import '../results/export_result.dart';
import 'ddl_dialog.dart';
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

  /// Rows that pass the filter, once counted; reset by a reload.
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
    // Providers cannot change while the tree builds: load after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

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
    if (!ref.read(queryTabProvider(widget.tab.id)).connected) {
      await _query.open(widget.tab.profile);
    }
    await _reload();
  }

  /// Reads the rows again with the WHERE and ORDER BY as typed.
  Future<void> _reload() {
    _query.setFilter((where: _where.text, orderBy: _orderBy.text));
    setState(() => _total = null);
    return _query.showTable(widget.tab.table, schema: widget.tab.schema);
  }

  /// Ctrl+Enter writes pending changes; without any it reloads.
  void _submitOrReload() {
    if (ref.read(tableEditorProvider(_editorKey)).hasChanges) {
      _editor.submit();
    } else {
      _reload();
    }
  }

  void _setPageSize(int? rows) {
    _query.setPageSize(rows);
    _reload();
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
      messenger.showSnackBar(SnackBar(content: Text('Cannot count: $e')));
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
    final path = await ref.read(openFileChooserProvider)(
      label: 'CSV and TSV files',
      extensions: const ['csv', 'tsv', 'txt'],
    );
    final table = ref.read(tableEditorProvider(_editorKey)).table;
    if (path == null || table == null) return;
    final DelimitedRows parsed;
    try {
      parsed = parseDelimited(
        await File(path).readAsString(),
        separator: path.toLowerCase().endsWith('.tsv') ? '\t' : ',',
      );
    } on FileSystemException catch (e) {
      return say('Cannot read $path: ${e.message}');
    } on FormatException catch (e) {
      return say('Cannot read $path: ${e.message}');
    }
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
            ? '$path is empty'
            : 'No such columns in ${widget.tab.table}: ${unknown.join(', ')}',
      );
    }
    final columns = [for (final n in parsed.header) byName[n.toLowerCase()]!];
    final rows = <Map<int, String?>>[];
    for (var i = 0; i < parsed.rows.length; i++) {
      final fields = parsed.rows[i];
      if (fields.length != columns.length) {
        return say(
          'Row ${i + 1} has ${fields.length} fields, the header '
          '${columns.length}',
        );
      }
      rows.add({
        for (var c = 0; c < columns.length; c++) columns[c]: fields[c],
      });
    }
    final added = _editor.importRows(rows);
    if (added != null) {
      say('Added $added rows: submit them to write them to the table');
    }
  }

  /// A column name as the filter fields insert it.
  String _typedColumn(Suggestion column) => switch (_query.dialect) {
    final dialect? => typedName(column.word, dialect),
    null => column.word,
  };

  @override
  Widget build(BuildContext context) {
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
                onFetchMore: _query.fetchMore,
                onCount: _countRows,
                onReload: _reload,
                onAutoRefresh: _autoRefresh,
                onStop: _query.cancel,
                onRevert: _editor.revert,
                onSubmit: _editor.submit,
                onMode: _editor.setMode,
                onFinish: _editor.finishTransaction,
                onDdl: () => showDdlDialog(
                  context,
                  profileId: widget.tab.profile.id,
                  schema: widget.tab.schema,
                  table: widget.tab.table,
                ),
                onExport: _export,
                onImport: _import,
              ),
              const Divider(height: 1),
              _FilterBar(
                where: _where,
                orderBy: _orderBy,
                columns: columns,
                insertText: _typedColumn,
                onApply: _reload,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.query,
    required this.editing,
    required this.controls,
    required this.total,
    required this.counting,
    required this.refreshEvery,
    required this.onPageSize,
    required this.onFetchMore,
    required this.onCount,
    required this.onReload,
    required this.onAutoRefresh,
    required this.onStop,
    required this.onRevert,
    required this.onSubmit,
    required this.onMode,
    required this.onFinish,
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
  final void Function({bool all}) onFetchMore;
  final VoidCallback onCount;
  final VoidCallback onReload;
  final ValueChanged<Duration?> onAutoRefresh;
  final VoidCallback onStop;
  final VoidCallback onRevert;
  final VoidCallback onSubmit;
  final ValueChanged<TransactionMode> onMode;
  final void Function({required bool commit}) onFinish;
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

  String get _rows {
    final fetched = groupDigits(query.rowsFetched);
    return switch (total) {
      final total? => '$fetched of ${groupDigits(total)} rows',
      null when query.isPaused => '$fetched+ rows',
      null when query.isRunning => '$fetched rows…',
      null => '$fetched rows',
    };
  }

  static String _interval(Duration d) =>
      d.inMinutes > 0 ? '${d.inMinutes} min' : '${d.inSeconds} s';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final idle = query.connected && !query.isRunning;
    final edit = editing.canEdit;
    final pending = editing.hasChanges && !editing.busy;
    final count = editing.table?.edits.count ?? 0;
    final message = editing.error ?? editing.blocked;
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

    return SizedBox(
      height: 34,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            PopupMenuButton<VoidCallback>(
              tooltip: 'Page size and row count',
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  enabled: false,
                  height: 28,
                  child: Text('Page size'),
                ),
                for (final size in AppSettings.pageSizes)
                  CheckedPopupMenuItem(
                    value: () => onPageSize(size),
                    checked: query.pageSize == size,
                    child: Text(size == null ? 'All' : groupDigits(size)),
                  ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: onFetchMore,
                  enabled: query.isPaused,
                  height: 32,
                  child: const Text('Fetch the next page'),
                ),
                PopupMenuItem(
                  value: () => onFetchMore(all: true),
                  enabled: query.isPaused,
                  height: 32,
                  child: const Text('Fetch all rows'),
                ),
                PopupMenuItem(
                  value: onCount,
                  enabled: query.connected && !counting,
                  height: 32,
                  child: const Text('Count rows'),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Text(
                      counting ? 'Counting…' : _rows,
                      style: theme.textTheme.bodySmall,
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
              ),
            ),
            separator(),
            button(
              'Reload (Ctrl+Enter)',
              Icons.refresh,
              idle ? onReload : null,
            ),
            PopupMenuButton<Duration>(
              tooltip: refreshEvery == null
                  ? 'Auto-refresh'
                  : 'Auto-refresh every ${_interval(refreshEvery!)}',
              iconSize: 18,
              icon: Icon(
                Icons.schedule,
                color: refreshEvery == null ? null : colors.primary,
              ),
              onSelected: (d) => onAutoRefresh(d == Duration.zero ? null : d),
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  value: Duration.zero,
                  checked: refreshEvery == null,
                  child: const Text('Off'),
                ),
                for (final d in _refreshIntervals)
                  CheckedPopupMenuItem(
                    value: d,
                    checked: refreshEvery == d,
                    child: Text('Every ${_interval(d)}'),
                  ),
              ],
            ),
            button(
              'Stop (Ctrl+F2)',
              Icons.stop,
              query.isRunning || query.isPaused ? onStop : null,
            ),
            separator(),
            button(
              'Add row (Alt+Insert)',
              Icons.add,
              edit ? controls.addRow : null,
            ),
            button(
              'Delete or restore the selected rows (Ctrl+Y)',
              Icons.remove,
              edit ? controls.deleteSelectedRows : null,
            ),
            button(
              'Revert the changes (Ctrl+Alt+Z)',
              Icons.undo,
              pending ? onRevert : null,
            ),
            button(
              'Preview the changes',
              Icons.preview_outlined,
              pending ? controls.previewChanges : null,
            ),
            IconButton(
              tooltip: 'Submit (Ctrl+Enter)',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              onPressed: pending ? onSubmit : null,
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.arrow_upward),
              ),
            ),
            separator(),
            DropdownButton<TransactionMode>(
              value: editing.mode,
              isDense: true,
              underline: const SizedBox(),
              style: theme.textTheme.bodySmall,
              items: const [
                DropdownMenuItem(
                  value: TransactionMode.auto,
                  child: Text('Tx: Auto'),
                ),
                DropdownMenuItem(
                  value: TransactionMode.manual,
                  child: Text('Tx: Manual'),
                ),
              ],
              onChanged: editing.inTransaction || editing.busy
                  ? null
                  : (m) => onMode(m!),
            ),
            if (editing.inTransaction) ...[
              gap,
              TextButton(
                onPressed: editing.busy ? null : () => onFinish(commit: true),
                child: const Text('Commit'),
              ),
              TextButton(
                onPressed: editing.busy ? null : () => onFinish(commit: false),
                child: const Text('Rollback'),
              ),
            ],
            separator(),
            TextButton(
              onPressed: onDdl,
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              child: const Text('DDL'),
            ),
            separator(),
            ExportButton(
              enabled: query.table != null && !query.isRunning,
              onExport: onExport,
            ),
            button(
              'Import rows from a CSV or TSV file',
              Icons.upload,
              edit ? onImport : null,
            ),
            separator(),
            IconButton(
              tooltip: 'Value panel (Shift+Enter)',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              isSelected: controls.showValue,
              onPressed: controls.toggleValue,
              icon: const Icon(Icons.vertical_split_outlined),
            ),
            if (message != null) ...[
              gap,
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Tooltip(
                  message: message,
                  child: Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: editing.error != null
                          ? colors.error
                          : colors.outline,
                    ),
                  ),
                ),
              ),
            ],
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
        style: theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace'),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          border: InputBorder.none,
          prefixIcon: Icon(icon, size: 16),
          prefixIconConstraints: const BoxConstraints(minWidth: 32),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          field(where, 'WHERE', Icons.filter_alt_outlined),
          const VerticalDivider(width: 1),
          field(orderBy, 'ORDER BY', Icons.sort),
        ],
      ),
    );
  }
}
