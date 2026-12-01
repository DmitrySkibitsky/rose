import '../l10n/l10n.dart';
import '../state/keymap.dart';

extension ShortcutTooltips on AppLocalizations {
  /// [action] followed by [combo], for a tooltip; [action] alone for a
  /// command without a shortcut.
  String withShortcut(String action, KeyCombo? combo) =>
      combo == null ? action : actionWithShortcut(action, combo.label);
}
