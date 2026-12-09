import 'package:flutter/widgets.dart';
import 'package:rose_shell/commands.dart';
import 'package:rose_shell/keymap.dart';

import '../grid/grid_intents.dart';
import 'pane_sizes.dart';

export 'package:rose_shell/commands.dart';
export 'package:rose_shell/keymap.dart';

/// Rosebase's scopes besides [ShellScope.workspace].
enum DbScope implements CommandScope {
  /// In a table tab whose rows can be edited; there they win over the
  /// workspace's.
  tableEditing,

  /// In a grid of rows, where it has the keyboard.
  grid,
}

/// Rosebase's own commands.
enum DbCommand implements CommandSpec {
  openFile(ShellScope.workspace, [
    KeyCombo(ShortcutKey.o, control: true),
  ], OpenFileIntent()),
  newConsole(ShellScope.workspace, [
    KeyCombo(ShortcutKey.t, control: true),
  ], NewConsoleIntent()),
  runQuery(ShellScope.workspace, [
    KeyCombo(ShortcutKey.enter, control: true),
  ], RunQueryIntent()),
  runScript(ShellScope.workspace, [
    KeyCombo(ShortcutKey.enter, control: true, shift: true),
  ], RunScriptIntent()),
  stopQuery(ShellScope.workspace, [
    KeyCombo(ShortcutKey.f2, control: true),
  ], StopQueryIntent()),
  openHistory(ShellScope.workspace, [
    KeyCombo(ShortcutKey.h, control: true),
  ], OpenHistoryIntent()),
  refreshSchema(ShellScope.workspace, [
    KeyCombo(ShortcutKey.f5, control: true),
  ], RefreshSchemaIntent()),
  toggleExplorer(ShellScope.workspace, [
    KeyCombo(ShortcutKey.digit1, alt: true),
  ], TogglePaneIntent(Pane.explorer)),
  toggleTabColumn(ShellScope.workspace, [
    KeyCombo(ShortcutKey.digit2, alt: true),
  ], TogglePaneIntent(Pane.tabColumn)),
  addRow(DbScope.tableEditing, [
    KeyCombo(ShortcutKey.insert, alt: true),
  ], AddRowIntent()),
  deleteRows(DbScope.tableEditing, [
    KeyCombo(ShortcutKey.y, control: true),
  ], DeleteRowsIntent()),
  setNull(DbScope.tableEditing, [
    KeyCombo(ShortcutKey.n, control: true, alt: true),
  ], SetNullIntent()),
  revertChanges(DbScope.tableEditing, [
    KeyCombo(ShortcutKey.z, control: true, alt: true),
  ], RevertChangesIntent()),
  selectAllCells(DbScope.grid, [
    KeyCombo(ShortcutKey.a, control: true),
  ], SelectAllTextIntent(SelectionChangedCause.keyboard)),
  copyCells(DbScope.grid, [
    KeyCombo(ShortcutKey.c, control: true),
    KeyCombo(ShortcutKey.insert, control: true),
  ], CopySelectionTextIntent.copy),
  editCell(DbScope.grid, [KeyCombo(ShortcutKey.f2)], EditCellIntent());

  const DbCommand(this.scope, this.defaults, this.intent);

  @override
  final CommandScope scope;
  @override
  final List<KeyCombo> defaults;
  @override
  final Intent intent;
}

/// Every command of rosebase, in the order the keymap settings list them;
/// a test checks that it holds every value of both enums once.
const rosebaseCommands = <CommandSpec>[
  DbCommand.openFile,
  DbCommand.newConsole,
  CommonCommand.closeTab,
  CommonCommand.reopenClosedTab,
  CommonCommand.nextTab,
  CommonCommand.previousTab,
  DbCommand.runQuery,
  DbCommand.runScript,
  DbCommand.stopQuery,
  DbCommand.openHistory,
  DbCommand.refreshSchema,
  CommonCommand.openSettings,
  DbCommand.toggleExplorer,
  DbCommand.toggleTabColumn,
  CommonCommand.zoomIn,
  CommonCommand.zoomOut,
  CommonCommand.zoomReset,
  CommonCommand.showContextMenu,
  DbCommand.addRow,
  DbCommand.deleteRows,
  DbCommand.setNull,
  DbCommand.revertChanges,
  DbCommand.selectAllCells,
  DbCommand.copyCells,
  DbCommand.editCell,
];

/// Rosebase's shortcuts before the user changes any.
const defaultKeymap = Keymap(rosebaseCommands);

class OpenFileIntent extends Intent {
  const OpenFileIntent();
}

/// A new console on the data source of the current tab.
class NewConsoleIntent extends Intent {
  const NewConsoleIntent();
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

/// Hides [pane], or shows it again.
class TogglePaneIntent extends Intent {
  const TogglePaneIntent(this.pane);

  final Pane pane;
}
