// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Darstellung';

  @override
  String get settingsCategoryTabs => 'Tabs';

  @override
  String get settingsCategoryDataViews => 'Datenansichten';

  @override
  String get settingsCategoryEditor => 'SQL-Editor';

  @override
  String get systemDefault => 'Systemstandard';

  @override
  String get settingLanguageTitle => 'Sprache';

  @override
  String get settingLanguageDescription =>
      'Die Sprache der Oberfläche. Systemstandard folgt der Sprache des Desktops.';

  @override
  String get settingLanguageKeywords =>
      'Sprache, Übersetzung, Lokalisierung, Gebietsschema, Oberflächensprache';

  @override
  String get settingThemeTitle => 'Design';

  @override
  String get settingThemeDescription =>
      'Helle oder dunkle Farben oder die des Systems.';

  @override
  String get settingThemeKeywords =>
      'Farbe, Dunkelmodus, dunkler Modus, Nachtmodus, Farbschema, Thema';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Hell';

  @override
  String get themeModeDark => 'Dunkel';

  @override
  String get settingLightSchemeTitle => 'Helles Farbschema';

  @override
  String get settingLightSchemeDescription =>
      'Farben der Oberfläche, des Datenrasters und des SQL-Editors im hellen Design.';

  @override
  String get settingDarkSchemeTitle => 'Dunkles Farbschema';

  @override
  String get settingDarkSchemeDescription =>
      'Farben der Oberfläche, des Datenrasters und des SQL-Editors im dunklen Design.';

  @override
  String get settingSchemeKeywords =>
      'Farbe, Palette, Syntax, Hervorhebung, Syntaxhervorhebung';

  @override
  String get settingHighContrastTitle => 'Hoher Kontrast';

  @override
  String get settingHighContrastDescription =>
      'Erhöht den Kontrast von Text, Linien und Syntaxfarben in beiden Farbschemas.';

  @override
  String get settingHighContrastKeywords =>
      'Kontrast, Barrierefreiheit, Bedienungshilfen, a11y, Lesbarkeit, Farbe';

  @override
  String get settingInterfaceFontTitle => 'Schriftart der Oberfläche';

  @override
  String get settingInterfaceFontDescription =>
      'Seitenleisten, Tabs, Menüs und Dialoge. Standard ist Inter, das mit der App kommt.';

  @override
  String get settingFontKeywords => 'Schrift, Schriftart, Schriftfamilie, Text';

  @override
  String get settingInterfaceFontSizeTitle => 'Schriftgröße der Oberfläche';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Bereiche, Tabs, Menüs und Dialoge, von $min bis $max; Tabellen und der SQL-Editor haben eigene.';
  }

  @override
  String get settingFontSizeKeywords =>
      'Text, Schrift, Punkt, Schriftgrad, größer, kleiner';

  @override
  String get settingInterfaceScaleTitle => 'Skalierung der Oberfläche';

  @override
  String get settingInterfaceScaleDescription =>
      'Die Größe der gesamten Oberfläche.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'Die Größe der gesamten Oberfläche. $zoomIn und $zoomOut zoomen, $reset setzt zurück.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'Zoom, Skalierung, vergrößern, Vergrößerung, DPI, größer, kleiner';

  @override
  String get settingTabPlacementTitle => 'Tab-Position';

  @override
  String get settingTabPlacementDescription =>
      'Eine Tab-Leiste über dem offenen Tab oder eine verstellbare Spalte rechts.';

  @override
  String get settingTabPlacementKeywords =>
      'Position, Anordnung, Layout, Seite, vertikal, horizontal, Reiter';

  @override
  String get tabPlacementTop => 'Oben';

  @override
  String get tabPlacementRight => 'Rechts';

  @override
  String get settingGridFontTitle => 'Schriftart';

  @override
  String get settingGridFontDescription =>
      'Text im Datenraster. Standard ist JetBrains Mono, das mit der App kommt.';

  @override
  String get settingGridFontKeywords => 'Raster, Datenraster, Tabelle, Gitter';

  @override
  String get settingGridFontSizeTitle => 'Schriftgröße';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Text im Datenraster, von $min bis $max; der SQL-Editor nutzt einen Punkt mehr.';
  }

  @override
  String get settingRowHeightTitle => 'Zeilenhöhe';

  @override
  String get settingRowHeightDescription =>
      'Die Höhe einer Zeile im Datenraster in logischen Pixeln; nie weniger, als die Schriftgröße braucht.';

  @override
  String get settingRowHeightKeywords =>
      'Zeile, Abstand, Zeilenabstand, Dichte, kompakt';

  @override
  String get settingPageSizeTitle => 'Seitengröße';

  @override
  String get settingPageSizeDescription =>
      'Zeilen, die eine Abfrage abruft, bevor sie pausiert; ein Tabellen-Tab kann eine eigene wählen.';

  @override
  String get settingPageSizeKeywords =>
      'Limit, abrufen, Paginierung, Seiten, Ergebnisse, Blättern';

  @override
  String get pageSizeAll => 'Alle';

  @override
  String get settingEditorFontTitle => 'Schriftart';

  @override
  String get settingEditorFontDescription =>
      'Der SQL-Editor und SQL an anderen Stellen: Filter, DDL, Werte. Standard ist JetBrains Mono, das mit der App kommt.';

  @override
  String get settingEditorFontKeywords =>
      'Konsole, Code, Monospace, Festbreitenschrift, nichtproportional';

  @override
  String get settingSoftWrapTitle => 'Lange Zeilen umbrechen';

  @override
  String get settingSoftWrapDescription =>
      'Eine Zeile, die nicht in den SQL-Editor passt, geht darunter weiter; aus, scrollt der Editor seitwärts und seine Bildlaufleiste bleibt in langen Skripten genau.';

  @override
  String get settingSoftWrapKeywords => 'umbruch, zeilenumbruch, lange zeilen';

  @override
  String get settingInlineHintsTitle => 'Namen in Anweisungen zeigen';

  @override
  String get settingInlineHintsDescription =>
      'Zeigt im SQL-Editor vor einem Wert die Spalte, in die er geht, und vor einem Literal den Parameter, für den es übergeben wird.';

  @override
  String get settingInlineHintsKeywords =>
      'hinweise, inlay-hinweise, parameternamen, spaltennamen, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Keine Einstellungen passen zu „$query“';
  }

  @override
  String get settingsSearchHint => 'Einstellungen durchsuchen';

  @override
  String get clearSearchTooltip => 'Leeren (Esc)';

  @override
  String get fontSearchHint => 'Schriftarten suchen';

  @override
  String get fontListFailed =>
      'Die installierten Schriftarten konnten nicht aufgelistet werden.';

  @override
  String get fontNoMatch => 'Keine passenden Schriftarten.';

  @override
  String get tabSearchHint => 'Tabs suchen';

  @override
  String get noTabsHint =>
      'Doppelklicken Sie auf eine Datenquelle, um eine Konsole zu öffnen, oder auf eine Tabelle, um ihre Daten zu sehen';

  @override
  String get settingsButtonTooltip => 'Einstellungen';

  @override
  String get hideSettingsCategoriesTooltip => 'Kategorien ausblenden';

  @override
  String get showSettingsCategoriesTooltip => 'Kategorien einblenden';

  @override
  String get allTabsTooltip => 'Alle Tabs';

  @override
  String get noMatchingTabs => 'Keine passenden Tabs';

  @override
  String get closeTabTooltip => 'Schließen';

  @override
  String get fileTypeAll => 'Alle Dateien';

  @override
  String get fileTypeSqlite => 'SQLite-Datenbanken';

  @override
  String get fileTypeAccess => 'Microsoft-Access-Datenbanken';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite braucht den Ordner dieser Datei, und Flatpak lässt Rosebase ihn nicht öffnen. Geben Sie den Ordner im Terminal frei und starten Sie Rosebase neu: flatpak override --user --filesystem=<Ordner> dev.rosebase.rosebase';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get close => 'Schließen';

  @override
  String get copy => 'Kopieren';

  @override
  String get editorCut => 'Ausschneiden';

  @override
  String get editorPaste => 'Einfügen';

  @override
  String get editorUndo => 'Rückgängig';

  @override
  String get editorRedo => 'Wiederholen';

  @override
  String get save => 'Speichern';

  @override
  String get search => 'Suchen';

  @override
  String get renameDataSourceTitle => 'Datenquelle umbenennen';

  @override
  String get rename => 'Umbenennen';

  @override
  String get addDataSourceTooltip => 'Datenquelle hinzufügen';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver-Datei…';
  }

  @override
  String get openSqliteFile => 'Datenbankdatei öffnen…';

  @override
  String get treeSearchHint => 'Datenbank durchsuchen';

  @override
  String get treeNoTables => 'Keine Tabellen';

  @override
  String get treeTables => 'Tabellen';

  @override
  String get treeViews => 'Sichten';

  @override
  String get treeRoutines => 'Routinen';

  @override
  String get treeIndexes => 'Indizes';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'eindeutig';

  @override
  String get loading => 'Wird geladen…';

  @override
  String get chooseSchemasTooltip => 'Anzuzeigende Schemas wählen';

  @override
  String get chooseDatabasesTooltip => 'Anzuzeigende Datenbanken wählen';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown von $all';
  }

  @override
  String get actionOpenConsole => 'Konsole öffnen';

  @override
  String get actionRefresh => 'Aktualisieren';

  @override
  String get actionEdit => 'Bearbeiten…';

  @override
  String get actionRename => 'Umbenennen…';

  @override
  String get actionRemove => 'Entfernen';

  @override
  String get actionOpenData => 'Daten öffnen';

  @override
  String get shownSchemas => 'Angezeigte Schemas';

  @override
  String get allSchemas => 'Alle Schemas';

  @override
  String get shownDatabases => 'Angezeigte Datenbanken';

  @override
  String get allDatabases => 'Alle Datenbanken';

  @override
  String fillIn(String fields) {
    return 'Bitte ausfüllen: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Verbunden · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Das Passwort konnte nicht im Schlüsselbund gespeichert werden: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return '$driver-Quelle bearbeiten';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Neue $driver-Quelle';
  }

  @override
  String get fieldName => 'Name';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldDatabase => 'Datenbank';

  @override
  String get fieldUser => 'Benutzer';

  @override
  String get fieldPassword => 'Passwort';

  @override
  String get fieldDefaultSchema => 'Standardschema';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'keine: Tabellen mit ihrer Datenbank benennen';

  @override
  String get passwordUnchangedHint => 'unverändert';

  @override
  String get passwordInKeyring =>
      'Das Passwort wird im Schlüsselbund des Desktops aufbewahrt.';

  @override
  String get testConnection => 'Verbindung testen';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Die ersten $size Zellen von $rows Zeilen kopiert: Die Auswahl überschreitet das Kopierlimit';
  }

  @override
  String copiedCells(String size) {
    return '$size Zellen kopiert';
  }

  @override
  String get connecting => 'Verbindung wird hergestellt…';

  @override
  String cannotOpen(String name, String error) {
    return '$name kann nicht geöffnet werden: $error';
  }

  @override
  String get running => 'Wird ausgeführt…';

  @override
  String get noResultSet => 'Die Abfrage hat keine Ergebnismenge geliefert';

  @override
  String runQueryHint(String shortcut) {
    return 'Führen Sie eine Abfrage mit $shortcut aus';
  }

  @override
  String get noRows => 'Keine Zeilen';

  @override
  String get noRowsMatchFilter => 'Keine Zeilen entsprechen dem Filter';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeilen',
      one: 'Zeile',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeilen',
      one: 'Zeile',
    );
    return '$rows $_temp0 betroffen';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Wertansicht (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Ansichtsoptionen';

  @override
  String get viewTranspose => 'Transponieren';

  @override
  String errorPosition(int line, int column) {
    return 'Zeile $line, Spalte $column';
  }

  @override
  String get error => 'Fehler';

  @override
  String errorAt(String position) {
    return 'Fehler bei $position';
  }

  @override
  String cannotCount(String error) {
    return 'Zählen nicht möglich: $error';
  }

  @override
  String get fileTypeDelimited => 'CSV- und TSV-Dateien';

  @override
  String cannotRead(String path, String reason) {
    return '$path kann nicht gelesen werden: $reason';
  }

  @override
  String get csvUnclosedQuote =>
      'ein Feld in Anführungszeichen ist nicht geschlossen';

  @override
  String get csvQuoteInUnquotedField =>
      'ein Anführungszeichen in einem Feld ohne Anführungszeichen';

  @override
  String get csvTextAfterQuotedField =>
      'Text nach einem Feld in Anführungszeichen';

  @override
  String fileIsEmpty(String path) {
    return '$path ist leer';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'Diese Spalten gibt es in $table nicht: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'Zeile $row hat $fields Felder, die Kopfzeile $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen',
      one: '1 Zeile',
    );
    return '$_temp0 hinzugefügt: Übernehmen Sie sie, um sie in die Tabelle zu schreiben';
  }

  @override
  String get submitBeforeSorting =>
      'Übernehmen oder verwerfen Sie die Änderungen, um die Zeilen zu sortieren';

  @override
  String get zeroRows => '0 Zeilen';

  @override
  String get ofCounting => 'von …';

  @override
  String ofTotal(String total) {
    return 'von $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'von $total+';
  }

  @override
  String get changesNotWritten => 'Die Änderungen wurden nicht geschrieben';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Erste Seite';

  @override
  String get previousPage => 'Vorherige Seite';

  @override
  String get nextPage => 'Nächste Seite';

  @override
  String get lastPage => 'Letzte Seite';

  @override
  String get pageSize => 'Seitengröße';

  @override
  String get countRows => 'Zeilen zählen';

  @override
  String get reloadTooltip => 'Neu laden';

  @override
  String get autoRefresh => 'Auto-Aktualisierung';

  @override
  String autoRefreshEvery(String interval) {
    return 'Auto-Aktualisierung alle $interval';
  }

  @override
  String get autoRefreshOff => 'Aus';

  @override
  String everyInterval(String interval) {
    return 'Alle $interval';
  }

  @override
  String get stopTooltip => 'Stoppen';

  @override
  String get addRowTooltip => 'Zeile hinzufügen';

  @override
  String get deleteRowsTooltip =>
      'Ausgewählte Zeilen löschen oder wiederherstellen';

  @override
  String get revertTooltip => 'Änderungen verwerfen';

  @override
  String get previewChangesTooltip => 'Vorschau der Änderungen';

  @override
  String get tablePanelChanges => 'Änderungen';

  @override
  String queryConsoleTitle(String table) {
    return '$table: Konsole';
  }

  @override
  String get toConsole => 'In die Konsole';

  @override
  String get toConsoleTooltip =>
      'Fügt die Abfrage am Ende der Konsole der Tabelle an';

  @override
  String get submitTooltip => 'Übernehmen';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Manuell';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip =>
      'Zeilen aus einer CSV- oder TSV-Datei importieren';

  @override
  String get blockedDefinitionLoading => 'Tabellendefinition wird gelesen…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Die Tabellendefinition kann nicht gelesen werden: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'Die Tabelle hat keinen Primärschlüssel und keine Spalte, über die sich eine Zeile finden lässt, daher ist das Bearbeiten deaktiviert.';

  @override
  String get rowsFoundByValues =>
      'Die Tabelle hat keinen Primärschlüssel: Eine Zeile wird über alle ihre Werte gefunden. Eine Änderung, die mehrere gleiche Zeilen trifft, wird abgelehnt.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'Dem Ergebnis fehlt die Schlüsselspalte $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nhat $changed Zeilen statt einer geändert, daher wurde nichts geschrieben. Die Zeile wurde seit dem Lesen möglicherweise geändert: Laden Sie neu und versuchen Sie es erneut.';
  }

  @override
  String get refusedNotConnected => 'Nicht verbunden';

  @override
  String get refusedQueryRunning => 'Eine Abfrage läuft';

  @override
  String get runStatementTooltip => 'Anweisung an der Cursorposition ausführen';

  @override
  String get runAllTooltip => 'Alle Anweisungen ausführen';

  @override
  String get historyTooltip => 'Abfrageverlauf';

  @override
  String get historyEmpty =>
      'Auf dieser Datenquelle wurden noch keine Abfragen ausgeführt';

  @override
  String get historyEmptyTab =>
      'In diesem Tab wurden noch keine Abfragen ausgeführt';

  @override
  String get nothingMatches => 'Keine Treffer';

  @override
  String get insert => 'Einfügen';

  @override
  String get valueTitle => 'Wert';

  @override
  String get recordTitle => 'Datensatz';

  @override
  String get openInValueTab => 'Im Tab „Wert“ öffnen';

  @override
  String get selectCell => 'Wählen Sie eine Zelle';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · Zeile $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeichen',
      one: '1 Zeichen',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'die ersten $count werden angezeigt';
  }

  @override
  String get formatJson => 'JSON formatieren';

  @override
  String get rawValue => 'Roh';

  @override
  String cannotSave(String reason) {
    return 'Speichern nicht möglich: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return '$name ersetzen?';
  }

  @override
  String get overwriteWarning =>
      'Die Datei existiert bereits. Ihr Inhalt geht verloren.';

  @override
  String get actionReplace => 'Ersetzen';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen',
      one: '1 Zeile',
    );
    return '$_temp0 in $path gespeichert';
  }

  @override
  String get export => 'Exportieren';

  @override
  String get exportSqlInserts => 'SQL-INSERT-Anweisungen';

  @override
  String get pickerToggleTooltip =>
      'Auswahlhilfe ein- oder ausblenden (Alt+Down)';

  @override
  String get pickerNow => 'Jetzt';

  @override
  String get pickerToday => 'Heute';

  @override
  String get pickerCloseTooltip =>
      'Auswahlhilfe schließen und den Wert eintippen (Esc)';

  @override
  String get previousMonth => 'Vorheriger Monat';

  @override
  String get nextMonth => 'Nächster Monat';

  @override
  String get previousYear => 'Vorheriges Jahr';

  @override
  String get nextYear => 'Nächstes Jahr';

  @override
  String get earlierYears => 'Frühere Jahre';

  @override
  String get laterYears => 'Spätere Jahre';

  @override
  String get chooseMonth => 'Monat wählen';

  @override
  String get chooseYear => 'Jahr wählen';

  @override
  String get settingsTabTitle => 'Einstellungen';

  @override
  String get keyringDismissed =>
      'die Abfrage des Schlüsselbunds wurde geschlossen';

  @override
  String get defaultSchemaTag => 'Standard';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Tastenbelegung';

  @override
  String get keymapKeywords =>
      'Tastenkürzel, Tastenkombination, Hotkey, Tastatur, Belegung';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut =>
      'Führen Sie eine Abfrage mit der Schaltfläche ▶ aus';

  @override
  String get noShortcut => 'Kein Tastenkürzel';

  @override
  String get addShortcutTooltip => 'Tastenkürzel hinzufügen';

  @override
  String removeShortcutTooltip(String shortcut) {
    return '$shortcut entfernen';
  }

  @override
  String get resetShortcutsTooltip => 'Standardkürzel wiederherstellen';

  @override
  String get pressShortcut => 'Tastenkürzel drücken…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut braucht $control, $alt oder $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut ist bereits „$command“ zugewiesen.';
  }

  @override
  String get reassignShortcut => 'Neu zuweisen';

  @override
  String get findByShortcutTooltip => 'Aktion nach Tastenkürzel suchen';

  @override
  String shortcutNotBound(String shortcut) {
    return '$shortcut ist keiner Aktion zugewiesen';
  }

  @override
  String get commandOpenFileTitle => 'Datei öffnen';

  @override
  String get commandOpenFileDescription =>
      'Fragt nach einer Datenbankdatei, die als Datenquelle hinzugefügt wird, oder nach einer SQL-Datei zum Bearbeiten in einer Konsole.';

  @override
  String get commandGlobalSearchTitle => 'Überall suchen';

  @override
  String get commandGlobalSearchDescription =>
      'Findet Datenquellen, bereits gelesene Tabellen und Spalten, offene Tabs und Einstellungen.';

  @override
  String get commandNewConsoleTitle => 'Neue Konsole';

  @override
  String get commandNewConsoleDescription =>
      'Öffnet eine Konsole für die Datenquelle des aktuellen Tabs.';

  @override
  String get commandSaveFileTitle => 'Speichern';

  @override
  String get commandSaveFileDescription =>
      'Speichert den Text der Konsole in ihrer SQL-Datei oder fragt nach dem Speicherort.';

  @override
  String get commandSaveFileAsTitle => 'Speichern unter';

  @override
  String get commandSaveFileAsDescription =>
      'Speichert den Text der Konsole in einer neuen SQL-Datei, die die Konsole danach bearbeitet.';

  @override
  String get fileTypeSql => 'SQL-Dateien';

  @override
  String get unsavedChanges => 'Ungespeicherte Änderungen';

  @override
  String get closeUnsavedTitle => 'Ohne Speichern schließen?';

  @override
  String get closeUnsavedWarning =>
      'Die nicht gespeicherten Änderungen dieser Dateien gehen verloren:';

  @override
  String get sqlFileNeedsSource =>
      'Fügen Sie zuerst eine Datenquelle hinzu: Eine SQL-Datei öffnet sich in einer Konsole darauf.';

  @override
  String get dropFilesHint =>
      'Ziehen Sie eine SQL-Datei oder eine Datenbankdatei hierher, um sie zu öffnen';

  @override
  String get commandCloseTabTitle => 'Tab schließen';

  @override
  String get commandCloseTabDescription => 'Schließt den aktuellen Tab.';

  @override
  String get commandNextTabTitle => 'Nächster Tab';

  @override
  String get commandNextTabDescription => 'Wechselt zum nächsten Tab.';

  @override
  String get commandPreviousTabTitle => 'Vorheriger Tab';

  @override
  String get commandPreviousTabDescription => 'Wechselt zum vorherigen Tab.';

  @override
  String get commandRunQueryTitle => 'Ausführen';

  @override
  String get commandRunQueryDescription =>
      'Führt die Anweisung an der Cursorposition aus. In einem Tabellen-Tab übernimmt es die Änderungen oder lädt die Zeilen neu.';

  @override
  String get commandRunScriptTitle => 'Alle ausführen';

  @override
  String get commandRunScriptDescription =>
      'Führt alle Anweisungen der Konsole aus.';

  @override
  String get commandStopQueryTitle => 'Stoppen';

  @override
  String get commandStopQueryDescription => 'Stoppt die laufende Abfrage.';

  @override
  String get commandOpenHistoryTitle => 'Abfrageverlauf';

  @override
  String get commandOpenHistoryDescription =>
      'Zeigt die in der Konsole ausgeführten Abfragen.';

  @override
  String get commandRefreshSchemaTitle => 'Datenbankbaum aktualisieren';

  @override
  String get commandRefreshSchemaDescription =>
      'Lädt den Baum der Datenquelle des aktuellen Tabs neu.';

  @override
  String get commandToggleSoftWrapTitle => 'Zeilenumbruch umschalten';

  @override
  String get commandToggleSoftWrapDescription =>
      'Bricht die langen Zeilen des SQL-Editors um oder lässt ihn seitwärts scrollen.';

  @override
  String get commandFormatSqlTitle => 'SQL formatieren';

  @override
  String get commandFormatSqlDescription =>
      'Ordnet die Auswahl oder den ganzen Text der Konsole lesbar an: Klauseln auf eigenen Zeilen, Listen ein Eintrag pro Zeile.';

  @override
  String get commandCompactSqlTitle => 'SQL komprimieren';

  @override
  String get commandCompactSqlDescription =>
      'Setzt jede Anweisung der Auswahl oder des ganzen Konsolentexts in eine Zeile.';

  @override
  String get commandExplainPlanTitle => 'Ausführungsplan';

  @override
  String get commandExplainPlanDescription =>
      'Zeigt, wie die Datenbank die Auswahl oder die Anweisung am Cursor ausführen würde.';

  @override
  String get consoleNoDatabaseWarning =>
      'Tabellennamen ohne Schema werden nicht gefunden';

  @override
  String get runThisStatement => 'Diese Anweisung ausführen';

  @override
  String editorLineColumn(int line, int column) {
    return 'Z $line, Sp $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Anweisung $index von $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Einstellungen';

  @override
  String get commandOpenSettingsDescription => 'Öffnet die Einstellungen.';

  @override
  String get commandNextBlockTitle => 'Nächster Bereich';

  @override
  String get commandNextBlockDescription =>
      'Gibt die Tastatur an den nächsten Teil des Fensters: Datenbankbaum, Tabs, Werkzeugleiste, Editor, Tabelle.';

  @override
  String get commandPreviousBlockTitle => 'Vorheriger Bereich';

  @override
  String get commandPreviousBlockDescription =>
      'Gibt die Tastatur an den vorherigen Teil des Fensters.';

  @override
  String get commandGoToExplorerTitle => 'Zum Datenbankbaum';

  @override
  String get commandGoToExplorerDescription =>
      'Gibt die Tastatur an den Datenbankbaum und blendet ihn ein, falls er ausgeblendet ist.';

  @override
  String get commandGoToTabsTitle => 'Zu den Tabs';

  @override
  String get commandGoToTabsDescription =>
      'Gibt die Tastatur an die Tab-Liste: Pfeiltasten wechseln Tabs, Tippen durchsucht sie, Enter wechselt in den Tab.';

  @override
  String get commandGoToToolbarTitle => 'Zur Werkzeugleiste';

  @override
  String get commandGoToToolbarDescription =>
      'Gibt die Tastatur an die erste Schaltfläche über dem Inhalt des Tabs; Tab geht weiter durch die Schaltflächen.';

  @override
  String get commandGoToEditorTitle => 'Zum Editor';

  @override
  String get commandGoToEditorDescription =>
      'Gibt die Tastatur an den SQL-Editor der Konsole oder an den Filter einer Tabelle.';

  @override
  String get commandGoToGridTitle => 'Zur Tabelle';

  @override
  String get commandGoToGridDescription =>
      'Gibt die Tastatur an die Tabelle der Zeilen.';

  @override
  String get commandZoomInTitle => 'Vergrößern';

  @override
  String get commandZoomInDescription => 'Vergrößert die gesamte Oberfläche.';

  @override
  String get commandZoomOutTitle => 'Verkleinern';

  @override
  String get commandZoomOutDescription => 'Verkleinert die gesamte Oberfläche.';

  @override
  String get commandZoomResetTitle => 'Zoom zurücksetzen';

  @override
  String get commandZoomResetDescription => 'Zeigt die Oberfläche in 100 %.';

  @override
  String get commandShowContextMenuTitle => 'Kontextmenü öffnen';

  @override
  String get commandShowContextMenuDescription =>
      'Öffnet das Menü des ausgewählten Elements wie ein Rechtsklick darauf.';

  @override
  String get commandAddRowTitle => 'Zeile hinzufügen';

  @override
  String get commandAddRowDescription =>
      'Fügt der bearbeiteten Tabelle eine Zeile hinzu.';

  @override
  String get commandDeleteRowsTitle => 'Zeilen löschen';

  @override
  String get commandDeleteRowsDescription =>
      'Markiert die ausgewählten Zeilen zum Löschen oder stellt sie wieder her.';

  @override
  String get commandSetNullTitle => 'Auf NULL setzen';

  @override
  String get commandSetNullDescription =>
      'Setzt die ausgewählten Zellen auf NULL.';

  @override
  String get commandRevertChangesTitle => 'Änderungen verwerfen';

  @override
  String get commandRevertChangesDescription =>
      'Verwirft die ausstehenden Änderungen der Tabelle.';

  @override
  String get commandSelectAllCellsTitle => 'Alle Zellen auswählen';

  @override
  String get commandSelectAllCellsDescription =>
      'Wählt alle Zeilen und Spalten des Rasters aus.';

  @override
  String get commandCopyCellsTitle => 'Zellen kopieren';

  @override
  String get commandCopyCellsDescription =>
      'Kopiert die ausgewählten Zellen, durch Tabulatoren getrennt.';

  @override
  String get commandEditCellTitle => 'Zelle bearbeiten';

  @override
  String get commandEditCellDescription =>
      'Öffnet den Editor für die fokussierte Zelle.';

  @override
  String get cellMenuCopyAs => 'Kopieren als';

  @override
  String get cellMenuFilter => 'Nach Wert filtern';

  @override
  String get cellMenuRevertValues => 'Werte zurücksetzen';

  @override
  String get cellMenuShowValue => 'Wert anzeigen';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen duplizieren',
      one: 'Zeile duplizieren',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen löschen',
      one: 'Zeile löschen',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen wiederherstellen',
      one: 'Zeile wiederherstellen',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Zu Spalte springen';

  @override
  String get columnListSearchHint => 'Spalten suchen';

  @override
  String get columnListPrimaryKey => 'Primärschlüssel';

  @override
  String get globalSearchHint =>
      'Datenquellen, Tabellen, Spalten, Tabs, Einstellungen';

  @override
  String get globalSearchPrompt =>
      'Tippen zum Suchen. Tab wechselt die Kategorie.';

  @override
  String get nothingFound => 'Nichts gefunden';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Nicht durchsucht: $sources. Ihre Tabellen und Spalten werden gefunden, sobald ihre Schemas gelesen wurden, etwa durch Öffnen im Datenbankbaum.';
  }

  @override
  String get searchCategoryAll => 'Alle';

  @override
  String get searchCategoryDataSources => 'Datenquellen';

  @override
  String get searchCategoryTables => 'Tabellen';

  @override
  String get searchCategoryColumns => 'Spalten';

  @override
  String get searchCategoryTabs => 'Offene Tabs';

  @override
  String get searchCategorySettings => 'Einstellungen';

  @override
  String get consoleOutputTab => 'Datenbankausgabe';

  @override
  String get consoleHistoryTab => 'Verlauf';

  @override
  String get historyRunAgain => 'Erneut ausführen';

  @override
  String get consoleMessagesTab => 'Meldungen';

  @override
  String get consoleOutputTitle => 'Ausgabe';

  @override
  String get consoleMaximizeOutput => 'Ausgabe maximieren';

  @override
  String get consoleRestoreOutput => 'Ausgabe wiederherstellen';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anweisungen',
      one: '1 Anweisung',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeilen',
      one: 'Zeile',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeilen',
      one: 'Zeile',
    );
    return 'erste $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'Fehler';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeilen geändert',
      one: 'Zeile geändert',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Fehler';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Fehler $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Anweisung $index, Zeile $line.';
  }

  @override
  String get consoleErrorBefore => 'Die Anweisungen davor wurden ausgeführt.';

  @override
  String consoleGoToLine(int line) {
    return 'Zu Zeile $line';
  }

  @override
  String get consoleCopyError => 'Fehler kopieren';

  @override
  String get consoleNoMessages => 'Noch keine Meldungen';

  @override
  String get consoleHintRun => 'Anweisung am Cursor ausführen';

  @override
  String get consoleHintRunAll => 'ganzes Skript ausführen';

  @override
  String get consoleHintExplain => 'ihren Plan zeigen';

  @override
  String get consoleHintGutterRuns => 'am Rand führt eine Anweisung aus';

  @override
  String get commandToggleOutputTitle => 'Ausgabe ein- oder ausblenden';

  @override
  String get commandToggleOutputDescription =>
      'Blendet die Ausgabe unter dem Editor einer Konsole aus oder wieder ein.';

  @override
  String get consoleCutNote =>
      'Danach liefen weitere Anweisungen, daher wurde nur die erste Seite der Zeilen geholt: führen Sie sie allein aus, um den Rest zu erhalten.';

  @override
  String get consoleHideResults => 'Ergebnisse einklappen';

  @override
  String get consoleShowResults => 'Ergebnisse ausklappen';

  @override
  String get historyScopeTab => 'Dieser Tab';

  @override
  String get historyScopeDataSource => 'Gesamte Datenquelle';

  @override
  String get historyScopeTooltip => 'Welche Abfragen angezeigt werden';

  @override
  String get columnMenuCopyName => 'Spaltennamen kopieren';

  @override
  String get columnMenuPin => 'Spalte fixieren';

  @override
  String get columnMenuUnpin => 'Spalte lösen';

  @override
  String get columnMenuPinUpTo => 'Spalten bis hier fixieren';

  @override
  String get columnMenuUnpinAll => 'Alle Spalten lösen';

  @override
  String get columnMenuHide => 'Spalte ausblenden';

  @override
  String get columnMenuHideOthers => 'Andere Spalten ausblenden';

  @override
  String get columnMenuShowAll => 'Alle Spalten einblenden';

  @override
  String get columnMenuFitToWindow => 'Spalten an Fenster anpassen';

  @override
  String get columnMenuResetWidths => 'Spaltenbreiten zurücksetzen';

  @override
  String get columnMenuSortAscending => 'ORDER BY aufsteigend';

  @override
  String get columnMenuSortDescending => 'ORDER BY absteigend';

  @override
  String get tabMenuClose => 'Schließen';

  @override
  String get tabMenuCloseOthers => 'Andere Tabs schließen';

  @override
  String get tabMenuCloseAll => 'Alle Tabs schließen';

  @override
  String get tabMenuCloseBelow => 'Tabs darunter schließen';

  @override
  String get tabMenuCloseRight => 'Tabs rechts schließen';

  @override
  String get tabMenuCopyReference => 'Referenz kopieren';

  @override
  String get tabMenuPin => 'Tab anheften';

  @override
  String get tabMenuUnpin => 'Tab lösen';

  @override
  String get tabMenuReopenClosed => 'Geschlossenen Tab wieder öffnen';

  @override
  String get tabMenuExport => 'Daten in Datei exportieren';

  @override
  String get unpinTabTooltip => 'Lösen';

  @override
  String get commandReopenClosedTabTitle => 'Geschlossenen Tab wieder öffnen';

  @override
  String get commandReopenClosedTabDescription =>
      'Öffnet den zuletzt geschlossenen Tab wieder.';

  @override
  String get tabMenuUnpinAll => 'Alle Tabs lösen';

  @override
  String get actionModifyTable => 'Tabelle ändern…';

  @override
  String get actionModifyColumn => 'Spalte ändern…';

  @override
  String get actionModifyIndex => 'Index ändern…';

  @override
  String get actionNew => 'Neu';

  @override
  String get actionDrop => 'Löschen…';

  @override
  String get actionCopyName => 'Namen kopieren';

  @override
  String get copyQualifiedName => 'Qualifizierter Name';

  @override
  String get actionTruncate => 'Leeren…';

  @override
  String dropTableTitle(String name) {
    return 'Tabelle $name löschen?';
  }

  @override
  String dropViewTitle(String name) {
    return 'View $name löschen?';
  }

  @override
  String truncateTitle(String name) {
    return 'Alle Zeilen von $name löschen?';
  }

  @override
  String get dropTableWarning =>
      'Die Tabelle wird mit allen Zeilen gelöscht, ihre Tabs werden geschlossen. Das lässt sich nicht rückgängig machen.';

  @override
  String get dropViewWarning =>
      'Die View wird gelöscht, ihre Tabs werden geschlossen. Das lässt sich nicht rückgängig machen.';

  @override
  String get truncateWarning =>
      'Die Tabelle bleibt, alle ihre Zeilen werden gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get dropCascade =>
      'CASCADE: auch alles löschen, was davon abhängt, etwa Views und Fremdschlüssel';

  @override
  String get truncateCascade =>
      'CASCADE: auch alle Zeilen der Tabellen löschen, die darauf verweisen';

  @override
  String get dropConfirm => 'Löschen';

  @override
  String get truncateConfirm => 'Leeren';

  @override
  String removeSourceTitle(String name) {
    return '$name entfernen?';
  }

  @override
  String get removeSourceWarning =>
      'Die Datenquelle wird mit Verbindungseinstellungen und gespeichertem Passwort aus der Liste entfernt. Die Datenbank selbst bleibt unverändert.';

  @override
  String get consoleSourceTooltip => 'Datenquelle, auf der die Abfragen laufen';

  @override
  String get consoleWhereTooltip => 'Wo die Abfragen laufen';

  @override
  String get consoleDatabaseTooltip =>
      'Datenbank, in der die Abfragen laufen; USE in einer Abfrage ändert sie';

  @override
  String get consoleSchemaTooltip =>
      'Schema, in dem die Abfragen laufen; SET search_path in einer Abfrage ändert es';

  @override
  String get consoleNoDatabase => 'Keine Datenbank';

  @override
  String structureTabTitle(String name) {
    return '$name ändern';
  }

  @override
  String get structureFolderColumns => 'spalten';

  @override
  String get structureFolderKeys => 'schlüssel';

  @override
  String get structureFolderForeignKeys => 'fremdschlüssel';

  @override
  String get structureFolderIndexes => 'indizes';

  @override
  String get structureFolderChecks => 'checks';

  @override
  String get structureFolderTriggers => 'trigger';

  @override
  String get structureKindColumn => 'Spalte';

  @override
  String get structureKindKey => 'Schlüssel';

  @override
  String get structureKindForeignKey => 'Fremdschlüssel';

  @override
  String get structureKindIndex => 'Index';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Hinzufügen';

  @override
  String get structureRemove => 'Entfernen';

  @override
  String get structureDuplicate => 'Duplizieren';

  @override
  String get structureMoveUp => 'Nach oben';

  @override
  String get structureMoveDown => 'Nach unten';

  @override
  String get structureUnnamed => 'unbenannt';

  @override
  String get structureAutoIncrementTag => 'auto increment';

  @override
  String get structureName => 'Name';

  @override
  String get structureComment => 'Kommentar';

  @override
  String get structureEngine => 'Engine';

  @override
  String get structureCollation => 'Kollation';

  @override
  String get structureNextAutoIncrement => 'Nächster Auto-Increment-Wert';

  @override
  String get structureOptions => 'Optionen';

  @override
  String get structureDataType => 'Datentyp';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Auto increment';

  @override
  String get structureColumnKind => 'Spaltenart';

  @override
  String get structureColumnKindNormal => 'Normal';

  @override
  String get structureColumnKindVirtual => 'Generiert, virtuell';

  @override
  String get structureColumnKindStored => 'Generiert, gespeichert';

  @override
  String get structureDefault => 'Standardausdruck';

  @override
  String get structureExpression => 'Ausdruck';

  @override
  String get structureHidden => 'Versteckt';

  @override
  String get structureOnUpdate => 'Bei Aktualisierung';

  @override
  String get structureColumns => 'Spalten';

  @override
  String get structurePrimaryKey => 'Primärschlüssel';

  @override
  String get structureUnique => 'Eindeutig';

  @override
  String get structureTargetTable => 'Zieltabelle';

  @override
  String get structureTargetColumns => 'Zielspalten';

  @override
  String get structureOnDelete => 'Bei Löschung';

  @override
  String get structureCondition => 'Bedingung';

  @override
  String get structureTiming => 'Zeitpunkt';

  @override
  String get structureEvents => 'Ereignisse';

  @override
  String get structureForEachRow => 'Für jede Zeile';

  @override
  String get structureBody => 'Rumpf';

  @override
  String get structureAddColumnTo => 'Spalte hinzufügen';

  @override
  String structureRemoveColumnFrom(String column) {
    return '$column entfernen';
  }

  @override
  String get structurePreview => 'Vorschau';

  @override
  String get structureNoChanges => 'Keine Änderungen';

  @override
  String get structureExecute => 'Ausführen';

  @override
  String get structureOpenInConsole => 'In Konsole öffnen';

  @override
  String get structureReset => 'Zurücksetzen';

  @override
  String structureConnectFailed(String error) {
    return 'Verbindung fehlgeschlagen: $error';
  }

  @override
  String get hintRequired => 'erforderlich';

  @override
  String get hintNone => 'keine';

  @override
  String get hintDatabaseDefault => 'Standard der Datenbank';

  @override
  String get hintNamedByDatabase => 'von der Datenbank benannt';

  @override
  String get hintNoDefault => 'kein Standardwert';

  @override
  String get hintNoPassword => 'kein Passwort';

  @override
  String get hintEmptyString => 'leere Zeichenkette';

  @override
  String get structureSearchHint => 'Struktur durchsuchen';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Zeilen: $rows, Spalten: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Zeile $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Datenschutz';

  @override
  String get settingPrivacyPolicyTitle => 'Datenschutzerklärung';

  @override
  String get settingPrivacyPolicyDescription =>
      'Was Rosebase auf diesem Computer speichert und was es über das Netzwerk sendet. Die Erklärung ist auf Englisch.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'Datenschutz, Privatsphäre, Daten, personenbezogene Daten, Telemetrie, Tracking, Statistik, Protokolle, Passwörter, Netzwerk, DSGVO';

  @override
  String get readPrivacyPolicy => 'Lesen';

  @override
  String get privacyPolicyUnreadable =>
      'Die Erklärung konnte nicht aus den Dateien der App gelesen werden.';

  @override
  String cannotOpenLink(String url) {
    return 'Der Desktop konnte $url nicht öffnen.';
  }

  @override
  String get settingsCategoryAbout => 'Über';

  @override
  String get settingVersionTitle => 'Version';

  @override
  String get settingVersionDescription =>
      'Die laufende Version von Rosebase. Kopieren Sie sie mit der des Systems für eine Problemmeldung.';

  @override
  String get settingVersionKeywords => 'Version, Build, Release, Über';

  @override
  String updateButton(String version) {
    return 'Auf $version aktualisieren';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Installiert ist $version.';
  }

  @override
  String get updateDownload => 'Herunterladen';

  @override
  String get updateReleasePage => 'Release-Seite';

  @override
  String get updateHowToAppImage =>
      'Laden Sie das neue AppImage herunter und starten Sie es anstelle von diesem.';

  @override
  String updateHowToDeb(String file) {
    return 'Laden Sie das Paket herunter und installieren Sie es über dieses: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Laden Sie das Bundle herunter und installieren Sie es über dieses: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase stammt aus einem Nix-Flake: Aktualisieren Sie dessen Input (`nix flake update`) und bauen Sie neu.';

  @override
  String get updateHowToArchive =>
      'Laden Sie das Archiv herunter und entpacken Sie es anstelle von diesem.';

  @override
  String get updateHowToMac =>
      'Laden Sie das Disk-Image herunter und ziehen Sie Rosebase in „Programme“, um dieses zu ersetzen.';

  @override
  String get updateHowToWindows =>
      'Laden Sie das Installationsprogramm herunter und starten Sie es: Es ersetzt diese Version.';

  @override
  String get settingUpdatesTitle => 'Updates';

  @override
  String get settingUpdatesDescription =>
      'Rosebase fragt beim Start und einmal täglich bei GitHub nach neuen Releases und zeigt eine neuere Version in der Kopfzeile. Alpha- und Betaversionen werden nur denen angeboten, die eine solche verwenden.';

  @override
  String get settingUpdatesKeywords =>
      'Update, Aktualisierung, neue Version, Release, prüfen, herunterladen';

  @override
  String get updateUpToDate => 'Dies ist die neueste Version.';

  @override
  String get updateCheckFailed =>
      'GitHub war nicht erreichbar, um nach Updates zu suchen.';

  @override
  String get updateChecking => 'Suche nach Updates…';

  @override
  String get checkForUpdatesNow => 'Jetzt prüfen';

  @override
  String get settingsCategoryBackup => 'Sicherung';

  @override
  String get settingSettingsFileTitle => 'Einstellungsdatei';

  @override
  String get settingSettingsFileDescription =>
      'Speichert die Einstellungen und Tastenkürzel in einer Datei oder übernimmt sie aus einer, etwa einer auf einem anderen Computer gespeicherten. Datenquellen, Passwörter, Abfrageverlauf und offene Tabs sind nicht enthalten.';

  @override
  String get settingSettingsFileKeywords =>
      'exportieren, importieren, übertragen, umziehen, kopieren, sicherung, backup, datei, tastenkürzel';

  @override
  String get settingsExport => 'Exportieren…';

  @override
  String get settingsImport => 'Importieren…';

  @override
  String get settingsRestore => 'Import rückgängig machen';

  @override
  String get settingsRestored =>
      'Die Einstellungen von vor dem Import sind wiederhergestellt.';

  @override
  String get settingsFileType => 'Rosebase-Einstellungen';

  @override
  String settingsExported(String path) {
    return 'Einstellungen gespeichert unter $path';
  }

  @override
  String get settingsNotSettingsFile =>
      'es ist keine Einstellungsdatei von Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'sie enthält die Einstellungen von $app';
  }

  @override
  String settingsNewer(String version) {
    return 'sie wurde von Rosebase $version gespeichert, einer neueren Version: Aktualisieren Sie Rosebase, um sie zu importieren';
  }

  @override
  String get settingsSame =>
      'Die Datei enthält die Einstellungen, die Sie bereits haben.';

  @override
  String get settingsImportTitle => 'Einstellungen importieren?';

  @override
  String get settingsImportWarning =>
      'Ihre aktuellen Einstellungen bleiben bis zum nächsten Import erhalten: „Import rückgängig machen“ stellt sie wieder her.';

  @override
  String get settingsImportConfirm => 'Importieren';

  @override
  String get settingsImportChanges => 'Diese Einstellungen ändern sich:';

  @override
  String get settingsImported => 'Einstellungen importiert.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Speichert die Einstellungsdatei in einem geheimen Gist Ihres GitHub-Kontos und stellt sie von dort wieder her, etwa auf einem anderen Computer. Ein geheimer Gist ist weder aufgelistet noch durchsuchbar, aber jeder mit seinem Link kann ihn lesen; er enthält keine Datenquelle und kein Passwort.';

  @override
  String get settingGistKeywords =>
      'github, gist, sicherung, backup, cloud, synchronisieren, wiederherstellen, anmelden';

  @override
  String get gistSignIn => 'Bei GitHub anmelden…';

  @override
  String gistSignedIn(String login) {
    return 'Bei GitHub angemeldet als $login';
  }

  @override
  String get gistSave => 'Im Gist speichern';

  @override
  String get gistRestore => 'Aus dem Gist wiederherstellen…';

  @override
  String get gistSignOut => 'Abmelden';

  @override
  String get gistSaved => 'Einstellungen in Ihrem geheimen Gist gespeichert.';

  @override
  String get gistEmpty =>
      'Dieses GitHub-Konto hat noch keinen Einstellungs-Gist: Speichern Sie zuerst dorthin.';

  @override
  String gistNotRead(String reason) {
    return 'Der Gist kann nicht gelesen werden: $reason';
  }

  @override
  String get gistFailed =>
      'GitHub war nicht erreichbar. Versuchen Sie es später erneut.';

  @override
  String get gistSignInAgain =>
      'GitHub akzeptiert diese Anmeldung nicht mehr: Melden Sie sich erneut an.';

  @override
  String get gistSignedOut =>
      'Von GitHub abgemeldet. Der Gist bleibt in Ihrem Konto.';

  @override
  String get gitHubSignInTitle => 'Bei GitHub anmelden';

  @override
  String get gitHubSignInSteps =>
      'Öffnen Sie GitHub und geben Sie dort diesen Code ein. Rosebase verlangt nur, Ihre Gists zu lesen und zu schreiben.';

  @override
  String get gitHubCopyCode => 'Code kopieren';

  @override
  String get gitHubOpen => 'GitHub öffnen';

  @override
  String get gitHubConnecting => 'Code wird bei GitHub angefordert…';

  @override
  String get gitHubWaiting => 'Warten auf die Eingabe des Codes bei GitHub…';

  @override
  String get gitHubDenied => 'Die Anmeldung wurde bei GitHub abgelehnt.';

  @override
  String get gitHubExpired =>
      'Der Code ist abgelaufen, bevor er eingegeben wurde: Brechen Sie ab und melden Sie sich erneut an.';

  @override
  String get updateInstall => 'Installieren und neu starten';

  @override
  String get updateHowToSelf =>
      'Rosebase lädt die neue Version herunter, prüft, dass sie die des Releases ist, ersetzt diese hier damit und startet neu.';

  @override
  String get updateDownloading => 'Die neue Version wird heruntergeladen…';

  @override
  String get updateRestarting => 'Neustart…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase lädt die neue Version in Ihren Download-Ordner, prüft, dass sie die des Releases ist, und nennt den Befehl, der sie installiert.';

  @override
  String get updateDownloaded =>
      'Die neue Version ist heruntergeladen und geprüft. Installieren Sie sie mit diesem Befehl im Terminal und starten Sie Rosebase dann neu:';

  @override
  String get updateCommandCopied => 'Kopiert';

  @override
  String get updateDownloadInBrowser => 'Im Browser herunterladen';

  @override
  String get updateFailedUnsaved =>
      'Rosebase kann die neue Version nicht in Ihrem Download-Ordner speichern. Laden Sie sie im Browser herunter.';

  @override
  String get updateFailedNetwork =>
      'Die neue Version konnte nicht heruntergeladen werden. Versuchen Sie es erneut oder laden Sie sie selbst herunter.';

  @override
  String get updateFailedRejected =>
      'Der Download passt nicht zur Signatur des Releases und wurde daher nicht installiert. Laden Sie die neue Version von der Release-Seite herunter.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase kann nicht in den Ordner schreiben, in dem es installiert ist. Laden Sie die neue Version selbst herunter.';

  @override
  String get updateFailedInstall =>
      'Die neue Version konnte nicht installiert werden. Laden Sie sie selbst herunter.';

  @override
  String get updateFailedRestart =>
      'Die neue Version ist installiert: Starten Sie Rosebase erneut, um sie auszuführen.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, Build $build';
  }

  @override
  String get copyVersionTooltip => 'Version und System kopieren';

  @override
  String get versionCopied => 'Version und System kopiert';

  @override
  String get settingChangelogTitle => 'Änderungsprotokoll';

  @override
  String get settingChangelogDescription =>
      'Was sich in jeder Version geändert hat, auf GitHub.';

  @override
  String get settingChangelogKeywords =>
      'Änderungsprotokoll, Änderungen, Versionshinweise, Neuigkeiten, Verlauf';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription =>
      'Ein Problem melden oder eine Funktion vorschlagen, auf GitHub.';

  @override
  String get settingIssuesKeywords =>
      'Issues, Fehler, Bug, Problem, melden, Feedback, Funktionswunsch, Support';

  @override
  String get settingLicencesTitle => 'Lizenzen';

  @override
  String get settingLicencesDescription =>
      'Rosebase ist Open Source unter der MIT-Lizenz und wird mit Open-Source-Paketen gebaut, jedes unter seiner eigenen Lizenz.';

  @override
  String get settingLicencesKeywords =>
      'Lizenz, Open Source, MIT, Urheberrecht, rechtlich, Drittanbieter';

  @override
  String get showLicences => 'Anzeigen';

  @override
  String get openLinkButton => 'Öffnen';

  @override
  String get settingReportProblemTitle => 'Problem melden';

  @override
  String get settingReportProblemDescription =>
      'Öffnet eine Fehlermeldung auf GitHub mit eingetragener Version und System. Das Protokoll kommt nur hinein, wenn Sie es nach dem Ansehen hinzufügen.';

  @override
  String get settingReportProblemKeywords =>
      'melden, Problem, Fehler, Bug, Absturz, Protokoll, Feedback, Issue';

  @override
  String get reportProblemButton => 'Melden…';

  @override
  String get reportProblemIntro =>
      'Öffnet das Formular für Fehlermeldungen auf GitHub mit dem, was unten steht. Der Browser sendet es beim Öffnen der Seite an GitHub; veröffentlicht wird die Meldung erst, wenn Sie sie dort absenden, und Issues sind öffentlich.';

  @override
  String get reportVersionLabel => 'Version';

  @override
  String get reportSystemLabel => 'System';

  @override
  String get reportAddLog => 'Protokoll wie angezeigt hinzufügen';

  @override
  String reportLogFits(int shown, int total) {
    return 'Die letzten $shown der $total Zeilen des Protokolls passen in die Meldung. Um alles zu senden, hängen Sie die Dateien aus dem Protokollordner an.';
  }

  @override
  String get openLogFolder => 'Protokollordner öffnen';

  @override
  String get openOnGitHub => 'Auf GitHub öffnen';

  @override
  String get logUnreadable => 'Das Protokoll konnte nicht gelesen werden.';

  @override
  String get logEmpty => 'Das Protokoll ist leer.';

  @override
  String get sshTunnel => 'Über einen SSH-Tunnel verbinden';

  @override
  String get sshTunnelHint =>
      'Host und Port oben gelten so, wie der SSH-Server sie sieht.';

  @override
  String get fieldSshHost => 'SSH-Host';

  @override
  String get fieldSshPort => 'SSH-Port';

  @override
  String get fieldSshUser => 'SSH-Benutzer';

  @override
  String get fieldSshAuth => 'Anmelden mit';

  @override
  String get sshAuthPassword => 'Passwort';

  @override
  String get sshAuthKey => 'Schlüsseldatei';

  @override
  String get sshAuthAgent => 'SSH-Agent';

  @override
  String get fieldKeyFile => 'Schlüsseldatei';

  @override
  String get chooseKeyFile => 'Schlüsseldatei wählen';

  @override
  String get fieldSshPassword => 'SSH-Passwort';

  @override
  String get fieldPassphrase => 'Passphrase des Schlüssels';

  @override
  String get hintNoPassphrase => 'keine Passphrase';

  @override
  String get sshAgentNote =>
      'Meldet sich mit den Schlüsseln des laufenden SSH-Agenten an.';

  @override
  String get secretsInKeyring =>
      'Die Passwörter und die Passphrase des Schlüssels werden im Schlüsselbund des Desktops gespeichert.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full kann das Zertifikat nicht durch einen SSH-Tunnel prüfen: wählen Sie require.';

  @override
  String trustedHostKey(String key) {
    return 'Vertrauenswürdiger Host-Schlüssel: $key';
  }

  @override
  String get forgetHostKey => 'Vergessen';

  @override
  String hostKeyTitle(String server) {
    return 'Dem SSH-Server $server vertrauen?';
  }

  @override
  String get hostKeyWarning =>
      'Sein Host-Schlüssel ist noch unbekannt. Vergleichen Sie den Fingerabdruck unten mit dem, den Ihnen der Administrator des Servers nennt: Weichen sie ab, steht womöglich jemand zwischen Ihnen und dem Server.';

  @override
  String get hostKeyTrust => 'Vertrauen und verbinden';

  @override
  String connectionLostNotice(String reason) {
    return 'Die Verbindung ist verloren gegangen ($reason). Die nächste Abfrage verbindet sich neu; was ihre Sitzung hatte, etwa eine offene Transaktion oder das gewechselte Schema, ist verloren.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'Die Verbindung ging verloren, bevor die Änderungen bestätigt wurden ($reason); der Server hat sie zurückgerollt: Nichts wurde geschrieben. Die Änderungen sind noch da; Übernehmen verbindet sich neu.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'Die Verbindung ging während der Bestätigung verloren ($reason): Die Änderungen sind vielleicht geschrieben, vielleicht nicht. Laden Sie die Zeilen neu, bevor Sie erneut übernehmen, sonst werden sie womöglich doppelt geschrieben.';
  }

  @override
  String lostTransaction(String reason) {
    return 'Die Verbindung ist verloren gegangen ($reason), und der Server hat die offene Transaktion zurückgerollt: Die darin übernommenen Änderungen sind nicht in der Datenbank. Die noch angezeigten Änderungen sind ebenfalls nicht geschrieben; Übernehmen verbindet sich neu und beginnt eine neue Transaktion.';
  }

  @override
  String get changesMayBeWritten => 'Änderungen sind womöglich geschrieben';

  @override
  String get transactionRolledBack => 'Transaktion zurückgerollt';

  @override
  String structureLostUnchanged(String reason) {
    return 'Die Verbindung ging verloren, bevor die Änderungen bestätigt wurden ($reason): Die Tabelle ist unverändert. Ausführen verbindet sich neu.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'Die Verbindung ging während der Bestätigung verloren ($reason): Die Änderungen sind vielleicht angewendet, vielleicht nicht. Die Tabelle wurde neu gelesen; vergleichen Sie sie mit dem, was Sie wollten.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'nachdem $applied Anweisungen wirksam wurden',
      one: 'nachdem 1 Anweisung wirksam wurde',
      zero: 'bevor eine Anweisung wirksam wurde',
    );
    return 'Die Verbindung ist verloren gegangen ($reason), $_temp0; die Tabelle wurde neu gelesen. Diese Anweisung wurde vielleicht angewendet, vielleicht nicht:';
  }

  @override
  String get structureNotRun => 'Diese wurden nicht ausgeführt:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver bestätigt jede Anweisung einzeln: Die vorherigen wurden wirksam, und die Tabelle wurde neu gelesen.';
  }

  @override
  String get readOnlySource => 'Schreibgeschützt';

  @override
  String get readOnlySourceHint =>
      'Die Datenbank lehnt Änderungen ab, damit nichts versehentlich geändert wird. Eine Konsole kann das per SQL abschalten; das verhindern nur die Rechte des Benutzers.';

  @override
  String get readOnlySourceTooltip =>
      'Schreibgeschützt: Die Datenbank lehnt Änderungen ab';

  @override
  String get readOnlyDetail => 'schreibgeschützt';

  @override
  String get readOnlySourceBlocked =>
      'Die Datenquelle ist schreibgeschützt: Ihre Zeilen können hier weder geändert noch importiert werden.';

  @override
  String get readOnlyStructure =>
      'Die Datenquelle ist schreibgeschützt: Die Änderungen können vorbereitet und in einer Konsole geöffnet, aber hier nicht ausgeführt werden.';

  @override
  String get actionMakeReadOnly => 'Schreibschutz aktivieren';

  @override
  String get actionAllowChanges => 'Änderungen erlauben';

  @override
  String get actionColour => 'Farbe';

  @override
  String get colourNone => 'Keine';

  @override
  String get colourRed => 'Rot';

  @override
  String get colourOrange => 'Orange';

  @override
  String get colourYellow => 'Gelb';

  @override
  String get colourGreen => 'Grün';

  @override
  String get colourTeal => 'Petrol';

  @override
  String get colourBlue => 'Blau';

  @override
  String get colourPurple => 'Lila';

  @override
  String get colourPink => 'Rosa';

  @override
  String get colourGrey => 'Grau';

  @override
  String dropSchemaTitle(String name) {
    return 'Schema $name löschen?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Datenbank $name löschen?';
  }

  @override
  String get dropSchemaWarning =>
      'Das Schema wird auf dem Server gelöscht, die Tabs seiner Tabellen werden geschlossen. Das lässt sich nicht rückgängig machen.';

  @override
  String get dropDatabaseWarning =>
      'Die Datenbank wird auf dem Server mit allen Tabellen und deren Zeilen gelöscht, ihre Tabs werden geschlossen. Das lässt sich nicht rückgängig machen.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name ist die Standarddatenbank der Datenquelle: Die Datenquelle hat danach keine mehr.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: auch den gesamten Inhalt und alles davon Abhängige löschen. Ohne dies lässt sich nur ein leeres Schema löschen';

  @override
  String dropTablesTitle(int count) {
    return 'Ausgewählte Tabellen löschen ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Ausgewählte Views löschen ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Ausgewählte Tabellen und Views löschen ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Ausgewählte Schemas löschen ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Ausgewählte Datenbanken löschen ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Alle Zeilen der ausgewählten Tabellen löschen ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Ausgewählte Datenquellen entfernen ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Sie werden mit ihrem gesamten Inhalt gelöscht, ihre Tabs werden geschlossen. Das lässt sich nicht rückgängig machen.';

  @override
  String get truncateSeveralWarning =>
      'Die Tabellen bleiben, alle ihre Zeilen werden gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get removeSourcesWarning =>
      'Die Datenquellen werden mit Verbindungseinstellungen und gespeicherten Passwörtern aus der Liste entfernt. Die Datenbanken selbst bleiben unverändert.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Erledigt: $done von $total. Hier stehen die verbleibenden Anweisungen.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns': 'Diese Tabelle hat berechnete Spalten, die hier nicht geschrieben werden.',
      'columnType': 'Diese Tabelle hat eine Spalte eines Typs, der hier nicht geschrieben wird.',
      'oldFormat': 'Access-97-Dateien werden hier nicht geändert.',
      'openInAccess': 'Access hat diese Datei geöffnet; schließen Sie sie dort, um sie hier zu ändern.',
      'linkedTable': 'Diese Tabelle ist aus einer anderen Datei verknüpft, die hier gelesen, aber nicht geändert wird.',
      'other': 'Access-97-Dateien werden hier nicht geändert.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Tabellendefinitionen von $driver-Dateien werden hier nicht geändert: Die Änderungen lassen sich vorbereiten und in einer Konsole öffnen.';
  }

  @override
  String get treeForms => 'Formulare';

  @override
  String get formFirstRecord => 'Erster Datensatz';

  @override
  String get formPreviousRecord => 'Vorheriger Datensatz';

  @override
  String get formNextRecord => 'Nächster Datensatz';

  @override
  String get formLastRecord => 'Letzter Datensatz';

  @override
  String formRecordOf(int current, int count) {
    return 'Datensatz $current von $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Das Formular selbst erlaubt keine Bearbeitung.',
      'source': 'Die Datensätze des Formulars sind keine Zeilen einer Tabelle dieser Datei und werden daher nur angezeigt.',
      'noKey': 'Der Primärschlüssel der Tabelle des Formulars ist nicht unter seinen Feldern, daher lassen sich Zeilen nicht zum Ändern finden.',
      'other': 'Die Tabelle des Formulars kann hier nicht geändert werden, oder die Datenquelle ist schreibgeschützt.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Dies führt VBA-Code aus ($handler), der hier nicht ausgeführt wird.';
  }

  @override
  String formActionNotRun(String action) {
    return 'Die Makroaktion $action wird hier nicht ausgeführt.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Das Makro konnte nicht ausgeführt werden: $message';
  }

  @override
  String get formNewRecord => 'Neuer Datensatz';

  @override
  String get formNewRecordShown => 'Neuer Datensatz';

  @override
  String get formSaveRecord => 'Datensatz speichern';

  @override
  String get formCancelRecord => 'Neuen Datensatz verwerfen';

  @override
  String get formDeleteRecord => 'Datensatz löschen';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Diesen Datensatz aus $table löschen?';
  }

  @override
  String get formDeleteRecordWarning =>
      'Die Zeile wird sofort aus der Datei gelöscht und kann nicht wiederhergestellt werden.';

  @override
  String get treeModules => 'Module';

  @override
  String get vbaShownNotRun =>
      'VBA-Code wird hier angezeigt, nicht ausgeführt.';

  @override
  String vbaModuleMissing(String module) {
    return 'Die Datei hat kein VBA-Modul namens $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'Der VBA-Code der Datei hat keine Prozedur $procedure.';
  }

  @override
  String get vbaOpenModule => 'Modul öffnen';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Berichte';

  @override
  String get reportRefresh => 'Neu umbrechen';

  @override
  String get reportZoomOut => 'Verkleinern';

  @override
  String get reportZoomIn => 'Vergrößern';

  @override
  String get reportFitWidth => 'An Breite anpassen';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Ausdrücke ließen sich nicht berechnen; ihre Steuerelemente zeigen #Error:',
      one: 'Ein Ausdruck ließ sich nicht berechnen; seine Steuerelemente zeigen #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Seite $number';
  }

  @override
  String get macroChangeTitle => 'Eine Anweisung ausführen, die Zeilen ändert?';

  @override
  String get macroChangeWarning =>
      'Das Makro des Formulars führt sie sofort in der Datei aus; die geänderten Zeilen lassen sich nicht wiederherstellen.';

  @override
  String get macroChangeRun => 'Ausführen';

  @override
  String passwordTitle(String name) {
    return 'Passwort für $name';
  }

  @override
  String get passwordWrong => 'Dieses Passwort öffnet die Datei nicht.';

  @override
  String get passwordRemember => 'Im Schlüsselbund des Desktops speichern';

  @override
  String get passwordOpen => 'Öffnen';

  @override
  String get cellMenuAttachFile => 'Datei anhängen…';

  @override
  String get cellMenuSaveAttachments => 'Anlagen speichern…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien in $folder gespeichert',
      one: '1 Datei in $folder gespeichert',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'mitgeliefert';

  @override
  String get fontDesktop => 'Desktop-Schrift';

  @override
  String get commandFieldHint => 'Zu Tabelle, Tab oder Einstellung…';

  @override
  String get statusCommands => 'Befehle';

  @override
  String get statusTransactionOpen => 'Transaktion offen';

  @override
  String get explorerTitle => 'Datenquellen';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Verbindet über einen SSH-Tunnel';

  @override
  String get sourceConnected => 'Verbunden';

  @override
  String get sourceNotConnected => 'Nicht verbunden';

  @override
  String sourcesActive(int count) {
    return '$count aktiv';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungespeicherte Änderungen',
      one: '1 ungespeicherte Änderung',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zellen',
      one: '1 Zelle',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Zeilen',
      one: '1 neue Zeile',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen gelöscht',
      one: '1 Zeile gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'SQL anzeigen';

  @override
  String get revertButton => 'Verwerfen';

  @override
  String get pendingTabTooltip => 'Noch nicht übermittelte Änderungen';

  @override
  String get settingsAppearanceDescription =>
      'Design, Farben, Schriften und Größe der Oberfläche. Änderungen gelten sofort.';

  @override
  String get settingsTabsDescription => 'Wo die Tabs stehen.';

  @override
  String get settingsDataViewsDescription =>
      'Wie das Datenraster Zeilen zeigt.';

  @override
  String get settingsEditorDescription => 'Schrift des SQL-Editors.';

  @override
  String get settingsKeymapDescription =>
      'Die Tasten jedes Befehls. Ein Befehl kann mehrere haben; drücken Sie eine in der Suche, um ihren Befehl zu finden.';

  @override
  String get settingsBackupDescription =>
      'Ihre Einstellungen in einer eigenen Datei, zum Aufbewahren oder für einen anderen Computer.';

  @override
  String get settingsPrivacyDescription =>
      'Was die App auf Ihrem Computer speichert und was sie sendet.';

  @override
  String get settingsAboutDescription =>
      'Die Version, ihre Updates und wo man ein Problem meldet.';

  @override
  String get settingChanged => 'geändert';

  @override
  String get settingResetTooltip => 'Auf den Standard zurücksetzen';

  @override
  String get settingsChangedNote =>
      'Geänderte Einstellungen sind markiert; jede Markierung setzt den Standard zurück.';

  @override
  String get settingsResetAll => 'Alles zurücksetzen';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einstellungen auf den Standard zurücksetzen?',
      one: '1 Einstellung auf den Standard zurücksetzen?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Die gewählten Werte gehen verloren.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Spalten',
      one: '1 Spalte',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Primärschlüssel';

  @override
  String get foreignKeyTooltip => 'Fremdschlüssel';

  @override
  String get noRelations =>
      'Keine Tabelle verweist auf diese, und sie verweist auf keine.';

  @override
  String get referencesTitle => 'Verweist auf';

  @override
  String get referencedByTitle => 'Referenziert von';

  @override
  String get structureTitle => 'Struktur';

  @override
  String get relationsTitle => 'Beziehungen';

  @override
  String get searchKeySelect => 'auswählen';

  @override
  String get searchKeyOpen => 'öffnen';

  @override
  String get searchKeyNextCategory => 'nächste Kategorie';

  @override
  String get actionPinTable => 'Oben anheften';

  @override
  String get actionUnpinTable => 'Lösen';

  @override
  String get settingConfirmSubmitTitle => 'Vor dem Übermitteln bestätigen';

  @override
  String get settingConfirmSubmitDescription =>
      'Zeigt die Anweisungen, die die Änderungen einer Tabelle schreiben, bevor sie laufen.';

  @override
  String get settingConfirmSubmitKeywords =>
      'speichern,commit,sql,vorschau,bestätigen';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Anweisungen ausführen?',
      one: '1 Anweisung ausführen?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning =>
      'Sie schreiben die Änderungen in die Datenbank.';

  @override
  String get menuFile => 'Datei';

  @override
  String get menuEdit => 'Bearbeiten';

  @override
  String get menuView => 'Ansicht';

  @override
  String get menuQuery => 'Abfrage';

  @override
  String get menuWindow => 'Fenster';

  @override
  String get settingsCategoryExplorer => 'Datenbankbaum';

  @override
  String get settingsExplorerDescription =>
      'Wie der Baum links die Datenquellen und ihren Inhalt zeigt.';

  @override
  String get settingGroupTablesTitle => 'Tabellen nach Präfix gruppieren';

  @override
  String get settingGroupTablesDescription =>
      'Ein Ordner mit 30 oder mehr Tabellen fasst die zusammen, deren Namen gleich beginnen, etwa members_….';

  @override
  String get settingGroupTablesKeywords => 'präfix,gruppe,ordner,baum,tabellen';

  @override
  String get settingGroupTabsTitle => 'Tabs nach Datenquelle gruppieren';

  @override
  String get settingGroupTabsDescription =>
      'Über den Tabs jeder Datenquelle in der Spalte steht ihr Name.';

  @override
  String get settingGroupTabsKeywords =>
      'gruppe,datenquelle,verbindung,tabs,spalte,titel';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Nur für Tabs in einer Spalte rechts: Tab-Platzierung auf „Rechts“ stellen.';

  @override
  String get settingWindowButtonsTitle => 'Fensterknöpfe';

  @override
  String get settingWindowButtonsDescription =>
      'Die Knöpfe in der Titelleiste. Unter einem kachelnden Fenstermanager werden Fenster selten minimiert oder maximiert, und Schließen genügt oft.';

  @override
  String get settingWindowButtonsKeywords =>
      'titelleiste, minimieren, maximieren, schließen, ausblenden, kacheln, fenstermanager, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Der Desktop zeichnet die Titelleiste dieses Fensters und ihre Knöpfe.';
}
