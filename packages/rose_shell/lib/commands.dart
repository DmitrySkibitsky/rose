import 'package:flutter/widgets.dart';
import 'package:rose_ui/context_menu.dart';

import 'keymap.dart';

/// The commands every app of the family has; an app lists them before its
/// own in its [Keymap].
enum CommonCommand implements CommandSpec {
  closeTab(ShellScope.workspace, [
    KeyCombo(ShortcutKey.f4, control: true),
    KeyCombo(ShortcutKey.w, control: true),
  ], CloseTabIntent()),
  reopenClosedTab(ShellScope.workspace, [
    KeyCombo(ShortcutKey.t, control: true, shift: true),
  ], ReopenClosedTabIntent()),
  nextTab(ShellScope.workspace, [
    KeyCombo(ShortcutKey.arrowRight, alt: true),
    KeyCombo(ShortcutKey.tab, control: true),
  ], NextTabIntent()),
  previousTab(ShellScope.workspace, [
    KeyCombo(ShortcutKey.arrowLeft, alt: true),
    KeyCombo(ShortcutKey.tab, control: true, shift: true),
  ], PreviousTabIntent()),
  openSettings(ShellScope.workspace, [
    KeyCombo(ShortcutKey.s, control: true, alt: true),
  ], OpenSettingsIntent()),
  zoomIn(ShellScope.workspace, [
    KeyCombo(ShortcutKey.equal, control: true),
    KeyCombo(ShortcutKey.equal, control: true, shift: true),
    KeyCombo(ShortcutKey.numpadAdd, control: true),
  ], ZoomIntent(1)),
  zoomOut(ShellScope.workspace, [
    KeyCombo(ShortcutKey.minus, control: true),
    KeyCombo(ShortcutKey.numpadSubtract, control: true),
  ], ZoomIntent(-1)),
  zoomReset(ShellScope.workspace, [
    KeyCombo(ShortcutKey.digit0, control: true),
  ], ZoomIntent(0)),
  showContextMenu(ShellScope.workspace, [
    KeyCombo(ShortcutKey.f10, shift: true),
    KeyCombo(ShortcutKey.contextMenu),
  ], ShowContextMenuIntent());

  const CommonCommand(this.scope, this.defaults, this.intent);

  @override
  final CommandScope scope;
  @override
  final List<KeyCombo> defaults;
  @override
  final Intent intent;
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

class OpenSettingsIntent extends Intent {
  const OpenSettingsIntent();
}

/// Makes the whole interface larger (`+1`), smaller (`-1`) or resets it
/// (`0`).
class ZoomIntent extends Intent {
  const ZoomIntent(this.direction);

  final int direction;
}
