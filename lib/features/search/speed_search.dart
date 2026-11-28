import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';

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
  final marked = TextStyle(
    backgroundColor: colors.tertiaryContainer,
    color: colors.onTertiaryContainer,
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
class SpeedSearchBar extends StatelessWidget {
  const SpeedSearchBar({
    super.key,
    required this.query,
    required this.matches,
    this.margin = EdgeInsets.zero,
    this.borderRadius,
  });

  final String query;
  final int matches;

  /// Space around the bar, in logical pixels.
  final EdgeInsets margin;

  /// Null for square corners.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      height: UiFont.of(context).scale(28),
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: borderRadius,
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              query,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Text(
            matches == 0
                ? 'No matches'
                : matches == 1
                ? '1 match'
                : '$matches matches',
            style: theme.textTheme.bodySmall?.copyWith(
              color: matches == 0 ? colors.error : colors.outline,
            ),
          ),
        ],
      ),
    );
  }
}
