import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/chunked_table.dart';
import '../core/first_rows.dart';
import '../core/table_data.dart';
import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/query_all.dart';
import '../drivers/split_script.dart';
import '../drivers/sql_dialect.dart';
import '../drivers/statement_range.dart';
import '../storage/app_database.dart';
import 'clock.dart';
import 'connection_providers.dart';
import 'profiles.dart';
import 'schema_providers.dart';
import 'settings.dart';
import 'tab_lifetime.dart';

enum QueryStatus() {
  idle,
  running,
  paused,
  finished,
  cancelled,
  failed,
}

/// What a table tab adds to its SELECT: SQL written by the user, empty for
/// none.
typedef TableFilter = ({String where, String orderBy});

const noTableFilter = (where: '', orderBy: '');

/// The rows of a table a tab shows: at most `size`, after skipping
/// `offset`.
typedef TablePage = ({int offset, int size});

/// How a statement a console ran ended.
enum StatementOutcome() {
  succeeded,
  failed,
}

/// A statement a console ran: where it starts in the editor text, its text
/// then, and how it ended.
class const StatementRun({
  required final int start,

  /// The statement as it ran: the editor shows the outcome only while its
  /// text at [start] is still this.
  required final String sql,
  required final StatementOutcome outcome,

  /// How long it ran; null for a failure.
  final Duration? elapsed,
}) {
  int get end => start + sql.length;
}

/// A statement a console ran, as its output's messages list it.
final class const StatementMessage({
  required final DateTime at,

  /// Where the statement starts in the editor text; null for one run from
  /// elsewhere, such as the history.
  required final int? start,
  required final String sql,
  required final StatementOutcome outcome,
  final Duration? elapsed,

  /// Rows it returned; null when it returns none, or the count is not
  /// known (a script run as one query).
  final int? rows,

  /// Rows it changed; null when not known.
  final int? affected,
  final String? error,
}) {
  StatementMessage withCounts({int? rows, int? affected}) => StatementMessage(
    at: at,
    start: start,
    sql: sql,
    outcome: outcome,
    elapsed: elapsed,
    rows: rows,
    affected: affected,
    error: error,
  );
}

/// What a statement a console ran left to show, one tab of its output each:
/// its rows, the rows it changed, or its failure.
final class const StatementResult({
  required final int id,
  required final StatementMessage statement,
  final TableData? table,
  final QueryFinished? finished,
  final SqlException? error,
  final String? resultQuery,

  /// Its rows stop at the first page: the statements after it ran, so the
  /// rest were not fetched.
  final bool cut = false,
}) {
  StatementResult withShown(QueryTabState shown) => StatementResult(
    id: id,
    statement: statement,
    table: shown.table,
    finished: shown.finished,
    error: shown.error,
    resultQuery: shown.resultQuery,
    cut: cut,
  );
}

/// What a query tab shows: its connection and the result of its last
/// query.
class const QueryTabState({
  final ConnectionProfile? profile,
  final bool connected = false,
  final bool opening = false,
  final String? openError,

  /// The tab's connection was lost and no other opened since: the next
  /// query connects again ([QueryTabNotifier.reconnect]).
  final ConnectionLost? lost,
  final QueryStatus status = .idle,

  /// Rows of the last statement that returns rows; null if there is none
  /// (yet). It grows while rows arrive.
  final TableData? table,
  final int rowsFetched = 0,
  final QueryFinished? finished,

  /// The failure of the last query, with offsets in the editor text.
  final SqlException? error,

  /// Rows fetched before a query pauses, and per [QueryTabNotifier.fetchMore];
  /// null fetches every row.
  final int? pageSize = DbSettings.defaultPageSize,

  /// A table tab's WHERE and ORDER BY.
  final TableFilter filter = noTableFilter,

  /// The page of the table [QueryTabNotifier.showTable] shows; null when it
  /// reads every row, and for a console's queries.
  final TablePage? page,

  /// The outcomes of the statements a console ran, in editor order. A run
  /// replaces those of the statements in the text it runs.
  final List<StatementRun> statementRuns = const [],

  /// The query whose rows the result shows, when it only reads rows and so
  /// may run again (paged, filtered, sorted, counted); null otherwise.
  final String? resultQuery,

  /// Grows with every query the user runs, not with [QueryTabNotifier.requery]:
  /// a new result starts on its first page, unfiltered.
  final int resultRun = 0,

  /// The schema the next query a console runs starts in, or that of the table
  /// the tab is for; null when there is none, and until the tab connects.
  final String? schema,

  /// The SQL dialect of the open connection; null until it is open.
  final SqlDialect? dialect,

  /// The schema the connection is in; null when there is none or it is not
  /// known.
  final String? sessionSchema,

  /// The statements the last run ran, in order.
  final List<StatementMessage> messages = const [],

  /// What they left to show; [QueryTabState.table] and the other fields of
  /// the result are those of [shownResult].
  final List<StatementResult> results = const [],
  final int? shownResult,

  /// A console runs a script's statements one by one: between two of them
  /// nothing runs, yet the script does.
  final bool scriptRunning = false,

  /// Grows with every failure of a query the user ran, so that the editor
  /// shows where it happened once, not when a failed result is shown again.
  final int failures = 0,
}) {
  /// The schema the shown result was read in, for a query about it on
  /// another connection.
  String? get resultSchema => sessionSchema ?? schema;

  /// Whether rows follow the shown [page]: it reads one row past its end.
  bool get hasNextPage => switch (page) {
    (:final size, offset: _) => rowsFetched > size,
    null => false,
  };

  bool get isRunning => status == .running || scriptRunning;
  bool get isPaused => status == .paused;

  QueryTabState copyWith({
    ConnectionProfile? profile,
    bool? connected,
    bool? opening,
    String? Function()? openError,
    ConnectionLost? Function()? lost,
    QueryStatus? status,
    TableData? Function()? table,
    int? rowsFetched,
    QueryFinished? Function()? finished,
    SqlException? Function()? error,
    int? Function()? pageSize,
    TableFilter? filter,
    TablePage? Function()? page,
    List<StatementRun>? statementRuns,
    String? Function()? resultQuery,
    int? resultRun,
    String? Function()? schema,
    SqlDialect? dialect,
    String? Function()? sessionSchema,
    List<StatementMessage>? messages,
    List<StatementResult>? results,
    int? Function()? shownResult,
    bool? scriptRunning,
    int? failures,
  }) => QueryTabState(
    profile: profile ?? this.profile,
    connected: connected ?? this.connected,
    opening: opening ?? this.opening,
    openError: openError == null ? this.openError : openError(),
    lost: lost == null ? this.lost : lost(),
    status: status ?? this.status,
    table: table == null ? this.table : table(),
    rowsFetched: rowsFetched ?? this.rowsFetched,
    finished: finished == null ? this.finished : finished(),
    error: error == null ? this.error : error(),
    pageSize: pageSize == null ? this.pageSize : pageSize(),
    filter: filter ?? this.filter,
    page: page == null ? this.page : page(),
    statementRuns: statementRuns ?? this.statementRuns,
    resultQuery: resultQuery == null ? this.resultQuery : resultQuery(),
    resultRun: resultRun ?? this.resultRun,
    schema: schema == null ? this.schema : schema(),
    dialect: dialect ?? this.dialect,
    sessionSchema: sessionSchema == null ? this.sessionSchema : sessionSchema(),
    messages: messages ?? this.messages,
    results: results ?? this.results,
    shownResult: shownResult == null ? this.shownResult : shownResult(),
    scriptRunning: scriptRunning ?? this.scriptRunning,
    failures: failures ?? this.failures,
  );
}

/// One query tab: its own connection, one query at a time.
///
/// Kept alive while the tab is open; closing the tab releases it, which
/// closes the connection (`tab_lifetime.dart`).
final queryTabProvider = NotifierProvider.autoDispose
    .family<QueryTabNotifier, QueryTabState, String>(QueryTabNotifier.new);

class QueryTabNotifier(final String tabId) extends Notifier<QueryTabState> {
  DatabaseConnection? _connection;
  StreamSubscription<QueryEvent>? _subscription;
  Completer<void>? _queryDone;
  ChunkedTable? _table;
  List<String>? _columnNames;
  List<ColumnKind>? _columnKinds;

  /// Where the executed SQL starts in the editor text (a selection may be
  /// run alone), to place error offsets in the editor.
  int _sqlOffset = 0;

  /// The query to record in the history at its first pause or its end;
  /// null for a console's [requery].
  String? _historySql;

  /// Times the running query, for a history entry recorded while it is
  /// paused.
  final _runWatch = Stopwatch();

  /// The running query's text, while its statements' outcomes are kept
  /// ([QueryTabState.statementRuns]); null for queries the user did not
  /// write.
  String? _runSql;

  /// The tab's page size was picked for it ([setPageSize]) and no longer
  /// follows the setting.
  bool _ownPageSize = false;

  /// The page the running query reads; [QueryTabState.page] is the shown
  /// one.
  TablePage? _page;

  /// The running query's rows are not shown yet: the previous result stays
  /// on screen until [_release] replaces it in one frame, so paging through
  /// a table does not blank the grid.
  bool _holding = false;

  @override
  QueryTabState build() {
    ref.keepWhileTabOpen(tabId);
    ref.listen(profilesProvider, (_, profiles) => _follow(profiles));
    ref.onDispose(() {
      unawaited(_subscription?.cancel());
      unawaited(_connection?.close());
    });
    ref.listen(dbSettingsProvider.select((s) => s.pageSize), (_, rows) {
      if (!_ownPageSize) state = state.copyWith(pageSize: () => rows);
    });
    return QueryTabState(
      pageSize: ref.read(dbSettingsProvider).pageSize,
      filter: ref.read(appDatabaseProvider).tableFilter(tabId) ?? noTableFilter,
    );
  }

  /// The schema picked for this tab, or that a statement it ran changed to;
  /// null while it follows its default.
  late String? _ownSchema = ref.read(appDatabaseProvider).consoleSchema(tabId);

  /// Has the next [run] start in [schema]. The connection changes to it only
  /// then: until then the shown result is paged and sorted where it was
  /// read.
  void setSchema(String schema) {
    _ownSchema = schema;
    ref.read(appDatabaseProvider).saveConsoleSchema(tabId, schema);
    state = state.copyWith(schema: () => schema);
  }

  /// Connects to [profile]. [schema] is the tab's table's: a console's
  /// queries run in it unless another was chosen, or in the profile's own one
  /// when null.
  Future<void> open(ConnectionProfile profile, {String? schema}) =>
      _open(profile, schema: schema, keepResult: false);

  /// [open], keeping the shown result when [keepResult]: a table's pending
  /// changes are made on its rows.
  Future<void> _open(
    ConnectionProfile profile, {
    String? schema,
    required bool keepResult,
  }) async {
    state = state.copyWith(
      profile: profile,
      schema: () => _ownSchema ?? schema ?? profile.sessionSchema,
      opening: true,
      openError: () => null,
    );
    try {
      final next = await ref.read(connectionOpenerProvider)(profile);
      await _subscription?.cancel();
      await _connection?.close();
      // The tab closed meanwhile.
      if (!ref.mounted) {
        unawaited(next.close());
        return;
      }
      _connection = next;
      unawaited(next.lost.then((error) => _lose(next, error)));
      if (!keepResult) _resetResult();
      state = state.copyWith(
        connected: true,
        opening: false,
        lost: () => null,
        dialect: next.dialect,
        sessionSchema: () => profile.sessionSchema,
      );
    } on SqlException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(opening: false, openError: () => e.message);
      }
    }
  }

  /// Follows a change of the tab's data source. One that changes how it
  /// connects, such as making it read-only, ends the tab's session: the
  /// next query connects in the new way.
  void _follow(List<ConnectionProfile> profiles) {
    final current = state.profile;
    if (current == null) return;
    final now = profiles.where((p) => p.id == current.id).firstOrNull;
    if (now == null || now == current) return;
    state = state.copyWith(profile: now);
    final connection = _connection;
    if (connection == null || now.connectsLike(current)) return;
    _lose(connection, const ConnectionLost('the data source was changed'));
    unawaited(connection.close());
  }

  /// [connection], the tab's, broke: the tab is no longer connected, and
  /// the next query connects again.
  void _lose(DatabaseConnection connection, ConnectionLost error) {
    if (!ref.mounted || connection != _connection) return;
    _connection = null;
    // The session's schema went with it.
    state = state.copyWith(
      connected: false,
      lost: () => error,
      sessionSchema: () => null,
    );
  }

  /// Connects again after the connection was lost; true when the tab is
  /// connected. A query run after a loss does this itself.
  Future<bool> reconnect() async {
    final profile = state.profile;
    if (_connection != null) return true;
    if (state.lost == null || profile == null || state.opening) return false;
    await _open(profile, schema: state.schema, keepResult: true);
    return ref.mounted && state.connected;
  }

  /// Runs [sql], which starts at [offsetInEditor] in the editor text.
  /// [readQuery] is its last statement when that only reads rows
  /// ([isReadQuery]): the result shows its rows, and [requery] may run it
  /// again.
  ///
  /// A result still paused at the fetch limit is closed first: its
  /// remaining rows are not fetched.
  ///
  /// With [eachStatement] a script of up to [eachAtMost] statements runs
  /// them one by one, and each one leaves a result of its own
  /// ([QueryTabState.results]): a page of its rows when more statements
  /// follow. A longer one, such as a dump, runs as one query, which is
  /// faster, and leaves its last statement's rows.
  ///
  /// Completes once the first statement has started; the rest of a script
  /// runs on.
  ///
  /// SQL that is not in the editor, such as a query run again from the
  /// history, is not [placed]: its statements and errors have no places in
  /// the editor text.
  Future<void> run(
    String sql, {
    int offsetInEditor = 0,
    String? readQuery,
    bool eachStatement = false,
    bool placed = true,
  }) {
    _placed = placed;
    final started = Completer<void>();
    unawaited(
      _runScript(
        sql,
        offsetInEditor: offsetInEditor,
        readQuery: readQuery,
        eachStatement: eachStatement,
        started: started,
      ).whenComplete(() {
        if (!started.isCompleted) started.complete();
      }),
    );
    return started.future;
  }

  Future<void> _runScript(
    String sql, {
    required int offsetInEditor,
    required String? readQuery,
    required bool eachStatement,
    required Completer<void> started,
  }) async {
    if (state.isRunning || sql.trim().isEmpty) return;
    final profile = state.profile;
    final statements = eachStatement && profile != null
        ? splitStatements(profile.driver, sql)
        : const <StatementRange>[];
    _stopScript = false;
    state = state.copyWith(
      messages: const [],
      results: const [],
      shownResult: () => null,
    );
    if (statements.length < 2 || statements.length > eachAtMost) {
      final ran = await _runSettled(
        sql,
        offsetInEditor: offsetInEditor,
        readQuery: readQuery,
        started: started,
      );
      if (ran && ref.mounted) {
        _keepResult(
          sql: statements.length == 1 ? sql : null,
          counted: statements.length == 1,
        );
      }
      return;
    }
    final end = offsetInEditor + sql.length;
    state = state.copyWith(
      scriptRunning: true,
      statementRuns: [
        for (final run in state.statementRuns)
          if (!_placed || run.end <= offsetInEditor || run.start >= end) run,
      ],
    );
    try {
      for (final (i, statement) in statements.indexed) {
        if (_stopScript || !ref.mounted) break;
        final text = sql.substring(statement.start, statement.end);
        final ran = await _runSettled(
          text,
          offsetInEditor: offsetInEditor + statement.start,
          readQuery: isReadQuery(text) ? text : null,
          started: started,
        );
        if (!ran || !ref.mounted) break;
        // The next statement needs the connection: a paused result keeps
        // the rows it has.
        final cut = state.isPaused && i < statements.length - 1;
        if (cut) await _closePaused();
        if (!ref.mounted) break;
        _keepResult(sql: text, counted: true, cut: cut);
        final status = state.status;
        if (status == .failed || (status == .cancelled && !cut)) break;
      }
    } finally {
      if (ref.mounted) state = state.copyWith(scriptRunning: false);
    }
  }

  /// The running SQL is the editor's (see [run]).
  bool _placed = true;

  /// The longest script [run] runs statement by statement.
  static const eachAtMost = 200;

  /// [cancel] stopped the running script: no more of its statements run.
  bool _stopScript = false;

  /// A script's statement is running: [_run] takes it though the script is.
  bool _inScript = false;

  /// Completes when the running query pauses at its first page, or its
  /// stream ends (after its end or its failure): only then may the next one
  /// take the connection.
  Completer<void>? _settled;

  void _settle() {
    final settled = _settled;
    _settled = null;
    settled?.complete();
  }

  /// Runs [sql] as the user's, and completes when it pauses, ends or
  /// fails; false when it did not start.
  /// [started] completes once it has started, or did not.
  Future<bool> _runSettled(
    String sql, {
    required int offsetInEditor,
    required String? readQuery,
    required Completer<void> started,
  }) async {
    final settled = _settled = Completer<void>();
    _inScript = true;
    try {
      final running = await _run(
        sql,
        offsetInEditor: offsetInEditor,
        record: true,
        history: true,
        fetchLimit: state.pageSize ?? _everyRow,
        page: null,
        keepShown: false,
        entersSchema: true,
        readQuery: () => readQuery,
      );
      if (!started.isCompleted) started.complete();
      if (!running) {
        _settled = null;
        return false;
      }
    } finally {
      _inScript = false;
    }
    await settled.future;
    return true;
  }

  /// Ends the paused result, keeping the rows it fetched.
  Future<void> _closePaused() async {
    final done = _queryDone;
    _connection?.cancel();
    await done?.future;
    if (ref.mounted) state = state.copyWith(status: .finished);
  }

  /// Keeps what the statement that ran last left to show as a result of its
  /// own, and shows it; and its counts in its message. [sql] is that
  /// statement, null when a script ran as one query; [counted] when the
  /// counts are its own.
  void _keepResult({String? sql, required bool counted, bool cut = false}) {
    final returnsRows = _columnNames != null;
    final finished = state.finished;
    final messages = [...state.messages];
    final error = state.error;
    // A driver that reports no statement of its own: the text that ran.
    final at = _placed ? _sqlOffset : null;
    bool ownMessage() => messages.isNotEmpty && messages.last.start == at;
    if (sql != null && (at == null || !ownMessage())) {
      messages.add(
        StatementMessage(
          at: ref.read(clockProvider)(),
          start: at,
          sql: sql.trim(),
          outcome: error == null ? .succeeded : .failed,
          elapsed: error == null ? finished?.elapsed : null,
          error: error?.message,
        ),
      );
    }
    if (counted && (at == null || ownMessage())) {
      messages.last = messages.last.withCounts(
        rows: returnsRows ? (_table?.rowCount ?? 0) : null,
        affected: finished?.affectedRows,
      );
    }
    final keeps =
        returnsRows ||
        error != null ||
        (sql != null && changesRows(sql)) ||
        (!counted && (finished?.affectedRows ?? 0) > 0);
    final statement = messages.isNotEmpty
        ? messages.last
        : StatementMessage(
            at: ref.read(clockProvider)(),
            start: at,
            sql: sql ?? _runSql ?? '',
            outcome: error == null ? .succeeded : .failed,
            error: error?.message,
          );
    if (!keeps) {
      state = state.copyWith(messages: messages);
      return;
    }
    final id = ++_lastResult;
    final kept = [
      ...state.results,
      StatementResult(
        id: id,
        statement: statement,
        table: state.table,
        finished: finished,
        error: error,
        resultQuery: state.resultQuery,
        cut: cut,
      ),
    ];
    state = state.copyWith(
      messages: messages,
      results: kept.length > keptResults
          ? kept.sublist(kept.length - keptResults)
          : kept,
      shownResult: () => id,
    );
  }

  /// Results a run keeps at most: the last ones.
  static const keptResults = 20;

  int _lastResult = 0;

  /// Shows result [id] of the last run, keeping the one shown as it is now
  /// (filtered, sorted, a later page). A paused result ends first, keeping
  /// its rows.
  Future<void> showResult(int id) async {
    if (state.isRunning || id == state.shownResult) return;
    final result = state.results.where((r) => r.id == id).firstOrNull;
    if (result == null) return;
    if (state.isPaused) await _closePaused();
    if (!ref.mounted) return;
    _table = null;
    _columnNames = null;
    _columnKinds = null;
    _page = null;
    _holding = false;
    state = state.copyWith(
      results: [
        for (final r in state.results)
          r.id == state.shownResult ? r.withShown(state) : r,
      ],
      table: () => result.table,
      rowsFetched: result.table?.rowCount ?? 0,
      finished: () => result.finished,
      error: () => result.error,
      resultQuery: () => result.resultQuery,
      page: () => null,
      status: result.error != null ? .failed : .finished,
      resultRun: state.resultRun + 1,
      shownResult: () => id,
    );
  }

  /// Reads the shown result again with [sql] (the result's query as it is,
  /// or filtered and sorted), [rows] first (a page by default), keeping the
  /// shown rows until the new ones arrive. Not recorded in the history; its
  /// errors are not placed in the editor text.
  Future<void> requery(String sql, {int? rows}) async => _run(
    sql,
    record: false,
    history: false,
    fetchLimit: rows ?? state.pageSize ?? _everyRow,
    page: null,
    keepShown: true,
  );

  /// Starts [sql]; false when it did not start (another query runs, or no
  /// connection could be opened).
  Future<bool> _run(
    String sql, {
    int offsetInEditor = 0,
    required bool record,
    required bool history,
    required int fetchLimit,
    required TablePage? page,
    required bool keepShown,
    bool entersSchema = false,
    String? Function()? readQuery,
  }) async {
    // Between a script's statements nothing runs, but the script does.
    bool busy() =>
        state.status == .running || (state.scriptRunning && !_inScript);
    if (busy() || sql.trim().isEmpty) return false;
    if (_connection == null && !await reconnect()) return false;
    final connection = _connection;
    if (connection == null || busy()) return false;
    if (state.isPaused) {
      final done = _queryDone;
      connection.cancel();
      await done?.future;
      if (!ref.mounted) return false;
    }
    _page = page;
    _holding = keepShown && state.table != null && state.error == null;
    if (_holding) {
      _table = null;
      _columnNames = null;
      _columnKinds = null;
      state = state.copyWith(status: .running);
    } else {
      _resetResult();
      state = state.copyWith(status: .running, page: () => page);
    }
    _sqlOffset = offsetInEditor;
    _historySql = history ? sql.trim() : null;
    _runSql = record && _placed ? sql : null;
    if (record) {
      final end = offsetInEditor + sql.length;
      state = state.copyWith(
        resultQuery: readQuery,
        resultRun: state.resultRun + 1,
        statementRuns: [
          for (final run in state.statementRuns)
            if (!_placed || run.end <= offsetInEditor || run.start >= end) run,
        ],
      );
    }
    _queryDone = Completer<void>();
    _runWatch
      ..reset()
      ..start();
    if (entersSchema) {
      if (_schemaToEnter(connection.dialect, sql) case final schema?) {
        if (!await _enterSchema(connection, schema)) return true;
      }
    }
    _subscription = connection
        .execute(sql, fetchLimit: fetchLimit)
        .listen(_onEvent, onError: _onError, onDone: _onDone);
    return true;
  }

  /// The schema the connection has to change to before it runs [sql].
  String? _schemaToEnter(SqlDialect dialect, String sql) {
    final schema = state.schema;
    if (!dialect.hasSchemas ||
        schema == null ||
        schema == state.sessionSchema) {
      return null;
    }
    // SQL that names its schema needs no other, which may not even exist;
    // and a failed transaction takes nothing but its end.
    return dialect.usedSchema(sql) != null || endsTransaction(sql)
        ? null
        : schema;
  }

  /// Changes the connection to [schema]. False when it failed or was
  /// cancelled: the running query has then ended that way.
  Future<bool> _enterSchema(
    DatabaseConnection connection,
    String schema,
  ) async {
    try {
      QueryFinished? cancelled;
      final use = connection.dialect.useSchema(schema);
      await for (final event in connection.execute(use)) {
        if (event is QueryFinished && event.cancelled) cancelled = event;
      }
      if (!ref.mounted || connection != _connection) return false;
      if (cancelled != null) {
        _onEvent(cancelled);
        _onDone();
        return false;
      }
      state = state.copyWith(sessionSchema: () => schema);
      return true;
    } on SqlException catch (e) {
      if (ref.mounted && connection == _connection) {
        // Its places are in a statement the user did not write.
        _onError(SqlException(e.message, code: e.code));
        _onDone();
      }
      return false;
    }
  }

  /// Follows a statement the user ran that changed the session's schema.
  void _followSession(String statement) {
    final schema = _connection?.dialect.usedSchema(statement);
    if (schema != null) {
      state = state.copyWith(sessionSchema: () => schema);
      setSchema(schema);
    } else if (endsTransaction(statement)) {
      // PostgreSQL takes a change of schema back with its transaction: the
      // next run enters the chosen one again.
      state = state.copyWith(sessionSchema: () => null);
    }
  }

  /// A fetch limit no result reaches.
  static const _everyRow = 1 << 62;

  /// Shows the page of [table] at [offset]: the rows that pass the tab's
  /// [QueryTabState.filter], [QueryTabState.pageSize] of them.
  Future<void> showTable(String table, {String? schema, int offset = 0}) async {
    if (_connection == null && !await reconnect()) return;
    final connection = _connection;
    if (connection == null) return;
    final filter = state.filter;
    final size = state.pageSize;
    final page = size == null ? null : (offset: offset, size: size);
    await _run(
      connection.dialect.selectAll(
        TableSource(table, schema: schema),
        where: filter.where,
        orderBy: filter.orderBy,
        // One row more tells whether another page follows.
        limit: page == null ? null : page.size + 1,
        offset: page?.offset ?? 0,
      ),
      record: false,
      // Every query a table tab sends is in its history.
      history: true,
      // Should the LIMIT not apply (SQL in the WHERE that ends it), the
      // result still pauses instead of reading the whole table.
      fetchLimit: page == null ? _everyRow : page.size + 2,
      page: page,
      keepShown: true,
    );
  }

  /// Sets the WHERE and ORDER BY of [showTable]; takes effect on the next
  /// [showTable]. The tab opens with it again in the next session.
  void setFilter(TableFilter filter) {
    if (filter == state.filter) return;
    ref.read(appDatabaseProvider).saveTableFilter(tabId, filter);
    state = state.copyWith(filter: filter);
  }

  /// Sets this tab's page size (null for every row), which then no longer
  /// follows the setting; takes effect on the next query.
  void setPageSize(int? rows) {
    _ownPageSize = true;
    state = state.copyWith(pageSize: () => rows);
  }

  void cancel() {
    _stopScript = true;
    if (state.status == .running || state.isPaused) _connection?.cancel();
  }

  /// Runs [statements] one at a time, leaving the shown result as it is,
  /// and returns the rows each one changed. The first failure throws its
  /// [SqlException]; later statements are not run. A result paused at the
  /// fetch limit is closed first. After a loss it throws the
  /// [ConnectionLost] without connecting again: what runs next may depend
  /// on the session that was lost ([reconnect]).
  Future<List<int>> execute(List<String> statements) async {
    final connection = _connection;
    if (connection == null) {
      throw state.lost ?? const ExecuteRefused(.notConnected);
    }
    if (state.isRunning) {
      throw const ExecuteRefused(.queryRunning);
    }
    if (state.isPaused) {
      final done = _queryDone;
      connection.cancel();
      await done?.future;
    }
    final changed = <int>[];
    for (final sql in statements) {
      var rows = 0;
      final watch = Stopwatch()..start();
      try {
        await for (final event in connection.execute(sql)) {
          if (event is QueryFinished) rows = event.affectedRows;
        }
      } on SqlException catch (e) {
        recordHistory(sql, error: e.message);
        rethrow;
      }
      recordHistory(sql, rows: rows, duration: watch.elapsed);
      changed.add(rows);
    }
    return changed;
  }

  /// The rows of [sql], read apart from the shown result, with the same
  /// refusals as [execute].
  Future<TableData> read(String sql) async {
    final connection = _connection;
    if (connection == null) {
      throw state.lost ?? const ExecuteRefused(.notConnected);
    }
    if (state.isRunning) throw const ExecuteRefused(.queryRunning);
    return queryAll(connection, sql);
  }

  /// Continues a paused query: [all] rows, or another page.
  void fetchMore({bool all = false}) {
    if (!state.isPaused) return;
    state = state.copyWith(status: .running);
    _connection?.fetchMore(limit: all ? null : state.pageSize);
  }

  /// Fetches the rest of a paused result; completes when the query ends.
  Future<void> fetchAll() async {
    final done = _queryDone;
    if (!state.isPaused || done == null) return;
    fetchMore(all: true);
    await done.future;
  }

  void _onEvent(QueryEvent event) {
    switch (event) {
      case QueryColumns(:final names, :final kinds):
        // A script's later statement replaces an earlier result.
        _table = null;
        _columnNames = names;
        _columnKinds = kinds;
        if (!_holding) {
          state = state.copyWith(table: () => null, rowsFetched: 0);
        }
      case QueryRows(:final chunk):
        final table = _table ??= ChunkedTable(chunk.columns);
        table.append(chunk);
        // A page is short: it is shown whole. Every row of a table may be
        // many, so they are shown as they arrive.
        if (_holding && _page == null) _release();
        if (_holding) return;
        state = state.copyWith(
          table: () => _shown(table),
          rowsFetched: table.rowCount,
        );
      case QueryStatementFinished(:final start, :final end, :final elapsed):
        _addRun(start, end, .succeeded, elapsed: elapsed);
        _noteStatement(start, end);
      case QueryPaused():
        _settle();
        _refreshSchema();
        // The query has run: the history does not wait for the rest of
        // its rows, which may never be fetched.
        _record(rows: _table?.rowCount ?? 0, duration: _runWatch.elapsed);
        _release();
        state = state.copyWith(status: .paused);
      case QueryFinished():
        _record(
          // Rows returned by a query, rows changed by anything else.
          rows: _columnNames != null ? event.rows : event.affectedRows,
          duration: event.elapsed,
        );
        final names = _columnNames;
        if (_table == null && names != null) {
          // An empty result still shows its column headers.
          final kinds = _columnKinds;
          _table = ChunkedTable([
            for (final (i, name) in names.indexed)
              ColumnSpec(name: name, kind: kinds?[i] ?? .text),
          ])..complete();
        }
        _release();
        state = state.copyWith(
          finished: () => event,
          table: () => _shown(_table),
          status: event.cancelled ? .cancelled : .finished,
        );
    }
  }

  /// A statement the user ran changed the schema, and no commit came after
  /// it: inside a transaction, other connections see the change only then.
  bool _uncommittedChange = false;

  /// The shown schema is to be read again when the running query ends.
  bool _schemaChanged = false;

  void _noteStatement(int start, int end) {
    final sql = _runSql;
    if (sql == null || start < 0 || end > sql.length || start >= end) return;
    final statement = sql.substring(start, end);
    _followSession(statement);
    if (isSchemaChange(statement)) {
      _schemaChanged = _uncommittedChange = true;
    } else if (_uncommittedChange && isCommit(statement)) {
      _schemaChanged = true;
      _uncommittedChange = false;
    }
  }

  void _refreshSchema() {
    final profile = state.profile;
    if (!_schemaChanged || profile == null) return;
    _schemaChanged = false;
    ref.read(schemaRefreshProvider.notifier).profile(profile.id);
  }

  /// Keeps the outcome of the statement at `[start, end)` of the running
  /// query.
  void _addRun(
    int start,
    int end,
    StatementOutcome outcome, {
    Duration? elapsed,
    String? error,
  }) {
    final sql = _runSql;
    if (sql == null || start < 0 || end > sql.length || start >= end) return;
    final run = StatementRun(
      start: start + _sqlOffset,
      sql: sql.substring(start, end),
      outcome: outcome,
      elapsed: elapsed,
    );
    state = state.copyWith(
      statementRuns: [...state.statementRuns, run]
        ..sort((a, b) => a.start.compareTo(b.start)),
      messages: [
        ...state.messages,
        StatementMessage(
          at: ref.read(clockProvider)(),
          start: run.start,
          sql: run.sql.trim(),
          outcome: outcome,
          elapsed: elapsed,
          error: error,
        ),
      ],
    );
  }

  void _onError(Object error) {
    final e = error is SqlException ? error : SqlException('$error');
    if ((e.statementStart, e.statementEnd) case (final start?, final end?)) {
      _addRun(start, end, .failed, error: e.message);
    } else if (_runSql case final sql?) {
      // A failure with no statement, such as a lost connection: the text
      // that ran.
      state = state.copyWith(
        messages: [
          ...state.messages,
          StatementMessage(
            at: ref.read(clockProvider)(),
            start: _sqlOffset,
            sql: sql.trim(),
            outcome: .failed,
            error: e.message,
          ),
        ],
      );
    }
    // Only the user's own text has places in the editor.
    final placed = _runSql != null;
    _record(error: e.message);
    _table?.complete(e);
    _release();
    state = state.copyWith(
      status: .failed,
      failures: placed ? state.failures + 1 : null,
      error: () => SqlException(
        e.message,
        offset: e.offset == null || !placed ? null : e.offset! + _sqlOffset,
        statementStart: e.statementStart == null || !placed
            ? null
            : e.statementStart! + _sqlOffset,
        statementEnd: e.statementEnd == null || !placed
            ? null
            : e.statementEnd! + _sqlOffset,
        code: e.code,
      ),
    );
  }

  /// Records the running query in the history, once.
  void _record({int? rows, Duration? duration, String? error}) {
    final sql = _historySql;
    if (sql == null) return;
    _historySql = null;
    recordHistory(sql, rows: rows, duration: duration, error: error);
  }

  /// Records [sql], which this tab ran, in its history: also a statement
  /// the tab runs on a connection of its own, such as a count.
  void recordHistory(
    String sql, {
    int? rows,
    Duration? duration,
    String? error,
  }) {
    final profile = state.profile;
    if (profile == null) return;
    ref
        .read(appDatabaseProvider)
        .addHistory(
          HistoryEntry(
            profileId: profile.id,
            tabId: historyTabOf(tabId),
            schema: state.schema,
            sql: sql.trim(),
            executedAt: ref.read(clockProvider)(),
            duration: duration,
            rows: rows,
            error: error,
          ),
        );
    ref.read(historyRevisionProvider.notifier).recorded();
  }

  void _onDone() {
    _settle();
    _subscription = null;
    _refreshSchema();
    _queryDone?.complete();
    _queryDone = null;
    final table = _table;
    if (table != null && !table.isComplete) table.complete();
    _release();
    if (state.status == .running) state = state.copyWith(status: .finished);
  }

  /// Shows the running query's rows in place of the held result.
  void _release() {
    if (!_holding) return;
    _holding = false;
    state = state.copyWith(
      page: () => _page,
      table: () => _shown(_table),
      rowsFetched: _table?.rowCount ?? 0,
      finished: () => null,
    );
  }

  /// [table] as the tab shows it: a page hides the row read past its end.
  TableData? _shown(ChunkedTable? table) {
    final size = _page?.size;
    if (table == null || size == null) return table;
    final rows = _pageRows;
    // The same object for the same result: the table editor keeps its
    // changes while the result it edits stays.
    if (rows != null && identical(rows.base, table)) return rows;
    return _pageRows = FirstRows(table, size);
  }

  FirstRows? _pageRows;

  void _resetResult() {
    _holding = false;
    _table = null;
    _columnNames = null;
    _columnKinds = null;
    state = state.copyWith(
      status: .idle,
      table: () => null,
      rowsFetched: 0,
      finished: () => null,
      error: () => null,
    );
  }
}

/// The tab whose history the queries of query tab [queryTabId] go into:
/// the tab itself, or the tab a panel belongs to.
String historyTabOf(String queryTabId) => ownerTabOf(queryTabId);

/// Grows each time a query is recorded in the history, so that open lists
/// of it read it again.
final historyRevisionProvider = NotifierProvider<HistoryRevision, int>(
  HistoryRevision.new,
);

class HistoryRevision() extends Notifier<int> {
  @override
  int build() => 0;

  void recorded() => state++;
}

/// Why [QueryTabNotifier.execute] runs nothing.
enum ExecuteRefusal() {
  notConnected,
  queryRunning,
}

class const ExecuteRefused(final ExecuteRefusal reason) extends SqlException {
  this : super('execute refused');

  @override
  String toString() => reason.name;
}
