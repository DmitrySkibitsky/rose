import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../core/table_data.dart';
import '../../core/order_by.dart';
import '../../core/sorting.dart';
import '../../core/table_export.dart';
import '../../core/value_filter.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
import '../../drivers/sql_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/connection_providers.dart';
import '../../state/query_tab.dart';
import '../../state/workspace.dart';
import '../editor/sql_completion.dart';
import '../editor/sql_highlight.dart';
import '../results/export_result.dart';
import 'result_panel.dart';
import 'rows_toolbar.dart';

/// A console's result: the rows of its last query in the grid and toolbar
/// of a table tab, read-only.
///
/// Pages are windows on the rows read so far, fetched further as they are
/// needed: the query does not run again, so any query pages, also one a
/// derived table would refuse (MariaDB's duplicate column names of
/// `SELECT *` over a join). Filtering, sorting, reloading and counting run
/// the query again as a derived table, so only a query that reads rows
/// ([QueryTabState.resultQuery]) has them.
class const ConsoleResult({
  super.key,
  required final ConsoleTab tab,

  /// The editor text, to show an error's line and column.
  required final String Function() sql,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ConsoleResult> createState() => _ConsoleResultState();
}

class _ConsoleResultState() extends ConsumerState<ConsoleResult> {
  late final _where = SqlHighlightController(widget.tab.profile.driver);
  late final _orderBy = SqlHighlightController(widget.tab.profile.driver);

  /// The WHERE and ORDER BY the shown rows were read with.
  TableFilter _applied = noTableFilter;

  /// Where the shown page starts in the rows read.
  int _offset = 0;

  /// Rows the query returns, once counted; null while unknown.
  int? _counted;
  bool _counting = false;

  Timer? _refreshTimer;
  Duration? _refreshEvery;

  String get _tabId => widget.tab.id;

  QueryTabNotifier get _query => ref.read(queryTabProvider(_tabId).notifier);

  QueryTabState get _queryState => ref.read(queryTabProvider(_tabId));

  QueryTabState get _state => ref.read(queryTabProvider(_tabId));

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _where.dispose();
    _orderBy.dispose();
    super.dispose();
  }

  /// Every row of the result, when they have all been read.
  static int? _complete(QueryTabState s) =>
      s.status == .finished && s.table != null ? s.rowsFetched : null;

  /// A new query of the user's starts on its first page, unfiltered.
  void _newResult() {
    _refreshTimer?.cancel();
    _where.clear();
    _orderBy.clear();
    setState(() {
      _applied = noTableFilter;
      _offset = 0;
      _counted = null;
      _refreshTimer = null;
      _refreshEvery = null;
    });
  }

  /// Shows the page at [offset], reading its rows if they are not yet.
  void _showPage(int offset) {
    final s = _state;
    final size = s.pageSize;
    setState(() => _offset = math.max(0, offset));
    if (size != null && s.isPaused && s.rowsFetched <= _offset + size) {
      _query.fetchMore();
    }
  }

  Future<void> _lastPage() async {
    final size = _state.pageSize;
    if (size == null) return;
    await _query.fetchAll();
    final total = _complete(_state);
    if (total == null || !mounted) return;
    setState(() {
      _counted = total;
      _offset = total == 0 ? 0 : (total - 1) ~/ size * size;
    });
  }

  /// A new page size keeps the first shown row on the shown page.
  void _setPageSize(int? rows) {
    _query.setPageSize(rows);
    if (rows == null) {
      setState(() => _offset = 0);
      unawaited(_query.fetchAll());
    } else {
      _showPage(_offset ~/ rows * rows);
    }
  }

  /// The query as the shown rows were read: the result's own, or it as a
  /// derived table with the applied filter.
  String? _sql() {
    final source = _state.resultQuery;
    final dialect = _queryState.dialect;
    if (source == null || dialect == null) return null;
    if (_applied.where.trim().isEmpty && _applied.orderBy.trim().isEmpty) {
      return source;
    }
    return dialect.selectAll(
      QuerySource(source),
      where: _applied.where,
      orderBy: _applied.orderBy,
    );
  }

  /// Reads the rows again, up to the shown page, or from the first page
  /// with [first].
  void _reread({bool first = false}) {
    final sql = _sql();
    if (sql == null) return;
    final size = _state.pageSize;
    setState(() {
      _counted = null;
      if (first) _offset = 0;
    });
    unawaited(_query.requery(sql, rows: size == null ? null : _offset + size));
  }

  /// Enter in the WHERE or ORDER BY field.
  /// Adds [condition], from a cell's menu, to the applied filter.
  void _filterBy(String condition) {
    _where.text = addCondition(_applied.where, condition);
    _applyFilter();
  }

  void _applyFilter() {
    _applied = (where: _where.text, orderBy: _orderBy.text);
    _reread(first: true);
  }

  /// A click on [column]'s sort icon, or a [direction] from its header's
  /// menu, as in a table tab.
  void _sort(String column, {required bool add, SortDirection? direction}) {
    if (_state.isRunning) return;
    final current = parseOrderBy(_applied.orderBy)
        .where((t) => t.sorts(column))
        .firstOrNull
        ?.direction;
    final orderBy = sortColumn(
      _applied.orderBy,
      column,
      written: switch (_queryState.dialect) {
        final dialect? => typedName(column, dialect),
        null => column,
      },
      direction: direction ?? SortDirection.after(current),
      keepOthers: add,
    );
    _orderBy.text = orderBy;
    _applied = (where: _applied.where, orderBy: orderBy);
    _reread(first: true);
  }

  void _autoRefresh(Duration? every) {
    _refreshTimer?.cancel();
    _refreshTimer = every == null
        ? null
        : Timer.periodic(every, (_) {
            final s = _state;
            if (s.connected && !s.isRunning) _reread();
          });
    setState(() => _refreshEvery = every);
  }

  /// Counts the rows on a connection of its own, as a table tab does; a
  /// result read to its end already knows.
  Future<void> _countRows() async {
    if (_complete(_state) case final total?) {
      setState(() => _counted = total);
      return;
    }
    final source = _state.resultQuery;
    final dialect = _queryState.dialect;
    if (source == null || dialect == null || _counting) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _counting = true);
    DatabaseConnection? connection;
    try {
      connection = await ref.read(connectionOpenerProvider)(widget.tab.profile);
      if (!mounted) return;
      final schema = _queryState.resultSchema;
      if (schema != null &&
          dialect.hasSchemas &&
          schema != widget.tab.profile.sessionSchema) {
        await queryAll(connection, dialect.useSchema(schema));
      }
      final count = await queryAll(
        connection,
        dialect.countAll(QuerySource(source), where: _applied.where),
      );
      if (mounted) setState(() => _counted = int.tryParse(count.format(0, 0)));
    } on SqlException catch (e) {
      if (!mounted) return;
      showAlert(messenger, .error, context.l10n.cannotCount('$e'));
    } finally {
      await connection?.close();
      if (mounted) setState(() => _counting = false);
    }
  }

  Future<void> _export(ExportFormat format) =>
      exportTabResult(context, ref, widget.tab, format);

  /// A column name as the filter fields insert it.
  String _typedColumn(Suggestion column) => switch (_queryState.dialect) {
    final dialect? => typedName(column.word, dialect),
    null => column.word,
  };

  RowsPage _page(QueryTabState s) {
    final size = s.pageSize;
    final fetched = s.rowsFetched;
    final from = math.min(_offset, fetched);
    final shown = math.max(0, fetched - from);
    return (
      offset: _offset,
      size: size,
      shown: size == null ? shown : math.min(shown, size),
      hasNext:
          size != null &&
          (fetched > _offset + size ||
              (s.isPaused && fetched >= _offset + size)),
      atLeast: fetched,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      queryTabProvider(_tabId).select((s) => s.resultRun),
      (_, _) => _newResult(),
    );
    final state = ref.watch(queryTabProvider(_tabId));
    final rereads = state.resultQuery != null;
    return ResultPanel(
      tabId: _tabId,
      sql: widget.sql,
      window: (offset: _offset, size: state.pageSize),
      onSort: rereads ? _sort : null,
      onFilter: rereads ? _filterBy : null,
      filter: _applied,
      toolbar: (controls) => Column(
        crossAxisAlignment: .stretch,
        children: [
          RowsToolbar(
            query: state,
            page: _page(state),
            controls: controls,
            total: _counted ?? _complete(state),
            counting: _counting,
            refreshEvery: _refreshEvery,
            onPageSize: _setPageSize,
            onPage: _showPage,
            onLastPage: _lastPage,
            onCount: rereads || _complete(state) != null ? _countRows : null,
            onReload: rereads ? _reread : null,
            onAutoRefresh: rereads ? _autoRefresh : null,
            onStop: _query.cancel,
            onExport: _export,
          ),
          if (rereads) ...[
            const Divider(height: 1),
            FilterBar(
              where: _where,
              orderBy: _orderBy,
              columns: [
                for (final c in state.table?.columns ?? const <ColumnSpec>[])
                  (name: c.name, type: ''),
              ],
              insertText: _typedColumn,
              onApply: _applyFilter,
            ),
          ],
        ],
      ),
    );
  }
}
