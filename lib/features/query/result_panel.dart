import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/database_connection.dart';
import '../../grid/data_grid.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../results/value_viewer.dart';

/// The result of a tab's last query: a status line, then the grid (with
/// the value panel) or the error.
class ResultPanel extends ConsumerStatefulWidget {
  const ResultPanel({super.key, required this.tabId, this.sql});

  final String tabId;

  /// The executed text, to show an error's line and column.
  final String Function()? sql;

  @override
  ConsumerState<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends ConsumerState<ResultPanel> {
  GridSelection? _selection;
  bool _showValue = false;

  void _toggleValue() => setState(() => _showValue = !_showValue);

  void _showCopied(TsvCopy copy) {
    final size = '${copy.rows} × ${copy.columns}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copy.truncated
              ? 'Copied the first $size cells of ${copy.requestedRows} rows: '
                    'the selection is larger than the copy limit'
              : 'Copied $size cells',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(queryTabProvider(widget.tabId));
    final notifier = ref.read(queryTabProvider(widget.tabId).notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusLine(
          state: state,
          onFetchMore: notifier.fetchMore,
          showValue: _showValue,
          onToggleValue: _toggleValue,
        ),
        const Divider(height: 1),
        Expanded(child: _body(context, state)),
      ],
    );
  }

  Widget _body(BuildContext context, QueryTabState state) {
    final error = state.error;
    if (error != null) {
      return _ErrorPanel(error: error, sql: widget.sql?.call() ?? '');
    }
    final table = state.table;
    if (table == null) {
      final message = state.opening
          ? 'Connecting…'
          : state.openError != null
          ? 'Cannot open ${state.profile?.name}: ${state.openError}'
          : state.isRunning
          ? 'Running…'
          : state.finished != null
          ? 'The query returned no result set'
          : 'Run a query with Ctrl+Enter';
      return Center(
        child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DataGrid(
            data: table,
            fontSize: ref.watch(settingsProvider.select((s) => s.fontSize)),
            rowHeight: ref.watch(settingsProvider.select((s) => s.rowHeight)),
            onSelectionChanged: (s) => setState(() => _selection = s),
            onCopy: _showCopied,
            onOpenValue: _toggleValue,
          ),
        ),
        if (_showValue) ...[
          const VerticalDivider(width: 1),
          SizedBox(
            width: 380,
            child: ValueViewer(
              data: table,
              cell: _selection?.focus,
              onClose: _toggleValue,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.state,
    required this.onFetchMore,
    required this.showValue,
    required this.onToggleValue,
  });

  final QueryTabState state;
  final void Function({bool all}) onFetchMore;
  final bool showValue;
  final VoidCallback onToggleValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finished = state.finished;
    final rows = _count(state.rowsFetched);
    final parts = <String>[
      switch (state.status) {
        QueryStatus.idle => '',
        QueryStatus.running => 'Running… $rows rows',
        QueryStatus.paused => '$rows rows fetched, more available',
        QueryStatus.finished || QueryStatus.cancelled =>
          state.table != null
              ? '$rows rows'
              : '${_count(finished?.affectedRows ?? 0)} rows affected',
        QueryStatus.failed => 'Failed',
      },
      if (state.status == QueryStatus.cancelled) 'cancelled',
      if (finished != null && finished.statements > 1)
        '${finished.statements} statements',
      if (finished != null) '${finished.elapsed.inMilliseconds} ms',
    ].where((p) => p.isNotEmpty);

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: SizedBox(
        height: 32,
        child: Row(
          children: [
            Text(parts.join(' · '), style: theme.textTheme.bodySmall),
            if (state.isPaused) ...[
              const SizedBox(width: 12),
              TextButton(
                onPressed: onFetchMore,
                child: const Text('Fetch more'),
              ),
              TextButton(
                onPressed: () => onFetchMore(all: true),
                child: const Text('Fetch all'),
              ),
            ],
            const Spacer(),
            IconButton(
              tooltip: 'Value panel (Shift+Enter)',
              iconSize: 18,
              isSelected: showValue,
              onPressed: onToggleValue,
              icon: const Icon(Icons.vertical_split_outlined),
            ),
          ],
        ),
      ),
    );
  }

  static String _count(int n) {
    final digits = n.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error, required this.sql});

  final SqlError error;
  final String sql;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offset = error.offset ?? error.statementStart;
    String? position;
    if (offset != null && offset <= sql.length) {
      final before = sql.substring(0, offset);
      final line = '\n'.allMatches(before).length + 1;
      final column = offset - (before.lastIndexOf('\n') + 1) + 1;
      position = 'line $line, column $column';
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Text(
                position == null ? 'Error' : 'Error at $position',
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            error.message,
            style: TextStyle(
              fontFamily: 'monospace',
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
