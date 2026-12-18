import 'package:flutter/widgets.dart';
import 'package:rose_shell/rose_shell.dart';

import '../grid/grid_intents.dart';

export 'package:rose_shell/rose_shell.dart'
    show
        CloseTabIntent,
        CommandScope,
        CommandSpec,
        CommonCommand,
        KeyCombo,
        KeyModifier,
        Keymap,
        ModifierTwice,
        NextBlockIntent,
        NextTabIntent,
        OpenSettingsIntent,
        PlatformDefaults,
        PreviousBlockIntent,
        PreviousTabIntent,
        ReopenClosedTabIntent,
        ShellScope,
        Shortcut,
        ShortcutKey,
        ZoomIntent;

/// Rosebase's scopes besides [ShellScope.workspace].
enum DbScope() implements CommandScope {
  /// In a table tab whose rows can be edited; there they win over the
  /// workspace's.
  tableEditing,

  /// In a grid of rows, where it has the keyboard.
  grid,
}

/// Rosebase's own commands.
enum DbCommand(
  @override final CommandScope scope,
  @override final List<Shortcut> defaults,
  @override final Intent intent, {
  @override final List<Shortcut>? macDefaults,
}) implements CommandSpec {
  globalSearch(ShellScope.workspace, [
    KeyCombo(.k, control: true),
    ModifierTwice(.shift),
  ], GlobalSearchIntent()),
  openFile(ShellScope.workspace, [
    KeyCombo(.o, control: true),
  ], OpenFileIntent()),
  newConsole(ShellScope.workspace, [
    KeyCombo(.t, control: true),
  ], NewConsoleIntent()),
  saveFile(ShellScope.workspace, [
    KeyCombo(.s, control: true),
  ], SaveFileIntent()),
  saveFileAs(ShellScope.workspace, [
    KeyCombo(.s, control: true, shift: true),
  ], SaveFileAsIntent()),
  runQuery(ShellScope.workspace, [
    KeyCombo(.enter, control: true),
  ], RunQueryIntent()),
  runScript(ShellScope.workspace, [
    KeyCombo(.enter, control: true, shift: true),
  ], RunScriptIntent()),
  stopQuery(ShellScope.workspace, [
    KeyCombo(.f2, control: true),
  ], StopQueryIntent()),
  openHistory(
    ShellScope.workspace,
    [KeyCombo(.h, control: true)],
    OpenHistoryIntent(),
    macDefaults: [KeyCombo(.h, shift: true, meta: true)],
  ),
  formatSql(ShellScope.workspace, [
    KeyCombo(.l, control: true, alt: true),
  ], FormatSqlIntent()),
  compactSql(ShellScope.workspace, [
    KeyCombo(.l, control: true, alt: true, shift: true),
  ], CompactSqlIntent()),
  explainPlan(ShellScope.workspace, [
    KeyCombo(.e, control: true),
  ], ExplainPlanIntent()),
  toggleOutput(ShellScope.workspace, [
    KeyCombo(.j, control: true),
  ], ToggleOutputIntent()),
  toggleSoftWrap(ShellScope.workspace, [
    KeyCombo(.z, alt: true),
  ], ToggleSoftWrapIntent()),
  refreshSchema(
    ShellScope.workspace,
    [KeyCombo(.f5, control: true)],
    RefreshSchemaIntent(),
    macDefaults: [KeyCombo(.r, meta: true)],
  ),
  goToExplorer(ShellScope.workspace, [
    KeyCombo(.digit1, control: true, alt: true),
  ], GoToBlockIntent(.explorer)),
  goToTabs(ShellScope.workspace, [
    KeyCombo(.digit2, control: true, alt: true),
  ], GoToBlockIntent(.tabs)),
  goToToolbar(ShellScope.workspace, [
    KeyCombo(.digit3, control: true, alt: true),
  ], GoToBlockIntent(.toolbar)),
  goToEditor(ShellScope.workspace, [
    KeyCombo(.digit4, control: true, alt: true),
  ], GoToBlockIntent(.editor)),
  goToGrid(ShellScope.workspace, [
    KeyCombo(.digit5, control: true, alt: true),
  ], GoToBlockIntent(.grid)),
  addRow(
    DbScope.tableEditing,
    [KeyCombo(.insert, alt: true)],
    AddRowIntent(),
    macDefaults: [KeyCombo(.n, meta: true)],
  ),
  deleteRows(DbScope.tableEditing, [
    KeyCombo(.y, control: true),
  ], DeleteRowsIntent()),
  setNull(DbScope.tableEditing, [
    KeyCombo(.n, control: true, alt: true),
  ], SetNullIntent()),
  revertChanges(DbScope.tableEditing, [
    KeyCombo(.z, control: true, alt: true),
  ], RevertChangesIntent()),
  selectAllCells(DbScope.grid, [
    KeyCombo(.a, control: true),
  ], SelectAllTextIntent(.keyboard)),
  copyCells(
    DbScope.grid,
    [KeyCombo(.c, control: true), KeyCombo(.insert, control: true)],
    CopySelectionTextIntent.copy,
    macDefaults: [KeyCombo(.c, meta: true)],
  ),
  editCell(DbScope.grid, [KeyCombo(ShortcutKey.f2)], EditCellIntent()),
}

/// Every command of rosebase, in the order the keymap settings list them;
/// a test checks that it holds every value of both enums once.
const rosebaseCommands = <CommandSpec>[
  DbCommand.globalSearch,
  DbCommand.openFile,
  DbCommand.newConsole,
  DbCommand.saveFile,
  DbCommand.saveFileAs,
  CommonCommand.closeTab,
  CommonCommand.reopenClosedTab,
  CommonCommand.nextTab,
  CommonCommand.previousTab,
  DbCommand.runQuery,
  DbCommand.runScript,
  DbCommand.stopQuery,
  DbCommand.openHistory,
  DbCommand.refreshSchema,
  DbCommand.formatSql,
  DbCommand.compactSql,
  DbCommand.explainPlan,
  DbCommand.toggleOutput,
  DbCommand.toggleSoftWrap,
  CommonCommand.openSettings,
  CommonCommand.nextBlock,
  CommonCommand.previousBlock,
  DbCommand.goToExplorer,
  DbCommand.goToTabs,
  DbCommand.goToToolbar,
  DbCommand.goToEditor,
  DbCommand.goToGrid,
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

class const OpenFileIntent() extends Intent;

/// Opens the search over data sources, tables, columns, tabs and settings.
class const GlobalSearchIntent() extends Intent;

/// A new console on the data source of the current tab.
class const NewConsoleIntent() extends Intent;

/// Lays out the console's selection, or its whole text, for reading.
class const FormatSqlIntent() extends Intent;

/// Puts each statement of the console's selection, or of its whole text,
/// on one line.
class const CompactSqlIntent() extends Intent;

/// Shows how the database would run the statement at the console's caret.
class const ExplainPlanIntent() extends Intent;

/// Hides the output under a console's editor, or shows it again.
class const ToggleOutputIntent() extends Intent;

/// Wraps the SQL editor's long lines, or stops wrapping them.
class const ToggleSoftWrapIntent() extends Intent;

/// Saves the console's text to its SQL file, or asks for one.
class const SaveFileIntent() extends Intent;

/// Saves the console's text to a SQL file the user picks.
class const SaveFileAsIntent() extends Intent;

/// Runs the console's SQL, or reloads a table tab.
class const RunQueryIntent() extends Intent;

/// Runs every statement in the console.
class const RunScriptIntent() extends Intent;

/// Adds a row to the table being edited.
class const AddRowIntent() extends Intent;

/// Marks the selected rows for deletion, or restores them.
class const DeleteRowsIntent() extends Intent;

/// Sets the selected cells to NULL.
class const SetNullIntent() extends Intent;

/// Drops the pending changes of the table being edited.
class const RevertChangesIntent() extends Intent;

/// Shows the console's query history.
class const OpenHistoryIntent() extends Intent;

class const StopQueryIntent() extends Intent;

/// Reloads the schema tree of the current tab's data source.
class const RefreshSchemaIntent() extends Intent;

/// The blocks of the workspace that a command gives the keyboard to
/// (`docs/architecture/004-interface.md#moving-without-a-mouse`).
enum WorkspaceBlock() {
  /// The database tree.
  explorer,

  /// The tab row or column.
  tabs,

  /// The buttons over a tab's content.
  toolbar,

  /// A console's SQL editor, or a table's filter.
  editor,

  /// A grid of rows.
  grid,
}

/// Gives the keyboard to [block], showing it first when it is hidden.
class const GoToBlockIntent(final WorkspaceBlock block) extends Intent;
