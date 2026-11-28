import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'sql_completion.dart';

/// The list of completions under the caret, shared by the SQL editor and
/// the filter fields: kind icon, word and detail, with one row selected.
class CompletionList extends StatefulWidget {
  const CompletionList({
    super.key,
    required this.suggestions,
    required this.selected,
    required this.onTap,
  });

  final List<Suggestion> suggestions;
  final int selected;
  final ValueChanged<int> onTap;

  /// Height of a row, in logical pixels.
  static const rowHeight = 26.0;

  /// Width of the list, in logical pixels.
  static const width = 360.0;

  /// The list's size for [count] suggestions: up to eight rows show.
  static Size sizeFor(int count) =>
      Size(width, count.clamp(1, 8) * rowHeight + 8);

  @override
  State<CompletionList> createState() => _CompletionListState();
}

class _CompletionListState extends State<CompletionList> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(CompletionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      // The scroll position cannot change while the list builds.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _keepSelectedVisible(),
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _keepSelectedVisible() {
    if (!mounted || !_scroll.hasClients) return;
    const row = CompletionList.rowHeight;
    final top = widget.selected * row;
    final view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + row > _scroll.offset + view) {
      _scroll.jumpTo(top + row - view);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(6),
      color: colors.surfaceContainerHigh,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemExtent: CompletionList.rowHeight,
        itemCount: widget.suggestions.length,
        itemBuilder: (context, i) {
          final s = widget.suggestions[i];
          return InkWell(
            onTap: () => widget.onTap(i),
            child: Container(
              color: i == widget.selected
                  ? colors.primary.withValues(alpha: 0.18)
                  : null,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    switch (s.kind) {
                      SuggestionKind.keyword => Icons.code,
                      SuggestionKind.table => Icons.table_chart_outlined,
                      SuggestionKind.column => Icons.view_column_outlined,
                    },
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.word,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: AppFonts.of(context).code),
                    ),
                  ),
                  Text(
                    s.detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.outline,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
