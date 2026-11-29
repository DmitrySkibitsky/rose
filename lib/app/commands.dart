import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';

/// User commands. Widgets bind them to behaviour with [Actions]; the keys
/// come from the [Keymap] through [shortcutsOf], so one command serves the
/// keyboard, the buttons and, later, a command palette.
class OpenFileIntent extends Intent {
  const OpenFileIntent();
}

/// A new console on the data source of the current tab.
class NewConsoleIntent extends Intent {
  const NewConsoleIntent();
}

class CloseTabIntent extends Intent {
  const CloseTabIntent();
}

class ReopenClosedTabIntent extends Intent {
  const ReopenClosedTabIntent();
}

class NextTabIntent extends Intent {
  const NextTabIntent();
}

class PreviousTabIntent extends Intent {
  const PreviousTabIntent();
}

/// Runs the console's SQL, or reloads a table tab.
class RunQueryIntent extends Intent {
  const RunQueryIntent();
}

/// Runs every statement in the console.
class RunScriptIntent extends Intent {
  const RunScriptIntent();
}

/// Adds a row to the table being edited.
class AddRowIntent extends Intent {
  const AddRowIntent();
}

/// Marks the selected rows for deletion, or restores them.
class DeleteRowsIntent extends Intent {
  const DeleteRowsIntent();
}

/// Sets the selected cells to NULL.
class SetNullIntent extends Intent {
  const SetNullIntent();
}

/// Drops the pending changes of the table being edited.
class RevertChangesIntent extends Intent {
  const RevertChangesIntent();
}

/// Shows the console's query history.
class OpenHistoryIntent extends Intent {
  const OpenHistoryIntent();
}

class StopQueryIntent extends Intent {
  const StopQueryIntent();
}

/// Reloads the schema tree of the current tab's data source.
class RefreshSchemaIntent extends Intent {
  const RefreshSchemaIntent();
}

class OpenSettingsIntent extends Intent {
  const OpenSettingsIntent();
}

/// Hides [pane], or shows it again.
class TogglePaneIntent extends Intent {
  const TogglePaneIntent(this.pane);

  final Pane pane;
}

/// Makes the whole interface larger (`+1`), smaller (`-1`) or resets it
/// (`0`).
class ZoomIntent extends Intent {
  const ZoomIntent(this.direction);

  final int direction;
}

/// The intent [command] invokes.
Intent intentOf(Command command) => switch (command) {
  Command.openFile => const OpenFileIntent(),
  Command.newConsole => const NewConsoleIntent(),
  Command.closeTab => const CloseTabIntent(),
  Command.reopenClosedTab => const ReopenClosedTabIntent(),
  Command.nextTab => const NextTabIntent(),
  Command.previousTab => const PreviousTabIntent(),
  Command.runQuery => const RunQueryIntent(),
  Command.runScript => const RunScriptIntent(),
  Command.stopQuery => const StopQueryIntent(),
  Command.openHistory => const OpenHistoryIntent(),
  Command.refreshSchema => const RefreshSchemaIntent(),
  Command.openSettings => const OpenSettingsIntent(),
  Command.toggleExplorer => const TogglePaneIntent(Pane.explorer),
  Command.toggleTabColumn => const TogglePaneIntent(Pane.tabColumn),
  Command.zoomIn => const ZoomIntent(1),
  Command.zoomOut => const ZoomIntent(-1),
  Command.zoomReset => const ZoomIntent(0),
  Command.addRow => const AddRowIntent(),
  Command.deleteRows => const DeleteRowsIntent(),
  Command.setNull => const SetNullIntent(),
  Command.revertChanges => const RevertChangesIntent(),
};

/// The [Shortcuts] of the commands in [scope]. The SQL editor gives way to
/// the workspace's; a table tab's are not taken from it (its own Ctrl+Y
/// stays).
Map<ShortcutActivator, Intent> shortcutsOf(Keymap keymap, CommandScope scope) =>
    {
      for (final command in Command.values)
        if (command.scope == scope)
          for (final combo in keymap.of(command)) combo: intentOf(command),
    };

extension ShortcutTooltips on AppLocalizations {
  /// [action] followed by [combo], for a tooltip; [action] alone for a
  /// command without a shortcut.
  String withShortcut(String action, KeyCombo? combo) =>
      combo == null ? action : actionWithShortcut(action, combo.label);
}
