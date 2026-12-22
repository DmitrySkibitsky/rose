// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Aspetto';

  @override
  String get settingsCategoryTabs => 'Schede';

  @override
  String get settingsCategoryDataViews => 'Viste dati';

  @override
  String get settingsCategoryEditor => 'Editor SQL';

  @override
  String get systemDefault => 'Predefinito di sistema';

  @override
  String get settingLanguageTitle => 'Lingua';

  @override
  String get settingLanguageDescription =>
      'La lingua dell\'interfaccia. Predefinito di sistema segue la lingua del desktop.';

  @override
  String get settingLanguageKeywords =>
      'lingua, traduzione, localizzazione, idioma, lingua dell\'interfaccia';

  @override
  String get settingThemeTitle => 'Tema';

  @override
  String get settingThemeDescription =>
      'Colori chiari o scuri, oppure quelli usati dal sistema.';

  @override
  String get settingThemeKeywords =>
      'colore, modalità scura, tema scuro, notte, schema';

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Chiaro';

  @override
  String get themeModeDark => 'Scuro';

  @override
  String get settingLightSchemeTitle => 'Schema di colori chiaro';

  @override
  String get settingLightSchemeDescription =>
      'Colori dell\'interfaccia, della griglia dati e dell\'editor SQL nel tema chiaro.';

  @override
  String get settingDarkSchemeTitle => 'Schema di colori scuro';

  @override
  String get settingDarkSchemeDescription =>
      'Colori dell\'interfaccia, della griglia dati e dell\'editor SQL nel tema scuro.';

  @override
  String get settingSchemeKeywords =>
      'colore, tavolozza, palette, sintassi, evidenziazione';

  @override
  String get settingHighContrastTitle => 'Contrasto elevato';

  @override
  String get settingHighContrastDescription =>
      'Aumenta il contrasto di testo, linee e colori della sintassi in entrambi gli schemi di colori.';

  @override
  String get settingHighContrastKeywords =>
      'contrasto, accessibilità, leggibilità, colore, ipovedenti';

  @override
  String get settingInterfaceFontTitle => 'Carattere dell\'interfaccia';

  @override
  String get settingInterfaceFontDescription =>
      'Pannelli, schede, menu e finestre di dialogo. Predefinito: Inter, incluso nell\'app.';

  @override
  String get settingFontKeywords =>
      'carattere, font, tipo di carattere, famiglia, testo';

  @override
  String get settingInterfaceFontSizeTitle =>
      'Dimensione del carattere dell\'interfaccia';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Pannelli, schede, menu e finestre di dialogo, da $min a $max; le tabelle e l\'editor SQL hanno la propria.';
  }

  @override
  String get settingFontSizeKeywords =>
      'dimensione, testo, carattere, punti, più grande, più piccolo';

  @override
  String get settingInterfaceScaleTitle => 'Scala dell\'interfaccia';

  @override
  String get settingInterfaceScaleDescription =>
      'La dimensione dell\'intera interfaccia.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'La dimensione dell\'intera interfaccia. $zoomIn e $zoomOut ingrandiscono e riducono, $reset ripristina.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'zoom, ingrandimento, scala, dpi, più grande, più piccolo';

  @override
  String get settingTabPlacementTitle => 'Posizione delle schede';

  @override
  String get settingTabPlacementDescription =>
      'Una riga di schede sopra la scheda aperta, o una colonna ridimensionabile a destra.';

  @override
  String get settingTabPlacementKeywords =>
      'posizione, disposizione, lato, verticale, orizzontale';

  @override
  String get tabPlacementTop => 'In alto';

  @override
  String get tabPlacementRight => 'A destra';

  @override
  String get settingGridFontTitle => 'Carattere';

  @override
  String get settingGridFontDescription =>
      'Testo della griglia dei dati. Predefinito: JetBrains Mono, incluso nell\'app.';

  @override
  String get settingGridFontKeywords => 'griglia, tabella, dati';

  @override
  String get settingGridFontSizeTitle => 'Dimensione del carattere';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Testo nella griglia dati, da $min a $max; l\'editor SQL usa un punto in più.';
  }

  @override
  String get settingRowHeightTitle => 'Altezza delle righe';

  @override
  String get settingRowHeightDescription =>
      'L\'altezza di una riga della griglia dati, in pixel logici; mai meno di quanto richiede il carattere.';

  @override
  String get settingRowHeightKeywords =>
      'riga, interlinea, spaziatura, densità, compatto';

  @override
  String get settingPageSizeTitle => 'Dimensione della pagina';

  @override
  String get settingPageSizeDescription =>
      'Righe recuperate da una query prima di fermarsi; una scheda di tabella può sceglierne una propria.';

  @override
  String get settingPageSizeKeywords =>
      'limite, recupero, paginazione, pagine, risultati';

  @override
  String get pageSizeAll => 'Tutte';

  @override
  String get settingEditorFontTitle => 'Carattere';

  @override
  String get settingEditorFontDescription =>
      'L\'editor SQL e l\'SQL altrove: filtri, DDL, valori. Predefinito: JetBrains Mono, incluso nell\'app.';

  @override
  String get settingEditorFontKeywords =>
      'console, codice, spaziatura fissa, monospazio';

  @override
  String get settingSoftWrapTitle => 'A capo nelle righe lunghe';

  @override
  String get settingSoftWrapDescription =>
      'Una riga troppo lunga per l\'editor SQL continua sotto; se disattivato, l\'editor scorre in orizzontale e la sua barra di scorrimento resta esatta negli script lunghi.';

  @override
  String get settingSoftWrapKeywords =>
      'a capo, a capo automatico, righe lunghe';

  @override
  String get settingInlineHintsTitle => 'Mostra i nomi nelle istruzioni';

  @override
  String get settingInlineHintsDescription =>
      'Mostra nell\'editor SQL, prima di un valore, la colonna in cui va e, prima di un letterale, il parametro per cui è passato.';

  @override
  String get settingInlineHintsKeywords =>
      'suggerimenti, nomi dei parametri, nomi delle colonne, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Nessuna impostazione corrisponde a \"$query\"';
  }

  @override
  String get settingsSearchHint => 'Cerca nelle impostazioni';

  @override
  String get clearSearchTooltip => 'Cancella (Esc)';

  @override
  String get fontSearchHint => 'Cerca caratteri';

  @override
  String get fontListFailed => 'Impossibile elencare i caratteri installati.';

  @override
  String get fontNoMatch => 'Nessun carattere corrispondente.';

  @override
  String get tabSearchHint => 'Cerca schede';

  @override
  String get noTabsHint =>
      'Fai doppio clic su un\'origine dati per aprire una console, o su una tabella per vederne i dati';

  @override
  String get settingsButtonTooltip => 'Impostazioni';

  @override
  String get hideSettingsCategoriesTooltip => 'Nascondi le categorie';

  @override
  String get showSettingsCategoriesTooltip => 'Mostra le categorie';

  @override
  String get allTabsTooltip => 'Tutte le schede';

  @override
  String get noMatchingTabs => 'Nessuna scheda corrispondente';

  @override
  String get closeTabTooltip => 'Chiudi';

  @override
  String get fileTypeAll => 'Tutti i file';

  @override
  String get fileTypeSqlite => 'Database SQLite';

  @override
  String get fileTypeAccess => 'Database di Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite ha bisogno della cartella di questo file e Flatpak non permette a Rosebase di aprirla. Consenti la cartella in un terminale e riavvia Rosebase: flatpak override --user --filesystem=<cartella> dev.rosebase.rosebase';

  @override
  String get cancel => 'Annulla';

  @override
  String get close => 'Chiudi';

  @override
  String get copy => 'Copia';

  @override
  String get editorCut => 'Taglia';

  @override
  String get editorPaste => 'Incolla';

  @override
  String get editorUndo => 'Annulla';

  @override
  String get editorRedo => 'Ripeti';

  @override
  String get save => 'Salva';

  @override
  String get search => 'Cerca';

  @override
  String get renameDataSourceTitle => 'Rinomina origine dati';

  @override
  String get rename => 'Rinomina';

  @override
  String get addDataSourceTooltip => 'Aggiungi un\'origine dati';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'File $driver…';
  }

  @override
  String get openSqliteFile => 'Apri un file di database…';

  @override
  String get treeSearchHint => 'Cerca nel database';

  @override
  String get treeNoTables => 'Nessuna tabella';

  @override
  String get treeTables => 'tabelle';

  @override
  String get treeViews => 'viste';

  @override
  String get treeRoutines => 'routine';

  @override
  String get treeIndexes => 'indici';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'univoco';

  @override
  String get loading => 'Caricamento…';

  @override
  String get chooseSchemasTooltip => 'Scegli gli schemi da mostrare';

  @override
  String get chooseDatabasesTooltip => 'Scegli i database da mostrare';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown di $all';
  }

  @override
  String get actionOpenConsole => 'Apri console';

  @override
  String get actionRefresh => 'Aggiorna';

  @override
  String get actionEdit => 'Modifica…';

  @override
  String get actionRename => 'Rinomina…';

  @override
  String get actionRemove => 'Rimuovi';

  @override
  String get actionOpenData => 'Apri dati';

  @override
  String get shownSchemas => 'Schemi mostrati';

  @override
  String get allSchemas => 'Tutti gli schemi';

  @override
  String get shownDatabases => 'Database mostrati';

  @override
  String get allDatabases => 'Tutti i database';

  @override
  String fillIn(String fields) {
    return 'Compila: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Connesso · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Impossibile salvare la password nel portachiavi: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Modifica origine $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Nuova origine $driver';
  }

  @override
  String get fieldName => 'Nome';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Porta';

  @override
  String get fieldDatabase => 'Database';

  @override
  String get fieldUser => 'Utente';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldDefaultSchema => 'Schema predefinito';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint =>
      'nessuno: indica le tabelle con il loro database';

  @override
  String get passwordUnchangedHint => 'invariata';

  @override
  String get passwordInKeyring =>
      'La password è conservata nel portachiavi del desktop.';

  @override
  String get testConnection => 'Verifica connessione';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Copiate le prime $size celle di $rows righe: la selezione supera il limite di copia';
  }

  @override
  String copiedCells(String size) {
    return 'Copiate $size celle';
  }

  @override
  String get connecting => 'Connessione…';

  @override
  String cannotOpen(String name, String error) {
    return 'Impossibile aprire $name: $error';
  }

  @override
  String get running => 'Esecuzione…';

  @override
  String get noResultSet => 'La query non ha restituito alcun result set';

  @override
  String runQueryHint(String shortcut) {
    return 'Esegui una query con $shortcut';
  }

  @override
  String get noRows => 'Nessuna riga';

  @override
  String get noRowsMatchFilter => 'Nessuna riga corrisponde al filtro';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'righe',
      one: 'riga',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'righe interessate',
      one: 'riga interessata',
    );
    return '$rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Pannello valore (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Opzioni di visualizzazione';

  @override
  String get viewTranspose => 'Trasponi';

  @override
  String errorPosition(int line, int column) {
    return 'riga $line, colonna $column';
  }

  @override
  String get error => 'Errore';

  @override
  String errorAt(String position) {
    return 'Errore in $position';
  }

  @override
  String cannotCount(String error) {
    return 'Impossibile contare: $error';
  }

  @override
  String get fileTypeDelimited => 'File CSV e TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Impossibile leggere $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'un campo tra virgolette non è chiuso';

  @override
  String get csvQuoteInUnquotedField =>
      'virgolette in un campo senza virgolette';

  @override
  String get csvTextAfterQuotedField => 'testo dopo un campo tra virgolette';

  @override
  String fileIsEmpty(String path) {
    return '$path è vuoto';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'Colonne inesistenti in $table: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'La riga $row ha $fields campi, l\'intestazione $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiunte $count righe: applicale per scriverle',
      one: 'Aggiunta 1 riga: applicala per scriverla',
    );
    return '$_temp0 nella tabella';
  }

  @override
  String get submitBeforeSorting =>
      'Applica o annulla le modifiche per ordinare le righe';

  @override
  String get zeroRows => '0 righe';

  @override
  String get ofCounting => 'di …';

  @override
  String ofTotal(String total) {
    return 'di $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'di $total+';
  }

  @override
  String get changesNotWritten => 'Le modifiche non sono state scritte';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Prima pagina';

  @override
  String get previousPage => 'Pagina precedente';

  @override
  String get nextPage => 'Pagina successiva';

  @override
  String get lastPage => 'Ultima pagina';

  @override
  String get pageSize => 'Dimensione della pagina';

  @override
  String get countRows => 'Conta righe';

  @override
  String get reloadTooltip => 'Ricarica';

  @override
  String get autoRefresh => 'Aggiornamento automatico';

  @override
  String autoRefreshEvery(String interval) {
    return 'Aggiornamento automatico ogni $interval';
  }

  @override
  String get autoRefreshOff => 'Disattivato';

  @override
  String everyInterval(String interval) {
    return 'Ogni $interval';
  }

  @override
  String get stopTooltip => 'Interrompi';

  @override
  String get addRowTooltip => 'Aggiungi riga';

  @override
  String get deleteRowsTooltip => 'Elimina o ripristina le righe selezionate';

  @override
  String get revertTooltip => 'Annulla le modifiche';

  @override
  String get previewChangesTooltip => 'Anteprima delle modifiche';

  @override
  String get tablePanelChanges => 'Modifiche';

  @override
  String queryConsoleTitle(String table) {
    return '$table: console';
  }

  @override
  String get toConsole => 'Nella console';

  @override
  String get toConsoleTooltip =>
      'Aggiunge la query in fondo alla console della tabella';

  @override
  String get submitTooltip => 'Applica';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Manuale';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip => 'Importa righe da un file CSV o TSV';

  @override
  String get blockedDefinitionLoading =>
      'Lettura della definizione della tabella…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Impossibile leggere la definizione della tabella: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'La tabella non ha una chiave primaria né colonne con cui trovare una riga, quindi la modifica è disattivata.';

  @override
  String get rowsFoundByValues =>
      'La tabella non ha una chiave primaria: una riga viene cercata per tutti i suoi valori. Una modifica che riguarda più righe identiche viene rifiutata.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'Il risultato non contiene la colonna chiave $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nha modificato $changed righe invece di una, quindi non è stato scritto nulla. La riga potrebbe essere cambiata dopo la lettura: ricarica e riprova.';
  }

  @override
  String get refusedNotConnected => 'Non connesso';

  @override
  String get refusedQueryRunning => 'Una query è in esecuzione';

  @override
  String get runStatementTooltip => 'Esegui l\'istruzione al cursore';

  @override
  String get runAllTooltip => 'Esegui tutte le istruzioni';

  @override
  String get historyTooltip => 'Cronologia delle query';

  @override
  String get historyEmpty =>
      'Nessuna query ancora eseguita su questa origine dati';

  @override
  String get historyEmptyTab => 'Nessuna query eseguita in questa scheda';

  @override
  String get nothingMatches => 'Nessuna corrispondenza';

  @override
  String get insert => 'Inserisci';

  @override
  String get valueTitle => 'Valore';

  @override
  String get recordTitle => 'Record';

  @override
  String get openInValueTab => 'Apri nella scheda Valore';

  @override
  String get selectCell => 'Seleziona una cella';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · riga $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caratteri',
      one: '1 carattere',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'mostrati i primi $count';
  }

  @override
  String get formatJson => 'Formatta JSON';

  @override
  String get rawValue => 'Grezzo';

  @override
  String cannotSave(String reason) {
    return 'Impossibile salvare: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Sostituire $name?';
  }

  @override
  String get overwriteWarning =>
      'Il file esiste già. Il suo contenuto andrà perso.';

  @override
  String get actionReplace => 'Sostituisci';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salvate $count righe',
      one: 'Salvata 1 riga',
    );
    return '$_temp0 in $path';
  }

  @override
  String get export => 'Esporta';

  @override
  String get exportSqlInserts => 'Istruzioni SQL INSERT';

  @override
  String get pickerToggleTooltip => 'Mostra o nascondi il selettore (Alt+Down)';

  @override
  String get pickerNow => 'Adesso';

  @override
  String get pickerToday => 'Oggi';

  @override
  String get pickerCloseTooltip =>
      'Chiudi il selettore e digita il valore (Esc)';

  @override
  String get previousMonth => 'Mese precedente';

  @override
  String get nextMonth => 'Mese successivo';

  @override
  String get previousYear => 'Anno precedente';

  @override
  String get nextYear => 'Anno successivo';

  @override
  String get earlierYears => 'Anni precedenti';

  @override
  String get laterYears => 'Anni successivi';

  @override
  String get chooseMonth => 'Scegli un mese';

  @override
  String get chooseYear => 'Scegli un anno';

  @override
  String get settingsTabTitle => 'Impostazioni';

  @override
  String get keyringDismissed => 'la richiesta del portachiavi è stata chiusa';

  @override
  String get defaultSchemaTag => 'predefinito';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Scorciatoie da tastiera';

  @override
  String get keymapKeywords =>
      'scorciatoia, scorciatoia da tastiera, tasto rapido, combinazione di tasti, tastiera';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Esegui una query con il pulsante ▶';

  @override
  String get noShortcut => 'Nessuna scorciatoia';

  @override
  String get addShortcutTooltip => 'Aggiungi una scorciatoia';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Rimuovi $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Ripristina le scorciatoie predefinite';

  @override
  String get pressShortcut => 'Premi una scorciatoia…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut richiede $control, $alt o $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut è già assegnata a «$command».';
  }

  @override
  String get reassignShortcut => 'Riassegna';

  @override
  String get findByShortcutTooltip => 'Trova un’azione dalla sua scorciatoia';

  @override
  String shortcutNotBound(String shortcut) {
    return 'Nessuna azione usa $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Apri file';

  @override
  String get commandOpenFileDescription =>
      'Chiede un file di database da aggiungere come origine dati, o un file SQL da modificare in una console.';

  @override
  String get commandGlobalSearchTitle => 'Cerca ovunque';

  @override
  String get commandGlobalSearchDescription =>
      'Trova le origini dati, le tabelle e le colonne già lette, le schede aperte e le impostazioni.';

  @override
  String get commandNewConsoleTitle => 'Nuova console';

  @override
  String get commandNewConsoleDescription =>
      'Apre una console sull’origine dati della scheda corrente.';

  @override
  String get commandSaveFileTitle => 'Salva';

  @override
  String get commandSaveFileDescription =>
      'Salva il testo della console nel suo file SQL, o chiede dove salvarlo.';

  @override
  String get commandSaveFileAsTitle => 'Salva con nome';

  @override
  String get commandSaveFileAsDescription =>
      'Salva il testo della console in un nuovo file SQL, che la console modifica da quel momento.';

  @override
  String get fileTypeSql => 'File SQL';

  @override
  String get unsavedChanges => 'Modifiche non salvate';

  @override
  String get closeUnsavedTitle => 'Chiudere senza salvare?';

  @override
  String get closeUnsavedWarning =>
      'Le modifiche non salvate di questi file andranno perse:';

  @override
  String get sqlFileNeedsSource =>
      'Aggiungi prima un\'origine dati: un file SQL si apre in una console su di essa.';

  @override
  String get dropFilesHint =>
      'Trascina un file SQL o un file di database per aprirlo';

  @override
  String get commandCloseTabTitle => 'Chiudi scheda';

  @override
  String get commandCloseTabDescription => 'Chiude la scheda corrente.';

  @override
  String get commandNextTabTitle => 'Scheda successiva';

  @override
  String get commandNextTabDescription => 'Passa alla scheda successiva.';

  @override
  String get commandPreviousTabTitle => 'Scheda precedente';

  @override
  String get commandPreviousTabDescription => 'Passa alla scheda precedente.';

  @override
  String get commandRunQueryTitle => 'Esegui';

  @override
  String get commandRunQueryDescription =>
      'Esegue l’istruzione al cursore. In una scheda di tabella, applica le modifiche in sospeso o ricarica le righe.';

  @override
  String get commandRunScriptTitle => 'Esegui tutto';

  @override
  String get commandRunScriptDescription =>
      'Esegue tutte le istruzioni della console.';

  @override
  String get commandStopQueryTitle => 'Interrompi';

  @override
  String get commandStopQueryDescription =>
      'Interrompe la query in esecuzione.';

  @override
  String get commandOpenHistoryTitle => 'Cronologia delle query';

  @override
  String get commandOpenHistoryDescription =>
      'Mostra le query eseguite nella console.';

  @override
  String get commandRefreshSchemaTitle => 'Aggiorna l’albero del database';

  @override
  String get commandRefreshSchemaDescription =>
      'Ricarica l’albero dell’origine dati della scheda corrente.';

  @override
  String get commandToggleSoftWrapTitle => 'Attiva/disattiva a capo automatico';

  @override
  String get commandToggleSoftWrapDescription =>
      'Manda a capo le righe lunghe dell\'editor SQL, o lo fa scorrere in orizzontale.';

  @override
  String get commandFormatSqlTitle => 'Formatta SQL';

  @override
  String get commandFormatSqlDescription =>
      'Dispone la selezione, o tutto il testo della console, per la lettura: clausole su righe proprie, liste con un elemento per riga.';

  @override
  String get commandCompactSqlTitle => 'Compatta SQL';

  @override
  String get commandCompactSqlDescription =>
      'Mette ogni istruzione della selezione, o di tutto il testo della console, su una riga.';

  @override
  String get commandExplainPlanTitle => 'Piano di esecuzione';

  @override
  String get commandExplainPlanDescription =>
      'Mostra come il database eseguirebbe la selezione o l\'istruzione al cursore.';

  @override
  String get consoleNoDatabaseWarning =>
      'I nomi di tabella senza schema non verranno trovati';

  @override
  String get runThisStatement => 'Esegui questa istruzione';

  @override
  String editorLineColumn(int line, int column) {
    return 'Riga $line, col $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Istruzione $index di $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Impostazioni';

  @override
  String get commandOpenSettingsDescription => 'Apre le impostazioni.';

  @override
  String get commandNextBlockTitle => 'Blocco successivo';

  @override
  String get commandNextBlockDescription =>
      'Passa la tastiera alla parte successiva della finestra: l’albero dei database, le schede, la barra degli strumenti, l’editor, la griglia.';

  @override
  String get commandPreviousBlockTitle => 'Blocco precedente';

  @override
  String get commandPreviousBlockDescription =>
      'Passa la tastiera alla parte precedente della finestra.';

  @override
  String get commandGoToExplorerTitle => 'Vai all’albero dei database';

  @override
  String get commandGoToExplorerDescription =>
      'Passa la tastiera all’albero dei database, mostrandolo se è nascosto.';

  @override
  String get commandGoToTabsTitle => 'Vai alle schede';

  @override
  String get commandGoToTabsDescription =>
      'Passa la tastiera all’elenco delle schede: le frecce cambiano scheda, digitando si cerca, Invio entra nella scheda.';

  @override
  String get commandGoToToolbarTitle => 'Vai alla barra degli strumenti';

  @override
  String get commandGoToToolbarDescription =>
      'Passa la tastiera al primo pulsante sopra il contenuto della scheda; Tab passa ai pulsanti successivi.';

  @override
  String get commandGoToEditorTitle => 'Vai all’editor';

  @override
  String get commandGoToEditorDescription =>
      'Passa la tastiera all’editor SQL della console, o al filtro di una tabella.';

  @override
  String get commandGoToGridTitle => 'Vai alla griglia';

  @override
  String get commandGoToGridDescription =>
      'Passa la tastiera alla griglia delle righe.';

  @override
  String get commandZoomInTitle => 'Ingrandisci';

  @override
  String get commandZoomInDescription => 'Ingrandisce l’intera interfaccia.';

  @override
  String get commandZoomOutTitle => 'Riduci';

  @override
  String get commandZoomOutDescription => 'Riduce l’intera interfaccia.';

  @override
  String get commandZoomResetTitle => 'Ripristina zoom';

  @override
  String get commandZoomResetDescription => 'Mostra l’interfaccia al 100%.';

  @override
  String get commandShowContextMenuTitle => 'Apri menu contestuale';

  @override
  String get commandShowContextMenuDescription =>
      'Apre il menu dell’elemento selezionato, come un clic destro su di esso.';

  @override
  String get commandAddRowTitle => 'Aggiungi riga';

  @override
  String get commandAddRowDescription =>
      'Aggiunge una riga alla tabella in modifica.';

  @override
  String get commandDeleteRowsTitle => 'Elimina righe';

  @override
  String get commandDeleteRowsDescription =>
      'Contrassegna le righe selezionate per l’eliminazione, o le ripristina.';

  @override
  String get commandSetNullTitle => 'Imposta NULL';

  @override
  String get commandSetNullDescription =>
      'Imposta a NULL le celle selezionate.';

  @override
  String get commandRevertChangesTitle => 'Annulla le modifiche';

  @override
  String get commandRevertChangesDescription =>
      'Scarta le modifiche in sospeso della tabella.';

  @override
  String get commandSelectAllCellsTitle => 'Seleziona tutte le celle';

  @override
  String get commandSelectAllCellsDescription =>
      'Seleziona tutte le righe e colonne della griglia.';

  @override
  String get commandCopyCellsTitle => 'Copia celle';

  @override
  String get commandCopyCellsDescription =>
      'Copia le celle selezionate, separate da tabulazioni.';

  @override
  String get commandEditCellTitle => 'Modifica cella';

  @override
  String get commandEditCellDescription => 'Apre l’editor sulla cella attiva.';

  @override
  String get cellMenuCopyAs => 'Copia come';

  @override
  String get cellMenuFilter => 'Filtra per valore';

  @override
  String get cellMenuRevertValues => 'Ripristina valori';

  @override
  String get cellMenuShowValue => 'Mostra valore';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplica $count righe',
      one: 'Duplica riga',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Elimina $count righe',
      one: 'Elimina riga',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ripristina $count righe',
      one: 'Ripristina riga',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Vai alla colonna';

  @override
  String get columnListSearchHint => 'Cerca colonne';

  @override
  String get columnListPrimaryKey => 'chiave primaria';

  @override
  String get globalSearchHint =>
      'Origini dati, tabelle, colonne, schede, impostazioni';

  @override
  String get globalSearchPrompt => 'Digita per cercare. Tab cambia categoria.';

  @override
  String get nothingFound => 'Nessun risultato';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Non cercati: $sources. Le loro tabelle e colonne si trovano dopo la lettura degli schemi, ad esempio aprendoli nell’albero dei database.';
  }

  @override
  String get searchCategoryAll => 'Tutto';

  @override
  String get searchCategoryDataSources => 'Origini dati';

  @override
  String get searchCategoryTables => 'Tabelle';

  @override
  String get searchCategoryColumns => 'Colonne';

  @override
  String get searchCategoryTabs => 'Schede aperte';

  @override
  String get searchCategorySettings => 'Impostazioni';

  @override
  String get consoleOutputTab => 'Output del database';

  @override
  String get consoleHistoryTab => 'Cronologia';

  @override
  String get historyRunAgain => 'Esegui di nuovo';

  @override
  String get consoleMessagesTab => 'Messaggi';

  @override
  String get consoleOutputTitle => 'Output';

  @override
  String get consoleMaximizeOutput => 'Ingrandisci l\'output';

  @override
  String get consoleRestoreOutput => 'Ripristina l\'output';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count istruzioni',
      one: '1 istruzione',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errori',
      one: '1 errore',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'righe',
      one: 'riga',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'righe',
      one: 'riga',
    );
    return 'prime $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'errore';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'righe modificate',
      one: 'riga modificata',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Errore';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Errore $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Istruzione $index, riga $line.';
  }

  @override
  String get consoleErrorBefore =>
      'Le istruzioni precedenti sono state eseguite.';

  @override
  String consoleGoToLine(int line) {
    return 'Vai alla riga $line';
  }

  @override
  String get consoleCopyError => 'Copia l\'errore';

  @override
  String get consoleNoMessages => 'Ancora nessun messaggio';

  @override
  String get consoleHintRun => 'esegui l\'istruzione al cursore';

  @override
  String get consoleHintRunAll => 'esegui tutto lo script';

  @override
  String get consoleHintExplain => 'mostra il suo piano';

  @override
  String get consoleHintGutterRuns => 'nel margine esegue un\'istruzione';

  @override
  String get commandToggleOutputTitle => 'Mostra o nascondi l\'output';

  @override
  String get commandToggleOutputDescription =>
      'Nasconde l\'output sotto l\'editor di una console, o lo mostra di nuovo.';

  @override
  String get consoleCutNote =>
      'Dopo sono state eseguite altre istruzioni, quindi è stata letta solo la prima pagina di righe: eseguila da sola per il resto.';

  @override
  String get consoleHideResults => 'Nascondi i risultati';

  @override
  String get consoleShowResults => 'Mostra i risultati';

  @override
  String get historyScopeTab => 'Questa scheda';

  @override
  String get historyScopeDataSource => 'Tutta l\'origine dati';

  @override
  String get historyScopeTooltip => 'Quali query mostrare';

  @override
  String get columnMenuCopyName => 'Copia nome colonna';

  @override
  String get columnMenuPin => 'Blocca colonna';

  @override
  String get columnMenuUnpin => 'Sblocca colonna';

  @override
  String get columnMenuPinUpTo => 'Blocca colonne fino a qui';

  @override
  String get columnMenuUnpinAll => 'Sblocca tutte le colonne';

  @override
  String get columnMenuHide => 'Nascondi colonna';

  @override
  String get columnMenuHideOthers => 'Nascondi altre colonne';

  @override
  String get columnMenuShowAll => 'Mostra tutte le colonne';

  @override
  String get columnMenuFitToWindow => 'Adatta colonne alla finestra';

  @override
  String get columnMenuResetWidths => 'Ripristina larghezza colonne';

  @override
  String get columnMenuSortAscending => 'ORDER BY crescente';

  @override
  String get columnMenuSortDescending => 'ORDER BY decrescente';

  @override
  String get tabMenuClose => 'Chiudi';

  @override
  String get tabMenuCloseOthers => 'Chiudi le altre schede';

  @override
  String get tabMenuCloseAll => 'Chiudi tutte le schede';

  @override
  String get tabMenuCloseBelow => 'Chiudi le schede sotto';

  @override
  String get tabMenuCloseRight => 'Chiudi le schede a destra';

  @override
  String get tabMenuCopyReference => 'Copia riferimento';

  @override
  String get tabMenuPin => 'Fissa scheda';

  @override
  String get tabMenuUnpin => 'Sblocca scheda';

  @override
  String get tabMenuReopenClosed => 'Riapri scheda chiusa';

  @override
  String get tabMenuExport => 'Esporta dati in un file';

  @override
  String get unpinTabTooltip => 'Sblocca';

  @override
  String get commandReopenClosedTabTitle => 'Riapri scheda chiusa';

  @override
  String get commandReopenClosedTabDescription =>
      'Riapre l’ultima scheda chiusa.';

  @override
  String get tabMenuUnpinAll => 'Sblocca tutte le schede';

  @override
  String get actionModifyTable => 'Modifica tabella…';

  @override
  String get actionModifyColumn => 'Modifica colonna…';

  @override
  String get actionModifyIndex => 'Modifica indice…';

  @override
  String get actionNew => 'Nuovo';

  @override
  String get actionDrop => 'Elimina…';

  @override
  String get actionCopyName => 'Copia nome';

  @override
  String get copyQualifiedName => 'Nome qualificato';

  @override
  String get actionTruncate => 'Svuota…';

  @override
  String dropTableTitle(String name) {
    return 'Eliminare la tabella $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Eliminare la vista $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Eliminare tutte le righe di $name?';
  }

  @override
  String get dropTableWarning =>
      'La tabella viene eliminata con tutte le sue righe e le sue schede vengono chiuse. L’operazione è irreversibile.';

  @override
  String get dropViewWarning =>
      'La vista viene eliminata e le sue schede vengono chiuse. L’operazione è irreversibile.';

  @override
  String get truncateWarning =>
      'La tabella rimane, tutte le sue righe vengono eliminate. L’operazione è irreversibile.';

  @override
  String get dropCascade =>
      'CASCADE: elimina anche tutto ciò che ne dipende, come viste e chiavi esterne';

  @override
  String get truncateCascade =>
      'CASCADE: elimina anche tutte le righe delle tabelle che vi fanno riferimento';

  @override
  String get dropConfirm => 'Elimina';

  @override
  String get truncateConfirm => 'Svuota';

  @override
  String removeSourceTitle(String name) {
    return 'Rimuovere $name?';
  }

  @override
  String get removeSourceWarning =>
      'L’origine dati viene rimossa dall’elenco con le impostazioni di connessione e la password salvata. Il database non viene modificato.';

  @override
  String get consoleSourceTooltip =>
      'Origine dati su cui vengono eseguite le query';

  @override
  String get consoleWhereTooltip => 'Dove vengono eseguite le query';

  @override
  String get consoleDatabaseTooltip =>
      'Database in cui vengono eseguite le query; USE in una query lo cambia';

  @override
  String get consoleSchemaTooltip =>
      'Schema in cui vengono eseguite le query; SET search_path in una query lo cambia';

  @override
  String get consoleNoDatabase => 'Nessun database';

  @override
  String structureTabTitle(String name) {
    return 'Modifica $name';
  }

  @override
  String get structureFolderColumns => 'colonne';

  @override
  String get structureFolderKeys => 'chiavi';

  @override
  String get structureFolderForeignKeys => 'chiavi esterne';

  @override
  String get structureFolderIndexes => 'indici';

  @override
  String get structureFolderChecks => 'check';

  @override
  String get structureFolderTriggers => 'trigger';

  @override
  String get structureKindColumn => 'Colonna';

  @override
  String get structureKindKey => 'Chiave';

  @override
  String get structureKindForeignKey => 'Chiave esterna';

  @override
  String get structureKindIndex => 'Indice';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Trigger';

  @override
  String get structureAdd => 'Aggiungi';

  @override
  String get structureRemove => 'Rimuovi';

  @override
  String get structureDuplicate => 'Duplica';

  @override
  String get structureMoveUp => 'Sposta su';

  @override
  String get structureMoveDown => 'Sposta giù';

  @override
  String get structureUnnamed => 'senza nome';

  @override
  String get structureAutoIncrementTag => 'auto incremento';

  @override
  String get structureName => 'Nome';

  @override
  String get structureComment => 'Commento';

  @override
  String get structureEngine => 'Engine';

  @override
  String get structureCollation => 'Collation';

  @override
  String get structureNextAutoIncrement => 'Prossimo auto incremento';

  @override
  String get structureOptions => 'Opzioni';

  @override
  String get structureDataType => 'Tipo di dati';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Auto incremento';

  @override
  String get structureColumnKind => 'Tipo di colonna';

  @override
  String get structureColumnKindNormal => 'Normale';

  @override
  String get structureColumnKindVirtual => 'Generata, virtuale';

  @override
  String get structureColumnKindStored => 'Generata, memorizzata';

  @override
  String get structureDefault => 'Espressione predefinita';

  @override
  String get structureExpression => 'Espressione';

  @override
  String get structureHidden => 'Nascosta';

  @override
  String get structureOnUpdate => 'All’aggiornamento';

  @override
  String get structureColumns => 'Colonne';

  @override
  String get structurePrimaryKey => 'Chiave primaria';

  @override
  String get structureUnique => 'Univoco';

  @override
  String get structureTargetTable => 'Tabella di destinazione';

  @override
  String get structureTargetColumns => 'Colonne di destinazione';

  @override
  String get structureOnDelete => 'All’eliminazione';

  @override
  String get structureCondition => 'Condizione';

  @override
  String get structureTiming => 'Momento';

  @override
  String get structureEvents => 'Eventi';

  @override
  String get structureForEachRow => 'Per ogni riga';

  @override
  String get structureBody => 'Corpo';

  @override
  String get structureAddColumnTo => 'Aggiungi una colonna';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Rimuovi $column';
  }

  @override
  String get structurePreview => 'Anteprima';

  @override
  String get structureNoChanges => 'Nessuna modifica';

  @override
  String get structureExecute => 'Esegui';

  @override
  String get structureOpenInConsole => 'Apri nella console';

  @override
  String get structureReset => 'Ripristina';

  @override
  String structureConnectFailed(String error) {
    return 'Impossibile connettersi: $error';
  }

  @override
  String get hintRequired => 'obbligatorio';

  @override
  String get hintNone => 'nessuno';

  @override
  String get hintDatabaseDefault => 'predefinito del database';

  @override
  String get hintNamedByDatabase => 'nome assegnato dal database';

  @override
  String get hintNoDefault => 'nessun valore predefinito';

  @override
  String get hintNoPassword => 'nessuna password';

  @override
  String get hintEmptyString => 'stringa vuota';

  @override
  String get structureSearchHint => 'Cerca nella struttura';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Righe: $rows, colonne: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Riga $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Privacy';

  @override
  String get settingPrivacyPolicyTitle => 'Informativa sulla privacy';

  @override
  String get settingPrivacyPolicyDescription =>
      'Cosa conserva Rosebase su questo computer e cosa invia in rete. L\'informativa è in inglese.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'privacy, riservatezza, informativa, dati, dati personali, telemetria, tracciamento, statistiche, log, password, rete, GDPR';

  @override
  String get readPrivacyPolicy => 'Leggi';

  @override
  String get privacyPolicyUnreadable =>
      'Impossibile leggere l\'informativa dai file dell\'app.';

  @override
  String cannotOpenLink(String url) {
    return 'Il desktop non è riuscito ad aprire $url.';
  }

  @override
  String get settingsCategoryAbout => 'Informazioni';

  @override
  String get settingVersionTitle => 'Versione';

  @override
  String get settingVersionDescription =>
      'La versione di Rosebase in esecuzione. Copiala insieme a quella del sistema per segnalare un problema.';

  @override
  String get settingVersionKeywords =>
      'versione, build, rilascio, informazioni';

  @override
  String updateButton(String version) {
    return 'Aggiorna a $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Hai la versione $version.';
  }

  @override
  String get updateDownload => 'Scarica';

  @override
  String get updateReleasePage => 'Pagina della versione';

  @override
  String get updateHowToAppImage =>
      'Scarica la nuova AppImage e avviala al posto di questa.';

  @override
  String updateHowToDeb(String file) {
    return 'Scarica il pacchetto e installalo sopra questo: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Scarica il bundle e installalo sopra questo: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase proviene da un flake Nix: aggiorna il suo input (`nix flake update`) e ricompila.';

  @override
  String get updateHowToArchive =>
      'Scarica l’archivio ed estrailo al posto di questo.';

  @override
  String get updateHowToMac =>
      'Scarica l’immagine disco e trascina Rosebase in Applicazioni, sostituendo questa.';

  @override
  String get updateHowToWindows =>
      'Scarica il programma di installazione ed eseguilo: sostituisce questa versione.';

  @override
  String get settingUpdatesTitle => 'Aggiornamenti';

  @override
  String get settingUpdatesDescription =>
      'Rosebase chiede a GitHub se ci sono nuove versioni all’avvio e una volta al giorno, e ne mostra una più recente nell’intestazione. Una alpha o beta viene proposta solo a chi ne usa una.';

  @override
  String get settingUpdatesKeywords =>
      'aggiornamento, nuova versione, versione, controlla, scarica';

  @override
  String get updateUpToDate => 'Questa è l’ultima versione.';

  @override
  String get updateCheckFailed =>
      'Impossibile raggiungere GitHub per cercare aggiornamenti.';

  @override
  String get updateChecking => 'Ricerca di aggiornamenti…';

  @override
  String get checkForUpdatesNow => 'Controlla ora';

  @override
  String get settingsCategoryBackup => 'Backup';

  @override
  String get settingSettingsFileTitle => 'File delle impostazioni';

  @override
  String get settingSettingsFileDescription =>
      'Salva le impostazioni e le scorciatoie da tastiera in un file, o le prende da un file, ad esempio salvato su un altro computer. Non contiene origini dati, password, cronologia delle query né schede aperte.';

  @override
  String get settingSettingsFileKeywords =>
      'esporta, importa, trasferisci, sposta, copia, backup, file, scorciatoie';

  @override
  String get settingsExport => 'Esporta…';

  @override
  String get settingsImport => 'Importa…';

  @override
  String get settingsRestore => 'Annulla l’importazione';

  @override
  String get settingsRestored =>
      'Le impostazioni di prima dell’importazione sono tornate.';

  @override
  String get settingsFileType => 'Impostazioni di Rosebase';

  @override
  String settingsExported(String path) {
    return 'Impostazioni salvate in $path';
  }

  @override
  String get settingsNotSettingsFile =>
      'non è un file di impostazioni di Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'contiene le impostazioni di $app';
  }

  @override
  String settingsNewer(String version) {
    return 'è stato salvato da Rosebase $version, più recente di questa: aggiorna Rosebase per importarlo';
  }

  @override
  String get settingsSame => 'Il file contiene le impostazioni che hai già.';

  @override
  String get settingsImportTitle => 'Importare le impostazioni?';

  @override
  String get settingsImportWarning =>
      'Le impostazioni attuali restano conservate fino alla prossima importazione: «Annulla l’importazione» le ripristina.';

  @override
  String get settingsImportConfirm => 'Importa';

  @override
  String get settingsImportChanges => 'Cambiano queste impostazioni:';

  @override
  String get settingsImported => 'Impostazioni importate.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Salva il file delle impostazioni in un gist segreto del tuo account GitHub e lo ripristina da lì, ad esempio su un altro computer. Un gist segreto non è elencato né cercabile, ma chiunque abbia il suo link può leggerlo; non contiene origini dati né password.';

  @override
  String get settingGistKeywords =>
      'github, gist, backup, cloud, sincronizza, ripristina, accedi';

  @override
  String get gistSignIn => 'Accedi a GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Accesso a GitHub come $login';
  }

  @override
  String get gistSave => 'Salva nel gist';

  @override
  String get gistRestore => 'Ripristina dal gist…';

  @override
  String get gistSignOut => 'Esci';

  @override
  String get gistSaved => 'Impostazioni salvate nel tuo gist segreto.';

  @override
  String get gistEmpty =>
      'Questo account GitHub non ha ancora un gist delle impostazioni: salvaci prima.';

  @override
  String gistNotRead(String reason) {
    return 'Impossibile leggere il gist: $reason';
  }

  @override
  String get gistFailed => 'Impossibile raggiungere GitHub. Riprova più tardi.';

  @override
  String get gistSignInAgain =>
      'GitHub non accetta più questo accesso: accedi di nuovo.';

  @override
  String get gistSignedOut =>
      'Uscito da GitHub. Il gist resta nel tuo account.';

  @override
  String get gitHubSignInTitle => 'Accedi a GitHub';

  @override
  String get gitHubSignInSteps =>
      'Apri GitHub e inserisci lì questo codice. Rosebase chiede solo di leggere e scrivere i tuoi gist.';

  @override
  String get gitHubCopyCode => 'Copia codice';

  @override
  String get gitHubOpen => 'Apri GitHub';

  @override
  String get gitHubConnecting => 'Richiesta di un codice a GitHub…';

  @override
  String get gitHubWaiting =>
      'In attesa che il codice venga inserito su GitHub…';

  @override
  String get gitHubDenied => 'L’accesso è stato rifiutato su GitHub.';

  @override
  String get gitHubExpired =>
      'Il codice è scaduto prima di essere inserito: annulla e accedi di nuovo.';

  @override
  String get updateInstall => 'Installa e riavvia';

  @override
  String get updateHowToSelf =>
      'Rosebase scarica la nuova versione, verifica che sia quella della release, la mette al posto di questa e si riavvia.';

  @override
  String get updateDownloading => 'Download della nuova versione…';

  @override
  String get updateRestarting => 'Riavvio…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase scarica la nuova versione nella cartella Download, verifica che sia quella della release e indica il comando che la installa.';

  @override
  String get updateDownloaded =>
      'La nuova versione è scaricata e verificata. Installala con questo comando in un terminale, poi riavvia Rosebase:';

  @override
  String get updateCommandCopied => 'Copiato';

  @override
  String get updateDownloadInBrowser => 'Scarica nel browser';

  @override
  String get updateFailedUnsaved =>
      'Rosebase non riesce a salvare la nuova versione nella cartella Download. Scaricala nel browser.';

  @override
  String get updateFailedNetwork =>
      'Non è stato possibile scaricare la nuova versione. Riprova o scaricala tu.';

  @override
  String get updateFailedRejected =>
      'Il download non corrisponde alla firma della release, quindi non è stato installato. Scarica la nuova versione dalla pagina della release.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase non può scrivere nella cartella in cui è installato. Scarica tu la nuova versione.';

  @override
  String get updateFailedInstall =>
      'Non è stato possibile installare la nuova versione. Scaricala tu.';

  @override
  String get updateFailedRestart =>
      'La nuova versione è installata: riavvia Rosebase per usarla.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, build $build';
  }

  @override
  String get copyVersionTooltip => 'Copia la versione e il sistema';

  @override
  String get versionCopied => 'Versione e sistema copiati';

  @override
  String get settingChangelogTitle => 'Registro delle modifiche';

  @override
  String get settingChangelogDescription =>
      'Cosa è cambiato in ogni versione, su GitHub.';

  @override
  String get settingChangelogKeywords =>
      'registro delle modifiche, modifiche, note di rilascio, novità, cronologia';

  @override
  String get settingIssuesTitle => 'Segnalazioni';

  @override
  String get settingIssuesDescription =>
      'Segnala un problema o proponi una funzione su GitHub.';

  @override
  String get settingIssuesKeywords =>
      'segnalazioni, bug, errore, problema, segnalare, feedback, richiesta, supporto';

  @override
  String get settingLicencesTitle => 'Licenze';

  @override
  String get settingLicencesDescription =>
      'Rosebase è open source con licenza MIT ed è costruito con pacchetti open source, ciascuno con la propria licenza.';

  @override
  String get settingLicencesKeywords =>
      'licenza, open source, MIT, copyright, note legali, terze parti';

  @override
  String get showLicences => 'Mostra';

  @override
  String get openLinkButton => 'Apri';

  @override
  String get settingReportProblemTitle => 'Segnala un problema';

  @override
  String get settingReportProblemDescription =>
      'Apre una segnalazione di bug su GitHub con versione e sistema già compilati. Il log viene aggiunto solo se lo aggiungi dopo averlo visto.';

  @override
  String get settingReportProblemKeywords =>
      'segnala, problema, bug, errore, arresto, log, feedback, segnalazione';

  @override
  String get reportProblemButton => 'Segnala…';

  @override
  String get reportProblemIntro =>
      'Apre il modulo di segnalazione bug su GitHub con quanto riportato sotto. Il browser lo invia a GitHub all\'apertura della pagina; la segnalazione viene pubblicata solo quando la invii lì, e le segnalazioni sono pubbliche.';

  @override
  String get reportVersionLabel => 'Versione';

  @override
  String get reportSystemLabel => 'Sistema';

  @override
  String get reportAddLog => 'Aggiungi il log come mostrato';

  @override
  String reportLogFits(int shown, int total) {
    return 'Le ultime $shown delle $total righe del log entrano nella segnalazione. Per inviarlo tutto, allega i file della cartella del log.';
  }

  @override
  String get openLogFolder => 'Apri la cartella del log';

  @override
  String get openOnGitHub => 'Apri su GitHub';

  @override
  String get logUnreadable => 'Impossibile leggere il log.';

  @override
  String get logEmpty => 'Il log è vuoto.';

  @override
  String get sshTunnel => 'Connetti tramite un tunnel SSH';

  @override
  String get sshTunnelHint =>
      'Host e porta qui sopra sono quelli visti dal server SSH.';

  @override
  String get fieldSshHost => 'Host SSH';

  @override
  String get fieldSshPort => 'Porta SSH';

  @override
  String get fieldSshUser => 'Utente SSH';

  @override
  String get fieldSshAuth => 'Accedi con';

  @override
  String get sshAuthPassword => 'Password';

  @override
  String get sshAuthKey => 'File di chiave';

  @override
  String get sshAuthAgent => 'Agente SSH';

  @override
  String get fieldKeyFile => 'File di chiave';

  @override
  String get chooseKeyFile => 'Scegli un file di chiave';

  @override
  String get fieldSshPassword => 'Password SSH';

  @override
  String get fieldPassphrase => 'Passphrase della chiave';

  @override
  String get hintNoPassphrase => 'nessuna passphrase';

  @override
  String get sshAgentNote =>
      'Accede con le chiavi dell’agente SSH in esecuzione.';

  @override
  String get secretsInKeyring =>
      'Le password e la passphrase della chiave sono conservate nel portachiavi del desktop.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full non può verificare il certificato attraverso un tunnel SSH: scegli require.';

  @override
  String trustedHostKey(String key) {
    return 'Chiave host attendibile: $key';
  }

  @override
  String get forgetHostKey => 'Dimentica';

  @override
  String hostKeyTitle(String server) {
    return 'Considerare attendibile il server SSH $server?';
  }

  @override
  String get hostKeyWarning =>
      'La sua chiave host non è ancora nota. Confronta l’impronta qui sotto con quella fornita dall’amministratore del server: se sono diverse, qualcuno potrebbe trovarsi tra te e il server.';

  @override
  String get hostKeyTrust => 'Considera attendibile e connetti';

  @override
  String connectionLostNotice(String reason) {
    return 'La connessione è stata persa ($reason). La prossima query si riconnette; ciò che la sessione conteneva, come una transazione aperta o lo schema scelto, è perso.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'La connessione è stata persa prima del commit delle modifiche ($reason), quindi il server le ha annullate: non è stato scritto nulla. Le modifiche sono ancora qui; Applica si riconnette.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'La connessione è stata persa durante il commit delle modifiche ($reason): potrebbero essere state scritte oppure no. Ricarica le righe per verificarlo prima di inviare di nuovo, il che potrebbe scriverle due volte.';
  }

  @override
  String lostTransaction(String reason) {
    return 'La connessione è stata persa ($reason) e il server ha annullato la transazione aperta: le modifiche inviate in essa non sono nel database. Anche le modifiche ancora mostrate non sono scritte; Applica si riconnette e avvia una nuova transazione.';
  }

  @override
  String get changesMayBeWritten => 'Le modifiche potrebbero essere scritte';

  @override
  String get transactionRolledBack => 'Transazione annullata';

  @override
  String structureLostUnchanged(String reason) {
    return 'La connessione è stata persa prima del commit delle modifiche ($reason): la tabella è invariata. Esegui si riconnette.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'La connessione è stata persa durante il commit delle modifiche ($reason): potrebbero essere state applicate oppure no. La tabella è stata riletta; confrontala con ciò che intendevi.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'dopo che $applied istruzioni hanno avuto effetto',
      one: 'dopo che 1 istruzione ha avuto effetto',
      zero: 'prima che qualsiasi istruzione avesse effetto',
    );
    return 'La connessione è stata persa ($reason) $_temp0; la tabella è stata riletta. Questa istruzione potrebbe essere stata applicata oppure no:';
  }

  @override
  String get structureNotRun => 'Queste non sono state eseguite:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver esegue il commit di ogni istruzione: quelle precedenti hanno avuto effetto e la tabella è stata riletta.';
  }

  @override
  String get readOnlySource => 'Sola lettura';

  @override
  String get readOnlySourceHint =>
      'Il database rifiuta le modifiche, così nulla cambia per sbaglio. Una console può disattivarlo con SQL; lo impediscono solo i permessi dell’utente.';

  @override
  String get readOnlySourceTooltip =>
      'Sola lettura: il database rifiuta le modifiche';

  @override
  String get readOnlyDetail => 'sola lettura';

  @override
  String get readOnlySourceBlocked =>
      'L’origine dati è in sola lettura: qui le sue righe non possono essere modificate né importate.';

  @override
  String get readOnlyStructure =>
      'L’origine dati è in sola lettura: le modifiche si possono preparare e aprire in una console, ma non eseguire qui.';

  @override
  String get actionMakeReadOnly => 'Rendi di sola lettura';

  @override
  String get actionAllowChanges => 'Consenti modifiche';

  @override
  String get actionColour => 'Colore';

  @override
  String get colourNone => 'Nessuno';

  @override
  String get colourRed => 'Rosso';

  @override
  String get colourOrange => 'Arancione';

  @override
  String get colourYellow => 'Giallo';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourTeal => 'Verde acqua';

  @override
  String get colourBlue => 'Blu';

  @override
  String get colourPurple => 'Viola';

  @override
  String get colourPink => 'Rosa';

  @override
  String get colourGrey => 'Grigio';

  @override
  String dropSchemaTitle(String name) {
    return 'Eliminare lo schema $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Eliminare il database $name?';
  }

  @override
  String get dropSchemaWarning =>
      'Lo schema viene eliminato sul server e le schede delle sue tabelle vengono chiuse. L’operazione è irreversibile.';

  @override
  String get dropDatabaseWarning =>
      'Il database viene eliminato sul server con tutte le tabelle e le loro righe, e le relative schede vengono chiuse. L’operazione è irreversibile.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name è il database predefinito dell’origine dati, che ne resterà priva.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: elimina anche tutto il contenuto e ciò che ne dipende. Senza, si può eliminare solo uno schema vuoto';

  @override
  String dropTablesTitle(int count) {
    return 'Eliminare le tabelle selezionate ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Eliminare le viste selezionate ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Eliminare le tabelle e le viste selezionate ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Eliminare gli schemi selezionati ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Eliminare i database selezionati ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Eliminare tutte le righe delle tabelle selezionate ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Rimuovere le origini dati selezionate ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Vengono eliminati con tutto il contenuto e le relative schede vengono chiuse. L’operazione è irreversibile.';

  @override
  String get truncateSeveralWarning =>
      'Le tabelle rimangono, tutte le loro righe vengono eliminate. L’operazione è irreversibile.';

  @override
  String get removeSourcesWarning =>
      'Le origini dati vengono rimosse dall’elenco con le impostazioni di connessione e le password salvate. I database non vengono modificati.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Completati: $done di $total. Qui sono mostrate le istruzioni rimanenti.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Questa tabella ha colonne calcolate, che qui non vengono scritte.',
      'columnType':
          'Questa tabella ha una colonna di un tipo che qui non viene scritto.',
      'oldFormat': 'I file di Access 97 non vengono modificati qui.',
      'openInAccess':
          'Access ha questo file aperto; chiudilo lì per modificarlo qui.',
      'linkedTable': 'Questa tabella è collegata da un altro file, che qui viene letto ma non modificato.',
      'other': 'I file di Access 97 non vengono modificati qui.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Le definizioni delle tabelle dei file $driver non vengono modificate qui: le modifiche si possono preparare e aprire in una console.';
  }

  @override
  String get treeForms => 'Maschere';

  @override
  String get formFirstRecord => 'Primo record';

  @override
  String get formPreviousRecord => 'Record precedente';

  @override
  String get formNextRecord => 'Record successivo';

  @override
  String get formLastRecord => 'Ultimo record';

  @override
  String formRecordOf(int current, int count) {
    return 'Record $current di $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'La maschera stessa non consente modifiche.',
      'source': 'I record della maschera non sono righe di una tabella di questo file, quindi vengono solo mostrati.',
      'noKey': 'La chiave primaria della tabella della maschera non è tra i suoi campi, quindi le righe non si possono trovare per modificarle.',
      'other': 'La tabella della maschera non si può modificare qui, oppure l\'origine dati è di sola lettura.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Questo esegue codice VBA ($handler), che qui non viene eseguito.';
  }

  @override
  String formActionNotRun(String action) {
    return 'L\'azione macro $action qui non viene eseguita.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Impossibile eseguire la macro: $message';
  }

  @override
  String get formNewRecord => 'Nuovo record';

  @override
  String get formNewRecordShown => 'Nuovo record';

  @override
  String get formSaveRecord => 'Salva record';

  @override
  String get formCancelRecord => 'Annulla il nuovo record';

  @override
  String get formDeleteRecord => 'Elimina record';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Eliminare questo record da $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'La riga viene eliminata subito dal file e non può essere ripristinata.';

  @override
  String get treeModules => 'Moduli';

  @override
  String get vbaShownNotRun => 'Il codice VBA qui è mostrato, non eseguito.';

  @override
  String vbaModuleMissing(String module) {
    return 'Il file non ha un modulo VBA di nome $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'Il VBA del file non ha la routine $procedure.';
  }

  @override
  String get vbaOpenModule => 'Apri modulo';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Report';

  @override
  String get reportRefresh => 'Impagina di nuovo';

  @override
  String get reportZoomOut => 'Riduci';

  @override
  String get reportZoomIn => 'Ingrandisci';

  @override
  String get reportFitWidth => 'Adatta alla larghezza';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count espressioni non sono state calcolate; i loro controlli mostrano #Error:',
      one: 'Un\'espressione non è stata calcolata; i suoi controlli mostrano #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Pagina $number';
  }

  @override
  String get macroChangeTitle => 'Eseguire un\'istruzione che modifica righe?';

  @override
  String get macroChangeWarning =>
      'La macro della maschera la esegue subito sul file; le righe modificate non si possono ripristinare.';

  @override
  String get macroChangeRun => 'Esegui';

  @override
  String passwordTitle(String name) {
    return 'Password di $name';
  }

  @override
  String get passwordWrong => 'Questa password non apre il file.';

  @override
  String get passwordRemember => 'Ricorda nel portachiavi del desktop';

  @override
  String get passwordOpen => 'Apri';

  @override
  String get cellMenuAttachFile => 'Allega un file…';

  @override
  String get cellMenuSaveAttachments => 'Salva gli allegati…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file salvati in $folder',
      one: '1 file salvato in $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'integrato';

  @override
  String get fontDesktop => 'font del desktop';

  @override
  String get commandFieldHint => 'Vai a una tabella, scheda o impostazione…';

  @override
  String get statusCommands => 'Comandi';

  @override
  String get statusTransactionOpen => 'Transazione aperta';

  @override
  String get explorerTitle => 'Origini dati';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Si connette tramite un tunnel SSH';

  @override
  String get sourceConnected => 'Connessa';

  @override
  String get sourceNotConnected => 'Non connessa';

  @override
  String sourcesActive(int count) {
    return '$count attive';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifiche non salvate',
      one: '1 modifica non salvata',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count celle',
      one: '1 cella',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe nuove',
      one: '1 riga nuova',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe eliminate',
      one: '1 riga eliminata',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Mostra SQL';

  @override
  String get revertButton => 'Annulla';

  @override
  String get pendingTabTooltip => 'Modifiche non ancora inviate';

  @override
  String get settingsAppearanceDescription =>
      'Tema, colori, caratteri e dimensione dell’interfaccia. Le modifiche valgono subito.';

  @override
  String get settingsTabsDescription => 'Dove stanno le schede.';

  @override
  String get settingsDataViewsDescription => 'Come la griglia mostra le righe.';

  @override
  String get settingsEditorDescription => 'Carattere dell’editor SQL.';

  @override
  String get settingsKeymapDescription =>
      'I tasti di ogni comando. Un comando può averne diversi; premine uno nella ricerca per trovarne il comando.';

  @override
  String get settingsBackupDescription =>
      'Le impostazioni in un file a parte, da conservare o portare su un altro computer.';

  @override
  String get settingsPrivacyDescription =>
      'Cosa l’app conserva sul computer e cosa invia.';

  @override
  String get settingsAboutDescription =>
      'La versione, i suoi aggiornamenti e dove segnalare un problema.';

  @override
  String get settingChanged => 'modificata';

  @override
  String get settingResetTooltip => 'Torna al predefinito';

  @override
  String get settingsChangedNote =>
      'Le impostazioni modificate sono segnate; ogni segno ripristina il predefinito.';

  @override
  String get settingsResetAll => 'Ripristina tutto';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ripristinare $count impostazioni?',
      one: 'Ripristinare 1 impostazione?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'I valori scelti vanno persi.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colonne',
      one: '1 colonna',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Chiave primaria';

  @override
  String get foreignKeyTooltip => 'Chiave esterna';

  @override
  String get noRelations =>
      'Nessuna tabella fa riferimento a questa, e questa non fa riferimento a nessuna.';

  @override
  String get referencesTitle => 'Fa riferimento a';

  @override
  String get referencedByTitle => 'Referenziata da';

  @override
  String get structureTitle => 'Struttura';

  @override
  String get relationsTitle => 'Relazioni';

  @override
  String get searchKeySelect => 'scegli';

  @override
  String get searchKeyOpen => 'apri';

  @override
  String get searchKeyNextCategory => 'categoria successiva';

  @override
  String get actionPinTable => 'Fissa in alto';

  @override
  String get actionUnpinTable => 'Sblocca';

  @override
  String get settingConfirmSubmitTitle => 'Conferma prima di inviare';

  @override
  String get settingConfirmSubmitDescription =>
      'Mostra le istruzioni che scrivono le modifiche di una tabella prima di eseguirle.';

  @override
  String get settingConfirmSubmitKeywords =>
      'salva,commit,sql,anteprima,conferma';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eseguire $count istruzioni?',
      one: 'Eseguire 1 istruzione?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning => 'Scrivono le modifiche nel database.';

  @override
  String get menuFile => 'File';

  @override
  String get menuEdit => 'Modifica';

  @override
  String get menuView => 'Visualizza';

  @override
  String get menuQuery => 'Query';

  @override
  String get menuWindow => 'Finestra';

  @override
  String get settingsCategoryExplorer => 'Albero del database';

  @override
  String get settingsExplorerDescription =>
      'Come l’albero a sinistra mostra le origini dati e il loro contenuto.';

  @override
  String get settingGroupTablesTitle => 'Raggruppa le tabelle per prefisso';

  @override
  String get settingGroupTablesDescription =>
      'Una cartella di 30 tabelle o più raggruppa quelle con lo stesso inizio di nome, come members_….';

  @override
  String get settingGroupTablesKeywords =>
      'prefisso,gruppo,cartella,albero,tabelle';

  @override
  String get settingGroupTabsTitle => 'Raggruppa le schede per origine dati';

  @override
  String get settingGroupTabsDescription =>
      'Le schede di ogni origine dati nella colonna hanno il suo nome sopra.';

  @override
  String get settingGroupTabsKeywords =>
      'gruppo,origine dati,connessione,schede,colonna,titolo';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Solo per le schede in una colonna a destra: imposta la posizione delle schede su Destra.';

  @override
  String get settingWindowButtonsTitle => 'Pulsanti della finestra';

  @override
  String get settingWindowButtonsDescription =>
      'I pulsanti della barra del titolo. Con un window manager a tile le finestre si riducono o ingrandiscono di rado, e può bastare Chiudi.';

  @override
  String get settingWindowButtonsKeywords =>
      'barra del titolo, riduci, ingrandisci, chiudi, nascondi, tiling, window manager, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Il desktop disegna la barra del titolo di questa finestra e i suoi pulsanti.';
}
