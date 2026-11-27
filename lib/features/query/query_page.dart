import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../grid/data_grid.dart';
import '../results/value_viewer.dart';
import 'query_tab.dart';

/// A query console: an SQL editor on top, the result below.
class QueryPage extends ConsumerStatefulWidget {
  const QueryPage({super.key, required this.tabId, this.initialDatabase});

  final String tabId;

  /// A database file to open on start, e.g. from the command line.
  final String? initialDatabase;

  @override
  ConsumerState<QueryPage> createState() => _QueryPageState();
}

class _QueryPageState extends ConsumerState<QueryPage> {
  final TextEditingController _editor = TextEditingController();
  final FocusNode _editorFocus = FocusNode(debugLabel: 'SQL editor');
  GridSelection? _selection;
  bool _showValue = false;

  QueryTabNotifier get _query =>
      ref.read(queryTabProvider(widget.tabId).notifier);

  @override
  void initState() {
    super.initState();
    final path = widget.initialDatabase;
    // Providers cannot change while the tree builds: open after the frame.
    if (path != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(path));
    }
  }

  @override
  void dispose() {
    _editor.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  Future<void> _open(String path) async {
    await _query.open(ConnectionProfile.sqliteFile(path));
    if (!mounted) return;
    if (ref.read(queryTabProvider(widget.tabId)).connected &&
        _editor.text.isEmpty) {
      _editor.text =
          'SELECT name, type FROM sqlite_master ORDER BY type, name;';
    }
  }

  Future<void> _pickDatabase() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'SQLite databases',
          extensions: ['sqlite', 'sqlite3', 'db', 'db3'],
        ),
        XTypeGroup(label: 'All files'),
      ],
    );
    if (file != null) await _open(file.path);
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
    ref.listen(queryTabProvider(widget.tabId).select((s) => s.error), (
      _,
      error,
    ) {
      if (error != null) _revealError(error);
    });
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _run,
        const SingleActivator(LogicalKeyboardKey.f2, control: true):
            _query.cancel,
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Toolbar(
              state: state,
              onCancel: _query.cancel,
              onOpen: _pickDatabase,
              onRun: _run,
              showValue: _showValue,
              onToggleValue: () => setState(() => _showValue = !_showValue),
            ),
            const Divider(height: 1),
            Expanded(
              flex: 2,
              child: _Editor(controller: _editor, focusNode: _editorFocus),
            ),
            const Divider(height: 1),
            _StatusLine(state: state, onFetchMore: _query.fetchMore),
            const Divider(height: 1),
            Expanded(flex: 3, child: _results(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context, QueryTabState state) {
    final error = state.error;
    if (error != null) {
      return _ErrorPanel(error: error, sql: _editor.text);
    }
    final table = state.table;
    if (table == null) {
      final theme = Theme.of(context);
      final message = !state.connected
          ? 'Open a SQLite database to start'
          : state.isRunning
          ? 'Running…'
          : state.finished != null
          ? 'The query returned no result set'
          : 'Run a query with Ctrl+Enter';
      return Center(child: Text(message, style: theme.textTheme.bodyMedium));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: DataGrid(
            data: table,
            onSelectionChanged: (s) => setState(() => _selection = s),
            onCopy: _showCopied,
            onOpenValue: () => setState(() => _showValue = !_showValue),
          ),
        ),
        if (_showValue) ...[
          const VerticalDivider(width: 1),
          SizedBox(
            width: 380,
            child: ValueViewer(
              data: table,
              cell: _selection?.focus,
              onClose: () => setState(() => _showValue = false),
            ),
          ),
        ],
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.state,
    required this.onCancel,
    required this.onOpen,
    required this.onRun,
    required this.showValue,
    required this.onToggleValue,
  });

  final QueryTabState state;
  final VoidCallback onCancel;
  final VoidCallback onOpen;
  final VoidCallback onRun;
  final bool showValue;
  final VoidCallback onToggleValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connected = state.connected;
    final running = state.isRunning || state.isPaused;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: state.opening ? null : onOpen,
            icon: const Icon(Icons.folder_open_outlined, size: 18),
            label: const Text('Open database…'),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              state.openError ?? state.profile?.name ?? 'No database',
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: state.openError != null ? theme.colorScheme.error : null,
              ),
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            tooltip: 'Run (Ctrl+Enter)',
            onPressed: !connected || state.isRunning ? null : onRun,
            icon: Icon(Icons.play_arrow, color: Colors.green.shade600),
          ),
          IconButton(
            tooltip: 'Stop (Ctrl+F2)',
            onPressed: running ? onCancel : null,
            icon: const Icon(Icons.stop),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Value panel (Shift+Enter)',
            isSelected: showValue,
            onPressed: onToggleValue,
            icon: const Icon(Icons.vertical_split_outlined),
          ),
        ],
      ),
    );
  }
}

class _Editor extends StatelessWidget {
  const _Editor({required this.controller, required this.focusNode});

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        // Start typing right away; keyboard shortcuts work without clicking
        // first.
        autofocus: true,
        maxLines: null,
        expands: true,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 14,
          height: 1.45,
          color: colors.onSurface,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(12),
          hintText: 'SQL',
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state, required this.onFetchMore});

  final QueryTabState state;
  final void Function({bool all}) onFetchMore;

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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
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
