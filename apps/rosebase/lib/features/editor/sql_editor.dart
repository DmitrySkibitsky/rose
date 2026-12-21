import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/query_tab.dart';
import '../../state/settings.dart';
import 'inline_hints.dart';
import 'completion_list.dart';
import 'sql_completion.dart';
import 'sql_highlight.dart';
import 'statement_guide.dart';
import 'statement_marks.dart';
import 'text_positions.dart';

/// The SQL editor: line numbers, highlighting for the dialect, colors from
/// the app theme, and the outcomes of the statements a console ran.
class const SqlEditor({
  super.key,
  required final CodeLineEditingController controller,
  required final FocusNode focusNode,
  required final DriverKind driver,
  required final double fontSize,

  /// Where completion finds tables and columns; none disables it.
  final CompletionSource? completion,

  /// Shown beside and after the statements whose text is unchanged.
  final List<StatementRun> statementRuns = const [],

  /// The owner's items of the context menu: before the editing ones (such
  /// as Run), and after them (such as Format).
  final List<EditorAction> Function()? leadingActions,
  final List<EditorAction> Function()? trailingActions,

  /// Names the columns of values and the parameters of literals; their
  /// room is made by the controller's span builder
  /// ([InlineHints.decorate]).
  final InlineHints? inlineHints,

  /// Where the owner reads and sets the line the editor shows at its top.
  final EditorViewport? viewport,

  /// Runs the statement whose first line is the one given, from 0, as the
  /// play mark beside it is clicked; null shows no play marks.
  final ValueChanged<int>? onRunLine,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<SqlEditor> createState() => _SqlEditorState();
}

/// The line a [SqlEditor] shows at its top, read and set by its owner:
/// a text reshaped as a whole stays in view where it was.
class EditorViewport() {
  _SqlEditorState? _editor;

  /// The first line in view, from 0; null while the editor shows none.
  int? topLine() => _editor?._topLine();

  /// Scrolls [line] (from 0) to the top once the editor has laid out its
  /// text.
  void showAtTop(int line) => _editor?._showAtTop(line);
}

/// An item of the editor's context menu.
typedef EditorAction = ({
  IconData icon,
  String label,

  /// Its shortcut's label, from the keymap.
  String? keys,
  bool enabled,
  VoidCallback run,
});

class _SqlEditorState() extends ConsumerState<SqlEditor> {
  late final _menu = _ContextMenu(_showMenu);

  /// The editor's padding over its first line, in logical pixels.
  static const _paddingTop = 8.0;

  @override
  void initState() {
    super.initState();
    widget.viewport?._editor = this;
  }

  int? _topLine() {
    for (final paragraph in _lines.paragraphs) {
      if (paragraph.offset.dy + paragraph.height > 0) return paragraph.index;
    }
    return null;
  }

  void _showAtTop(int line) {
    // The editor places a line it scrolls to at its index times the height
    // of a line: exact without wrapping, an estimate with it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_vertical.hasClients) return;
      final lineHeight = _lines.paragraphs.firstOrNull?.preferredLineHeight;
      if (lineHeight == null) return;
      final position = _vertical.position;
      _vertical.jumpTo(
        (line * lineHeight + _paddingTop).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  /// Opens the context menu at [position], global; at the caret when null.
  Future<void> _showMenu(Offset? position) async {
    final l = context.l10n;
    final controller = widget.controller;
    final selected = !controller.selection.isCollapsed;
    EditorAction action(
      IconData icon,
      String label,
      VoidCallback run, {
      bool enabled = true,
    }) => (icon: icon, label: label, keys: null, enabled: enabled, run: run);
    final groups = [
      ?widget.leadingActions?.call(),
      [
        action(
          Icons.content_cut,
          l.editorCut,
          controller.cut,
          enabled: selected,
        ),
        action(
          Icons.content_copy,
          l.copy,
          () => unawaited(controller.copy()),
          enabled: selected,
        ),
        action(Icons.content_paste, l.editorPaste, controller.paste),
        action(
          Icons.select_all,
          context.uiStrings.selectAll,
          controller.selectAll,
        ),
      ],
      ?widget.trailingActions?.call(),
      [
        action(
          Icons.undo,
          l.editorUndo,
          controller.undo,
          enabled: controller.canUndo,
        ),
        action(
          Icons.redo,
          l.editorRedo,
          controller.redo,
          enabled: controller.canRedo,
        ),
      ],
    ];
    final choice = await showChoiceMenu<EditorAction>(
      context,
      position: position ?? _caretPosition(),
      choices: [
        for (final (g, group) in groups.where((g) => g.isNotEmpty).indexed)
          for (final (i, a) in group.indexed)
            Choice(
              a,
              a.label,
              leading: Icon(a.icon, size: 16),
              detail: a.keys,
              enabled: a.enabled,
              startsGroup: g > 0 && i == 0,
            ),
      ],
    );
    if (!mounted) return;
    widget.focusNode.requestFocus();
    choice?.value.run();
  }

  /// The caret on the screen, for a menu opened from the keyboard: on its
  /// line where it is in view, else at the editor's top left.
  Offset? _caretPosition() {
    final gutter = _gutter.currentContext?.findRenderObject() as RenderBox?;
    if (gutter == null) return null;
    final selection = widget.controller.selection;
    final position = CodeLinePosition(
      index: selection.extentIndex,
      offset: selection.extentOffset,
    );
    for (final paragraph in _lines.paragraphs) {
      if (paragraph.index != position.index) continue;
      final inLine = paragraph.getOffset(position) ?? Offset.zero;
      return gutter.localToGlobal(
        Offset(gutter.size.width, 0) +
            paragraph.offset +
            inLine +
            Offset(0, paragraph.preferredLineHeight),
      );
    }
    return gutter.localToGlobal(Offset(gutter.size.width, 0));
  }

  late StatementMarksNotifier _marks = StatementMarksNotifier(widget.controller)
    ..runs = widget.statementRuns;
  late final _lines = EditorLines()..addListener(_followView);
  late StatementGuide _guide = StatementGuide(widget.controller, widget.driver);
  final _gutter = GlobalKey();

  /// The guide works on the lines in view.
  void _followView() {
    final paragraphs = _lines.paragraphs;
    if (paragraphs.isEmpty) return;
    _guide.shown = (paragraphs.first.index, paragraphs.last.index);
  }

  final _vertical = GlidingScrollController();
  final _horizontal = GlidingScrollController();
  late final _scroll = CodeScrollController(
    verticalScroller: _vertical,
    horizontalScroller: _horizontal,
  );

  @override
  void didUpdateWidget(SqlEditor old) {
    super.didUpdateWidget(old);
    if (old.viewport != widget.viewport) {
      if (old.viewport?._editor == this) old.viewport?._editor = null;
      widget.viewport?._editor = this;
    }
    if (old.controller != widget.controller) {
      _marks.dispose();
      _marks = StatementMarksNotifier(widget.controller);
      _guide.dispose();
      _guide = StatementGuide(widget.controller, widget.driver);
    }
    _marks.runs = widget.statementRuns;
  }

  @override
  void dispose() {
    if (widget.viewport?._editor == this) widget.viewport?._editor = null;
    _marks.dispose();
    _guide.dispose();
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
      textDirection: .ltr,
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
      toolbarController: _menu,
      wordWrap: ref.watch(dbSettingsProvider.select((s) => s.softWrap)),
      shortcutsActivatorsBuilder: _AppFirstShortcuts(ref.watch(keymapProvider)),
      hint: 'SQL',
      padding: const EdgeInsets.only(
        left: 4,
        top: _paddingTop,
        right: 8,
        bottom: 8,
      ),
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
          mainAxisSize: .min,
          children: [
            // Marks first, the numbers, then the bar of the statement at the
            // caret, next to its text.
            _StatementColumn(
              width: fontSize + 8,
              lines: notifier,
              guide: _guide,
              marks: _marks,
              onRunLine: widget.onRunLine,
              painter: StatementGutterPainter(
                lines: notifier,
                guide: _guide,
                marks: _marks,
                run: StatusColors.from(context).success,
                idle: widget.onRunLine == null
                    ? Colors.transparent
                    : StatusColors.from(context).success,
                succeeded: StatusColors.from(context).success,
                failed: colors.error,
                iconSize: fontSize,
              ),
            ),
            DefaultCodeLineNumber(
              controller: editing,
              notifier: notifier,
              textStyle: numberStyle,
              focusedTextStyle: numberStyle.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            SizedBox(
              width: gap,
              height: double.infinity,
              child: CustomPaint(
                painter: StatementBarPainter(
                  lines: notifier,
                  guide: _guide,
                  color: StatusColors.from(context).warning,
                ),
              ),
            ),
          ],
        );
      },
    );
    final source = widget.completion;
    final view = Stack(
      children: [
        // Under the editor's text, which has no background of its own over
        // its lines: the statement at the caret, tinted.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: CurrentStatementPainter(
                lines: _lines,
                guide: _guide,
                gutter: _gutter,
                tint: StatusColors.from(context).warning
                    .withValues(alpha: 0.06),
              ),
            ),
          ),
        ),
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
        if (widget.inlineHints case final hints?)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: InlineHintPainter(
                  lines: _lines,
                  hints: hints,
                  gutter: _gutter,
                  fill: colors.onSurface.withValues(alpha: 0.07),
                ),
              ),
            ),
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
    // Shift+F10 and the Menu key open it too.
    return Actions(
      actions: {
        ShowContextMenuIntent: CallbackAction<ShowContextMenuIntent>(
          onInvoke: (_) => _showMenu(null),
        ),
      },
      child: view,
    );
  }
}

/// Opens the editor's context menu where the secondary button went down;
/// the editor asks for it as a selection toolbar.
class _ContextMenu(final void Function(Offset position) open)
    implements SelectionToolbarController {
  @override
  void show({
    required BuildContext context,
    required CodeLineEditingController controller,
    required TextSelectionToolbarAnchors anchors,
    Rect? renderRect,
    required LayerLink layerLink,
    required ValueNotifier<bool> visibility,
  }) => open(anchors.primaryAnchor);

  @override
  void hide(BuildContext context) {}
}

/// The editor's key bindings without the ones the workspace's commands use
/// (e.g. Ctrl+Enter runs a query instead of inserting a line break).
class _AppFirstShortcuts(final Keymap keymap)
    extends CodeShortcutsActivatorsBuilder {
  this
    : _taken = [
        for (final command in keymap.commands)
          if (command.scope == ShellScope.workspace)
            ...keymap.of(command).whereType<KeyCombo>(),
      ];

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
    final base = _offsetOf(selection.baseIndex, selection.baseOffset);
    final extent = _offsetOf(selection.extentIndex, selection.extentOffset);
    return base < extent ? base : extent;
  }

  /// The selection as character offsets `[start, end)`, or null if it is
  /// collapsed.
  ({int start, int end})? get selectedRange {
    if (selection.isCollapsed) return null;
    final a = _offsetOf(selection.baseIndex, selection.baseOffset);
    final b = _offsetOf(selection.extentIndex, selection.extentOffset);
    return a < b ? (start: a, end: b) : (start: b, end: a);
  }

  /// The offset in [text] of [column] on line [line], from the lines'
  /// lengths: building [text] for it would cost a large script's whole
  /// text on every call.
  int _offsetOf(int line, int column) {
    var offset = 0;
    var index = 0;
    for (final segment in codeLines.segments) {
      for (final codeLine in segment) {
        if (index == line) {
          return offset + column.clamp(0, codeLine.length);
        }
        offset += codeLine.length + 1;
        index++;
      }
    }
    // Past the last line: the end of the text.
    return math.max(0, offset - 1);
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

/// Offers completions from [source] for the statement around the caret
/// ([statementAtCaret]; aliases may come after the caret).
class SqlPromptsBuilder(
  final CodeLineEditingController controller,
  final DriverKind driver,
  final CompletionSource source,
) implements CodeAutocompletePromptsBuilder {
  @override
  CodeAutocompleteEditingValue? build(
    BuildContext context,
    CodeLine codeLine,
    CodeLineSelection selection,
  ) {
    if (!selection.isCollapsed) return null;
    final (:sql, :caret) = statementAtCaret(
      controller.codeLines,
      selection,
      driver,
    );
    final suggestions = suggest(
      statement: sql,
      caret: caret,
      source: source,
      keywords: sqlKeywords,
    );
    if (suggestions.isEmpty) return null;
    return CodeAutocompleteEditingValue(
      input: wordAt(sql, caret).input,
      prompts: [for (final s in suggestions.take(50)) _SuggestionPrompt(s)],
      index: 0,
    );
  }
}

class _SuggestionPrompt(final Suggestion suggestion) extends CodePrompt {
  this : super(word: suggestion.word);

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

/// How far [statementAtCaret] reads on each side of the caret's line, in
/// characters, and at most in lines.
const statementWindow = 20000;
const _windowLines = 1000;

/// The statement around [selection]'s caret in [lines], and the caret's
/// offset in it. It runs on every keystroke, so it reads only the lines
/// within [statementWindow] of the caret, never the whole script: a
/// statement longer than that is cut, and a comment or a string opened
/// before the window may be split wrongly, which completion survives.
({String sql, int caret}) statementAtCaret(
  CodeLines lines,
  CodeLineSelection selection,
  DriverKind driver,
) {
  final index = selection.extentIndex;
  final from = math.max(0, index - _windowLines);
  final near = _linesBetween(lines, from, index + _windowLines);
  final at = index - from;
  var first = at;
  for (var chars = 0; first > 0 && chars < statementWindow;) {
    first--;
    chars += near[first].length + 1;
  }
  var last = at;
  for (var chars = 0; last < near.length - 1 && chars < statementWindow;) {
    last++;
    chars += near[last].length + 1;
  }
  final buffer = StringBuffer();
  var caret = 0;
  for (var i = first; i <= last; i++) {
    if (i > first) buffer.write('\n');
    final line = near[i].text;
    if (i == at) {
      caret = buffer.length + selection.extentOffset.clamp(0, line.length);
    }
    buffer.write(line);
  }
  final text = buffer.toString();
  final statement = statementAt(splitStatements(driver, text), caret);
  // A statement being typed after the last one may not be split off yet.
  if (statement == null || caret > statement.end) {
    return (sql: text, caret: caret);
  }
  return (
    sql: text.substring(statement.start, statement.end),
    caret: caret - statement.start,
  );
}

/// Lines [from] to [to] of [lines], as many as there are. Read segment by
/// segment: indexing [CodeLines] walks its segments from the first.
List<CodeLine> _linesBetween(CodeLines lines, int from, int to) {
  final result = <CodeLine>[];
  var start = 0;
  for (final segment in lines.segments) {
    final end = start + segment.length;
    for (var i = math.max(from, start); i < end && i <= to; i++) {
      result.add(segment[i - start]);
    }
    if (end > to) break;
    start = end;
  }
  return result;
}

/// The column of play marks and outcomes beside the line numbers: a click
/// on a statement's mark runs it.
class const _StatementColumn({
  required final double width,
  required final CodeIndicatorValueNotifier lines,
  required final StatementGuide guide,
  required final StatementMarksNotifier marks,
  required final ValueChanged<int>? onRunLine,
  required final CustomPainter painter,
}) extends StatefulWidget {
  @override
  State<_StatementColumn> createState() => _StatementColumnState();
}

class _StatementColumnState() extends State<_StatementColumn> {
  /// The mark the pointer is over, by where its line is in the column.
  ({double top, double height})? _hovered;

  /// The statement's first line at [y], and where it is, when a mark is
  /// drawn there.
  ({int line, double top, double height})? _markAt(double y) {
    if (widget.onRunLine == null) return null;
    for (final p
        in widget.lines.value?.paragraphs ??
            const <CodeLineRenderParagraph>[]) {
      if (y < p.top || y >= p.bottom) continue;
      final marked =
          widget.guide.statements.any((s) => s.first == p.index) ||
          widget.marks.marks.outcomes.containsKey(p.index);
      return marked
          ? (line: p.index, top: p.top, height: p.preferredLineHeight)
          : null;
    }
    return null;
  }

  void _hover(({double top, double height})? mark) {
    if (mark != _hovered) setState(() => _hovered = mark);
  }

  @override
  Widget build(BuildContext context) {
    final hovered = _hovered;
    return Semantics(
      button: widget.onRunLine != null,
      label: widget.onRunLine == null ? null : context.l10n.runThisStatement,
      child: MouseRegion(
        cursor: hovered == null ? MouseCursor.defer : SystemMouseCursors.click,
        onHover: (event) => _hover(switch (_markAt(event.localPosition.dy)) {
          (:final top, :final height, line: _) => (top: top, height: height),
          null => null,
        }),
        onExit: (_) => _hover(null),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final mark = _markAt(details.localPosition.dy);
            if (mark != null) widget.onRunLine?.call(mark.line);
          },
          child: SizedBox(
            width: widget.width,
            height: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: widget.painter)),
                // Over the mark the pointer is on: the column is painted as
                // a whole, and a tooltip on all of it would show over lines
                // with no mark.
                if (hovered != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: hovered.top,
                    height: hovered.height,
                    child: Tooltip(
                      message: context.l10n.runThisStatement,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
