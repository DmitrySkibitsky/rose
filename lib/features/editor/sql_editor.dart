import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../app/commands.dart';
import '../../drivers/connection_profile.dart';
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
  });

  final CodeLineEditingController controller;
  final FocusNode focusNode;
  final DriverKind driver;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return CodeEditor(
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
