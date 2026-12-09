import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/panel.dart';
import 'package:rose_ui/tab_focus.dart';

import '../../app/commands.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/schema.dart';
import '../../drivers/sql_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/pane_sizes.dart';
import '../../state/profiles.dart';
import '../../state/query_tab.dart';
import '../../state/schema_providers.dart';
import '../../state/session.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import '../../storage/app_database.dart';
import '../editor/sql_editor.dart';
import '../editor/text_positions.dart';
import 'console_result.dart';
import 'query_history.dart';
import 'schema_completion.dart';

/// A query console: an SQL editor over the result, in a tab of its own or
/// [embedded] in a panel of a table tab.
class ConsoleView extends ConsumerStatefulWidget {
  const ConsoleView({super.key, required this.tab, this.embedded = false});

  /// For an embedded console, a tab that is not in the workspace: its id
  /// is a panel's ([panelQueryTabId]).
  final ConsoleTab tab;

  /// In a panel of the tab that shows it: it connects and takes the
  /// keyboard when it is built, and its history is the tab's, shown by the
  /// tab.
  final bool embedded;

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
    defaultSchema: _schema,
  );
  ProviderSubscription<AsyncValue<List<SchemaObject>>>? _tables;
  late final ProviderSubscription<String?> _schemaChoice;
  late final ProviderSubscription<List<String>?> _schemas;
  late final ProviderSubscription<List<ConsoleEdit>> _appends;
  ProviderSubscription<AsyncValue<String>>? _ddl;

  /// The schema the queries run in: a table's console starts in the table's.
  String? get _schema =>
      ref.read(queryTabProvider(widget.tab.id)).schema ??
      widget.tab.target?.schema ??
      widget.tab.profile.sessionSchema;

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
    _readTables();
    _schemaChoice = ref.listenManual(
      queryTabProvider(widget.tab.id).select((s) => s.schema),
      (_, _) {
        if (_schema != _completion.defaultSchema) _readTables();
      },
    );
    _appends = ref.listenManual(consoleAppendsProvider(widget.tab.id), (
      _,
      waiting,
    ) {
      // Taking the text changes the provider: not while the tree builds.
      if (waiting.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _takeAppends());
      }
    }, fireImmediately: true);
    _schemas = ref.listenManual(
      visibleSchemasProvider(widget.tab.profile.id),
      (_, schemas) => _completion.schemas = schemas ?? const [],
      fireImmediately: true,
    );
    if (draft == null) {
      switch (widget.tab.target) {
        case (kind: TableConsole.ddl, :final table, :final schema):
          _readDdl(table, schema);
        case (
              kind: TableConsole.changes || TableConsole.queries,
              table: _,
              schema: _,
            ) ||
            null:
      }
    }
    // Providers cannot change while the tree builds: connect after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_restored) _editor.makeCursorVisible();
      if (widget.embedded ||
          ref.read(workspaceProvider).activeId == widget.tab.id) {
        _start();
      }
    });
  }

  /// Offers the tables of [_schema] for completion. Keeps the profile's
  /// schema connection open and the table list fresh.
  void _readTables() {
    final before = _tables;
    _completion.defaultSchema = _schema;
    _tables = ref.listenManual(
      schemaObjectsProvider((
        profileId: widget.tab.profile.id,
        schema: _schema,
      )),
      (_, objects) => _completion.tables = [
        for (final o in objects.value ?? const <SchemaObject>[])
          if (o.kind != SchemaObjectKind.routine) o.name,
      ],
      fireImmediately: true,
    );
    before?.close();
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

  void _takeAppends() {
    if (!mounted) return;
    final notifier = ref.read(consoleAppendsProvider(widget.tab.id).notifier);
    for (final edit in notifier.take()) {
      if (edit.replace) {
        _editor
          ..selectRange(0, _editor.text.length)
          ..replaceSelection(edit.sql);
        _editor.selectRange(0, 0);
      } else {
        _append(edit.sql);
      }
    }
  }

  /// Adds [sql] as the last statement, on a line of its own, with the
  /// caret after it. Both it and the text before it end with a semicolon,
  /// so that they stay apart as statements; the edit can be undone.
  void _append(String sql) {
    final statement = sql.trim();
    if (statement.isEmpty) return;
    final piece = statement.endsWith(';') ? statement : '$statement;';
    final text = _editor.text;
    final content = text.trimRight();
    final separator = content.isEmpty
        ? ''
        : content.endsWith(';')
        ? '\n'
        : ';\n';
    _editor
      ..selectRange(content.length, text.length)
      ..replaceSelection('$separator$piece');
    _editor.makeCursorVisible();
  }

  void _start() {
    if (_started) return;
    _started = true;
    unawaited(_connect());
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
    // The tab around an embedded console decides where its keyboard goes.
    if (widget.embedded) return;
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
    _tables?.close();
    _schemaChoice.close();
    _schemas.close();
    _appends.close();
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
    await _query.open(widget.tab.profile, schema: widget.tab.target?.schema);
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
    if (widget.embedded) {
      _editorFocus.requestFocus();
      return;
    }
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
    unawaited(
      _query.run(
        sql,
        offsetInEditor: offset,
        readQuery: last != null && isReadQuery(last) ? last : null,
      ),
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
    // Not the whole state: it changes with every chunk of rows. The schema
    // is read through _schema.
    final state = ref.watch(
      queryTabProvider(widget.tab.id).select(
        (s) => (
          schema: s.schema,
          connected: s.connected,
          isRunning: s.isRunning,
          isPaused: s.isPaused,
          statementRuns: s.statementRuns,
        ),
      ),
    );
    final keymap = ref.watch(keymapProvider);
    final l = context.l10n;
    final run = StatusColors.from(context).success;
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
        // Not after a failure: reading the rows again drops the pending
        // changes, and with them this console's statements, the failed one
        // too. They stay to be fixed and run again; the editor marks the
        // statements that did run.
        final ended = switch (status) {
          QueryStatus.finished || QueryStatus.cancelled => true,
          QueryStatus.failed ||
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
      if (active == widget.tab.id && !widget.embedded) {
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
        if (!widget.embedded)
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
                    keymap.primary(DbCommand.runQuery),
                  ),
                  onPressed: !state.connected || state.isRunning ? null : _run,
                  color: run,
                  icon: const Icon(Icons.play_arrow),
                ),
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.runAllTooltip,
                    keymap.primary(DbCommand.runScript),
                  ),
                  onPressed: !state.connected || state.isRunning
                      ? null
                      : _runAll,
                  color: run,
                  icon: const Icon(Icons.fast_forward),
                ),
                IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: l.withShortcut(
                    l.stopTooltip,
                    keymap.primary(DbCommand.stopQuery),
                  ),
                  onPressed: state.isRunning || state.isPaused
                      ? _query.cancel
                      : null,
                  icon: const Icon(Icons.stop),
                ),
                if (!widget.embedded)
                  IconButton(
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    tooltip: l.withShortcut(
                      l.historyTooltip,
                      keymap.primary(DbCommand.openHistory),
                    ),
                    onPressed: _openHistory,
                    icon: const Icon(Icons.history),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.tab.profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (widget.tab.profile.driver.structure.sql.hasSchemas)
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _SchemaSelect(
                        profile: widget.tab.profile,
                        schema: _schema,
                        onChanged: state.isRunning
                            ? null
                            : (schema) {
                                _query.setSchema(schema);
                                _editorFocus.requestFocus();
                              },
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: WindowEdge(
              atTop: false,
              child: SplitView(
                // In a panel the result keeps its height and the editor gives
                // way when the panel is lowered: an error stays in view.
                pane: widget.embedded ? Pane.panelResult : Pane.consoleEditor,
                axis: Axis.vertical,
                fixedSecond: widget.embedded,
                initialSize: widget.embedded ? 140 : 220,
                minSize: widget.embedded ? 100 : 60,
                minRestSize: widget.embedded ? 60 : 120,
                first: SqlEditor(
                  controller: _editor,
                  focusNode: _editorFocus,
                  driver: widget.tab.profile.driver,
                  completion: _completion,
                  statementRuns: state.statementRuns,
                  fontSize:
                      ref.watch(dbSettingsProvider.select((s) => s.fontSize)) +
                      1,
                ),
                second: widget.embedded
                    ? ConsoleResult(tab: widget.tab, sql: () => _editor.text)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PanelHeader(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              children: [
                                for (final tab in ConsoleBottom.values)
                                  Flexible(
                                    child: PanelTab(
                                      label: switch (tab) {
                                        ConsoleBottom.output =>
                                          l.consoleOutputTab,
                                        ConsoleBottom.history =>
                                          l.consoleHistoryTab,
                                      },
                                      selected: tab == _bottom,
                                      onTap: () =>
                                          setState(() => _bottom = tab),
                                    ),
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
                                    ConsoleBottom.history => QueryHistory(
                                      profile: widget.tab.profile,
                                      tabId: widget.tab.id,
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
          ),
        ],
      ),
    );
  }
}

/// Picks the schema a console's queries run in, from all of the profile's,
/// not only those the tree shows.
class _SchemaSelect extends ConsumerWidget {
  const _SchemaSelect({
    required this.profile,
    required this.schema,
    required this.onChanged,
  });

  final ConnectionProfile profile;
  final String? schema;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final listed = profile.schemaChoices(
      ref.watch(schemasProvider(profile.id)).value ?? const [],
    );
    final onChanged = this.onChanged;
    return Tooltip(
      message: switch (profile.driver.schemaNoun) {
        SchemaNoun.schemas => l.consoleSchemaTooltip,
        SchemaNoun.databases => l.consoleDatabaseTooltip,
      },
      child: SelectBox<String?>(
        height: Panel.fieldHeight(context),
        value: schema,
        choices: [
          if (schema == null) Choice(null, l.consoleNoDatabase),
          // A system schema, or one that is gone, is not listed.
          if (schema case final schema? when !listed.contains(schema))
            Choice(schema, schema),
          for (final name in listed)
            Choice(
              name,
              name,
              detail: name == profile.sessionSchema ? l.defaultSchemaTag : null,
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (schema) {
                if (schema != null) onChanged(schema);
              },
      ),
    );
  }
}

/// The tabs under a console's editor.
enum ConsoleBottom { output, history }
