import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'ui_strings.dart';

/// Typing into a focused list (the database tree, the tabs) to find an
/// item: the query grows with each printable key, Backspace shortens it,
/// Escape ends it. Returns the new query, or null when [event] does not
/// edit it.
String? editSpeedSearch(String query, KeyEvent event) {
  final character = event.character;
  if (character != null &&
      character.isNotEmpty &&
      character.codeUnitAt(0) >= 0x20 &&
      character.codeUnitAt(0) != 0x7F) {
    return query + character;
  }
  if (query.isEmpty) return null;
  return switch (event.logicalKey) {
    LogicalKeyboardKey.backspace => query.substring(0, query.length - 1),
    LogicalKeyboardKey.escape => '',
    _ => null,
  };
}

/// Whether a key press belongs to the list rather than to the window: the
/// window's commands use modifiers (Alt+arrows switch tabs).
bool isListKey(KeyEvent event) {
  final keyboard = HardwareKeyboard.instance;
  return (event is KeyDownEvent || event is KeyRepeatEvent) &&
      !keyboard.isAltPressed &&
      !keyboard.isControlPressed &&
      !keyboard.isMetaPressed;
}

/// [text] with the letters at [positions] marked, as a search shows them.
TextSpan highlightMatches(
  String text,
  List<int>? positions,
  ColorScheme colors,
) {
  if (positions == null || positions.isEmpty) return TextSpan(text: text);
  // Bold on a wash of the scheme's accent, stronger than the chosen row's
  // fill (`chosenItem`), so that the letters stand out on it too.
  final marked = TextStyle(
    backgroundColor: Color.lerp(colors.surface, colors.primary, 0.45),
    color: colors.onSurface,
    fontWeight: FontWeight.w700,
  );
  final at = positions.toSet();
  final spans = <TextSpan>[];
  var start = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || at.contains(i) != at.contains(start)) {
      spans.add(
        TextSpan(
          text: text.substring(start, i),
          style: at.contains(start) ? marked : null,
        ),
      );
      start = i;
    }
  }
  return TextSpan(children: spans);
}

/// The query typed into a list, shown over it with the number of matches.
class const SpeedSearchBar({
  super.key,
  required final String query,
  required final int matches,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      height: UiFont.of(context).scale(28),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: colors.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              query,
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Text(
            context.uiStrings.matchCount(matches),
            style: theme.textTheme.bodySmall?.copyWith(
              color: matches == 0 ? colors.error : colors.outline,
            ),
          ),
        ],
      ),
    );
  }
}
