// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Appearance';

  @override
  String get settingsCategoryTabs => 'Tabs';

  @override
  String get settingsCategoryDataViews => 'Data views';

  @override
  String get settingsCategoryEditor => 'SQL editor';

  @override
  String get systemDefault => 'System default';

  @override
  String get settingLanguageTitle => 'Language';

  @override
  String get settingLanguageDescription =>
      'The language of the interface. System default follows the desktop\'s language.';

  @override
  String get settingLanguageKeywords =>
      'locale, translation, localization, interface language';

  @override
  String get settingThemeTitle => 'Theme';

  @override
  String get settingThemeDescription =>
      'Light or dark colours, or whichever the system uses.';

  @override
  String get settingThemeKeywords => 'color, colour, dark mode, night, scheme';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get settingLightSchemeTitle => 'Light colour scheme';

  @override
  String get settingLightSchemeDescription =>
      'Colours of the interface, the data grid and the SQL editor in the light theme.';

  @override
  String get settingDarkSchemeTitle => 'Dark colour scheme';

  @override
  String get settingDarkSchemeDescription =>
      'Colours of the interface, the data grid and the SQL editor in the dark theme.';

  @override
  String get settingSchemeKeywords =>
      'color, colour, palette, syntax, highlighting';

  @override
  String get settingHighContrastTitle => 'High contrast';

  @override
  String get settingHighContrastDescription =>
      'Raises the contrast of text, lines and syntax colours in either colour scheme.';

  @override
  String get settingHighContrastKeywords =>
      'contrast, accessibility, a11y, readability, color, colour';

  @override
  String get settingInterfaceFontTitle => 'Interface font';

  @override
  String get settingInterfaceFontDescription =>
      'Panels, tabs, menus and dialogs. By default Inter, which comes with the app.';

  @override
  String get settingFontKeywords => 'typeface, family, text';

  @override
  String get settingInterfaceFontSizeTitle => 'Interface font size';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Panels, tabs, menus and dialogs, from $min to $max; tables and the SQL editor have their own.';
  }

  @override
  String get settingFontSizeKeywords =>
      'text, typeface, points, bigger, smaller';

  @override
  String get settingInterfaceScaleTitle => 'Interface scale';

  @override
  String get settingInterfaceScaleDescription =>
      'The size of the whole interface.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'The size of the whole interface. $zoomIn and $zoomOut zoom, $reset resets.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'zoom, magnify, dpi, bigger, smaller';

  @override
  String get settingTabPlacementTitle => 'Tab placement';

  @override
  String get settingTabPlacementDescription =>
      'A row of tabs over the open tab, or a resizable column on the right.';

  @override
  String get settingTabPlacementKeywords =>
      'position, layout, side, vertical, horizontal';

  @override
  String get tabPlacementTop => 'Top';

  @override
  String get tabPlacementRight => 'Right';

  @override
  String get settingGridFontTitle => 'Font';

  @override
  String get settingGridFontDescription =>
      'Text in the data grid. By default JetBrains Mono, which comes with the app.';

  @override
  String get settingGridFontKeywords => 'grid, table';

  @override
  String get settingGridFontSizeTitle => 'Font size';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Text in the data grid, from $min to $max; the SQL editor uses one point more.';
  }

  @override
  String get settingRowHeightTitle => 'Row height';

  @override
  String get settingRowHeightDescription =>
      'The height of a data grid row, in logical pixels; never less than the font size needs.';

  @override
  String get settingRowHeightKeywords => 'line, spacing, density, compact';

  @override
  String get settingPageSizeTitle => 'Page size';

  @override
  String get settingPageSizeDescription =>
      'Rows a query fetches before it pauses; a table tab can pick its own.';

  @override
  String get settingPageSizeKeywords =>
      'limit, fetch, pagination, paging, results';

  @override
  String get pageSizeAll => 'All';

  @override
  String get settingEditorFontTitle => 'Font';

  @override
  String get settingEditorFontDescription =>
      'The SQL editor and SQL elsewhere: filters, DDL, values. By default JetBrains Mono, which comes with the app.';

  @override
  String get settingEditorFontKeywords => 'console, code, monospace';

  @override
  String get settingSoftWrapTitle => 'Wrap long lines';

  @override
  String get settingSoftWrapDescription =>
      'A line too long for the SQL editor goes on below; off, the editor scrolls sideways and keeps its scrollbar exact in long scripts.';

  @override
  String get settingSoftWrapKeywords =>
      'wrap, soft wrap, word wrap, long lines';

  @override
  String get settingInlineHintsTitle => 'Show names in statements';

  @override
  String get settingInlineHintsDescription =>
      'Shows the column a value goes into before it, and the parameter a literal is passed for, in the SQL editor.';

  @override
  String get settingInlineHintsKeywords =>
      'hints, inlay hints, parameter names, column names, insert';

  @override
  String settingsNoMatch(String query) {
    return 'No settings match \"$query\"';
  }

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String get clearSearchTooltip => 'Clear (Esc)';

  @override
  String get fontSearchHint => 'Search fonts';

  @override
  String get fontListFailed => 'Could not list the installed fonts.';

  @override
  String get fontNoMatch => 'No fonts match.';

  @override
  String get tabSearchHint => 'Search tabs';

  @override
  String get noTabsHint =>
      'Double-click a data source to open a console, or a table to see its data';

  @override
  String get settingsButtonTooltip => 'Settings';

  @override
  String get hideSettingsCategoriesTooltip => 'Hide the categories';

  @override
  String get showSettingsCategoriesTooltip => 'Show the categories';

  @override
  String get allTabsTooltip => 'All tabs';

  @override
  String get noMatchingTabs => 'No matching tabs';

  @override
  String get closeTabTooltip => 'Close';

  @override
  String get fileTypeAll => 'All files';

  @override
  String get fileTypeSqlite => 'SQLite databases';

  @override
  String get fileTypeAccess => 'Microsoft Access databases';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite needs the folder of this file, and Flatpak does not let Rosebase open it. Allow the folder in a terminal and start Rosebase again: flatpak override --user --filesystem=<folder> dev.rosebase.rosebase';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get copy => 'Copy';

  @override
  String get editorCut => 'Cut';

  @override
  String get editorPaste => 'Paste';

  @override
  String get editorUndo => 'Undo';

  @override
  String get editorRedo => 'Redo';

  @override
  String get save => 'Save';

  @override
  String get search => 'Search';

  @override
  String get renameDataSourceTitle => 'Rename data source';

  @override
  String get rename => 'Rename';

  @override
  String get addDataSourceTooltip => 'Add a data source';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver file…';
  }

  @override
  String get openSqliteFile => 'Open a database file…';

  @override
  String get treeSearchHint => 'Search database';

  @override
  String get treeNoTables => 'No tables';

  @override
  String get treeTables => 'tables';

  @override
  String get treeViews => 'views';

  @override
  String get treeRoutines => 'routines';

  @override
  String get treeIndexes => 'indexes';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'unique';

  @override
  String get loading => 'Loading…';

  @override
  String get chooseSchemasTooltip => 'Choose the schemas to show';

  @override
  String get chooseDatabasesTooltip => 'Choose the databases to show';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown of $all';
  }

  @override
  String get actionOpenConsole => 'Open console';

  @override
  String get actionRefresh => 'Refresh';

  @override
  String get actionEdit => 'Edit…';

  @override
  String get actionRename => 'Rename…';

  @override
  String get actionRemove => 'Remove';

  @override
  String get actionOpenData => 'Open data';

  @override
  String get shownSchemas => 'Shown schemas';

  @override
  String get allSchemas => 'All schemas';

  @override
  String get shownDatabases => 'Shown databases';

  @override
  String get allDatabases => 'All databases';

  @override
  String fillIn(String fields) {
    return 'Fill in: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Connected · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Could not save the password in the keyring: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Edit $driver source';
  }

  @override
  String newSourceTitle(String driver) {
    return 'New $driver source';
  }

  @override
  String get fieldName => 'Name';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldDatabase => 'Database';

  @override
  String get fieldUser => 'User';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldDefaultSchema => 'Default schema';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'none: name tables with their database';

  @override
  String get passwordUnchangedHint => 'unchanged';

  @override
  String get passwordInKeyring =>
      'The password is kept in the desktop keyring.';

  @override
  String get testConnection => 'Test connection';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Copied the first $size cells of $rows rows: the selection is larger than the copy limit';
  }

  @override
  String copiedCells(String size) {
    return 'Copied $size cells';
  }

  @override
  String get connecting => 'Connecting…';

  @override
  String cannotOpen(String name, String error) {
    return 'Cannot open $name: $error';
  }

  @override
  String get running => 'Running…';

  @override
  String get noResultSet => 'The query returned no result set';

  @override
  String runQueryHint(String shortcut) {
    return 'Run a query with $shortcut';
  }

  @override
  String get noRows => 'No rows';

  @override
  String get noRowsMatchFilter => 'No rows match the filter';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rows',
      one: 'row',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rows',
      one: 'row',
    );
    return '$rows $_temp0 affected';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Value panel (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'View options';

  @override
  String get viewTranspose => 'Transpose';

  @override
  String errorPosition(int line, int column) {
    return 'line $line, column $column';
  }

  @override
  String get error => 'Error';

  @override
  String errorAt(String position) {
    return 'Error at $position';
  }

  @override
  String cannotCount(String error) {
    return 'Cannot count: $error';
  }

  @override
  String get fileTypeDelimited => 'CSV and TSV files';

  @override
  String cannotRead(String path, String reason) {
    return 'Cannot read $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'a quoted field is not closed';

  @override
  String get csvQuoteInUnquotedField => 'a quote inside an unquoted field';

  @override
  String get csvTextAfterQuotedField => 'text after a quoted field';

  @override
  String fileIsEmpty(String path) {
    return '$path is empty';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'No such columns in $table: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'Row $row has $fields fields, the header $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return 'Added $_temp0: submit them to write them to the table';
  }

  @override
  String get submitBeforeSorting =>
      'Submit or revert the changes to sort the rows';

  @override
  String get zeroRows => '0 rows';

  @override
  String get ofCounting => 'of …';

  @override
  String ofTotal(String total) {
    return 'of $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'of $total+';
  }

  @override
  String get changesNotWritten => 'The changes were not written';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'First page';

  @override
  String get previousPage => 'Previous page';

  @override
  String get nextPage => 'Next page';

  @override
  String get lastPage => 'Last page';

  @override
  String get pageSize => 'Page size';

  @override
  String get countRows => 'Count rows';

  @override
  String get reloadTooltip => 'Reload';

  @override
  String get autoRefresh => 'Auto-refresh';

  @override
  String autoRefreshEvery(String interval) {
    return 'Auto-refresh every $interval';
  }

  @override
  String get autoRefreshOff => 'Off';

  @override
  String everyInterval(String interval) {
    return 'Every $interval';
  }

  @override
  String get stopTooltip => 'Stop';

  @override
  String get addRowTooltip => 'Add row';

  @override
  String get deleteRowsTooltip => 'Delete or restore the selected rows';

  @override
  String get revertTooltip => 'Revert the changes';

  @override
  String get previewChangesTooltip => 'Preview the changes';

  @override
  String get tablePanelChanges => 'Changes';

  @override
  String queryConsoleTitle(String table) {
    return '$table console';
  }

  @override
  String get toConsole => 'To console';

  @override
  String get toConsoleTooltip =>
      'Adds the query at the end of the table\'s console';

  @override
  String get submitTooltip => 'Submit';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Manual';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip => 'Import rows from a CSV or TSV file';

  @override
  String get blockedDefinitionLoading => 'Reading the table definition…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Cannot read the table definition: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'The table has no primary key and no column to find a row by, so editing is off.';

  @override
  String get rowsFoundByValues =>
      'The table has no primary key: a row is found by all its values. A change that matches several identical rows is refused.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'The result lacks the key column $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nchanged $changed rows instead of one, so nothing was written. The row may have changed since it was read: reload and try again.';
  }

  @override
  String get refusedNotConnected => 'Not connected';

  @override
  String get refusedQueryRunning => 'A query is running';

  @override
  String get runStatementTooltip => 'Run the statement at the caret';

  @override
  String get runAllTooltip => 'Run all statements';

  @override
  String get historyTooltip => 'Query history';

  @override
  String get historyEmpty => 'No queries run on this data source yet';

  @override
  String get historyEmptyTab => 'No queries run in this tab yet';

  @override
  String get nothingMatches => 'Nothing matches';

  @override
  String get insert => 'Insert';

  @override
  String get valueTitle => 'Value';

  @override
  String get recordTitle => 'Record';

  @override
  String get openInValueTab => 'Open in the Value tab';

  @override
  String get selectCell => 'Select a cell';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · row $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count characters',
      one: '1 character',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'showing the first $count';
  }

  @override
  String get formatJson => 'Format JSON';

  @override
  String get rawValue => 'Raw';

  @override
  String cannotSave(String reason) {
    return 'Cannot save: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Replace $name?';
  }

  @override
  String get overwriteWarning =>
      'The file already exists. Its content will be lost.';

  @override
  String get actionReplace => 'Replace';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return 'Saved $_temp0 to $path';
  }

  @override
  String get export => 'Export';

  @override
  String get exportSqlInserts => 'SQL INSERT statements';

  @override
  String get pickerToggleTooltip => 'Show or hide the picker (Alt+Down)';

  @override
  String get pickerNow => 'Now';

  @override
  String get pickerToday => 'Today';

  @override
  String get pickerCloseTooltip => 'Close the picker and type the value (Esc)';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get previousYear => 'Previous year';

  @override
  String get nextYear => 'Next year';

  @override
  String get earlierYears => 'Earlier years';

  @override
  String get laterYears => 'Later years';

  @override
  String get chooseMonth => 'Choose a month';

  @override
  String get chooseYear => 'Choose a year';

  @override
  String get settingsTabTitle => 'Settings';

  @override
  String get keyringDismissed => 'the keyring prompt was dismissed';

  @override
  String get defaultSchemaTag => 'default';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Keymap';

  @override
  String get keymapKeywords =>
      'shortcut, keyboard shortcut, hotkey, key binding, keys';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Run a query with the ▶ button';

  @override
  String get noShortcut => 'No shortcut';

  @override
  String get addShortcutTooltip => 'Add a shortcut';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Remove $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Restore the default shortcuts';

  @override
  String get pressShortcut => 'Press a shortcut…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut needs $control, $alt or $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut is already bound to “$command”.';
  }

  @override
  String get reassignShortcut => 'Reassign';

  @override
  String get findByShortcutTooltip => 'Find an action by its shortcut';

  @override
  String shortcutNotBound(String shortcut) {
    return 'No action is bound to $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Open file';

  @override
  String get commandOpenFileDescription =>
      'Asks for a database file to add as a data source, or a SQL file to edit in a console.';

  @override
  String get commandGlobalSearchTitle => 'Search everywhere';

  @override
  String get commandGlobalSearchDescription =>
      'Finds data sources, the tables and columns already read, open tabs and settings.';

  @override
  String get commandNewConsoleTitle => 'New console';

  @override
  String get commandNewConsoleDescription =>
      'Opens a console on the data source of the current tab.';

  @override
  String get commandSaveFileTitle => 'Save';

  @override
  String get commandSaveFileDescription =>
      'Saves the console\'s text to its SQL file, or asks where to save it.';

  @override
  String get commandSaveFileAsTitle => 'Save as';

  @override
  String get commandSaveFileAsDescription =>
      'Saves the console\'s text to a new SQL file, which the console edits from then on.';

  @override
  String get fileTypeSql => 'SQL files';

  @override
  String get unsavedChanges => 'Unsaved changes';

  @override
  String get closeUnsavedTitle => 'Close without saving?';

  @override
  String get closeUnsavedWarning =>
      'The changes not saved to these files are lost:';

  @override
  String get sqlFileNeedsSource =>
      'Add a data source first: a SQL file opens in a console on one.';

  @override
  String get dropFilesHint => 'Drop a SQL file or a database file to open it';

  @override
  String get commandCloseTabTitle => 'Close tab';

  @override
  String get commandCloseTabDescription => 'Closes the current tab.';

  @override
  String get commandNextTabTitle => 'Next tab';

  @override
  String get commandNextTabDescription => 'Switches to the next tab.';

  @override
  String get commandPreviousTabTitle => 'Previous tab';

  @override
  String get commandPreviousTabDescription => 'Switches to the previous tab.';

  @override
  String get commandRunQueryTitle => 'Run';

  @override
  String get commandRunQueryDescription =>
      'Runs the statement at the caret. In a table tab, submits the pending changes or reloads the rows.';

  @override
  String get commandRunScriptTitle => 'Run all';

  @override
  String get commandRunScriptDescription =>
      'Runs every statement in the console.';

  @override
  String get commandStopQueryTitle => 'Stop';

  @override
  String get commandStopQueryDescription => 'Stops the running query.';

  @override
  String get commandOpenHistoryTitle => 'Query history';

  @override
  String get commandOpenHistoryDescription =>
      'Shows the queries run in the console.';

  @override
  String get commandRefreshSchemaTitle => 'Refresh database tree';

  @override
  String get commandRefreshSchemaDescription =>
      'Reloads the tree of the current tab\'s data source.';

  @override
  String get commandToggleSoftWrapTitle => 'Toggle line wrapping';

  @override
  String get commandToggleSoftWrapDescription =>
      'Wraps the SQL editor\'s long lines, or has it scroll sideways.';

  @override
  String get commandFormatSqlTitle => 'Format SQL';

  @override
  String get commandFormatSqlDescription =>
      'Lays out the selection, or the console\'s whole text, for reading: clauses on lines of their own, lists one item a line.';

  @override
  String get commandCompactSqlTitle => 'Compact SQL';

  @override
  String get commandCompactSqlDescription =>
      'Puts each statement of the selection, or of the console\'s whole text, on one line.';

  @override
  String get commandExplainPlanTitle => 'Explain plan';

  @override
  String get commandExplainPlanDescription =>
      'Shows how the database would run the selection, or the statement at the caret.';

  @override
  String get consoleNoDatabaseWarning =>
      'Unqualified table names won\'t resolve';

  @override
  String get runThisStatement => 'Run this statement';

  @override
  String editorLineColumn(int line, int column) {
    return 'Ln $line, Col $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Statement $index of $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Settings';

  @override
  String get commandOpenSettingsDescription => 'Opens the settings.';

  @override
  String get commandNextBlockTitle => 'Next block';

  @override
  String get commandNextBlockDescription =>
      'Gives the keyboard to the next part of the window: the database tree, the tabs, the toolbar, the editor, the grid.';

  @override
  String get commandPreviousBlockTitle => 'Previous block';

  @override
  String get commandPreviousBlockDescription =>
      'Gives the keyboard to the previous part of the window.';

  @override
  String get commandGoToExplorerTitle => 'Go to the database tree';

  @override
  String get commandGoToExplorerDescription =>
      'Gives the keyboard to the database tree, showing it if it is hidden.';

  @override
  String get commandGoToTabsTitle => 'Go to the tabs';

  @override
  String get commandGoToTabsDescription =>
      'Gives the keyboard to the tab list: arrows switch tabs, typing searches them, Enter goes into the tab.';

  @override
  String get commandGoToToolbarTitle => 'Go to the toolbar';

  @override
  String get commandGoToToolbarDescription =>
      'Gives the keyboard to the first button over the tab\'s content; Tab moves on through the buttons.';

  @override
  String get commandGoToEditorTitle => 'Go to the editor';

  @override
  String get commandGoToEditorDescription =>
      'Gives the keyboard to the console\'s SQL editor, or to a table\'s filter.';

  @override
  String get commandGoToGridTitle => 'Go to the grid';

  @override
  String get commandGoToGridDescription =>
      'Gives the keyboard to the grid of rows.';

  @override
  String get commandZoomInTitle => 'Zoom in';

  @override
  String get commandZoomInDescription => 'Makes the whole interface larger.';

  @override
  String get commandZoomOutTitle => 'Zoom out';

  @override
  String get commandZoomOutDescription => 'Makes the whole interface smaller.';

  @override
  String get commandZoomResetTitle => 'Reset zoom';

  @override
  String get commandZoomResetDescription => 'Shows the interface at 100%.';

  @override
  String get commandShowContextMenuTitle => 'Show context menu';

  @override
  String get commandShowContextMenuDescription =>
      'Opens the menu of the selected item, as a right click on it does.';

  @override
  String get commandAddRowTitle => 'Add row';

  @override
  String get commandAddRowDescription =>
      'Adds a row to the table being edited.';

  @override
  String get commandDeleteRowsTitle => 'Delete rows';

  @override
  String get commandDeleteRowsDescription =>
      'Marks the selected rows for deletion, or restores them.';

  @override
  String get commandSetNullTitle => 'Set NULL';

  @override
  String get commandSetNullDescription => 'Sets the selected cells to NULL.';

  @override
  String get commandRevertChangesTitle => 'Revert changes';

  @override
  String get commandRevertChangesDescription =>
      'Drops the pending changes of the table.';

  @override
  String get commandSelectAllCellsTitle => 'Select all cells';

  @override
  String get commandSelectAllCellsDescription =>
      'Selects every row and column of the grid.';

  @override
  String get commandCopyCellsTitle => 'Copy cells';

  @override
  String get commandCopyCellsDescription =>
      'Copies the selected cells, tab-separated.';

  @override
  String get commandEditCellTitle => 'Edit cell';

  @override
  String get commandEditCellDescription =>
      'Opens the editor on the focused cell.';

  @override
  String get cellMenuCopyAs => 'Copy as';

  @override
  String get cellMenuFilter => 'Filter by value';

  @override
  String get cellMenuRevertValues => 'Revert values';

  @override
  String get cellMenuShowValue => 'Show value';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplicate $count rows',
      one: 'Duplicate row',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count rows',
      one: 'Delete row',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restore $count rows',
      one: 'Restore row',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Go to column';

  @override
  String get columnListSearchHint => 'Search columns';

  @override
  String get columnListPrimaryKey => 'primary key';

  @override
  String get globalSearchHint =>
      'Data sources, tables, columns, tabs, settings';

  @override
  String get globalSearchPrompt => 'Type to search. Tab changes the category.';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Not searched: $sources. Their tables and columns are found once their schemas have been read, for example by opening them in the database tree.';
  }

  @override
  String get searchCategoryAll => 'All';

  @override
  String get searchCategoryDataSources => 'Data sources';

  @override
  String get searchCategoryTables => 'Tables';

  @override
  String get searchCategoryColumns => 'Columns';

  @override
  String get searchCategoryTabs => 'Open tabs';

  @override
  String get searchCategorySettings => 'Settings';

  @override
  String get consoleOutputTab => 'Database Output';

  @override
  String get consoleHistoryTab => 'History';

  @override
  String get historyRunAgain => 'Run again';

  @override
  String get consoleMessagesTab => 'Messages';

  @override
  String get consoleOutputTitle => 'Output';

  @override
  String get consoleMaximizeOutput => 'Maximize the output';

  @override
  String get consoleRestoreOutput => 'Restore the output';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count statements',
      one: '1 statement',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rows',
      one: 'row',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rows',
      one: 'row',
    );
    return 'first $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'error';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'rows changed',
      one: 'row changed',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Error';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Error $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Statement $index, line $line.';
  }

  @override
  String get consoleErrorBefore => 'The statements before it ran.';

  @override
  String consoleGoToLine(int line) {
    return 'Go to line $line';
  }

  @override
  String get consoleCopyError => 'Copy error';

  @override
  String get consoleNoMessages => 'No messages yet';

  @override
  String get consoleHintRun => 'run the statement at the caret';

  @override
  String get consoleHintRunAll => 'run the whole script';

  @override
  String get consoleHintExplain => 'show its plan';

  @override
  String get consoleHintGutterRuns => 'in the gutter runs one statement';

  @override
  String get commandToggleOutputTitle => 'Toggle output';

  @override
  String get commandToggleOutputDescription =>
      'Hides the output under a console\'s editor, or shows it again.';

  @override
  String get consoleCutNote =>
      'The statements after it ran, so only its first page of rows was fetched: run it alone for the rest.';

  @override
  String get consoleHideResults => 'Hide the results';

  @override
  String get consoleShowResults => 'Show the results';

  @override
  String get historyScopeTab => 'This tab';

  @override
  String get historyScopeDataSource => 'Whole data source';

  @override
  String get historyScopeTooltip => 'Which queries to list';

  @override
  String get columnMenuCopyName => 'Copy Column Name';

  @override
  String get columnMenuPin => 'Pin Column';

  @override
  String get columnMenuUnpin => 'Unpin Column';

  @override
  String get columnMenuPinUpTo => 'Pin Columns Up to Here';

  @override
  String get columnMenuUnpinAll => 'Unpin All Columns';

  @override
  String get columnMenuHide => 'Hide Column';

  @override
  String get columnMenuHideOthers => 'Hide Other Columns';

  @override
  String get columnMenuShowAll => 'Show All Columns';

  @override
  String get columnMenuFitToWindow => 'Fit Columns to Window';

  @override
  String get columnMenuResetWidths => 'Reset Column Widths';

  @override
  String get columnMenuSortAscending => 'ORDER BY Ascending';

  @override
  String get columnMenuSortDescending => 'ORDER BY Descending';

  @override
  String get tabMenuClose => 'Close';

  @override
  String get tabMenuCloseOthers => 'Close Other Tabs';

  @override
  String get tabMenuCloseAll => 'Close All Tabs';

  @override
  String get tabMenuCloseBelow => 'Close Tabs Below';

  @override
  String get tabMenuCloseRight => 'Close Tabs to the Right';

  @override
  String get tabMenuCopyReference => 'Copy Reference';

  @override
  String get tabMenuPin => 'Pin Tab';

  @override
  String get tabMenuUnpin => 'Unpin Tab';

  @override
  String get tabMenuReopenClosed => 'Reopen Closed Tab';

  @override
  String get tabMenuExport => 'Export Data to File';

  @override
  String get unpinTabTooltip => 'Unpin';

  @override
  String get commandReopenClosedTabTitle => 'Reopen closed tab';

  @override
  String get commandReopenClosedTabDescription =>
      'Opens the last closed tab again.';

  @override
  String get tabMenuUnpinAll => 'Unpin All Tabs';

  @override
  String get actionModifyTable => 'Modify Table…';

  @override
  String get actionModifyColumn => 'Modify Column…';

  @override
  String get actionModifyIndex => 'Modify Index…';

  @override
  String get actionNew => 'New';

  @override
  String get actionDrop => 'Drop…';

  @override
  String get actionCopyName => 'Copy Name';

  @override
  String get copyQualifiedName => 'Qualified Name';

  @override
  String get actionTruncate => 'Truncate…';

  @override
  String dropTableTitle(String name) {
    return 'Drop table $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Drop view $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Delete all rows of $name?';
  }

  @override
  String get dropTableWarning =>
      'The table is deleted with all its rows, and its tabs are closed. This cannot be undone.';

  @override
  String get dropViewWarning =>
      'The view is deleted, and its tabs are closed. This cannot be undone.';

  @override
  String get truncateWarning =>
      'The table stays, all its rows are deleted. This cannot be undone.';

  @override
  String get dropCascade =>
      'CASCADE: also drop everything that depends on it, such as views and foreign keys';

  @override
  String get truncateCascade =>
      'CASCADE: also delete all rows of the tables that refer to it';

  @override
  String get dropConfirm => 'Drop';

  @override
  String get truncateConfirm => 'Truncate';

  @override
  String removeSourceTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeSourceWarning =>
      'The data source is removed from the list with its connection settings and saved password. The database itself is not changed.';

  @override
  String get consoleSourceTooltip => 'Data source the queries run on';

  @override
  String get consoleWhereTooltip => 'Where the queries run';

  @override
  String get consoleDatabaseTooltip =>
      'Database the queries run in; USE in a query changes it';

  @override
  String get consoleSchemaTooltip =>
      'Schema the queries run in; SET search_path in a query changes it';

  @override
  String get consoleNoDatabase => 'No database';

  @override
  String structureTabTitle(String name) {
    return 'Modify $name';
  }

  @override
  String get structureFolderColumns => 'columns';

  @override
  String get structureFolderKeys => 'keys';

  @override
  String get structureFolderForeignKeys => 'foreign keys';

  @override
  String get structureFolderIndexes => 'indexes';

  @override
  String get structureFolderChecks => 'checks';

  @override
  String get structureFolderTriggers => 'triggers';

  @override
  String get structureKindColumn => 'Column';

  @override
  String get structureKindKey => 'Key';

  @override
  String get structureKindForeignKey => 'Foreign Key';

  @override
  String get structureKindIndex => 'Index';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Add';

  @override
  String get structureRemove => 'Remove';

  @override
  String get structureDuplicate => 'Duplicate';

  @override
  String get structureMoveUp => 'Move Up';

  @override
  String get structureMoveDown => 'Move Down';

  @override
  String get structureUnnamed => 'unnamed';

  @override
  String get structureAutoIncrementTag => 'auto increment';

  @override
  String get structureName => 'Name';

  @override
  String get structureComment => 'Comment';

  @override
  String get structureEngine => 'Engine';

  @override
  String get structureCollation => 'Collation';

  @override
  String get structureNextAutoIncrement => 'Next auto increment';

  @override
  String get structureOptions => 'Options';

  @override
  String get structureDataType => 'Data type';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Auto increment';

  @override
  String get structureColumnKind => 'Column kind';

  @override
  String get structureColumnKindNormal => 'Normal';

  @override
  String get structureColumnKindVirtual => 'Generated, virtual';

  @override
  String get structureColumnKindStored => 'Generated, stored';

  @override
  String get structureDefault => 'Default expression';

  @override
  String get structureExpression => 'Expression';

  @override
  String get structureHidden => 'Hidden';

  @override
  String get structureOnUpdate => 'On update';

  @override
  String get structureColumns => 'Columns';

  @override
  String get structurePrimaryKey => 'Primary key';

  @override
  String get structureUnique => 'Unique';

  @override
  String get structureTargetTable => 'Target table';

  @override
  String get structureTargetColumns => 'Target columns';

  @override
  String get structureOnDelete => 'On delete';

  @override
  String get structureCondition => 'Condition';

  @override
  String get structureTiming => 'Timing';

  @override
  String get structureEvents => 'Events';

  @override
  String get structureForEachRow => 'For each row';

  @override
  String get structureBody => 'Body';

  @override
  String get structureAddColumnTo => 'Add a column';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Remove $column';
  }

  @override
  String get structurePreview => 'Preview';

  @override
  String get structureNoChanges => 'No changes';

  @override
  String get structureExecute => 'Execute';

  @override
  String get structureOpenInConsole => 'Open in Console';

  @override
  String get structureReset => 'Reset';

  @override
  String structureConnectFailed(String error) {
    return 'Could not connect: $error';
  }

  @override
  String get hintRequired => 'required';

  @override
  String get hintNone => 'none';

  @override
  String get hintDatabaseDefault => 'database default';

  @override
  String get hintNamedByDatabase => 'named by the database';

  @override
  String get hintNoDefault => 'no default';

  @override
  String get hintNoPassword => 'no password';

  @override
  String get hintEmptyString => 'empty string';

  @override
  String get structureSearchHint => 'Search structure';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Rows: $rows, columns: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Row $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Privacy';

  @override
  String get settingPrivacyPolicyTitle => 'Privacy policy';

  @override
  String get settingPrivacyPolicyDescription =>
      'What Rosebase keeps on this computer and what it sends over the network. The policy is in English.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'privacy, policy, data, personal data, telemetry, tracking, statistics, logs, passwords, network, GDPR';

  @override
  String get readPrivacyPolicy => 'Read';

  @override
  String get privacyPolicyUnreadable =>
      'The policy could not be read from the app\'s files.';

  @override
  String cannotOpenLink(String url) {
    return 'The desktop could not open $url.';
  }

  @override
  String get settingsCategoryAbout => 'About';

  @override
  String get settingVersionTitle => 'Version';

  @override
  String get settingVersionDescription =>
      'The version of Rosebase that is running. Copy it with the system\'s for a problem report.';

  @override
  String get settingVersionKeywords => 'version, build, release, about';

  @override
  String updateButton(String version) {
    return 'Update to $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'You have $version.';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String get updateReleasePage => 'Release page';

  @override
  String get updateHowToAppImage =>
      'Download the new AppImage and start it in place of this one.';

  @override
  String updateHowToDeb(String file) {
    return 'Download the package and install it over this one: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Download the bundle and install it over this one: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase comes from a Nix flake: update its input (`nix flake update`) and rebuild.';

  @override
  String get updateHowToArchive =>
      'Download the archive and unpack it in place of this one.';

  @override
  String get updateHowToMac =>
      'Download the disk image and drag Rosebase to Applications, replacing this one.';

  @override
  String get updateHowToWindows =>
      'Download the installer and run it: it replaces this version.';

  @override
  String get settingUpdatesTitle => 'Updates';

  @override
  String get settingUpdatesDescription =>
      'Rosebase asks GitHub for new releases when it starts and once a day, and shows a newer one in its header. An alpha or beta is offered only to those who run one.';

  @override
  String get settingUpdatesKeywords =>
      'update, new version, release, check, download';

  @override
  String get updateUpToDate => 'This is the latest version.';

  @override
  String get updateCheckFailed =>
      'Could not reach GitHub to check for updates.';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get checkForUpdatesNow => 'Check now';

  @override
  String get settingsCategoryBackup => 'Backup';

  @override
  String get settingSettingsFileTitle => 'Settings file';

  @override
  String get settingSettingsFileDescription =>
      'Saves the settings and the keyboard shortcuts to a file, or takes them from one, such as a file saved on another computer. Data sources, passwords, query history and open tabs are not in it.';

  @override
  String get settingSettingsFileKeywords =>
      'export, import, transfer, move, copy, backup, file, shortcuts';

  @override
  String get settingsExport => 'Export…';

  @override
  String get settingsImport => 'Import…';

  @override
  String get settingsRestore => 'Undo the import';

  @override
  String get settingsRestored =>
      'The settings from before the import are back.';

  @override
  String get settingsFileType => 'Rosebase settings';

  @override
  String settingsExported(String path) {
    return 'Settings saved to $path';
  }

  @override
  String get settingsNotSettingsFile => 'it is not a Rosebase settings file';

  @override
  String settingsOtherApp(String app) {
    return 'it holds the settings of $app';
  }

  @override
  String settingsNewer(String version) {
    return 'it was saved by Rosebase $version, which is newer than this one: update Rosebase to import it';
  }

  @override
  String get settingsSame => 'The file holds the settings you have now.';

  @override
  String get settingsImportTitle => 'Import settings?';

  @override
  String get settingsImportWarning =>
      'The settings you have now are kept until the next import: Undo the import brings them back.';

  @override
  String get settingsImportConfirm => 'Import';

  @override
  String get settingsImportChanges => 'These settings change:';

  @override
  String get settingsImported => 'Settings imported.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Saves the settings file to a secret gist of your GitHub account and restores it from there, such as on another computer. A secret gist is not listed or searchable, but anyone who has its link can read it; it holds no data source or password.';

  @override
  String get settingGistKeywords =>
      'github, gist, backup, cloud, sync, restore, sign in';

  @override
  String get gistSignIn => 'Sign in to GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Signed in to GitHub as $login';
  }

  @override
  String get gistSave => 'Save to the gist';

  @override
  String get gistRestore => 'Restore from the gist…';

  @override
  String get gistSignOut => 'Sign out';

  @override
  String get gistSaved => 'Settings saved to your secret gist.';

  @override
  String get gistEmpty =>
      'This GitHub account has no settings gist yet: save to it first.';

  @override
  String gistNotRead(String reason) {
    return 'The gist cannot be read: $reason';
  }

  @override
  String get gistFailed => 'GitHub could not be reached. Try again later.';

  @override
  String get gistSignInAgain =>
      'GitHub no longer accepts this sign-in: sign in again.';

  @override
  String get gistSignedOut =>
      'Signed out of GitHub. The gist stays in your account.';

  @override
  String get gitHubSignInTitle => 'Sign in to GitHub';

  @override
  String get gitHubSignInSteps =>
      'Open GitHub and enter this code there. Rosebase asks only to read and write your gists.';

  @override
  String get gitHubCopyCode => 'Copy code';

  @override
  String get gitHubOpen => 'Open GitHub';

  @override
  String get gitHubConnecting => 'Asking GitHub for a code…';

  @override
  String get gitHubWaiting => 'Waiting for the code to be entered on GitHub…';

  @override
  String get gitHubDenied => 'The sign-in was refused on GitHub.';

  @override
  String get gitHubExpired =>
      'The code expired before it was entered: cancel and sign in again.';

  @override
  String get updateInstall => 'Install and restart';

  @override
  String get updateHowToSelf =>
      'Rosebase downloads the new version, checks that it is the release\'s, puts it in place of this one and restarts.';

  @override
  String get updateDownloading => 'Downloading the new version…';

  @override
  String get updateRestarting => 'Restarting…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase downloads the new version to your Downloads folder, checks that it is the release\'s, and gives the command that installs it.';

  @override
  String get updateDownloaded =>
      'The new version is downloaded and checked. Install it with this command in a terminal, then restart Rosebase:';

  @override
  String get updateCommandCopied => 'Copied';

  @override
  String get updateDownloadInBrowser => 'Download in browser';

  @override
  String get updateFailedUnsaved =>
      'Rosebase cannot save the new version to your Downloads folder. Download it in the browser.';

  @override
  String get updateFailedNetwork =>
      'The new version could not be downloaded. Try again, or download it yourself.';

  @override
  String get updateFailedRejected =>
      'The download does not match the release\'s signature, so it was not installed. Download the new version from the release page.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase cannot write to the folder it is installed in. Download the new version yourself.';

  @override
  String get updateFailedInstall =>
      'The new version could not be installed. Download it yourself.';

  @override
  String get updateFailedRestart =>
      'The new version is installed: start Rosebase again to run it.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, build $build';
  }

  @override
  String get copyVersionTooltip => 'Copy the version and the system';

  @override
  String get versionCopied => 'Copied the version and the system';

  @override
  String get settingChangelogTitle => 'Changelog';

  @override
  String get settingChangelogDescription =>
      'What changed in each release, on GitHub.';

  @override
  String get settingChangelogKeywords =>
      'changelog, changes, release notes, what\'s new, history';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription =>
      'Report a problem or suggest a feature on GitHub.';

  @override
  String get settingIssuesKeywords =>
      'issues, bug, problem, report, feedback, feature request, support';

  @override
  String get settingLicencesTitle => 'Licences';

  @override
  String get settingLicencesDescription =>
      'Rosebase is open source under the MIT License and is built with open-source packages, each under its own licence.';

  @override
  String get settingLicencesKeywords =>
      'licence, license, open source, MIT, copyright, legal, third party';

  @override
  String get showLicences => 'Show';

  @override
  String get openLinkButton => 'Open';

  @override
  String get settingReportProblemTitle => 'Report a problem';

  @override
  String get settingReportProblemDescription =>
      'Opens a bug report on GitHub with the version and the system filled in. The log goes in only if you add it after seeing it.';

  @override
  String get settingReportProblemKeywords =>
      'report, problem, bug, crash, error, log, feedback, issue';

  @override
  String get reportProblemButton => 'Report…';

  @override
  String get reportProblemIntro =>
      'Opens the bug report form on GitHub with what is below. The browser sends it to GitHub as the page opens; the report is published only when you submit it there, and issues are public.';

  @override
  String get reportVersionLabel => 'Version';

  @override
  String get reportSystemLabel => 'System';

  @override
  String get reportAddLog => 'Add the log as shown';

  @override
  String reportLogFits(int shown, int total) {
    return 'The last $shown of the log\'s $total lines fit into the report. To send all of it, attach the files from the log\'s folder.';
  }

  @override
  String get openLogFolder => 'Open the log folder';

  @override
  String get openOnGitHub => 'Open on GitHub';

  @override
  String get logUnreadable => 'The log could not be read.';

  @override
  String get logEmpty => 'The log is empty.';

  @override
  String get sshTunnel => 'Connect through an SSH tunnel';

  @override
  String get sshTunnelHint =>
      'The host and port above are as the SSH server sees them.';

  @override
  String get fieldSshHost => 'SSH host';

  @override
  String get fieldSshPort => 'SSH port';

  @override
  String get fieldSshUser => 'SSH user';

  @override
  String get fieldSshAuth => 'Sign in with';

  @override
  String get sshAuthPassword => 'Password';

  @override
  String get sshAuthKey => 'Key file';

  @override
  String get sshAuthAgent => 'SSH agent';

  @override
  String get fieldKeyFile => 'Key file';

  @override
  String get chooseKeyFile => 'Choose a key file';

  @override
  String get fieldSshPassword => 'SSH password';

  @override
  String get fieldPassphrase => 'Key passphrase';

  @override
  String get hintNoPassphrase => 'no passphrase';

  @override
  String get sshAgentNote => 'Signs in with the keys of the running SSH agent.';

  @override
  String get secretsInKeyring =>
      'The passwords and the key\'s passphrase are kept in the desktop keyring.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full cannot check the certificate through an SSH tunnel: choose require.';

  @override
  String trustedHostKey(String key) {
    return 'Trusted host key: $key';
  }

  @override
  String get forgetHostKey => 'Forget';

  @override
  String hostKeyTitle(String server) {
    return 'Trust the SSH server $server?';
  }

  @override
  String get hostKeyWarning =>
      'Its host key is not known yet. Compare the fingerprint below with the one the server\'s administrator gives you: if they differ, someone may stand between you and the server.';

  @override
  String get hostKeyTrust => 'Trust and connect';

  @override
  String connectionLostNotice(String reason) {
    return 'The connection was lost ($reason). The next query connects again; what its session held, such as an open transaction or the schema it changed to, is gone.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'The connection was lost before the changes were committed ($reason), so the server rolled them back: nothing was written. The changes are still here; Submit connects again.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'The connection was lost while the changes were committed ($reason): they may or may not be written. Reload the rows to see before submitting again, which could write them twice.';
  }

  @override
  String lostTransaction(String reason) {
    return 'The connection was lost ($reason), and the server rolled back the open transaction: the changes submitted into it are not in the database. The changes still shown are not written either; Submit connects again and starts a new transaction.';
  }

  @override
  String get changesMayBeWritten => 'Changes may be written';

  @override
  String get transactionRolledBack => 'Transaction rolled back';

  @override
  String structureLostUnchanged(String reason) {
    return 'The connection was lost before the changes were committed ($reason): the table is unchanged. Execute connects again.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'The connection was lost while the changes were committed ($reason): they may or may not be applied. The table was read again; compare it with what you meant.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'after $applied statements took effect',
      one: 'after 1 statement took effect',
      zero: 'before any statement took effect',
    );
    return 'The connection was lost ($reason) $_temp0; the table was read again. This statement may or may not have been applied:';
  }

  @override
  String get structureNotRun => 'These did not run:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver commits each statement: the ones before this took effect, and the table was read again.';
  }

  @override
  String get readOnlySource => 'Read-only';

  @override
  String get readOnlySourceHint =>
      'The database refuses changes, so that nothing is changed by accident. A console can turn this off with SQL; only the user\'s rights stop that.';

  @override
  String get readOnlySourceTooltip => 'Read-only: the database refuses changes';

  @override
  String get readOnlyDetail => 'read-only';

  @override
  String get readOnlySourceBlocked =>
      'The data source is read-only: its rows cannot be changed or imported here.';

  @override
  String get readOnlyStructure =>
      'The data source is read-only: the changes can be prepared and opened in a console, but not executed here.';

  @override
  String get actionMakeReadOnly => 'Make read-only';

  @override
  String get actionAllowChanges => 'Allow changes';

  @override
  String get actionColour => 'Colour';

  @override
  String get colourNone => 'None';

  @override
  String get colourRed => 'Red';

  @override
  String get colourOrange => 'Orange';

  @override
  String get colourYellow => 'Yellow';

  @override
  String get colourGreen => 'Green';

  @override
  String get colourTeal => 'Teal';

  @override
  String get colourBlue => 'Blue';

  @override
  String get colourPurple => 'Purple';

  @override
  String get colourPink => 'Pink';

  @override
  String get colourGrey => 'Grey';

  @override
  String dropSchemaTitle(String name) {
    return 'Drop schema $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Drop database $name?';
  }

  @override
  String get dropSchemaWarning =>
      'The schema is deleted on the server, and the tabs of its tables are closed. This cannot be undone.';

  @override
  String get dropDatabaseWarning =>
      'The database is deleted on the server with all its tables and their rows, and their tabs are closed. This cannot be undone.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name is the data source\'s default database: the data source is left without one.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: also drop everything in it and what depends on that. Without it, only an empty schema can be dropped';

  @override
  String dropTablesTitle(int count) {
    return 'Drop the selected tables ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Drop the selected views ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Drop the selected tables and views ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Drop the selected schemas ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Drop the selected databases ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Delete all rows of the selected tables ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Remove the selected data sources ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'They are deleted with everything in them, and their tabs are closed. This cannot be undone.';

  @override
  String get truncateSeveralWarning =>
      'The tables stay, all their rows are deleted. This cannot be undone.';

  @override
  String get removeSourcesWarning =>
      'The data sources are removed from the list with their connection settings and saved passwords. The databases themselves are not changed.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Done: $done of $total. The statements left are shown here.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'This table has calculated columns, which are not written here.',
      'columnType':
          'This table has a column of a type that is not written here.',
      'oldFormat': 'Access 97 files are not changed here.',
      'openInAccess':
          'Access has this file open; close it there to change it here.',
      'linkedTable': 'This table is linked from another file, which is read here, not changed.',
      'other': 'Access 97 files are not changed here.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Table definitions of $driver files are not changed here: the changes can be prepared and opened in a console.';
  }

  @override
  String get treeForms => 'Forms';

  @override
  String get formFirstRecord => 'First record';

  @override
  String get formPreviousRecord => 'Previous record';

  @override
  String get formNextRecord => 'Next record';

  @override
  String get formLastRecord => 'Last record';

  @override
  String formRecordOf(int current, int count) {
    return 'Record $current of $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'The form itself does not allow edits.',
      'source': 'The form\'s records are not rows of one table of this file, so they are only shown.',
      'noKey': 'The form\'s table has no primary key among its fields, so its rows cannot be found to change them.',
      'other': 'The form\'s table cannot be changed here, or the data source is read-only.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'This runs VBA code ($handler), which is not run here.';
  }

  @override
  String formActionNotRun(String action) {
    return 'Macro action $action is not run here.';
  }

  @override
  String formMacroFailed(String message) {
    return 'The macro could not run: $message';
  }

  @override
  String get formNewRecord => 'New record';

  @override
  String get formNewRecordShown => 'New record';

  @override
  String get formSaveRecord => 'Save record';

  @override
  String get formCancelRecord => 'Discard new record';

  @override
  String get formDeleteRecord => 'Delete record';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Delete this record from $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'The row is deleted from the file at once and cannot be restored.';

  @override
  String get treeModules => 'Modules';

  @override
  String get vbaShownNotRun => 'VBA code is shown here, not run.';

  @override
  String vbaModuleMissing(String module) {
    return 'The file has no VBA module named $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'The file\'s VBA has no procedure $procedure.';
  }

  @override
  String get vbaOpenModule => 'Open module';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Reports';

  @override
  String get reportRefresh => 'Lay out again';

  @override
  String get reportZoomOut => 'Zoom out';

  @override
  String get reportZoomIn => 'Zoom in';

  @override
  String get reportFitWidth => 'Fit the width';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count expressions could not be computed; their controls show #Error:',
      one: 'An expression could not be computed; its controls show #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Page $number';
  }

  @override
  String get macroChangeTitle => 'Run a statement that changes rows?';

  @override
  String get macroChangeWarning =>
      'The form\'s macro runs it on the file at once; the rows it changes cannot be restored.';

  @override
  String get macroChangeRun => 'Run';

  @override
  String passwordTitle(String name) {
    return 'Password of $name';
  }

  @override
  String get passwordWrong => 'This password does not open the file.';

  @override
  String get passwordRemember => 'Remember in the desktop keyring';

  @override
  String get passwordOpen => 'Open';

  @override
  String get cellMenuAttachFile => 'Attach a file…';

  @override
  String get cellMenuSaveAttachments => 'Save attachments…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files saved to $folder',
      one: '1 file saved to $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'built-in';

  @override
  String get fontDesktop => 'desktop font';

  @override
  String get commandFieldHint => 'Go to a table, tab or setting…';

  @override
  String get statusCommands => 'Commands';

  @override
  String get statusTransactionOpen => 'Transaction open';

  @override
  String get explorerTitle => 'Data sources';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Connects through an SSH tunnel';

  @override
  String get sourceConnected => 'Connected';

  @override
  String get sourceNotConnected => 'Not connected';

  @override
  String sourcesActive(int count) {
    return '$count active';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unsaved changes',
      one: '1 unsaved change',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cells',
      one: '1 cell',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new rows',
      one: '1 new row',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows deleted',
      one: '1 row deleted',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Show SQL';

  @override
  String get revertButton => 'Revert';

  @override
  String get pendingTabTooltip => 'Changes not submitted yet';

  @override
  String get settingsAppearanceDescription =>
      'Theme, colours, fonts and the size of the interface. Changes apply at once.';

  @override
  String get settingsTabsDescription => 'Where the tabs stand.';

  @override
  String get settingsDataViewsDescription => 'How the data grid shows rows.';

  @override
  String get settingsEditorDescription => 'Font of the SQL editor.';

  @override
  String get settingsKeymapDescription =>
      'The keys of every command. A command can have several; press one in the search to find its command.';

  @override
  String get settingsBackupDescription =>
      'Your settings in a file of their own, to keep or to take to another computer.';

  @override
  String get settingsPrivacyDescription =>
      'What the app keeps on your computer and what it sends.';

  @override
  String get settingsAboutDescription =>
      'The version, its updates and where to tell about a problem.';

  @override
  String get settingChanged => 'changed';

  @override
  String get settingResetTooltip => 'Back to the default';

  @override
  String get settingsChangedNote =>
      'Changed settings are marked; each mark gives the default back.';

  @override
  String get settingsResetAll => 'Reset all';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reset $count settings to their defaults?',
      one: 'Reset 1 setting to its default?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning =>
      'The values you chose for them are lost.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columns',
      one: '1 column',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Primary key';

  @override
  String get foreignKeyTooltip => 'Foreign key';

  @override
  String get noRelations =>
      'No table refers to this one, and it refers to none.';

  @override
  String get referencesTitle => 'References';

  @override
  String get referencedByTitle => 'Referenced by';

  @override
  String get structureTitle => 'Structure';

  @override
  String get relationsTitle => 'Relations';

  @override
  String get searchKeySelect => 'select';

  @override
  String get searchKeyOpen => 'open';

  @override
  String get searchKeyNextCategory => 'next category';

  @override
  String get actionPinTable => 'Pin to the top';

  @override
  String get actionUnpinTable => 'Unpin';

  @override
  String get settingConfirmSubmitTitle => 'Confirm before submitting';

  @override
  String get settingConfirmSubmitDescription =>
      'Shows the statements that write a table\'s changes before they run.';

  @override
  String get settingConfirmSubmitKeywords => 'save,commit,sql,preview,confirm';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Run $count statements?',
      one: 'Run 1 statement?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning => 'They write the changes to the database.';

  @override
  String get menuFile => 'File';

  @override
  String get menuEdit => 'Edit';

  @override
  String get menuView => 'View';

  @override
  String get menuQuery => 'Query';

  @override
  String get menuWindow => 'Window';

  @override
  String get settingsCategoryExplorer => 'Database tree';

  @override
  String get settingsExplorerDescription =>
      'How the tree on the left shows the data sources and what they hold.';

  @override
  String get settingGroupTablesTitle => 'Group tables by prefix';

  @override
  String get settingGroupTablesDescription =>
      'A folder of 30 tables or more groups those whose names start alike, such as members_….';

  @override
  String get settingGroupTablesKeywords => 'prefix,group,folder,tree,tables';

  @override
  String get settingGroupTabsTitle => 'Group tabs by data source';

  @override
  String get settingGroupTabsDescription =>
      'Each data source\'s run of tabs in the column has its name over it.';

  @override
  String get settingGroupTabsKeywords =>
      'group,data source,connection,tabs,column,title';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Only for tabs in a column on the right: set Tab placement to Right.';

  @override
  String get settingWindowButtonsTitle => 'Window buttons';

  @override
  String get settingWindowButtonsDescription =>
      'The buttons in the title bar. Under a tiling window manager windows are seldom minimized or maximized, and Close may be the only one needed.';

  @override
  String get settingWindowButtonsKeywords =>
      'title bar, minimize, maximize, close, hide, tiling, window manager, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'The desktop draws this window\'s title bar and its buttons.';
}
