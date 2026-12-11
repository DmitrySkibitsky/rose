import 'package:flutter/widgets.dart';
import 'package:rose_ui/rose_ui.dart';

import 'keymap.dart';

/// The commands every app of the family has; an app lists them before its
/// own in its [Keymap].
enum CommonCommand(
  @override final CommandScope scope,
  @override final List<Shortcut> defaults,
  @override final Intent intent, {
  @override final List<Shortcut>? macDefaults,
}) implements CommandSpec {
  closeTab(
    ShellScope.workspace,
    [KeyCombo(.f4, control: true), KeyCombo(.w, control: true)],
    CloseTabIntent(),
    macDefaults: [KeyCombo(.w, meta: true)],
  ),
  reopenClosedTab(ShellScope.workspace, [
    KeyCombo(.t, control: true, shift: true),
  ], ReopenClosedTabIntent()),
  nextTab(
    ShellScope.workspace,
    [KeyCombo(.arrowRight, alt: true), KeyCombo(.tab, control: true)],
    NextTabIntent(),
    macDefaults: [
      KeyCombo(.bracketRight, shift: true, meta: true),
      KeyCombo(.tab, control: true),
    ],
  ),
  previousTab(
    ShellScope.workspace,
    [
      KeyCombo(.arrowLeft, alt: true),
      KeyCombo(.tab, control: true, shift: true),
    ],
    PreviousTabIntent(),
    macDefaults: [
      KeyCombo(.bracketLeft, shift: true, meta: true),
      KeyCombo(.tab, control: true, shift: true),
    ],
  ),
  openSettings(
    ShellScope.workspace,
    [KeyCombo(.s, control: true, alt: true)],
    OpenSettingsIntent(),
    macDefaults: [KeyCombo(.comma, meta: true)],
  ),
  zoomIn(ShellScope.workspace, [
    KeyCombo(.equal, control: true),
    KeyCombo(.equal, control: true, shift: true),
    KeyCombo(.numpadAdd, control: true),
  ], ZoomIntent(1)),
  zoomOut(ShellScope.workspace, [
    KeyCombo(.minus, control: true),
    KeyCombo(.numpadSubtract, control: true),
  ], ZoomIntent(-1)),
  zoomReset(ShellScope.workspace, [
    KeyCombo(.digit0, control: true),
  ], ZoomIntent(0)),
  showContextMenu(ShellScope.workspace, [
    KeyCombo(.f10, shift: true),
    KeyCombo(.contextMenu),
  ], ShowContextMenuIntent()),
  nextBlock(ShellScope.workspace, [KeyCombo(.f6)], NextBlockIntent()),
  previousBlock(ShellScope.workspace, [
    KeyCombo(.f6, shift: true),
  ], PreviousBlockIntent()),
}

class const CloseTabIntent() extends Intent;

class const ReopenClosedTabIntent() extends Intent;

class const NextTabIntent() extends Intent;

class const PreviousTabIntent() extends Intent;

class const OpenSettingsIntent() extends Intent;

/// Gives the keyboard to the next block of the window (`FocusBlocks`).
class const NextBlockIntent() extends Intent;

/// Gives the keyboard to the previous block of the window.
class const PreviousBlockIntent() extends Intent;

/// Makes the whole interface larger (`+1`), smaller (`-1`) or resets it
/// (`0`).
class const ZoomIntent(final int direction) extends Intent;
