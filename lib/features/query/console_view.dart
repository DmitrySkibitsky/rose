import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../app/app_theme.dart';
import '../../app/commands.dart';
import '../../app/controls.dart';
import '../../app/panel.dart';
import '../../app/split_view.dart';
import '../../app/tab_focus.dart';
import '../../l10n/l10n.dart';
import '../editor/sql_editor.dart';
import '../editor/text_positions.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/sql_dialect.dart';
import '../../state/keymap.dart';
import '../../state/pane_sizes.dart';
import '../../state/profiles.dart';
import '../../state/query_tab.dart';
import '../../state/session.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import '../../state/schema_providers.dart';
import '../../storage/app_database.dart';
import 'console_history.dart';
import 'console_result.dart';
import 'schema_completion.dart';

/// A query console tab: an SQL editor over the result.
class ConsoleView extends ConsumerStatefulWidget {
  const ConsoleView({super.key, required this.tab});

  final ConsoleTab tab;

  @override
  ConsumerState<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends ConsumerState<ConsoleView> {
  final CodeLineEditingController _editor = CodeLineEditingController();
  final FocusNode _editorFocus = FocusNode(debugLabel: 'SQL editor');
  final _historySearch = FocusNode(debugLabel: 'history search');

  /// What shows under the editor.
  ConsoleBottom _bottom = ConsoleBottom.output;
  late final SchemaCompletionSource _completion = SchemaCompletionSource(
    ref,
    widget.tab.profile,
  );
  late final ProviderSubscription<AsyncValue<List<SchemaObject>>> _tables;
  late final ProviderSubscription<List<String>?> _schemas;
  ProviderSubscription<AsyncValue<String>>? _ddl;

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  /// The text was saved in an earlier session: the console does not start
  /// with an example query, even when the saved text is empty.
  bool _restored = false;

  /// The console connects when it is first shown: tabs opened again on
  /// start connect one at a time, as the user comes to them.
  bool _started = false;

  // Read once: the last draft is saved from dispose, without the ref.
  late final SessionWriter _writer = ref.read(sessionWriterProvider);
  late final AppDatabase _db = ref.read(appDatabaseProvider);

  @override
  void initState() {
    super.initState();
    final draft = _db.consoleDraft(widget.tab.id);
    if (draft != null) {
      _restored = true;
      _editor.text = draft.sql;
      _editor.selectRange(
        draft.selectionStart.clamp(0, draft.sql.length),
        draft.selectionEnd.clamp(0, draft.sql.length),
      );
    }
    _editor.addListener(_saveDraft);
    // Keeps the profile's schema connection open and the table list fresh.
    _tables = ref.listenManual(
      schemaObjectsProvider((
        profileId: widget.tab.profile.id,
        schema: _completion.defaultSchema,
      )),
      (_, objects) => _completion.tables = [
        for (final o in objects.value ?? const <SchemaObject>[])
          if (o.kind != SchemaObjectKind.routine) o.name,
      ],
      fireImmediately: true,
    );
    _schemas = ref.listenManual(
      visibleSchemasProvider(widget.tab.profile.id),
      (_, schemas) => _completion.schemas = schemas ?? const [],
      fireImmediately: true,
    );
    if (draft == null) {
      switch (widget.tab.target) {
        case (kind: TableConsole.ddl, :final table, :final schema):
          _readDdl(table, schema);
        case (kind: TableConsole.changes, table: _, schema: _) || null:
      }
    }
    // Providers cannot change while the tree builds: connect after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_restored) _editor.makeCursorVisible();
      if (ref.read(workspaceProvider).activeId == widget.tab.id) _start();
    });
  }

  /// Puts the statements that create [table] into the empty editor, once.
  void _readDdl(String table, String? schema) {
    var shown = false;
    _ddl = ref.listenManual(
      tableDdlProvider((
        profileId: widget.tab.profile.id,
        schema: schema,
        table: table,
      )),
      (_, ddl) {
        final text = switch (ddl) {
          AsyncData(:final value) => value,
          AsyncError(:final error) =>
            '$error'.split('\n').map((line) => '-- $line').join('\n'),
          _ => null,
        };
        if (text == null || shown) return;
        shown = true;
        if (_editor.text.isEmpty) _editor.text = text;
      },
      fireImmediately: true,
    );
  }

  void _start() {
    if (_started) return;
    _started = true;
    _connect();
  }

  void _saveDraft() => _writer.schedule(
    (ConsoleView, widget.tab.id),
    () => _db.saveConsoleDraft(widget.tab.id, (
      sql: _editor.text,
      selectionStart: _editor.selectedRange?.start ?? _editor.caretOffset,
      selectionEnd: _editor.selectedRange?.end ?? _editor.caretOffset,
    )),
  );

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

  /// Enter in the tab list gives the keyboard to the active tab.
  void _takeFocusIfActive() {
    if (ref.read(workspaceProvider).activeId == widget.tab.id) {
      _editorFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _historySearch.dispose();
    _focusRequests?.removeListener(_takeFocusIfActive);
    _tables.close();
    _schemas.close();
    _completion.dispose();
    _ddl?.close();
    // The write reads the editor, which goes now.
    _writer.flush((ConsoleView, widget.tab.id));
    _editor.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    _focusIfActive();
    await _query.open(widget.tab.profile);
    if (!mounted) return;
    if (ref.read(queryTabProvider(widget.tab.id)).connected &&
        !_restored &&
        widget.tab.target == null &&
        _editor.text.isEmpty) {
      _editor.text = switch (widget.tab.profile.driver) {
        DriverKind.sqlite =>
          'SELECT name, type FROM sqlite_master ORDER BY type, name;',
        DriverKind.postgres =>
          'SELECT table_schema, table_name, table_type\n'
              'FROM information_schema.tables\n'
              "WHERE table_schema NOT IN ('pg_catalog', 'information_schema')\n"
              'ORDER BY 1, 2;',
        DriverKind.mariadb =>
          'SELECT table_schema, table_name, table_type\n'
              'FROM information_schema.tables\n'
              "WHERE table_schema NOT IN ('information_schema', 'mysql',\n"
              "  'performance_schema', 'sys')\n"
              'ORDER BY 1, 2;',
      };
    }
  }

  /// Start typing right away when the tab comes to the front.
  /// Not while the tab list has the keyboard: it switched to this tab and
  /// keeps going.
  void _focusIfActive() {
    if (TabFocusScope.of(context)?.listFocus.hasFocus ?? false) return;
    _takeFocusIfActive();
  }

  /// Runs the selection if there is one, else the statement at the caret.
  void _run() {
    final text = _editor.text;
    final range =
        _editor.selectedRange ??
        statementAt(
          splitStatements(widget.tab.profile.driver, text),
          _editor.caretOffset,
        );
    if (range == null) return;
    _execute(text.substring(range.start, range.end), range.start);
  }

  /// Runs [sql], at [offset] in the editor, and shows its result.
  void _execute(String sql, int offset) {
    final statements = splitStatements(widget.tab.profile.driver, sql);
    final last = statements.isEmpty
        ? null
        : sql.substring(statements.last.start, statements.last.end).trim();
    setState(() => _bottom = ConsoleBottom.output);
    _query.run(
      sql,
      offsetInEditor: offset,
      readQuery: last != null && isReadQuery(last) ? last : null,
    );
  }

  /// Shows the history, its search field taking the keyboard.
  void _openHistory() {
    setState(() => _bottom = ConsoleBottom.history);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _historySearch.requestFocus();
    });
  }

  void _insert(String sql) {
    _editor.replaceSelection(sql);
    _editorFocus.requestFocus();
  }

  /// Runs every statement in the editor.
  void _runAll() => _execute(_editor.text, 0);

  /// Selects the token the error points at, or the failing statement.
  void _revealError(SqlError error) {
    final text = _editor.text;
    final offset = error.offset;
    if (offset != null && offset <= text.length) {
      // A qualified name (o.total) is one token for the reader.
      final token = RegExp(r'[\w.$]+').matchAsPrefix(text, offset);
      _editor.selectRange(offset, token?.end ?? offset);
    } else if (error.statementStart != null && error.statementEnd != null) {
      _editor.selectRange(
        error.statementStart!,
        error.statementEnd!.clamp(0, text.length),
      );
    } else {
      return;
    }
    _editorFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(queryTabProvider(widget.tab.id));
    final keymap = ref.watch(keymapProvider);
    final l = context.l10n;
    ref.listen(queryTabProvider(widget.tab.id).select((s) => s.error), (
      _,
      error,
    ) {
      if (error != null) _revealError(error);
    });
    if (widget.tab.target case (:final kind, :final table, :final schema)
        when kind.writesTable) {
      ref.listen(queryTabProvider(widget.tab.id).select((s) => s.status), (
        before,
        status,
      ) {
        // A failed script may have written its first statements.
        final ended = switch (status) {
          QueryStatus.finished ||
          QueryStatus.cancelled ||
          QueryStatus.failed => true,
          QueryStatus.idle ||
          QueryStatus.running ||
          QueryStatus.paused => false,
        };
        if (ended && before == QueryStatus.running) {
          ref
              .read(
                tableWritesProvider((
                  profileId: widget.tab.profile.id,
                  schema: schema,
                  table: table,
                )).notifier,
              )
              .wrote();
        }
      });
    }
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      // After the frame: the tab must be visible before it takes the focus.
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _start();
          _focusIfActive();
        });
      }
    });
    return Actions(
      actions: {
        RunQueryIntent: CallbackAction<RunQueryIntent>(onInvoke: (_) => _run()),
        RunScriptIntent: CallbackAction<RunScriptIntent>(
          onInvoke: (_) => _runAll(),
        ),
        OpenHistoryIntent: CallbackAction<OpenHistoryIntent>(
          onInvoke: (_) => _openHistory(),
        ),
        StopQueryIntent: CallbackAction<StopQueryIntent>(
          onInvoke: (_) => _query.cancel(),
        ),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A band like every pane's, its buttons as compact as a table
          // tab's toolbar.
          PanelHeader(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.runStatementTooltip,
                    keymap.primary(Command.runQuery),
                  ),
                  onPressed: !state.connected || state.isRunning ? null : _run,
                  icon: Icon(Icons.play_arrow, color: Colors.green.shade600),
                ),
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.runAllTooltip,
                    keymap.primary(Command.runScript),
                  ),
                  onPressed: !state.connected || state.isRunning
                      ? null
                      : _runAll,
                  icon: Icon(Icons.fast_forward, color: Colors.green.shade600),
                ),
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.stopTooltip,
                    keymap.primary(Command.stopQuery),
                  ),
                  onPressed: state.isRunning || state.isPaused
                      ? _query.cancel
                      : null,
                  icon: const Icon(Icons.stop),
                ),
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.historyTooltip,
                    keymap.primary(Command.openHistory),
                  ),
                  onPressed: _openHistory,
                  icon: const Icon(Icons.history),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.tab.profile.name,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SplitView(
              pane: Pane.consoleEditor,
              axis: Axis.vertical,
              initialSize: 220,
              minSize: 60,
              first: SqlEditor(
                controller: _editor,
                focusNode: _editorFocus,
                driver: widget.tab.profile.driver,
                completion: _completion,
                statementRuns: state.statementRuns,
                fontSize:
                    ref.watch(settingsProvider.select((s) => s.fontSize)) + 1,
              ),
              second: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PanelHeader(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        for (final tab in ConsoleBottom.values)
                          _BottomTab(
                            label: switch (tab) {
                              ConsoleBottom.output => l.consoleOutputTab,
                              ConsoleBottom.history => l.consoleHistoryTab,
                            },
                            selected: tab == _bottom,
                            onTap: () => setState(() => _bottom = tab),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: IndexedStack(
                      index: _bottom.index,
                      children: [
                        for (final tab in ConsoleBottom.values)
                          switch (tab) {
                            ConsoleBottom.output => ConsoleResult(
                              tab: widget.tab,
                              sql: () => _editor.text,
                            ),
                            ConsoleBottom.history => ConsoleHistory(
                              tab: widget.tab,
                              searchFocus: _historySearch,
                              onInsert: _insert,
                            ),
                          },
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The tabs under a console's editor.
enum ConsoleBottom { output, history }

/// A tab of the strip under the editor: its title, highlighted when shown.
class _BottomTab extends StatelessWidget {
  const _BottomTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Material(
        color: selected ? colors.chosenItem : Colors.transparent,
        borderRadius: BorderRadius.circular(Corners.item),
        child: InkWell(
          borderRadius: BorderRadius.circular(Corners.item),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              widthFactor: 1,
              child: Text(label, style: theme.textTheme.bodySmall),
            ),
          ),
        ),
      ),
    );
  }
}
