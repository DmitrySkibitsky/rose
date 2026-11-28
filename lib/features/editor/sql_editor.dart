import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../app/commands.dart';
import '../../drivers/connection_profile.dart';
import 'sql_completion.dart';
import 'sql_highlight.dart';
import 'text_positions.dart';

/// The SQL editor: line numbers, highlighting for the dialect, colors from
/// the app theme.
class SqlEditor extends StatelessWidget {
  const SqlEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.driver,
    required this.fontSize,
    this.completion,
  });

  final CodeLineEditingController controller;
  final FocusNode focusNode;
  final DriverKind driver;
  final double fontSize;

  /// Where completion finds tables and columns; none disables it.
  final CompletionSource? completion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final editor = CodeEditor(
      controller: controller,
      focusNode: focusNode,
      shortcutsActivatorsBuilder: const _AppFirstShortcuts(),
      hint: 'SQL',
      padding: const EdgeInsets.only(left: 4, top: 8, right: 8, bottom: 8),
      style: CodeEditorStyle(
        fontSize: fontSize,
        fontFamily: 'monospace',
        fontHeight: 1.45,
        textColor: colors.onSurface,
        hintTextColor: colors.outline,
        backgroundColor: colors.surface,
        selectionColor: colors.primary.withValues(alpha: 0.25),
        cursorColor: colors.primary,
        cursorLineColor: colors.primary.withValues(alpha: 0.05),
        codeTheme: sqlHighlightTheme(driver, theme.brightness),
      ),
      indicatorBuilder: (context, editing, chunk, notifier) =>
          DefaultCodeLineNumber(
            controller: editing,
            notifier: notifier,
            textStyle: TextStyle(color: colors.outline, fontSize: fontSize - 1),
            focusedTextStyle: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: fontSize - 1,
            ),
          ),
    );
    final source = completion;
    if (source == null) return editor;
    return CodeAutocomplete(
      viewBuilder: _completionPopup,
      promptsBuilder: SqlPromptsBuilder(controller, driver, source),
      child: editor,
    );
  }
}

/// The editor's key bindings without the ones the app uses for commands
/// (e.g. Ctrl+Enter runs a query instead of inserting a line break).
class _AppFirstShortcuts extends CodeShortcutsActivatorsBuilder {
  const _AppFirstShortcuts();

  static final _taken = defaultShortcuts.keys
      .whereType<SingleActivator>()
      .toList();

  static bool _isTaken(ShortcutActivator a) =>
      a is SingleActivator &&
      _taken.any(
        (t) =>
            t.trigger == a.trigger &&
            t.control == a.control &&
            t.shift == a.shift &&
            t.alt == a.alt &&
            t.meta == a.meta,
      );

  @override
  List<ShortcutActivator>? build(CodeShortcutType type) =>
      const DefaultCodeShortcutsActivatorsBuilder()
          .build(type)
          ?.where((a) => !_isTaken(a))
          .toList();
}

extension SqlEditing on CodeLineEditingController {
  /// The caret (or the start of the selection) as a character offset in
  /// [text].
  int get caretOffset {
    final base = offsetAt(text, selection.baseIndex, selection.baseOffset);
    final extent = offsetAt(
      text,
      selection.extentIndex,
      selection.extentOffset,
    );
    return base < extent ? base : extent;
  }

  /// The selection as character offsets `[start, end)`, or null if it is
  /// collapsed.
  ({int start, int end})? get selectedRange {
    if (selection.isCollapsed) return null;
    final a = offsetAt(text, selection.baseIndex, selection.baseOffset);
    final b = offsetAt(text, selection.extentIndex, selection.extentOffset);
    return a < b ? (start: a, end: b) : (start: b, end: a);
  }

  /// Selects the characters `[start, end)` of [text].
  void selectRange(int start, int end) {
    final from = positionAt(text, start);
    final to = positionAt(text, end);
    selection = CodeLineSelection(
      baseIndex: from.line,
      baseOffset: from.column,
      extentIndex: to.line,
      extentOffset: to.column,
    );
  }
}

/// Offers completions from [source] for the statement around the caret,
/// read from the whole editor text (aliases may come after the caret).
class SqlPromptsBuilder implements CodeAutocompletePromptsBuilder {
  SqlPromptsBuilder(this.controller, this.driver, this.source);

  final CodeLineEditingController controller;
  final DriverKind driver;
  final CompletionSource source;

  @override
  CodeAutocompleteEditingValue? build(
    BuildContext context,
    CodeLine codeLine,
    CodeLineSelection selection,
  ) {
    if (!selection.isCollapsed) return null;
    final text = controller.text;
    final caret = controller.caretOffset;
    final statement = statementAt(splitStatements(driver, text), caret);
    // A statement being typed after the last one may not be split off yet.
    final start = statement == null || caret > statement.end
        ? 0
        : statement.start;
    final end = statement == null || caret > statement.end
        ? text.length
        : statement.end;
    final sql = text.substring(start, end);
    final suggestions = suggest(
      statement: sql,
      caret: caret - start,
      source: source,
      keywords: sqlKeywords,
    );
    if (suggestions.isEmpty) return null;
    return CodeAutocompleteEditingValue(
      input: wordAt(sql, caret - start).input,
      prompts: [for (final s in suggestions.take(50)) _SuggestionPrompt(s)],
      index: 0,
    );
  }
}

class _SuggestionPrompt extends CodePrompt {
  _SuggestionPrompt(this.suggestion) : super(word: suggestion.word);

  final Suggestion suggestion;

  @override
  CodeAutocompleteResult get autocomplete =>
      CodeAutocompleteResult.fromWord(word);

  @override
  bool match(String input) => true;
}

PreferredSizeWidget _completionPopup(
  BuildContext context,
  ValueNotifier<CodeAutocompleteEditingValue> notifier,
  ValueChanged<CodeAutocompleteResult> onSelected,
) {
  const rowHeight = 26.0;
  final rows = notifier.value.prompts.length.clamp(1, 8);
  return PreferredSize(
    preferredSize: Size(360, rows * rowHeight + 8),
    child: _CompletionList(
      notifier: notifier,
      onSelected: onSelected,
      rowHeight: rowHeight,
    ),
  );
}

class _CompletionList extends StatefulWidget {
  const _CompletionList({
    required this.notifier,
    required this.onSelected,
    required this.rowHeight,
  });

  final ValueNotifier<CodeAutocompleteEditingValue> notifier;
  final ValueChanged<CodeAutocompleteResult> onSelected;
  final double rowHeight;

  @override
  State<_CompletionList> createState() => _CompletionListState();
}

class _CompletionListState extends State<_CompletionList> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.notifier.addListener(_keepSelectedVisible);
  }

  @override
  void dispose() {
    widget.notifier.removeListener(_keepSelectedVisible);
    _scroll.dispose();
    super.dispose();
  }

  void _keepSelectedVisible() {
    if (!_scroll.hasClients) return;
    final top = widget.notifier.value.index * widget.rowHeight;
    final view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + widget.rowHeight > _scroll.offset + view) {
      _scroll.jumpTo(top + widget.rowHeight - view);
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
      child: ValueListenableBuilder(
        valueListenable: widget.notifier,
        builder: (context, value, _) => ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemExtent: widget.rowHeight,
          itemCount: value.prompts.length,
          itemBuilder: (context, i) {
            final prompt = value.prompts[i] as _SuggestionPrompt;
            final s = prompt.suggestion;
            return InkWell(
              onTap: () =>
                  widget.onSelected(value.copyWith(index: i).autocomplete),
              child: Container(
                color: i == value.index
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
                        style: const TextStyle(fontFamily: 'monospace'),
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
      ),
    );
  }
}
