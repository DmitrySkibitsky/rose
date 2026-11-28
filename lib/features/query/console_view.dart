import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/commands.dart';
import '../../app/split_view.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import 'result_panel.dart';

/// A query console tab: an SQL editor over the result.
class ConsoleView extends ConsumerStatefulWidget {
  const ConsoleView({super.key, required this.tab});

  final ConsoleTab tab;

  @override
  ConsumerState<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends ConsumerState<ConsoleView> {
  final TextEditingController _editor = TextEditingController();
  final FocusNode _editorFocus = FocusNode(debugLabel: 'SQL editor');

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tab.id).notifier);

  @override
  void initState() {
    super.initState();
    // Providers cannot change while the tree builds: connect after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  @override
  void dispose() {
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
      };
    }
  }

  /// Start typing right away when the tab comes to the front.
  void _focusIfActive() {
    if (ref.read(workspaceProvider).activeId == widget.tab.id) {
      _editorFocus.requestFocus();
    }
  }

  /// Runs the selection if there is one, else everything.
  void _run() {
    final selection = _editor.selection;
    final text = _editor.text;
    if (selection.isValid && !selection.isCollapsed) {
      _query.run(selection.textInside(text), offsetInEditor: selection.start);
    } else {
      _query.run(text);
    }
  }

  /// Selects the token the error points at, or the failing statement.
  void _revealError(SqlError error) {
    final text = _editor.text;
    final offset = error.offset;
    TextSelection? selection;
    if (offset != null && offset <= text.length) {
      // A qualified name (o.total) is one token for the reader.
      final token = RegExp(r'[\w.$]+').matchAsPrefix(text, offset);
      selection = TextSelection(
        baseOffset: offset,
        extentOffset: token?.end ?? offset,
      );
    } else if (error.statementStart != null && error.statementEnd != null) {
      selection = TextSelection(
        baseOffset: error.statementStart!,
        extentOffset: error.statementEnd!.clamp(0, text.length),
      );
    }
    if (selection != null) {
      _editor.selection = selection;
      _editorFocus.requestFocus();
    }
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
    final colors = Theme.of(context).colorScheme;
    return Actions(
      actions: {
        RunQueryIntent: CallbackAction<RunQueryIntent>(onInvoke: (_) => _run()),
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
                  tooltip: 'Run (Ctrl+Enter)',
                  onPressed: !state.connected || state.isRunning ? null : _run,
                  icon: Icon(Icons.play_arrow, color: Colors.green.shade600),
                ),
                IconButton(
                  tooltip: 'Stop (Ctrl+F2)',
                  onPressed: state.isRunning || state.isPaused
                      ? _query.cancel
                      : null,
                  icon: const Icon(Icons.stop),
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
              axis: Axis.vertical,
              initialFirstSize: 220,
              minFirstSize: 60,
              first: ColoredBox(
                color: colors.surface,
                child: TextField(
                  controller: _editor,
                  focusNode: _editorFocus,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize:
                        ref.watch(settingsProvider.select((s) => s.fontSize)) +
                        1,
                    height: 1.45,
                    color: colors.onSurface,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                    hintText: 'SQL',
                  ),
                ),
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
