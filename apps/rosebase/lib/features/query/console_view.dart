import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/commands.dart';
import '../../app/file_dialogs.dart';
import '../../app/overwrite_confirm.dart';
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
import '../../state/settings.dart';
import '../../state/unsaved_files.dart';
import '../../state/workspace.dart';
import '../../storage/app_database.dart';
import '../editor/inline_hints.dart';
import '../editor/sql_editor.dart';
import '../editor/sql_format.dart';
import '../settings/keymap_settings.dart' show commandTitle;
import '../editor/sql_highlight.dart';
import '../editor/statement_guide.dart';
import '../editor/text_positions.dart';
import '../explorer/source_color.dart';
import 'console_output.dart';
import 'console_result.dart';
import 'schema_completion.dart';

/// A query console: an SQL editor over the result, in a tab of its own or
/// [embedded] in a panel of a table tab.
class const ConsoleView({
  super.key,

  /// For an embedded console, a tab that is not in the workspace: its id
  /// is a panel's ([panelQueryTabId]).
  required final ConsoleTab tab,

  /// In a panel of the tab that shows it: it connects and takes the
  /// keyboard when it is built, and its history is the tab's, shown by the
  /// tab.
  final bool embedded = false,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState() extends ConsumerState<ConsoleView> {
  late final _highlighter = SqlLineHighlighter(
    widget.tab.profile.driver,
    repaint: () => _editor.forceRepaint(),
  );
  late final CodeLineEditingController _editor = CodeLineEditingController(
    spanBuilder:
        ({
          required context,
          required index,
          required codeLine,
          required textSpan,
          required style,
        }) => _inlineHints.decorate(
          context,
          index,
          _highlighter.build(
            context: context,
            index: index,
            codeLine: codeLine,
            textSpan: textSpan,
            style: style,
          ),
          style,
        ),
  );
  late final _inlineHints = InlineHints(
    widget.tab.profile.driver,
    lines: () => _editor.codeLines,
    catalog: _completion,
    repaint: () => _editor.forceRepaint(),
    enabled: ref.read(dbSettingsProvider).inlineHints,
  );
  final FocusNode _editorFocus = FocusNode(debugLabel: 'SQL editor');
  final _historySearch = FocusNode(debugLabel: 'history search');

  /// What shows under the editor.
  ConsoleBottom _bottom = .results;

  /// The output is folded to a line under the editor.
  bool _bottomFolded = false;

  /// The output takes the editor's place too.
  bool _maximized = false;
  final _editorKey = GlobalKey();
  final _bottomKey = GlobalKey();

  /// Shows [view] under the editor, unfolding it.
  void _showBottom(ConsoleBottom view) => setState(() {
    _bottom = view;
    _bottomFolded = false;
  });

  void _toggleFold() => setState(() {
    _bottomFolded = !_bottomFolded;
    if (_bottomFolded) {
      _maximized = false;
      _editorFocus.requestFocus();
    }
  });

  /// Shows the code at [offset] of the editor's text.
  void _goTo(int offset) {
    final text = _editor.text;
    final at = offset.clamp(0, text.length);
    _editor
      ..selectRange(at, at)
      ..makeCursorCenterIfInvisible();
    setState(() => _maximized = false);
    _editorFocus.requestFocus();
  }

  late final SchemaCompletionSource _completion = SchemaCompletionSource(
    ref,
    widget.tab.profile,
    defaultSchema: _schema,
    onLoaded: () {
      if (mounted) _inlineHints.refresh();
    },
  );
  ProviderSubscription<AsyncValue<List<SchemaObject>>>? _tables;
  late final ProviderSubscription<String?> _schemaChoice;
  late final ProviderSubscription<List<String>?> _schemas;
  late final ConsoleInbox _inbox;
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

  // Read in initState: the last draft is saved from dispose, without the
  // ref.
  late final SessionWriter _writer;
  late final AppDatabase _db;

  /// The text as the editor last showed it, to tell its changes from moves
  /// of the caret.
  Object? _codeLines;

  /// The text differs from the SQL file's.
  bool _unsaved = false;

  /// The file's text is being put into the editor: no change of it.
  bool _showingFile = false;

  @override
  void initState() {
    super.initState();
    _writer = ref.read(sessionWriterProvider);
    _db = ref.read(appDatabaseProvider);
    final draft = _db.consoleDraft(widget.tab.id);
    if (draft != null) {
      _restored = true;
      _editor.text = draft.sql;
      _editor.selectRange(
        draft.selectionStart.clamp(0, draft.sql.length),
        draft.selectionEnd.clamp(0, draft.sql.length),
      );
    }
    _codeLines = _editor.codeLines;
    if (widget.tab.file case final file?) {
      // A file's console never starts with the example query.
      _restored = true;
      unawaited(_readFile(file, draft: draft?.sql));
    }
    _editor
      ..addListener(_textChanged)
      ..addListener(_saveDraft);
    _readTables();
    _schemaChoice = ref.listenManual(
      queryTabProvider(widget.tab.id).select((s) => s.schema),
      (_, _) {
        if (_schema != _completion.defaultSchema) _readTables();
      },
    );
    _inbox = ref.read(consoleInboxProvider(widget.tab.id))..attach(_take);
    _schemas = ref.listenManual(
      visibleSchemasProvider(widget.tab.profile.id),
      (_, schemas) => _completion.schemas = schemas ?? const [],
      fireImmediately: true,
    );
    if (draft == null) {
      switch (widget.tab.target) {
        case (kind: .ddl, :final table, :final schema):
          _readDdl(table, schema);
        case (kind: .changes || .queries, table: _, schema: _) || null:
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
          if (o.kind != .routine) o.name,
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

  void _take(ConsoleEdit edit) {
    if (edit.replace) {
      _editor
        ..selectRange(0, _editor.text.length)
        ..replaceSelection(edit.sql);
      _editor.selectRange(0, 0);
    } else {
      _append(edit.sql);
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

  /// Shows SQL file [file], or, when the session kept a [draft] of it,
  /// tells whether the draft has changes the file has not.
  Future<void> _readFile(String file, {required String? draft}) async {
    final String text;
    try {
      text = await File(file).readAsString();
    } on Exception catch (e) {
      if (!mounted) return;
      final l = context.l10n;
      showAlert(
        ScaffoldMessenger.of(context),
        .error,
        l.cannotRead(file, e is FileSystemException ? e.message : '$e'),
      );
      // The text is kept only in the session until it is saved again.
      if (draft == null) _setUnsaved(true);
      return;
    }
    if (!mounted) return;
    if (draft != null) {
      _setUnsaved(draft != text);
      if (draft == text) _db.clearConsoleDraft(widget.tab.id);
      return;
    }
    _showingFile = true;
    _editor
      ..text = text
      ..selection = const CodeLineSelection.zero();
    _showingFile = false;
    _codeLines = _editor.codeLines;
    _setUnsaved(false);
  }

  void _textChanged() {
    // The controller also notifies for the caret and the selection.
    if (_showingFile || identical(_editor.codeLines, _codeLines)) return;
    _codeLines = _editor.codeLines;
    if (widget.tab.file != null) _setUnsaved(true);
  }

  void _setUnsaved(bool unsaved) {
    if (_unsaved == unsaved) return;
    _unsaved = unsaved;
    ref
        .read(unsavedFilesProvider.notifier)
        .mark(widget.tab.id, unsaved: unsaved);
  }

  /// Writes the text into the console's file, or into one the user picks
  /// when it has none or [choose].
  Future<void> _save({bool choose = false}) async {
    if (widget.embedded || widget.tab.target != null) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    var path = widget.tab.file;
    if (path == null || choose) {
      path = await ref.read(saveFileChooserProvider)(
        suggestedName: switch (widget.tab.file) {
          final file? => fileName(file),
          null => '${widget.tab.profile.name}.sql',
        },
        label: l.fileTypeSql,
        extension: 'sql',
      );
      if (path == null || !mounted) return;
      if (path != widget.tab.file) {
        if (!await confirmOverwrite(context, path) || !mounted) return;
      }
    }
    final codeLines = _editor.codeLines;
    try {
      await File(path).writeAsString(_editor.text, flush: true);
    } on FileSystemException catch (e) {
      showAlert(messenger, .error, l.cannotSave(e.message));
      return;
    }
    if (!mounted) return;
    ref.read(workspaceProvider.notifier).setConsoleFile(widget.tab.id, path);
    // Typed while the file was written: still to save.
    if (!identical(_editor.codeLines, codeLines)) return;
    _writer.flush((ConsoleView, widget.tab.id));
    _db.clearConsoleDraft(widget.tab.id);
    _setUnsaved(false);
  }

  /// A file's text is kept in the session only while it has changes; the
  /// caret alone is not worth writing a large file's text again.
  void _saveDraft() {
    if (_showingFile || (widget.tab.file != null && !_unsaved)) return;
    _writeDraft();
  }

  void _writeDraft() => _writer.schedule(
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
    _inbox.detach(_take);
    _completion.dispose();
    _ddl?.close();
    // The write reads the editor, which goes now.
    _writer.flush((ConsoleView, widget.tab.id));
    _highlighter.dispose();
    _inlineHints.dispose();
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
        .sqlite => 'SELECT name, type FROM sqlite_master ORDER BY type, name;',
        .access => 'SELECT name FROM jet.tables ORDER BY name;',
        .postgres =>
          'SELECT table_schema, table_name, table_type\n'
              'FROM information_schema.tables\n'
              "WHERE table_schema NOT IN ('pg_catalog', 'information_schema')\n"
              'ORDER BY 1, 2;',
        .mariadb =>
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
    final range = _runRange();
    if (range == null) return;
    _execute(_editor.text.substring(range.start, range.end), range.start);
  }

  /// Runs the statement that starts on [line], from 0, with the caret put
  /// at its start.
  void _runLine(int line) {
    final text = _editor.codeLines[line].text;
    final column = text.length - text.trimLeft().length;
    _editor.selection = CodeLineSelection.collapsed(
      index: line,
      offset: column,
    );
    _run();
  }

  /// The selection, or the statement at the caret.
  ({int start, int end})? _runRange() =>
      _editor.selectedRange ??
      statementAt(
        splitStatements(widget.tab.profile.driver, _editor.text),
        _editor.caretOffset,
      );

  /// Runs [sql], at [offset] in the editor, and shows its result.
  void _execute(String sql, int offset) {
    final statements = splitStatements(widget.tab.profile.driver, sql);
    final last = statements.isEmpty
        ? null
        : sql.substring(statements.last.start, statements.last.end).trim();
    _showBottom(.results);
    unawaited(
      _query.run(
        sql,
        offsetInEditor: offset,
        readQuery: last != null && isReadQuery(last) ? last : null,
        eachStatement: !widget.embedded,
      ),
    );
  }

  /// Shows the history, its search field taking the keyboard.
  /// Shows the history under the editor, or the output again when it
  /// shows.
  void _toggleHistory() {
    if (_bottom == .history && !_bottomFolded) {
      setState(() => _bottom = .results);
      _editorFocus.requestFocus();
      return;
    }
    _showBottom(.history);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _historySearch.requestFocus();
    });
  }

  void _insert(String sql) {
    _editor.replaceSelection(sql);
    _editorFocus.requestFocus();
  }

  /// Replaces the selection, or the whole text, with what [reshape] makes
  /// of it, as one edit to undo. A large text is reshaped in an isolate:
  /// the window keeps drawing meanwhile, and a text typed into meanwhile is
  /// left alone.
  Future<void> _reshape(
    String Function(String sql, DriverKind driver) reshape,
  ) async {
    final text = _editor.text;
    final range = _statementsAround(
      text,
      _editor.selectedRange ?? (start: 0, end: text.length),
    );
    final sql = text.substring(range.start, range.end);
    if (sql.trim().isEmpty) return;
    final driver = widget.tab.profile.driver;
    final codeLines = _editor.codeLines;
    final shaped = sql.length < _reshapeInPlace
        ? reshape(sql, driver)
        : await _reshapeApart(reshape, sql, driver);
    if (!mounted || !identical(_editor.codeLines, codeLines)) return;
    if (shaped == sql) return;
    // The code in view and at the caret stays so: only space changed, so
    // it is found again by the code before it.
    final now = text.replaceRange(range.start, range.end, shaped);
    final top = _viewport.topLine();
    final topOffset = top == null
        ? null
        : reshapedOffset(text, now, offsetAt(text, top, 0));
    final caret = reshapedOffset(text, now, _editor.caretOffset);
    // The whole value at once, as an edit of its own to undo:
    // replaceSelection would scroll on to the end of what it put in, frame
    // after frame.
    final at = positionAt(now, caret);
    _editor.runRevocableOp(
      () => _editor.value = _editor.value.copyWith(
        codeLines: CodeLines.fromText(now),
        selection: CodeLineSelection.collapsed(
          index: at.line,
          offset: at.column,
        ),
      ),
    );
    if (topOffset != null) {
      _viewport.showAtTop(positionAt(now, topOffset).line);
    }
    _editorFocus.requestFocus();
  }

  /// The context menu's item for [command], named and keyed as the
  /// keymap has it.
  EditorAction _menuAction(IconData icon, DbCommand command, VoidCallback run) {
    final state = ref.read(queryTabProvider(widget.tab.id));
    final running = switch (command) {
      .runQuery || .runScript => !state.connected || state.isRunning,
      _ => false,
    };
    return (
      icon: icon,
      label: commandTitle(context.l10n, command),
      keys: ref.read(keymapProvider).primary(command)?.label,
      enabled: !running,
      run: run,
    );
  }

  final _viewport = EditorViewport();

  /// [range] grown to the whole statements it touches: a piece of one is
  /// laid out as its statement has it, not as a statement of its own.
  ({int start, int end}) _statementsAround(
    String text,
    ({int start, int end}) range,
  ) {
    var (:start, :end) = range;
    for (final s in splitStatements(widget.tab.profile.driver, text)) {
      if (s.end <= range.start || s.start >= range.end) continue;
      if (s.start < start) start = s.start;
      if (s.end > end) end = s.end;
    }
    return (start: start, end: end);
  }

  /// Characters reshaped on the UI thread; more go to an isolate.
  static const _reshapeInPlace = 100000;

  /// Runs the plan of the selection, or of the statement at the caret: the
  /// database's EXPLAIN of it, whose rows the result shows. The EXPLAIN is
  /// not the editor's text, so it is not placed in it ([QueryTabNotifier.run]).
  void _explain() {
    final state = ref.read(queryTabProvider(widget.tab.id));
    final dialect = state.dialect;
    if (dialect == null || !state.connected || state.isRunning) return;
    final range = _runRange();
    if (range == null) return;
    final text = _editor.text.substring(range.start, range.end);
    final body = text.trim().replaceFirst(RegExp(r';+$'), '').trimRight();
    if (body.isEmpty) return;
    final sql = dialect.explain(body);
    _showBottom(.results);
    unawaited(_query.run(sql, readQuery: sql, placed: false));
  }

  /// Runs every statement in the editor.
  void _runAll() => _execute(_editor.text, 0);

  /// The line starts of the editor's text as [_lineStartsOf] is: read again
  /// only after an edit, not for every message of a long script.
  LineStarts? _lineStarts;
  CodeLineEditingValue? _lineStartsOf;

  int _lineOf(int offset) {
    final value = _editor.value;
    if (!identical(value, _lineStartsOf)) {
      _lineStarts = null;
      _lineStartsOf = value;
    }
    return (_lineStarts ??= LineStarts(_editor.text)).lineAt(offset);
  }

  /// Selects the token the error points at, or the failing statement.
  void _revealError(SqlException error) {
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
    ref.listen(
      dbSettingsProvider.select((s) => s.inlineHints),
      (_, on) => _inlineHints.enable(on),
    );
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
    // Kept by keys: folding the results moves them, and the editor, to
    // another place in the tree, where they keep their state.
    final editor = KeyedSubtree(
      key: _editorKey,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Expanded(
            child: FocusBlock(
              kind: WorkspaceBlock.editor,
              onEnter: _editorFocus.requestFocus,
              child: SqlEditor(
                controller: _editor,
                viewport: _viewport,
                inlineHints: _inlineHints,
                leadingActions: () => [
                  _menuAction(Icons.play_arrow, DbCommand.runQuery, _run),
                  _menuAction(Icons.fast_forward, DbCommand.runScript, _runAll),
                ],
                trailingActions: () => [
                  _menuAction(
                    Icons.format_align_left,
                    DbCommand.formatSql,
                    () => _reshape(formatSql),
                  ),
                  _menuAction(
                    Icons.compress,
                    DbCommand.compactSql,
                    () => _reshape(compactSql),
                  ),
                ],
                focusNode: _editorFocus,
                driver: widget.tab.profile.driver,
                completion: _completion,
                statementRuns: state.statementRuns,
                fontSize:
                    ref.watch(dbSettingsProvider.select((s) => s.fontSize)) + 1,
                onRunLine: state.connected && !state.isRunning
                    ? _runLine
                    : null,
              ),
            ),
          ),
          _EditorStatus(controller: _editor, driver: widget.tab.profile.driver),
        ],
      ),
    );
    final bottom = KeyedSubtree(
      key: _bottomKey,
      child: ConsoleOutput(
        tab: widget.tab,
        view: _bottom,
        onView: _showBottom,
        sql: () => _editor.text,
        lineOf: _lineOf,
        historySearch: _historySearch,
        onInsert: _insert,
        onRunAgain: (sql) {
          _showBottom(.results);
          unawaited(_query.run(sql, eachStatement: true, placed: false));
        },
        onGoTo: _goTo,
        maximized: _maximized,
        onMaximize: () => setState(() => _maximized = !_maximized),
        onFold: _toggleFold,
      ),
    );
    // A new failure, not a failed result shown again.
    ref.listen(queryTabProvider(widget.tab.id).select((s) => s.failures), (
      _,
      _,
    ) {
      final error = ref.read(queryTabProvider(widget.tab.id)).error;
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
          .finished || .cancelled => true,
          .failed || .idle || .running || .paused => false,
        };
        if (ended && before == .running) {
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
        FormatSqlIntent: CallbackAction<FormatSqlIntent>(
          onInvoke: (_) => _reshape(formatSql),
        ),
        CompactSqlIntent: CallbackAction<CompactSqlIntent>(
          onInvoke: (_) => _reshape(compactSql),
        ),
        ExplainPlanIntent: CallbackAction<ExplainPlanIntent>(
          onInvoke: (_) => _explain(),
        ),
        if (!widget.embedded && widget.tab.target == null) ...{
          SaveFileIntent: CallbackAction<SaveFileIntent>(
            onInvoke: (_) => _save(),
          ),
          SaveFileAsIntent: CallbackAction<SaveFileAsIntent>(
            onInvoke: (_) => _save(choose: true),
          ),
        },
        RunScriptIntent: CallbackAction<RunScriptIntent>(
          onInvoke: (_) => _runAll(),
        ),
        if (!widget.embedded) ...{
          OpenHistoryIntent: CallbackAction<OpenHistoryIntent>(
            onInvoke: (_) => _toggleHistory(),
          ),
          ToggleOutputIntent: CallbackAction<ToggleOutputIntent>(
            onInvoke: (_) => _toggleFold(),
          ),
        },
        StopQueryIntent: CallbackAction<StopQueryIntent>(
          onInvoke: (_) => _query.cancel(),
        ),
      },
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          FocusBlock(
            kind: WorkspaceBlock.toolbar,
            child: _ConsoleToolbar(
              unsaved: ref.watch(
                unsavedFilesProvider.select((s) => s.contains(widget.tab.id)),
              ),
              profile: widget.tab.profile,
              embedded: widget.embedded,
              connected: state.connected,
              isRunning: state.isRunning,
              isPaused: state.isPaused,
              schema: _schema,
              onRun: _run,
              onRunAll: _runAll,
              onStop: _query.cancel,
              onSchemaChanged: (schema) {
                _query.setSchema(schema);
                _editorFocus.requestFocus();
              },
              onFormat: () => _reshape(formatSql),
              onCompact: () => _reshape(compactSql),
              onExplain: _explain,
              onSave: widget.embedded || widget.tab.target != null
                  ? null
                  : _save,
              // A table's console stays with its table.
              onSourceChanged: widget.embedded || widget.tab.target != null
                  ? null
                  : (profile) => ref
                        .read(workspaceProvider.notifier)
                        .changeConsoleSource(widget.tab.id, profile),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: widget.embedded
                ? SplitView(
                    // In a panel the result keeps its height and the editor
                    // gives way when the panel is lowered: an error stays in
                    // view.
                    pane: Pane.panelResult,
                    axis: .vertical,
                    fixedSecond: true,
                    initialSize: 140,
                    minSize: 100,
                    minRestSize: 60,
                    first: editor,
                    second: ConsoleResult(
                      tab: widget.tab,
                      sql: () => _editor.text,
                    ),
                  )
                : _bottomFolded || _maximized
                ? Stack(
                    fit: .expand,
                    children: [
                      // Laid out at a finite size, unseen, to keep its state.
                      Offstage(child: _maximized ? editor : bottom),
                      if (_maximized)
                        bottom
                      else
                        Column(
                          crossAxisAlignment: .stretch,
                          children: [
                            Expanded(child: editor),
                            const Divider(height: 1),
                            ConsoleOutputBar(
                              tab: widget.tab,
                              onUnfold: _toggleFold,
                            ),
                          ],
                        ),
                    ],
                  )
                : SplitView(
                    pane: Pane.consoleEditor,
                    axis: .vertical,
                    initialSize: 220,
                    minSize: 60,
                    minRestSize: 120,
                    first: editor,
                    second: bottom,
                  ),
          ),
        ],
      ),
    );
  }
}

/// The console's band: run, run all and stop with their names; the data
/// source and the schema the queries run in; at the end what reshapes or
/// explains the SQL and saves it. What has no room goes into the rows'
/// More menus.
class const _ConsoleToolbar({
  required final ConnectionProfile profile,
  required final bool embedded,
  required final bool connected,
  required final bool isRunning,
  required final bool isPaused,
  required final String? schema,
  required final VoidCallback onRun,
  required final VoidCallback onRunAll,
  required final VoidCallback onStop,
  required final ValueChanged<String> onSchemaChanged,

  /// Null when the console cannot move to another data source.
  required final ValueChanged<ConnectionProfile>? onSourceChanged,

  required final VoidCallback onFormat,
  required final VoidCallback onCompact,
  required final VoidCallback onExplain,

  /// Null for a console with no text of its own to save.
  required final VoidCallback? onSave,
  required final bool unsaved,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final keymap = ref.watch(keymapProvider);
    final colors = Theme.of(context).colorScheme;
    final canRun = connected && !isRunning;
    String? keys(DbCommand command) => keymap.primary(command)?.label;
    ToolbarAction icon(
      DbCommand command,
      IconData icon,
      VoidCallback? onPressed, {
      bool startsGroup = false,
      Widget? child,
    }) => ToolbarAction(
      label: commandTitle(l, command),
      icon: icon,
      detail: keys(command),
      onPressed: onPressed,
      startsGroup: startsGroup,
      child:
          child ??
          IconButton(
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: l.withShortcut(
              commandTitle(l, command),
              keymap.primary(command),
            ),
            onPressed: onPressed,
            icon: Icon(icon),
          ),
    );
    final hasSchemas = profile.driver.structure.sql.hasSchemas;
    final profiles = ref.watch(profilesProvider);
    final schemas = profile.schemaChoices(
      ref.watch(schemasProvider(profile.id)).value ?? const [],
    );
    final onSourceChanged = this.onSourceChanged;
    final start = [
      ToolbarAction(
        label: commandTitle(l, DbCommand.runQuery),
        icon: Icons.play_arrow,
        detail: keys(DbCommand.runQuery),
        onPressed: canRun ? onRun : null,
        child: _LabelButton(
          icon: Icons.play_arrow,
          label: commandTitle(l, DbCommand.runQuery),
          keys: keys(DbCommand.runQuery),
          tooltip: l.runStatementTooltip,
          color: StatusColors.from(context).success,
          bold: true,
          onPressed: canRun ? onRun : null,
        ),
      ),
      ToolbarAction(
        label: commandTitle(l, DbCommand.runScript),
        icon: Icons.fast_forward,
        detail: keys(DbCommand.runScript),
        onPressed: canRun ? onRunAll : null,
        child: _LabelButton(
          icon: Icons.fast_forward,
          label: commandTitle(l, DbCommand.runScript),
          tooltip: l.withShortcut(
            l.runAllTooltip,
            keymap.primary(DbCommand.runScript),
          ),
          onPressed: canRun ? onRunAll : null,
        ),
      ),
      icon(
        DbCommand.stopQuery,
        Icons.stop,
        isRunning || isPaused ? onStop : null,
        child: IconButton(
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          tooltip: l.withShortcut(
            l.stopTooltip,
            keymap.primary(DbCommand.stopQuery),
          ),
          color: colors.error,
          onPressed: isRunning || isPaused ? onStop : null,
          icon: const Icon(Icons.stop),
        ),
      ),
      if (!embedded)
        ToolbarAction(
          label: l.consoleWhereTooltip,
          icon: Icons.dns_outlined,
          detail: [
            profile.name,
            if (hasSchemas) schema ?? l.consoleNoDatabase,
          ].join(' / '),
          startsGroup: true,
          choices: isRunning
              ? null
              : () => [
                  for (final name in schemas)
                    Choice<VoidCallback>(() => onSchemaChanged(name), name),
                  if (onSourceChanged case final change?)
                    for (final (i, p) in profiles.indexed)
                      Choice<VoidCallback>(
                        () => change(p),
                        p.name,
                        detail: p.description,
                        startsGroup: i == 0 && schemas.isNotEmpty,
                      ),
                ],
          child: _PlacePill(
            profile: profile,
            schema: hasSchemas ? schema : null,
            hasSchemas: hasSchemas,
            onSchemaChanged: isRunning ? null : onSchemaChanged,
            onSourceChanged: isRunning ? null : onSourceChanged,
          ),
        ),
      if (!embedded && hasSchemas && schema == null)
        ToolbarAction(
          label: l.consoleNoDatabaseWarning,
          icon: Icons.warning_amber,
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Alert(
              kind: .warning,
              dense: true,
              message: l.consoleNoDatabaseWarning,
            ),
          ),
        ),
    ];
    final end = [
      icon(DbCommand.formatSql, Icons.format_align_left, onFormat),
      icon(DbCommand.compactSql, Icons.compress, onCompact),
      icon(DbCommand.explainPlan, Icons.query_stats, canRun ? onExplain : null),
      if (onSave case final onSave?)
        icon(
          DbCommand.saveFile,
          Icons.save_outlined,
          onSave,
          startsGroup: true,
          child: IconButton(
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: l.withShortcut(
              l.commandSaveFileTitle,
              keymap.primary(DbCommand.saveFile),
            ),
            onPressed: onSave,
            icon: Badge(
              isLabelVisible: unsaved,
              smallSize: 6,
              child: const Icon(Icons.save_outlined),
            ),
          ),
        ),
    ];
    return PanelHeader(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(child: ToolbarRow(actions: start)),
          ToolbarRow(actions: end),
        ],
      ),
    );
  }
}

/// What a console's place menu picks: one of the source's schemas, or
/// another data source.
typedef _Place = ({String? schema, ConnectionProfile? source});

/// Where a console's queries run, read as one place, `source / schema`: the
/// data source with its mark and the schema, marked while there is none. A
/// click lists the source's schemas, and the other data sources in a
/// submenu.
class const _PlacePill({
  required final ConnectionProfile profile,
  required final String? schema,
  required final bool hasSchemas,
  required final ValueChanged<String>? onSchemaChanged,

  /// Null when the console stays on its data source.
  required final ValueChanged<ConnectionProfile>? onSourceChanged,
}) extends ConsumerWidget {
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final profiles = ref.read(profilesProvider);
    final listed = profile.schemaChoices(
      ref.read(schemasProvider(profile.id)).value ?? const [],
    );
    final onSourceChanged = this.onSourceChanged;
    Choice<_Place> source(ConnectionProfile p, {bool startsGroup = false}) =>
        Choice(
          (schema: null, source: p),
          p.name,
          detail: p.description,
          startsGroup: startsGroup,
        );
    final choices = <Choice<_Place>>[
      if (hasSchemas) ...[
        // A system schema, or one that is gone, is not listed.
        if (schema case final schema? when !listed.contains(schema))
          Choice((schema: schema, source: null), schema),
        for (final name in listed)
          Choice(
            (schema: name, source: null),
            name,
            detail: name == profile.sessionSchema ? l.defaultSchemaTag : null,
          ),
        if (onSourceChanged != null)
          Choice.submenu(
            l.consoleSourceTooltip,
            leading: const Icon(Icons.dns_outlined, size: 16),
            startsGroup: true,
            children: [for (final p in profiles) source(p)],
          ),
      ] else if (onSourceChanged != null)
        for (final p in profiles) source(p),
    ];
    if (choices.isEmpty) return;
    final picked = await showChoiceMenu<_Place>(
      context,
      choices: choices,
      selected: hasSchemas
          ? (schema: schema, source: null)
          : (schema: null, source: profile),
    );
    switch (picked?.value) {
      case (schema: final schema?, source: _):
        if (schema != this.schema) onSchemaChanged?.call(schema);
      case (schema: null, source: final p?):
        if (p.id != profile.id) onSourceChanged?.call(p);
      case _:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final warning = StatusColors.from(context).warning;
    final enabled = onSchemaChanged != null || onSourceChanged != null;
    final schema = this.schema;
    // The toolbar's buttons' size and type, framed on a darker ground.
    return Tooltip(
      message: l.consoleWhereTooltip,
      child: TextButton(
        onPressed: enabled ? () => _open(context, ref) : null,
        style: _LabelButton.style(context).copyWith(
          backgroundColor: WidgetStatePropertyAll(
            colors.surfaceContainerLowest,
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colors.outlineVariant),
          ),
          foregroundColor: WidgetStatePropertyAll(colors.onSurface),
        ),
        child: Row(
          mainAxisSize: .min,
          spacing: 7,
          children: [
            StatusDot(switch (ref.watch(profileColorProvider(profile.id))) {
              final mark? => sourceColor(context, mark),
              null => colors.outline,
            }),
            Text(profile.name),
            if (hasSchemas) ...[
              Text('/', style: TextStyle(color: colors.outline)),
              Text(
                schema ?? l.consoleNoDatabase,
                style: TextStyle(color: schema == null ? warning : null),
              ),
            ],
            if (enabled)
              Icon(Icons.expand_more, size: 18, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// A toolbar button with its name beside its icon, and its keys.
class const _LabelButton({
  required final IconData icon,
  required final String label,
  required final String tooltip,
  required final VoidCallback? onPressed,
  final String? keys,
  final Color? color,
  final bool bold = false,
}) extends StatelessWidget {
  /// The size of the band's buttons with words: the place pill takes it too.
  static ButtonStyle style(BuildContext context) => TextButton.styleFrom(
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.symmetric(horizontal: 9),
    minimumSize: const Size(0, 30),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.control),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final keys = this.keys;
    return Tooltip(
      message: tooltip,
      child: TextButton(
        onPressed: onPressed,
        style: style(context).copyWith(
          foregroundColor: color == null ? null : WidgetStatePropertyAll(color),
        ),
        child: Row(
          mainAxisSize: .min,
          spacing: 7,
          children: [
            Icon(icon, size: 18),
            Text(
              label,
              style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
            ),
            if (keys != null) KeyHint(keys),
          ],
        ),
      ),
    );
  }
}

/// [reshape] of [sql] in an isolate. Top-level: a closure made in a method
/// would carry the state it was made in, which no isolate can take (the
/// app database's connection among others).
Future<String> _reshapeApart(
  String Function(String sql, DriverKind driver) reshape,
  String sql,
  DriverKind driver,
) => Isolate.run(() => reshape(sql, driver));

/// The line under the editor: where the caret is, and in which statement
/// of how many, of what kind. The statement is worked out once typing and
/// moving rest: it reads the whole script, in an isolate when it is large.
class const _EditorStatus({
  required final CodeLineEditingController controller,
  required final DriverKind driver,
}) extends StatefulWidget {
  @override
  State<_EditorStatus> createState() => _EditorStatusState();
}

class _EditorStatusState() extends State<_EditorStatus> {
  /// Characters read on the UI thread; more go to an isolate.
  static const _inPlace = 200000;

  /// How long typing and moving rest before the statement is worked out.
  static const _rest = Duration(milliseconds: 250);

  ScriptPosition? _position;
  Timer? _timer;

  /// Grows with every change: a result worked out for an older one is
  /// dropped.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    // The line and column show at once.
    if (mounted) setState(() {});
    _timer?.cancel();
    _timer = Timer(_rest, _workOut);
  }

  Future<void> _workOut() async {
    final generation = ++_generation;
    final text = widget.controller.text;
    final caret = widget.controller.caretOffset;
    final driver = widget.driver;
    final position = text.length < _inPlace
        ? scriptPosition(text, caret, driver)
        : await _scriptPositionApart(text, caret, driver);
    if (!mounted || generation != _generation) return;
    setState(() => _position = position);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final selection = widget.controller.selection;
    final position = _position;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: SizedBox(
        height: UiFont.of(context).scale(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 16,
            children: [
              Text(
                l.editorLineColumn(
                  selection.extentIndex + 1,
                  selection.extentOffset + 1,
                ),
                style: style,
              ),
              if (position != null && position.count > 0)
                Flexible(
                  child: Text(
                    l.editorStatementOf(
                      position.index,
                      position.count,
                      position.kind,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: style,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [scriptPosition] in an isolate, from a top-level function: a closure
/// made in a state's method would carry the state along.
Future<ScriptPosition> _scriptPositionApart(
  String sql,
  int caret,
  DriverKind driver,
) => Isolate.run(() => scriptPosition(sql, caret, driver));
