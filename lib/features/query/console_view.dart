import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../app/commands.dart';
import '../../app/split_view.dart';
import '../../app/tab_focus.dart';
import '../editor/sql_editor.dart';
import '../editor/text_positions.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../drivers/database_connection.dart';
import '../../state/pane_sizes.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import '../../state/schema_providers.dart';
import 'history_dialog.dart';
import 'result_panel.dart';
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
  late final SchemaCompletionSource _completion = SchemaCompletionSource(
    ref,
    widget.tab.profile,
  );
  late final ProviderSubscription<AsyncValue<List<SchemaObject>>> _tables;

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  @override
  void initState() {
    super.initState();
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
    // Providers cannot change while the tree builds: connect after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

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
    _focusRequests?.removeListener(_takeFocusIfActive);
    _tables.close();
    _editor.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    _focusIfActive();
    await _query.open(widget.tab.profile);
    if (!mounted) return;
    if (ref.read(queryTabProvider(widget.tab.id)).connected &&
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
    _query.run(
      text.substring(range.start, range.end),
      offsetInEditor: range.start,
    );
  }

  Future<void> _openHistory() async {
    final sql = await showHistoryDialog(context, widget.tab.profile.id);
    if (sql == null || !mounted) return;
    _editor.replaceSelection(sql);
    _editorFocus.requestFocus();
  }

  /// Runs every statement in the editor.
  void _runAll() => _query.run(_editor.text);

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
    ref.listen(queryTabProvider(widget.tab.id).select((s) => s.error), (
      _,
      error,
    ) {
      if (error != null) _revealError(error);
    });
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      // After the frame: the tab must be visible before it takes the focus.
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusIfActive());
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Run the statement at the caret (Ctrl+Enter)',
                  onPressed: !state.connected || state.isRunning ? null : _run,
                  icon: Icon(Icons.play_arrow, color: Colors.green.shade600),
                ),
                IconButton(
                  tooltip: 'Run all statements (Ctrl+Shift+Enter)',
                  onPressed: !state.connected || state.isRunning
                      ? null
                      : _runAll,
                  icon: Icon(Icons.fast_forward, color: Colors.green.shade600),
                ),
                IconButton(
                  tooltip: 'Stop (Ctrl+F2)',
                  onPressed: state.isRunning || state.isPaused
                      ? _query.cancel
                      : null,
                  icon: const Icon(Icons.stop),
                ),
                IconButton(
                  tooltip: 'Query history (Ctrl+H)',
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
                fontSize:
                    ref.watch(settingsProvider.select((s) => s.fontSize)) + 1,
              ),
              second: ResultPanel(
                tabId: widget.tab.id,
                sql: () => _editor.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
