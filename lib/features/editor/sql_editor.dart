import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../app/app_theme.dart';
import '../../drivers/connection_profile.dart';
import '../../state/keymap.dart';
import '../../state/settings.dart';
import 'completion_list.dart';
import 'sql_completion.dart';
import 'sql_highlight.dart';
import 'text_positions.dart';

/// The SQL editor: line numbers, highlighting for the dialect, colors from
/// the app theme.
class SqlEditor extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final editor = CodeEditor(
      controller: controller,
      focusNode: focusNode,
      shortcutsActivatorsBuilder: _AppFirstShortcuts(ref.watch(keymapProvider)),
      hint: 'SQL',
      padding: const EdgeInsets.only(left: 4, top: 8, right: 8, bottom: 8),
      style: CodeEditorStyle(
        fontSize: fontSize,
        fontFamily: AppFonts.of(context).code,
        fontHeight: 1.45,
        textColor: colors.onSurface,
        hintTextColor: colors.outline,
        backgroundColor: colors.surface,
        selectionColor: theme.textSelectionTheme.selectionColor,
        cursorColor: colors.primary,
        cursorLineColor: colors.primary.withValues(alpha: 0.05),
        codeTheme: sqlHighlightTheme(driver, context),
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

/// The editor's key bindings without the ones the workspace's commands use
/// (e.g. Ctrl+Enter runs a query instead of inserting a line break).
class _AppFirstShortcuts extends CodeShortcutsActivatorsBuilder {
  _AppFirstShortcuts(this.keymap)
    : _taken = [
        for (final command in Command.values)
          if (command.scope == CommandScope.workspace) ...keymap.of(command),
      ];

  final Keymap keymap;
  final List<KeyCombo> _taken;

  bool _isTaken(ShortcutActivator a) =>
      a is SingleActivator &&
      _taken.any(
        (t) =>
            t.key.logical == a.trigger &&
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

  // The editor rebuilds its bindings when the builder is a different one.
  @override
  bool operator ==(Object other) =>
      other is _AppFirstShortcuts && other.keymap == keymap;

  @override
  int get hashCode => keymap.hashCode;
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

/// The editor places the popup by its preferred size but lays it out with
/// loose constraints, so the size is also set on the list itself.
PreferredSizeWidget _completionPopup(
  BuildContext context,
  ValueNotifier<CodeAutocompleteEditingValue> notifier,
  ValueChanged<CodeAutocompleteResult> onSelected,
) {
  List<Suggestion> suggestions(CodeAutocompleteEditingValue value) => [
    for (final p in value.prompts) (p as _SuggestionPrompt).suggestion,
  ];
  final size = CompletionList.sizeFor(context, suggestions(notifier.value));
  return PreferredSize(
    preferredSize: size,
    child: ValueListenableBuilder(
      valueListenable: notifier,
      builder: (context, value, _) => SizedBox.fromSize(
        size: size,
        child: CompletionList(
          suggestions: suggestions(value),
          selected: value.index,
          input: value.input,
          onTap: (i) => onSelected(value.copyWith(index: i).autocomplete),
        ),
      ),
    ),
  );
}
