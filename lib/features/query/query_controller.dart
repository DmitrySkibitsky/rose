import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/chunked_table.dart';
import '../../core/table_data.dart';
import '../../drivers/database_connection.dart';

/// Opens a database connection.
typedef ConnectionOpener = Future<DatabaseConnection> Function(String path);

enum QueryStatus { idle, running, paused, finished, cancelled, failed }

/// State of a query console: one connection, one query at a time, and the
/// result of the last query.
class QueryController extends ChangeNotifier {
  QueryController({required this.openConnection});

  final ConnectionOpener openConnection;

  DatabaseConnection? _connection;
  String? _openError;
  bool _opening = false;

  QueryStatus _status = QueryStatus.idle;
  ChunkedTable? _table;
  List<String>? _columnNames;
  int _rowsFetched = 0;
  QueryFinished? _finished;
  SqlError? _error;

  /// Where the executed SQL starts in the editor text (a selection may be
  /// run alone), to place error offsets in the editor.
  int _sqlOffset = 0;

  StreamSubscription<QueryEvent>? _subscription;
  Completer<void>? _queryDone;
  final Stopwatch _clock = Stopwatch();

  DatabaseConnection? get connection => _connection;
  bool get isOpening => _opening;
  String? get openError => _openError;

  QueryStatus get status => _status;
  bool get isRunning => _status == QueryStatus.running;
  bool get isPaused => _status == QueryStatus.paused;

  /// Rows of the last statement that returns rows; null if there is none
  /// (yet).
  TableData? get table => _table;
  int get rowsFetched => _rowsFetched;
  QueryFinished? get finished => _finished;
  Duration get elapsed => _finished?.elapsed ?? _clock.elapsed;

  /// The failure of the last query, with offsets in the editor text.
  SqlError? get error => _error;

  Future<void> open(String path) async {
    _opening = true;
    _openError = null;
    notifyListeners();
    try {
      final next = await openConnection(path);
      await _closeConnection();
      _connection = next;
      _resetResult();
    } on SqlError catch (e) {
      _openError = e.message;
    } finally {
      _opening = false;
      notifyListeners();
    }
  }

  /// Runs [sql], which starts at [offsetInEditor] in the editor text.
  ///
  /// A result still paused at the fetch limit is closed first, like
  /// DataGrip does: its remaining rows are not fetched.
  Future<void> run(String sql, {int offsetInEditor = 0}) async {
    final connection = _connection;
    if (connection == null || isRunning || sql.trim().isEmpty) return;
    if (isPaused) {
      final done = _queryDone;
      connection.cancel();
      await done?.future;
    }
    _resetResult();
    _queryDone = Completer<void>();
    _sqlOffset = offsetInEditor;
    _status = QueryStatus.running;
    _clock
      ..reset()
      ..start();
    _subscription = connection
        .execute(sql)
        .listen(_onEvent, onError: _onError, onDone: _onDone);
    notifyListeners();
  }

  void cancel() {
    if (isRunning || isPaused) _connection?.cancel();
  }

  /// Continues a paused query: [all] rows, or another page.
  void fetchMore({bool all = false}) {
    if (!isPaused) return;
    _status = QueryStatus.running;
    _connection?.fetchMore(limit: all ? null : defaultFetchLimit);
    notifyListeners();
  }

  void _onEvent(QueryEvent event) {
    switch (event) {
      case QueryColumns(:final names):
        // A script's later statement replaces an earlier result.
        _table = null;
        _columnNames = names;
        _rowsFetched = 0;
      case QueryRows(:final chunk):
        final table = _table ??= ChunkedTable(chunk.columns);
        table.append(chunk);
        _rowsFetched = table.rowCount;
      case QueryPaused():
        _status = QueryStatus.paused;
      case QueryFinished():
        _finished = event;
        final names = _columnNames;
        if (_table == null && names != null) {
          // An empty result still shows its column headers.
          _table = ChunkedTable([
            for (final name in names)
              ColumnSpec(name: name, kind: ColumnKind.text),
          ])..complete();
        }
        _status = event.cancelled
            ? QueryStatus.cancelled
            : QueryStatus.finished;
    }
    notifyListeners();
  }

  void _onError(Object error) {
    final e = error is SqlError ? error : SqlError('$error');
    _error = SqlError(
      e.message,
      offset: e.offset == null ? null : e.offset! + _sqlOffset,
      statementStart: e.statementStart == null
          ? null
          : e.statementStart! + _sqlOffset,
      statementEnd: e.statementEnd == null
          ? null
          : e.statementEnd! + _sqlOffset,
      code: e.code,
    );
    _status = QueryStatus.failed;
    _table?.complete(e);
    notifyListeners();
  }

  void _onDone() {
    _clock.stop();
    _subscription = null;
    _queryDone?.complete();
    _queryDone = null;
    if (_table?.isComplete == false) _table!.complete();
    if (_status == QueryStatus.running) _status = QueryStatus.finished;
    notifyListeners();
  }

  void _resetResult() {
    _status = QueryStatus.idle;
    _table = null;
    _columnNames = null;
    _rowsFetched = 0;
    _finished = null;
    _error = null;
  }

  Future<void> _closeConnection() async {
    await _subscription?.cancel();
    _subscription = null;
    await _connection?.close();
    _connection = null;
  }

  @override
  void dispose() {
    unawaited(_closeConnection());
    super.dispose();
  }
}
