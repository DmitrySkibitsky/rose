import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/chunked_table.dart';
import '../core/first_rows.dart';
import '../core/table_data.dart';
import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/sql_dialect.dart';
import '../storage/app_database.dart';
import 'connection_providers.dart';
import 'profiles.dart';
import 'settings.dart';

enum QueryStatus { idle, running, paused, finished, cancelled, failed }

/// What a table tab adds to its SELECT: SQL written by the user, empty for
/// none.
typedef TableFilter = ({String where, String orderBy});

const noTableFilter = (where: '', orderBy: '');

/// The rows of a table a tab shows: at most [size], after skipping
/// [offset].
typedef TablePage = ({int offset, int size});

/// What a query tab shows: its connection and the result of its last
/// query.
class QueryTabState {
  const QueryTabState({
    this.profile,
    this.connected = false,
    this.opening = false,
    this.openError,
    this.status = QueryStatus.idle,
    this.table,
    this.rowsFetched = 0,
    this.finished,
    this.error,
    this.pageSize = AppSettings.defaultPageSize,
    this.filter = noTableFilter,
    this.page,
  });

  final ConnectionProfile? profile;
  final bool connected;
  final bool opening;
  final String? openError;

  final QueryStatus status;

  /// Rows of the last statement that returns rows; null if there is none
  /// (yet). It grows while rows arrive.
  final TableData? table;
  final int rowsFetched;
  final QueryFinished? finished;

  /// The failure of the last query, with offsets in the editor text.
  final SqlError? error;

  /// Rows fetched before a query pauses, and per [QueryTabNotifier.fetchMore];
  /// null fetches every row.
  final int? pageSize;

  /// A table tab's WHERE and ORDER BY.
  final TableFilter filter;

  /// The page of the table [QueryTabNotifier.showTable] shows; null when it
  /// reads every row, and for a console's queries.
  final TablePage? page;

  /// Whether rows follow the shown [page]: it reads one row past its end.
  bool get hasNextPage => switch (page) {
    (:final size, offset: _) => rowsFetched > size,
    null => false,
  };

  bool get isRunning => status == QueryStatus.running;
  bool get isPaused => status == QueryStatus.paused;

  QueryTabState copyWith({
    ConnectionProfile? profile,
    bool? connected,
    bool? opening,
    String? Function()? openError,
    QueryStatus? status,
    TableData? Function()? table,
    int? rowsFetched,
    QueryFinished? Function()? finished,
    SqlError? Function()? error,
    int? Function()? pageSize,
    TableFilter? filter,
    TablePage? Function()? page,
  }) => QueryTabState(
    profile: profile ?? this.profile,
    connected: connected ?? this.connected,
    opening: opening ?? this.opening,
    openError: openError == null ? this.openError : openError(),
    status: status ?? this.status,
    table: table == null ? this.table : table(),
    rowsFetched: rowsFetched ?? this.rowsFetched,
    finished: finished == null ? this.finished : finished(),
    error: error == null ? this.error : error(),
    pageSize: pageSize == null ? this.pageSize : pageSize(),
    filter: filter ?? this.filter,
    page: page == null ? this.page : page(),
  );
}

/// One query tab: its own connection, one query at a time.
///
/// Kept alive while the tab is open; closing the tab invalidates it, which
/// closes the connection.
final queryTabProvider =
    NotifierProvider.family<QueryTabNotifier, QueryTabState, String>(
      QueryTabNotifier.new,
    );

class QueryTabNotifier extends Notifier<QueryTabState> {
  QueryTabNotifier(this.tabId);

  final String tabId;

  DatabaseConnection? _connection;
  StreamSubscription<QueryEvent>? _subscription;
  Completer<void>? _queryDone;
  ChunkedTable? _table;
  List<String>? _columnNames;
  List<ColumnKind>? _columnKinds;

  /// Where the executed SQL starts in the editor text (a selection may be
  /// run alone), to place error offsets in the editor.
  int _sqlOffset = 0;

  /// The query to record in the history when it ends; null for queries the
  /// user did not write (a table tab's SELECT *).
  String? _historySql;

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
    ref.onDispose(() {
      unawaited(_subscription?.cancel());
      unawaited(_connection?.close());
    });
    ref.listen(settingsProvider.select((s) => s.pageSize), (_, rows) {
      if (!_ownPageSize) state = state.copyWith(pageSize: () => rows);
    });
    return QueryTabState(
      pageSize: ref.read(settingsProvider).pageSize,
      filter: ref.read(appDatabaseProvider).tableFilter(tabId) ?? noTableFilter,
    );
  }

  Future<void> open(ConnectionProfile profile) async {
    state = state.copyWith(
      profile: profile,
      opening: true,
      openError: () => null,
    );
    try {
      final next = await ref.read(connectionOpenerProvider)(profile);
      await _subscription?.cancel();
      await _connection?.close();
      _connection = next;
      _resetResult();
      state = state.copyWith(connected: true, opening: false);
    } on SqlError catch (e) {
      state = state.copyWith(opening: false, openError: () => e.message);
    }
  }

  /// Runs [sql], which starts at [offsetInEditor] in the editor text.
  ///
  /// A result still paused at the fetch limit is closed first: its
  /// remaining rows are not fetched.
  Future<void> run(String sql, {int offsetInEditor = 0}) => _run(
    sql,
    offsetInEditor: offsetInEditor,
    record: true,
    fetchLimit: state.pageSize ?? _everyRow,
    page: null,
    keepShown: false,
  );

  Future<void> _run(
    String sql, {
    int offsetInEditor = 0,
    required bool record,
    required int fetchLimit,
    required TablePage? page,
    required bool keepShown,
  }) async {
    final connection = _connection;
    if (connection == null || state.isRunning || sql.trim().isEmpty) return;
    if (state.isPaused) {
      final done = _queryDone;
      connection.cancel();
      await done?.future;
    }
    _page = page;
    _holding = keepShown && state.table != null && state.error == null;
    if (_holding) {
      _table = null;
      _columnNames = null;
      _columnKinds = null;
      state = state.copyWith(status: QueryStatus.running);
    } else {
      _resetResult();
      state = state.copyWith(status: QueryStatus.running, page: () => page);
    }
    _sqlOffset = offsetInEditor;
    _historySql = record ? sql.trim() : null;
    _queryDone = Completer<void>();
    _subscription = connection
        .execute(sql, fetchLimit: fetchLimit)
        .listen(_onEvent, onError: _onError, onDone: _onDone);
  }

  /// A fetch limit no result reaches.
  static const _everyRow = 1 << 62;

  /// Shows the page of [table] at [offset]: the rows that pass the tab's
  /// [QueryTabState.filter], [QueryTabState.pageSize] of them.
  Future<void> showTable(String table, {String? schema, int offset = 0}) async {
    final connection = _connection;
    if (connection == null) return;
    final filter = state.filter;
    final size = state.pageSize;
    final page = size == null ? null : (offset: offset, size: size);
    await _run(
      connection.dialect.selectAll(
        table,
        schema: schema,
        where: filter.where,
        orderBy: filter.orderBy,
        // One row more tells whether another page follows.
        limit: page == null ? null : page.size + 1,
        offset: page?.offset ?? 0,
      ),
      record: false,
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

  /// The SQL dialect of the open connection.
  SqlDialect? get dialect => _connection?.dialect;

  void cancel() {
    if (state.isRunning || state.isPaused) _connection?.cancel();
  }

  /// Runs [statements] one at a time, leaving the shown result as it is,
  /// and returns the rows each one changed. The first failure throws its
  /// [SqlError]; later statements are not run. A result paused at the
  /// fetch limit is closed first.
  Future<List<int>> execute(List<String> statements) async {
    final connection = _connection;
    if (connection == null) {
      throw const ExecuteRefused(ExecuteRefusal.notConnected);
    }
    if (state.isRunning) {
      throw const ExecuteRefused(ExecuteRefusal.queryRunning);
    }
    if (state.isPaused) {
      final done = _queryDone;
      connection.cancel();
      await done?.future;
    }
    final changed = <int>[];
    for (final sql in statements) {
      var rows = 0;
      await for (final event in connection.execute(sql)) {
        if (event is QueryFinished) rows = event.affectedRows;
      }
      changed.add(rows);
    }
    return changed;
  }

  /// Continues a paused query: [all] rows, or another page.
  void fetchMore({bool all = false}) {
    if (!state.isPaused) return;
    state = state.copyWith(status: QueryStatus.running);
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
      case QueryPaused():
        _release();
        state = state.copyWith(status: QueryStatus.paused);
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
              ColumnSpec(name: name, kind: kinds?[i] ?? ColumnKind.text),
          ])..complete();
        }
        _release();
        state = state.copyWith(
          finished: () => event,
          table: () => _shown(_table),
          status: event.cancelled
              ? QueryStatus.cancelled
              : QueryStatus.finished,
        );
    }
  }

  void _onError(Object error) {
    final e = error is SqlError ? error : SqlError('$error');
    _record(error: e.message);
    _table?.complete(e);
    _release();
    state = state.copyWith(
      status: QueryStatus.failed,
      error: () => SqlError(
        e.message,
        offset: e.offset == null ? null : e.offset! + _sqlOffset,
        statementStart: e.statementStart == null
            ? null
            : e.statementStart! + _sqlOffset,
        statementEnd: e.statementEnd == null
            ? null
            : e.statementEnd! + _sqlOffset,
        code: e.code,
      ),
    );
  }

  void _record({int? rows, Duration? duration, String? error}) {
    final sql = _historySql;
    final profile = state.profile;
    if (sql == null || profile == null) return;
    _historySql = null;
    ref
        .read(appDatabaseProvider)
        .addHistory(
          HistoryEntry(
            profileId: profile.id,
            sql: sql,
            executedAt: DateTime.now(),
            duration: duration,
            rows: rows,
            error: error,
          ),
        );
  }

  void _onDone() {
    _subscription = null;
    _queryDone?.complete();
    _queryDone = null;
    final table = _table;
    if (table != null && !table.isComplete) table.complete();
    _release();
    if (state.isRunning) state = state.copyWith(status: QueryStatus.finished);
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
      status: QueryStatus.idle,
      table: () => null,
      rowsFetched: 0,
      finished: () => null,
      error: () => null,
    );
  }
}

/// Why [QueryTabNotifier.execute] runs nothing.
enum ExecuteRefusal { notConnected, queryRunning }

class ExecuteRefused extends SqlError {
  const ExecuteRefused(this.reason) : super('execute refused');

  final ExecuteRefusal reason;

  @override
  String toString() => reason.name;
}
