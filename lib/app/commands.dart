import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// User commands. Widgets bind them to behaviour with [Actions]; the keys
/// come from [defaultShortcuts], so one command serves the keyboard, the
/// buttons and, later, a command palette or user-defined key maps.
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

/// Makes the whole interface larger (`+1`), smaller (`-1`) or resets it
/// (`0`).
class ZoomIntent extends Intent {
  const ZoomIntent(this.direction);

  final int direction;
}

const defaultShortcuts = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.keyO, control: true): OpenFileIntent(),
  SingleActivator(LogicalKeyboardKey.keyT, control: true): NewConsoleIntent(),
  SingleActivator(LogicalKeyboardKey.f4, control: true): CloseTabIntent(),
  SingleActivator(LogicalKeyboardKey.keyW, control: true): CloseTabIntent(),
  SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): NextTabIntent(),
  SingleActivator(LogicalKeyboardKey.tab, control: true): NextTabIntent(),
  SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): PreviousTabIntent(),
  SingleActivator(LogicalKeyboardKey.tab, control: true, shift: true):
      PreviousTabIntent(),
  SingleActivator(LogicalKeyboardKey.enter, control: true): RunQueryIntent(),
  SingleActivator(LogicalKeyboardKey.enter, control: true, shift: true):
      RunScriptIntent(),
  SingleActivator(LogicalKeyboardKey.f2, control: true): StopQueryIntent(),
  SingleActivator(LogicalKeyboardKey.keyH, control: true): OpenHistoryIntent(),
  SingleActivator(LogicalKeyboardKey.f5, control: true): RefreshSchemaIntent(),
  SingleActivator(LogicalKeyboardKey.keyS, control: true, alt: true):
      OpenSettingsIntent(),
  SingleActivator(LogicalKeyboardKey.equal, control: true): ZoomIntent(1),
  SingleActivator(LogicalKeyboardKey.equal, control: true, shift: true):
      ZoomIntent(1),
  SingleActivator(LogicalKeyboardKey.numpadAdd, control: true): ZoomIntent(1),
  SingleActivator(LogicalKeyboardKey.minus, control: true): ZoomIntent(-1),
  SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true): ZoomIntent(
    -1,
  ),
  SingleActivator(LogicalKeyboardKey.digit0, control: true): ZoomIntent(0),
};
