import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/choice_menu.dart';
import '../../app/controls.dart';
import '../../app/panel.dart';
import '../../app/split_view.dart';
import '../../l10n/l10n.dart';
import '../../state/pane_sizes.dart';
import '../../state/profiles.dart';
import '../../state/query_tab.dart';
import '../../state/workspace.dart';
import '../../storage/app_database.dart';
import '../editor/sql_highlight.dart';

/// Which queries a console's history lists.
enum HistoryScope {
  /// The queries run in this console, kept with it between sessions.
  console,

  /// Every query run on the console's data source.
  dataSource,
}

/// A console's history: its queries, newest first, with a search; the
/// chosen one whole beside the list, to read, copy or put into the editor.
class ConsoleHistory extends ConsumerStatefulWidget {
  const ConsoleHistory({
    super.key,
    required this.tab,
    required this.searchFocus,
    required this.onInsert,
  });

  final ConsoleTab tab;

  /// The search field's focus, which the history command requests.
  final FocusNode searchFocus;

  /// Puts a query into the editor.
  final ValueChanged<String> onInsert;

  @override
  ConsumerState<ConsoleHistory> createState() => _ConsoleHistoryState();
}

class _ConsoleHistoryState extends ConsumerState<ConsoleHistory> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  HistoryScope _scope = HistoryScope.console;
  List<HistoryEntry> _entries = const [];
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(_load);
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _load() {
    final entries = ref
        .read(appDatabaseProvider)
        .history(
          widget.tab.profile.id,
          tabId: switch (_scope) {
            HistoryScope.console => widget.tab.id,
            HistoryScope.dataSource => null,
          },
          search: _search.text,
        );
    setState(() {
      _entries = entries;
      _selected = 0;
    });
  }

  void _move(int by) {
    if (_entries.isEmpty) return;
    setState(() => _selected = (_selected + by).clamp(0, _entries.length - 1));
  }

  HistoryEntry? get _chosen =>
      _selected < _entries.length ? _entries[_selected] : null;

  void _insert() {
    if (_chosen case final entry?) widget.onInsert(entry.sql);
  }

  static String _scopeLabel(AppLocalizations l, HistoryScope scope) =>
      switch (scope) {
        HistoryScope.console => l.historyScopeConsole,
        HistoryScope.dataSource => l.historyScopeDataSource,
      };

  @override
  Widget build(BuildContext context) {
    ref.listen(historyRevisionProvider, (_, _) => _load());
    return SplitView(
      pane: Pane.consoleHistory,
      axis: Axis.horizontal,
      initialSize: 380,
      minSize: 180,
      minRestSize: 200,
      first: Panel(
        headerPadding: PanelHeader.fieldPadding,
        header: Row(
          children: [
            Expanded(child: _searchField(context)),
            MenuButton<HistoryScope>(
              tooltip: context.l10n.historyScopeTooltip,
              selected: _scope,
              onSelected: (scope) {
                _scope = scope;
                _load();
              },
              choices: () => [
                for (final scope in HistoryScope.values)
                  Choice(scope, _scopeLabel(context.l10n, scope)),
              ],
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
                child: Row(
                  children: [
                    Text(
                      _scopeLabel(context.l10n, _scope),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: _list(context),
      ),
      second: _details(context),
    );
  }

  Widget _searchField(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
      const SingleActivator(LogicalKeyboardKey.enter): _insert,
    },
    child: TextField(
      controller: _search,
      focusNode: widget.searchFocus,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        isDense: true,
        hintText: context.l10n.search,
        prefixIcon: const Icon(Icons.search, size: 16),
        prefixIconConstraints: const BoxConstraints(minWidth: 28),
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
    ),
  );

  Widget _list(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = context.l10n;
    if (_entries.isEmpty) {
      return Center(
        child: Text(
          _search.text.isNotEmpty
              ? l.nothingMatches
              : switch (_scope) {
                  HistoryScope.console => l.historyEmptyConsole,
                  HistoryScope.dataSource => l.historyEmpty,
                },
          style: theme.textTheme.bodyMedium,
        ),
      );
    }
    final code = theme.textTheme.bodyMedium?.copyWith(
      fontFamily: AppFonts.of(context).code,
    );
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(Panel.inset),
      itemCount: _entries.length,
      itemBuilder: (context, i) {
        final entry = _entries[i];
        return Material(
          color: i == _selected ? colors.chosenItem : Colors.transparent,
          borderRadius: BorderRadius.circular(Corners.item),
          child: InkWell(
            borderRadius: BorderRadius.circular(Corners.item),
            onTap: () => setState(() => _selected = i),
            onDoubleTap: () => widget.onInsert(entry.sql),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The whole query on one line, cut at the edge: the
                  // details show it as written.
                  Text.rich(
                    highlightSql(
                      context,
                      widget.tab.profile.driver,
                      entry.sql.trim().replaceAll(RegExp(r'\s+'), ' '),
                      style: code,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  _Summary(entry: entry),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _details(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final entry = _chosen;
    return Panel(
      header: Row(
        children: [
          Expanded(
            child: entry == null ? const SizedBox() : _Summary(entry: entry),
          ),
          IconButton(
            tooltip: l.copy,
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            onPressed: entry == null
                ? null
                : () => Clipboard.setData(ClipboardData(text: entry.sql)),
            icon: const Icon(Icons.copy),
          ),
          TextButton(
            onPressed: entry == null ? null : _insert,
            // The colour of the band's icons, not the accent.
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: theme.colorScheme.onSurfaceVariant,
            ),
            child: Text(l.insert),
          ),
        ],
      ),
      body: entry == null
          ? const SizedBox()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(Panel.inset + 4),
              child: SelectableText.rich(
                highlightSql(
                  context,
                  widget.tab.profile.driver,
                  entry.sql,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFamily: AppFonts.of(context).code,
                  ),
                ),
              ),
            ),
    );
  }
}

/// When a query ran and how it ended: rows and time, or its error.
class _Summary extends StatelessWidget {
  const _Summary({required this.entry});

  final HistoryEntry entry;

  static String _text(AppLocalizations l, HistoryEntry e) {
    final t = e.executedAt;
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(t.hour)}:${two(t.minute)}';
    final when = t.year == now.year && t.month == now.month && t.day == now.day
        ? time
        : '${t.year}-${two(t.month)}-${two(t.day)} $time';
    final outcome =
        e.error ??
        [
          if (e.rows case final rows?) l.rowCount(rows, '$rows'),
          if (e.duration case final duration?)
            l.milliseconds(duration.inMilliseconds),
        ].join(' · ');
    return outcome.isEmpty ? when : '$when · $outcome';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Text(
      _text(context.l10n, entry),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(
        color: entry.error != null ? colors.error : colors.outline,
      ),
    );
  }
}
