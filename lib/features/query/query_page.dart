import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/database_connection.dart';
import '../../grid/data_grid.dart';
import '../results/value_viewer.dart';
import 'query_controller.dart';

/// A query console in the spirit of DataGrip's: an SQL editor on top, the
/// result below.
class QueryPage extends StatefulWidget {
  const QueryPage({super.key, required this.controller, this.initialDatabase});

  final QueryController controller;

  /// A database file to open on start, e.g. from the command line.
  final String? initialDatabase;

  @override
  State<QueryPage> createState() => _QueryPageState();
}

class _QueryPageState extends State<QueryPage> {
  final TextEditingController _editor = TextEditingController();
  final FocusNode _editorFocus = FocusNode(debugLabel: 'SQL editor');
  GridSelection? _selection;
  bool _showValue = false;

  QueryController get _query => widget.controller;

  @override
  void initState() {
    super.initState();
    _query.addListener(_onQueryChanged);
    final path = widget.initialDatabase;
    if (path != null) _open(path);
  }

  @override
  void dispose() {
    _query.removeListener(_onQueryChanged);
    _editor.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  SqlError? _shownError;

  void _onQueryChanged() {
    final error = _query.error;
    if (error != null && !identical(error, _shownError)) {
      _shownError = error;
      _revealError(error);
    }
    setState(() {});
  }

  Future<void> _open(String path) async {
    await _query.open(path);
    if (_query.connection != null && _editor.text.isEmpty) {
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

  /// Runs the selection if there is one, like DataGrip, else everything.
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
              query: _query,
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
            _StatusLine(query: _query),
            const Divider(height: 1),
            Expanded(flex: 3, child: _results(context)),
          ],
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final error = _query.error;
    if (error != null) {
      return _ErrorPanel(error: error, sql: _editor.text);
    }
    final table = _query.table;
    if (table == null) {
      final theme = Theme.of(context);
      final message = _query.connection == null
          ? 'Open a SQLite database to start'
          : _query.isRunning
          ? 'Running…'
          : _query.finished != null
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
    required this.query,
    required this.onOpen,
    required this.onRun,
    required this.showValue,
    required this.onToggleValue,
  });

  final QueryController query;
  final VoidCallback onOpen;
  final VoidCallback onRun;
  final bool showValue;
  final VoidCallback onToggleValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connection = query.connection;
    final running = query.isRunning || query.isPaused;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: query.isOpening ? null : onOpen,
            icon: const Icon(Icons.folder_open_outlined, size: 18),
            label: const Text('Open database…'),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              query.openError ?? connection?.name ?? 'No database',
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: query.openError != null ? theme.colorScheme.error : null,
              ),
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            tooltip: 'Run (Ctrl+Enter)',
            onPressed: connection == null || query.isRunning ? null : onRun,
            icon: Icon(Icons.play_arrow, color: Colors.green.shade600),
          ),
          IconButton(
            tooltip: 'Stop (Ctrl+F2)',
            onPressed: running ? query.cancel : null,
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
        // Like DataGrip's console: start typing right away, and keyboard
        // shortcuts work without clicking first.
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
  const _StatusLine({required this.query});

  final QueryController query;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final finished = query.finished;
    final rows = _count(query.rowsFetched);
    final parts = <String>[
      switch (query.status) {
        QueryStatus.idle => '',
        QueryStatus.running => 'Running… $rows rows',
        QueryStatus.paused => '$rows rows fetched, more available',
        QueryStatus.finished || QueryStatus.cancelled =>
          query.table != null
              ? '$rows rows'
              : '${_count(finished?.affectedRows ?? 0)} rows affected',
        QueryStatus.failed => 'Failed',
      },
      if (query.status == QueryStatus.cancelled) 'cancelled',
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
            if (query.isPaused) ...[
              const SizedBox(width: 12),
              TextButton(
                onPressed: query.fetchMore,
                child: const Text('Fetch more'),
              ),
              TextButton(
                onPressed: () => query.fetchMore(all: true),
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
