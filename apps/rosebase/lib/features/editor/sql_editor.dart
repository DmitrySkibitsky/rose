import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/gliding_scroll.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import 'completion_list.dart';
import 'sql_completion.dart';
import 'sql_highlight.dart';
import 'statement_marks.dart';
import 'text_positions.dart';

/// The SQL editor: line numbers, highlighting for the dialect, colors from
/// the app theme, and the outcomes of the statements a console ran.
class SqlEditor extends ConsumerStatefulWidget {
  const SqlEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.driver,
    required this.fontSize,
    this.completion,
    this.statementRuns = const [],
  });

  final CodeLineEditingController controller;
  final FocusNode focusNode;
  final DriverKind driver;
  final double fontSize;

  /// Where completion finds tables and columns; none disables it.
  final CompletionSource? completion;

  /// Shown beside and after the statements whose text is unchanged.
  final List<StatementRun> statementRuns;

  @override
  ConsumerState<SqlEditor> createState() => _SqlEditorState();
}

class _SqlEditorState extends ConsumerState<SqlEditor> {
  late StatementMarksNotifier _marks = StatementMarksNotifier(widget.controller)
    ..runs = widget.statementRuns;
  final _lines = EditorLines();
  final _gutter = GlobalKey();
  final _vertical = GlidingScrollController();
  final _horizontal = GlidingScrollController();
  late final _scroll = CodeScrollController(
    verticalScroller: _vertical,
    horizontalScroller: _horizontal,
  );

  @override
  void didUpdateWidget(SqlEditor old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      _marks.dispose();
      _marks = StatementMarksNotifier(widget.controller);
    }
    _marks.runs = widget.statementRuns;
  }

  @override
  void dispose() {
    _marks.dispose();
    _lines.dispose();
    _scroll.dispose();
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /// The width of [text] in [style], in logical pixels.
  static double _widthOf(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fontSize = widget.fontSize;
    final code = AppFonts.of(context).code;
    final numberStyle = TextStyle(
      color: colors.outline,
      fontSize: fontSize - 1,
      fontFamily: code,
    );
    // The line numbers are right-aligned in room for three digits: the gap
    // after them is as wide as the two left free on short scripts, then
    // comes the column of statement outcomes.
    final gap = _widthOf(context, '00', numberStyle);
    final l = context.l10n;
    final editor = CodeEditor(
      controller: widget.controller,
      scrollController: _scroll,
      focusNode: widget.focusNode,
      shortcutsActivatorsBuilder: _AppFirstShortcuts(ref.watch(keymapProvider)),
      hint: 'SQL',
      padding: const EdgeInsets.only(left: 4, top: 8, right: 8, bottom: 8),
      style: CodeEditorStyle(
        fontSize: fontSize,
        fontFamily: code,
        fontHeight: 1.45,
        textColor: colors.onSurface,
        hintTextColor: colors.outline,
        backgroundColor: colors.surface,
        selectionColor: theme.textSelectionTheme.selectionColor,
        cursorColor: colors.primary,
        cursorLineColor: colors.primary.withValues(alpha: 0.05),
        codeTheme: sqlHighlightTheme(widget.driver, context),
      ),
      indicatorBuilder: (context, editing, chunk, notifier) {
        _lines.source = notifier;
        return Row(
          key: _gutter,
          mainAxisSize: MainAxisSize.min,
          children: [
            DefaultCodeLineNumber(
              controller: editing,
              notifier: notifier,
              textStyle: numberStyle,
              focusedTextStyle: numberStyle.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            SizedBox(width: gap),
            SizedBox(
              width: fontSize,
              height: double.infinity,
              child: CustomPaint(
                painter: OutcomePainter(
                  lines: notifier,
                  marks: _marks,
                  succeeded: StatusColors.from(context).success,
                  failed: colors.error,
                  iconSize: fontSize,
                ),
              ),
            ),
          ],
        );
      },
    );
    final source = widget.completion;
    return Stack(
      children: [
        source == null
            ? editor
            : CodeAutocomplete(
                viewBuilder: _completionPopup,
                promptsBuilder: SqlPromptsBuilder(
                  widget.controller,
                  widget.driver,
                  source,
                ),
                child: editor,
              ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: StatementTimePainter(
                lines: _lines,
                marks: _marks,
                gutter: _gutter,
                style: TextStyle(
                  fontSize: fontSize,
                  fontFamily: code,
                  height: 1.45,
                  color: colors.outline,
                ),
                label: (elapsed) => l.milliseconds(elapsed.inMilliseconds),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The editor's key bindings without the ones the workspace's commands use
/// (e.g. Ctrl+Enter runs a query instead of inserting a line break).
class _AppFirstShortcuts extends CodeShortcutsActivatorsBuilder {
  _AppFirstShortcuts(this.keymap)
    : _taken = [
        for (final command in keymap.commands)
          if (command.scope == ShellScope.workspace) ...keymap.of(command),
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
