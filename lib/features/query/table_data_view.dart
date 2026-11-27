import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/commands.dart';
import '../../state/query_tab.dart';
import '../../state/workspace.dart';
import 'result_panel.dart';

/// A table's rows in their own tab, fetched page by page.
class TableDataView extends ConsumerStatefulWidget {
  const TableDataView({super.key, required this.tab});

  final TableTab tab;

  @override
  ConsumerState<TableDataView> createState() => _TableDataViewState();
}

class _TableDataViewState extends ConsumerState<TableDataView> {
  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  @override
  void initState() {
    super.initState();
    // Providers cannot change while the tree builds: load after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(queryTabProvider(widget.tab.id)).connected) {
      await _query.open(widget.tab.profile);
    }
    await _query.showTable(widget.tab.table, schema: widget.tab.schema);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(queryTabProvider(widget.tab.id));
    final theme = Theme.of(context);
    return Actions(
      actions: {
        RunQueryIntent: CallbackAction<RunQueryIntent>(
          onInvoke: (_) =>
              _query.showTable(widget.tab.table, schema: widget.tab.schema),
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
                  tooltip: 'Reload',
                  onPressed: !state.connected || state.isRunning
                      ? null
                      : () => _query.showTable(
                          widget.tab.table,
                          schema: widget.tab.schema,
                        ),
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Stop (Ctrl+F2)',
                  onPressed: state.isRunning || state.isPaused
                      ? _query.cancel
                      : null,
                  icon: const Icon(Icons.stop),
                ),
                const SizedBox(width: 8),
                Text(widget.tab.title, style: theme.textTheme.titleSmall),
                const SizedBox(width: 8),
                Text(widget.tab.profile.name, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: ResultPanel(tabId: widget.tab.id)),
        ],
      ),
    );
  }
}
