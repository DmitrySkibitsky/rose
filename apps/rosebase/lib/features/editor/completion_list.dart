import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/fuzzy_match.dart';
import 'package:rose_ui/gliding_scroll.dart';

import 'sql_completion.dart';

/// The list of completions under the caret, shared by the SQL editor and
/// the filter fields. It looks like the drop-down lists ([ChoicePanel],
/// [ChoiceRow]) but takes no focus: typing goes on in the text.
///
/// It fills the space it is given: place it in a box of [sizeFor].
class CompletionList extends StatefulWidget {
  const CompletionList({
    super.key,
    required this.suggestions,
    required this.selected,
    required this.onTap,
    this.input = '',
  });

  final List<Suggestion> suggestions;
  final int selected;
  final ValueChanged<int> onTap;

  /// The typed part of the word, marked in the suggestions.
  final String input;

  /// Rows shown at most; more scroll.
  static const visibleRows = 8;

  static double _rowHeight(BuildContext context) =>
      UiFont.of(context).scale(ChoiceMetrics.itemHeight);

  /// The list's size for [suggestions], in logical pixels: as wide as the
  /// widest one, up to [visibleRows] rows high.
  static Size sizeFor(BuildContext context, List<Suggestion> suggestions) {
    final rows = suggestions.length.clamp(1, visibleRows);
    return Size(
      ChoiceRow.listWidth(context, [
        for (final s in suggestions) _row(context, s, highlighted: false),
      ]),
      rows * _rowHeight(context) + 2 * ChoiceMetrics.padding + 2,
    );
  }

  static ChoiceRow _row(
    BuildContext context,
    Suggestion s, {
    required bool highlighted,
    String input = '',
    VoidCallback? onTap,
  }) => ChoiceRow(
    label: s.word,
    marks: input.isEmpty ? const [] : fuzzyMatch(input, s.word) ?? const [],
    highlighted: highlighted,
    onTap: onTap ?? () {},
    leading: Icon(
      switch (s.kind) {
        SuggestionKind.keyword => Icons.code,
        SuggestionKind.schema => Icons.account_tree_outlined,
        SuggestionKind.table => Icons.table_chart_outlined,
        SuggestionKind.column => Icons.view_column_outlined,
      },
      size: 14,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    detail: s.detail.isEmpty ? null : s.detail,
    labelStyle: TextStyle(fontFamily: AppFonts.of(context).code),
  );

  @override
  State<CompletionList> createState() => _CompletionListState();
}

class _CompletionListState extends State<CompletionList> {
  final ScrollController _scroll = GlidingScrollController();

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
    final row = CompletionList._rowHeight(context);
    final top = widget.selected * row;
    final position = _scroll.position;
    final view = position.viewportDimension - 2 * ChoiceMetrics.padding;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + row > position.pixels + view) {
      _scroll.jumpTo(math.min(top + row - view, position.maxScrollExtent));
    }
  }

  @override
  Widget build(BuildContext context) => ChoicePanel(
    child: ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(ChoiceMetrics.padding),
      itemExtent: CompletionList._rowHeight(context),
      itemCount: widget.suggestions.length,
      itemBuilder: (context, i) => CompletionList._row(
        context,
        widget.suggestions[i],
        highlighted: i == widget.selected,
        input: widget.input,
        onTap: () => widget.onTap(i),
      ),
    ),
  );
}
