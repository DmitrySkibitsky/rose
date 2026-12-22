// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Wygląd';

  @override
  String get settingsCategoryTabs => 'Karty';

  @override
  String get settingsCategoryDataViews => 'Widoki danych';

  @override
  String get settingsCategoryEditor => 'Edytor SQL';

  @override
  String get systemDefault => 'Domyślne systemowe';

  @override
  String get settingLanguageTitle => 'Język';

  @override
  String get settingLanguageDescription =>
      'Język interfejsu. „Domyślne systemowe” to język pulpitu.';

  @override
  String get settingLanguageKeywords =>
      'język, tłumaczenie, lokalizacja, język interfejsu, polski';

  @override
  String get settingThemeTitle => 'Motyw';

  @override
  String get settingThemeDescription =>
      'Jasne lub ciemne kolory albo te, których używa system.';

  @override
  String get settingThemeKeywords =>
      'kolor, tryb ciemny, ciemny motyw, noc, schemat kolorów';

  @override
  String get themeModeSystem => 'Systemowy';

  @override
  String get themeModeLight => 'Jasny';

  @override
  String get themeModeDark => 'Ciemny';

  @override
  String get settingLightSchemeTitle => 'Jasny schemat kolorów';

  @override
  String get settingLightSchemeDescription =>
      'Kolory interfejsu, siatki danych i edytora SQL w jasnym motywie.';

  @override
  String get settingDarkSchemeTitle => 'Ciemny schemat kolorów';

  @override
  String get settingDarkSchemeDescription =>
      'Kolory interfejsu, siatki danych i edytora SQL w ciemnym motywie.';

  @override
  String get settingSchemeKeywords =>
      'kolor, paleta, składnia, podświetlanie, kolorowanie';

  @override
  String get settingHighContrastTitle => 'Wysoki kontrast';

  @override
  String get settingHighContrastDescription =>
      'Zwiększa kontrast tekstu, linii i kolorów składni w dowolnym schemacie kolorów.';

  @override
  String get settingHighContrastKeywords =>
      'kontrast, dostępność, czytelność, kolor';

  @override
  String get settingInterfaceFontTitle => 'Czcionka interfejsu';

  @override
  String get settingInterfaceFontDescription =>
      'Panele, karty, menu i okna dialogowe. Domyślnie Inter, dołączony do aplikacji.';

  @override
  String get settingFontKeywords => 'czcionka, krój, font, tekst';

  @override
  String get settingInterfaceFontSizeTitle => 'Rozmiar czcionki interfejsu';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Panele, karty, menu i okna dialogowe, od $min do $max; tabele i edytor SQL mają własny rozmiar.';
  }

  @override
  String get settingFontSizeKeywords =>
      'tekst, czcionka, rozmiar, punkty, większy, mniejszy';

  @override
  String get settingInterfaceScaleTitle => 'Skala interfejsu';

  @override
  String get settingInterfaceScaleDescription => 'Rozmiar całego interfejsu.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'Rozmiar całego interfejsu. $zoomIn i $zoomOut powiększają i pomniejszają, $reset przywraca.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'skala, powiększenie, zoom, dpi, większy, mniejszy';

  @override
  String get settingTabPlacementTitle => 'Położenie kart';

  @override
  String get settingTabPlacementDescription =>
      'Rząd kart nad otwartą kartą albo kolumna po prawej o zmiennej szerokości.';

  @override
  String get settingTabPlacementKeywords =>
      'położenie, układ, strona, pionowo, poziomo';

  @override
  String get tabPlacementTop => 'U góry';

  @override
  String get tabPlacementRight => 'Po prawej';

  @override
  String get settingGridFontTitle => 'Czcionka';

  @override
  String get settingGridFontDescription =>
      'Tekst w siatce danych. Domyślnie JetBrains Mono, dołączony do aplikacji.';

  @override
  String get settingGridFontKeywords => 'siatka, tabela, dane';

  @override
  String get settingGridFontSizeTitle => 'Rozmiar czcionki';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Tekst w siatce danych, od $min do $max; edytor SQL używa o jeden punkt większej.';
  }

  @override
  String get settingRowHeightTitle => 'Wysokość wiersza';

  @override
  String get settingRowHeightDescription =>
      'Wysokość wiersza siatki danych w pikselach logicznych; nigdy mniejsza, niż wymaga czcionka.';

  @override
  String get settingRowHeightKeywords => 'wiersz, odstęp, gęstość, kompaktowy';

  @override
  String get settingPageSizeTitle => 'Rozmiar strony';

  @override
  String get settingPageSizeDescription =>
      'Liczba wierszy pobieranych przez zapytanie przed wstrzymaniem; karta tabeli może mieć własną.';

  @override
  String get settingPageSizeKeywords =>
      'limit, pobieranie, paginacja, stronicowanie, wyniki';

  @override
  String get pageSizeAll => 'Wszystkie';

  @override
  String get settingEditorFontTitle => 'Czcionka';

  @override
  String get settingEditorFontDescription =>
      'Edytor SQL i SQL w innych miejscach: filtry, DDL, wartości. Domyślnie JetBrains Mono, dołączony do aplikacji.';

  @override
  String get settingEditorFontKeywords =>
      'konsola, kod, stała szerokość, edytor';

  @override
  String get settingSoftWrapTitle => 'Zawijaj długie wiersze';

  @override
  String get settingSoftWrapDescription =>
      'Wiersz za długi dla edytora SQL ciągnie się niżej; po wyłączeniu edytor przewija się w bok, a jego pasek przewijania w długich skryptach pozostaje dokładny.';

  @override
  String get settingSoftWrapKeywords =>
      'zawijanie, zawijanie wierszy, długie wiersze';

  @override
  String get settingInlineHintsTitle => 'Pokazuj nazwy w instrukcjach';

  @override
  String get settingInlineHintsDescription =>
      'Pokazuje w edytorze SQL przed wartością kolumnę, do której trafia, a przed literałem parametr, dla którego jest przekazywany.';

  @override
  String get settingInlineHintsKeywords =>
      'podpowiedzi, wskazówki, nazwy parametrów, nazwy kolumn, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Brak ustawień pasujących do „$query”';
  }

  @override
  String get settingsSearchHint => 'Szukaj ustawień';

  @override
  String get clearSearchTooltip => 'Wyczyść (Esc)';

  @override
  String get fontSearchHint => 'Szukaj czcionek';

  @override
  String get fontListFailed =>
      'Nie udało się pobrać listy zainstalowanych czcionek.';

  @override
  String get fontNoMatch => 'Brak pasujących czcionek.';

  @override
  String get tabSearchHint => 'Szukaj kart';

  @override
  String get noTabsHint =>
      'Kliknij dwukrotnie źródło danych, aby otworzyć konsolę, lub tabelę, aby zobaczyć jej dane';

  @override
  String get settingsButtonTooltip => 'Ustawienia';

  @override
  String get hideSettingsCategoriesTooltip => 'Ukryj kategorie';

  @override
  String get showSettingsCategoriesTooltip => 'Pokaż kategorie';

  @override
  String get allTabsTooltip => 'Wszystkie karty';

  @override
  String get noMatchingTabs => 'Brak pasujących kart';

  @override
  String get closeTabTooltip => 'Zamknij';

  @override
  String get fileTypeAll => 'Wszystkie pliki';

  @override
  String get fileTypeSqlite => 'Bazy danych SQLite';

  @override
  String get fileTypeAccess => 'Bazy danych Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite potrzebuje folderu tego pliku, a Flatpak nie pozwala Rosebase go otworzyć. Zezwól na folder w terminalu i uruchom Rosebase ponownie: flatpak override --user --filesystem=<folder> dev.rosebase.rosebase';

  @override
  String get cancel => 'Anuluj';

  @override
  String get close => 'Zamknij';

  @override
  String get copy => 'Kopiuj';

  @override
  String get editorCut => 'Wytnij';

  @override
  String get editorPaste => 'Wklej';

  @override
  String get editorUndo => 'Cofnij';

  @override
  String get editorRedo => 'Ponów';

  @override
  String get save => 'Zapisz';

  @override
  String get search => 'Szukaj';

  @override
  String get renameDataSourceTitle => 'Zmień nazwę źródła danych';

  @override
  String get rename => 'Zmień nazwę';

  @override
  String get addDataSourceTooltip => 'Dodaj źródło danych';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Plik $driver…';
  }

  @override
  String get openSqliteFile => 'Otwórz plik bazy danych…';

  @override
  String get treeSearchHint => 'Szukaj w bazie danych';

  @override
  String get treeNoTables => 'Brak tabel';

  @override
  String get treeTables => 'tabele';

  @override
  String get treeViews => 'widoki';

  @override
  String get treeRoutines => 'procedury';

  @override
  String get treeIndexes => 'indeksy';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'unikalny';

  @override
  String get loading => 'Wczytywanie…';

  @override
  String get chooseSchemasTooltip => 'Wybierz schematy do pokazania';

  @override
  String get chooseDatabasesTooltip => 'Wybierz bazy danych do pokazania';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown z $all';
  }

  @override
  String get actionOpenConsole => 'Otwórz konsolę';

  @override
  String get actionRefresh => 'Odśwież';

  @override
  String get actionEdit => 'Edytuj…';

  @override
  String get actionRename => 'Zmień nazwę…';

  @override
  String get actionRemove => 'Usuń';

  @override
  String get actionOpenData => 'Otwórz dane';

  @override
  String get shownSchemas => 'Pokazane schematy';

  @override
  String get allSchemas => 'Wszystkie schematy';

  @override
  String get shownDatabases => 'Pokazane bazy danych';

  @override
  String get allDatabases => 'Wszystkie bazy danych';

  @override
  String fillIn(String fields) {
    return 'Wypełnij: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Połączono · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Nie udało się zapisać hasła w pęku kluczy: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Edytuj źródło $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Nowe źródło $driver';
  }

  @override
  String get fieldName => 'Nazwa';

  @override
  String get fieldHost => 'Host';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldDatabase => 'Baza danych';

  @override
  String get fieldUser => 'Użytkownik';

  @override
  String get fieldPassword => 'Hasło';

  @override
  String get fieldDefaultSchema => 'Domyślny schemat';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'brak: podawaj bazę danych w nazwie tabeli';

  @override
  String get passwordUnchangedHint => 'bez zmian';

  @override
  String get passwordInKeyring =>
      'Hasło jest przechowywane w pęku kluczy pulpitu.';

  @override
  String get testConnection => 'Testuj połączenie';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Skopiowano pierwsze $size komórek (łącznie wierszy: $rows): zaznaczenie przekracza limit kopiowania';
  }

  @override
  String copiedCells(String size) {
    return 'Skopiowano komórki: $size';
  }

  @override
  String get connecting => 'Łączenie…';

  @override
  String cannotOpen(String name, String error) {
    return 'Nie można otworzyć $name: $error';
  }

  @override
  String get running => 'Wykonywanie…';

  @override
  String get noResultSet => 'Zapytanie nie zwróciło wyników';

  @override
  String runQueryHint(String shortcut) {
    return 'Wykonaj zapytanie za pomocą $shortcut';
  }

  @override
  String get noRows => 'Brak wierszy';

  @override
  String get noRowsMatchFilter => 'Brak wierszy pasujących do filtra';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wiersza',
      many: 'wierszy',
      few: 'wiersze',
      one: 'wiersz',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wiersza',
      many: 'wierszy',
      few: 'wiersze',
      one: 'wiersz',
    );
    return 'Zmieniono $rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Panel wartości (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Opcje widoku';

  @override
  String get viewTranspose => 'Transponuj';

  @override
  String errorPosition(int line, int column) {
    return 'wiersz $line, kolumna $column';
  }

  @override
  String get error => 'Błąd';

  @override
  String errorAt(String position) {
    return 'Błąd: $position';
  }

  @override
  String cannotCount(String error) {
    return 'Nie można policzyć: $error';
  }

  @override
  String get fileTypeDelimited => 'Pliki CSV i TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Nie można odczytać $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'pole w cudzysłowie nie jest zamknięte';

  @override
  String get csvQuoteInUnquotedField =>
      'cudzysłów wewnątrz pola bez cudzysłowu';

  @override
  String get csvTextAfterQuotedField => 'tekst po polu w cudzysłowie';

  @override
  String fileIsEmpty(String path) {
    return '$path jest pusty';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'Brak takich kolumn w $table: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'W wierszu $row jest pól: $fields, w nagłówku: $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wiersza',
      many: '$count wierszy',
      few: '$count wiersze',
      one: '$count wiersz',
    );
    return 'Dodano $_temp0: zastosuj zmiany, aby zapisać je w tabeli';
  }

  @override
  String get submitBeforeSorting =>
      'Zastosuj lub cofnij zmiany, aby posortować wiersze';

  @override
  String get zeroRows => '0 wierszy';

  @override
  String get ofCounting => 'z …';

  @override
  String ofTotal(String total) {
    return 'z $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'z $total+';
  }

  @override
  String get changesNotWritten => 'Zmiany nie zostały zapisane';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get firstPage => 'Pierwsza strona';

  @override
  String get previousPage => 'Poprzednia strona';

  @override
  String get nextPage => 'Następna strona';

  @override
  String get lastPage => 'Ostatnia strona';

  @override
  String get pageSize => 'Rozmiar strony';

  @override
  String get countRows => 'Policz wiersze';

  @override
  String get reloadTooltip => 'Wczytaj ponownie';

  @override
  String get autoRefresh => 'Autoodświeżanie';

  @override
  String autoRefreshEvery(String interval) {
    return 'Autoodświeżanie co $interval';
  }

  @override
  String get autoRefreshOff => 'Wył.';

  @override
  String everyInterval(String interval) {
    return 'Co $interval';
  }

  @override
  String get stopTooltip => 'Zatrzymaj';

  @override
  String get addRowTooltip => 'Dodaj wiersz';

  @override
  String get deleteRowsTooltip => 'Usuń lub przywróć zaznaczone wiersze';

  @override
  String get revertTooltip => 'Cofnij zmiany';

  @override
  String get previewChangesTooltip => 'Podgląd zmian';

  @override
  String get tablePanelChanges => 'Zmiany';

  @override
  String queryConsoleTitle(String table) {
    return '$table: konsola';
  }

  @override
  String get toConsole => 'Do konsoli';

  @override
  String get toConsoleTooltip => 'Dodaje zapytanie na końcu konsoli tabeli';

  @override
  String get submitTooltip => 'Zastosuj';

  @override
  String get transactionAuto => 'Tx: Auto';

  @override
  String get transactionManual => 'Tx: Ręcznie';

  @override
  String get commit => 'Zatwierdź';

  @override
  String get rollback => 'Wycofaj';

  @override
  String get importTooltip => 'Importuj wiersze z pliku CSV lub TSV';

  @override
  String get blockedDefinitionLoading => 'Odczytywanie definicji tabeli…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Nie można odczytać definicji tabeli: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'Tabela nie ma klucza głównego ani kolumn, po których można znaleźć wiersz, więc edycja jest wyłączona.';

  @override
  String get rowsFoundByValues =>
      'Tabela nie ma klucza głównego: wiersz jest wyszukiwany po wszystkich swoich wartościach. Zmiana obejmująca kilka identycznych wierszy jest odrzucana.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'W wyniku brakuje kolumny klucza $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nliczba zmienionych wierszy: $changed zamiast jednego, więc nic nie zapisano. Wiersz mógł się zmienić od odczytu: wczytaj dane ponownie i spróbuj jeszcze raz.';
  }

  @override
  String get refusedNotConnected => 'Brak połączenia';

  @override
  String get refusedQueryRunning => 'Trwa wykonywanie zapytania';

  @override
  String get runStatementTooltip => 'Wykonaj instrukcję przy kursorze';

  @override
  String get runAllTooltip => 'Wykonaj wszystkie instrukcje';

  @override
  String get historyTooltip => 'Historia zapytań';

  @override
  String get historyEmpty =>
      'W tym źródle danych nie wykonano jeszcze żadnych zapytań';

  @override
  String get historyEmptyTab => 'Na tej karcie nie uruchomiono jeszcze zapytań';

  @override
  String get nothingMatches => 'Brak dopasowań';

  @override
  String get insert => 'Wstaw';

  @override
  String get valueTitle => 'Wartość';

  @override
  String get recordTitle => 'Rekord';

  @override
  String get openInValueTab => 'Otwórz na karcie Wartość';

  @override
  String get selectCell => 'Zaznacz komórkę';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · wiersz $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count znaku',
      many: '$count znaków',
      few: '$count znaki',
      one: '$count znak',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'pokazano pierwsze $count';
  }

  @override
  String get formatJson => 'Formatuj JSON';

  @override
  String get rawValue => 'Surowa';

  @override
  String cannotSave(String reason) {
    return 'Nie można zapisać: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Zastąpić $name?';
  }

  @override
  String get overwriteWarning =>
      'Plik już istnieje. Jego zawartość zostanie utracona.';

  @override
  String get actionReplace => 'Zastąp';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wiersza',
      many: '$count wierszy',
      few: '$count wiersze',
      one: '$count wiersz',
    );
    return 'Zapisano $_temp0 w $path';
  }

  @override
  String get export => 'Eksportuj';

  @override
  String get exportSqlInserts => 'Instrukcje SQL INSERT';

  @override
  String get pickerToggleTooltip => 'Pokaż lub ukryj panel wyboru (Alt+Down)';

  @override
  String get pickerNow => 'Teraz';

  @override
  String get pickerToday => 'Dzisiaj';

  @override
  String get pickerCloseTooltip => 'Zamknij panel wyboru i wpisz wartość (Esc)';

  @override
  String get previousMonth => 'Poprzedni miesiąc';

  @override
  String get nextMonth => 'Następny miesiąc';

  @override
  String get previousYear => 'Poprzedni rok';

  @override
  String get nextYear => 'Następny rok';

  @override
  String get earlierYears => 'Wcześniejsze lata';

  @override
  String get laterYears => 'Późniejsze lata';

  @override
  String get chooseMonth => 'Wybierz miesiąc';

  @override
  String get chooseYear => 'Wybierz rok';

  @override
  String get settingsTabTitle => 'Ustawienia';

  @override
  String get keyringDismissed => 'okno pęku kluczy zostało zamknięte';

  @override
  String get defaultSchemaTag => 'domyślny';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Skróty klawiszowe';

  @override
  String get keymapKeywords =>
      'skrót, skrót klawiszowy, klawisz skrótu, kombinacja klawiszy, klawiatura';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Wykonaj zapytanie przyciskiem ▶';

  @override
  String get noShortcut => 'Brak skrótu';

  @override
  String get addShortcutTooltip => 'Dodaj skrót';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Usuń $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Przywróć domyślne skróty';

  @override
  String get pressShortcut => 'Naciśnij skrót…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut wymaga $control, $alt lub $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut jest już przypisany do „$command”.';
  }

  @override
  String get reassignShortcut => 'Przypisz tutaj';

  @override
  String get findByShortcutTooltip => 'Znajdź akcję po skrócie';

  @override
  String shortcutNotBound(String shortcut) {
    return 'Żadna akcja nie używa $shortcut';
  }

  @override
  String get commandOpenFileTitle => 'Otwórz plik';

  @override
  String get commandOpenFileDescription =>
      'Pyta o plik bazy danych do dodania jako źródło danych lub o plik SQL do edycji w konsoli.';

  @override
  String get commandGlobalSearchTitle => 'Szukaj wszędzie';

  @override
  String get commandGlobalSearchDescription =>
      'Znajduje źródła danych, już odczytane tabele i kolumny, otwarte karty i ustawienia.';

  @override
  String get commandNewConsoleTitle => 'Nowa konsola';

  @override
  String get commandNewConsoleDescription =>
      'Otwiera konsolę dla źródła danych bieżącej karty.';

  @override
  String get commandSaveFileTitle => 'Zapisz';

  @override
  String get commandSaveFileDescription =>
      'Zapisuje tekst konsoli do jej pliku SQL lub pyta, gdzie go zapisać.';

  @override
  String get commandSaveFileAsTitle => 'Zapisz jako';

  @override
  String get commandSaveFileAsDescription =>
      'Zapisuje tekst konsoli do nowego pliku SQL, który konsola odtąd edytuje.';

  @override
  String get fileTypeSql => 'Pliki SQL';

  @override
  String get unsavedChanges => 'Niezapisane zmiany';

  @override
  String get closeUnsavedTitle => 'Zamknąć bez zapisywania?';

  @override
  String get closeUnsavedWarning =>
      'Niezapisane zmiany tych plików zostaną utracone:';

  @override
  String get sqlFileNeedsSource =>
      'Najpierw dodaj źródło danych: plik SQL otwiera się w konsoli na nim.';

  @override
  String get dropFilesHint =>
      'Upuść plik SQL lub plik bazy danych, aby go otworzyć';

  @override
  String get commandCloseTabTitle => 'Zamknij kartę';

  @override
  String get commandCloseTabDescription => 'Zamyka bieżącą kartę.';

  @override
  String get commandNextTabTitle => 'Następna karta';

  @override
  String get commandNextTabDescription => 'Przechodzi do następnej karty.';

  @override
  String get commandPreviousTabTitle => 'Poprzednia karta';

  @override
  String get commandPreviousTabDescription =>
      'Przechodzi do poprzedniej karty.';

  @override
  String get commandRunQueryTitle => 'Wykonaj';

  @override
  String get commandRunQueryDescription =>
      'Wykonuje instrukcję przy kursorze. Na karcie tabeli zatwierdza oczekujące zmiany lub wczytuje wiersze ponownie.';

  @override
  String get commandRunScriptTitle => 'Wykonaj wszystko';

  @override
  String get commandRunScriptDescription =>
      'Wykonuje wszystkie instrukcje w konsoli.';

  @override
  String get commandStopQueryTitle => 'Zatrzymaj';

  @override
  String get commandStopQueryDescription => 'Zatrzymuje wykonywane zapytanie.';

  @override
  String get commandOpenHistoryTitle => 'Historia zapytań';

  @override
  String get commandOpenHistoryDescription =>
      'Pokazuje zapytania wykonane w konsoli.';

  @override
  String get commandRefreshSchemaTitle => 'Odśwież drzewo bazy danych';

  @override
  String get commandRefreshSchemaDescription =>
      'Wczytuje ponownie drzewo źródła danych bieżącej karty.';

  @override
  String get commandToggleSoftWrapTitle => 'Przełącz zawijanie wierszy';

  @override
  String get commandToggleSoftWrapDescription =>
      'Zawija długie wiersze edytora SQL albo przewija go w bok.';

  @override
  String get commandFormatSqlTitle => 'Formatuj SQL';

  @override
  String get commandFormatSqlDescription =>
      'Układa zaznaczenie lub cały tekst konsoli do czytania: klauzule w osobnych wierszach, listy po jednym elemencie w wierszu.';

  @override
  String get commandCompactSqlTitle => 'Kompaktuj SQL';

  @override
  String get commandCompactSqlDescription =>
      'Umieszcza każde polecenie zaznaczenia lub całego tekstu konsoli w jednym wierszu.';

  @override
  String get commandExplainPlanTitle => 'Plan wykonania';

  @override
  String get commandExplainPlanDescription =>
      'Pokazuje, jak baza danych wykonałaby zaznaczenie lub polecenie przy kursorze.';

  @override
  String get consoleNoDatabaseWarning =>
      'Nazwy tabel bez schematu nie zostaną odnalezione';

  @override
  String get runThisStatement => 'Wykonaj to polecenie';

  @override
  String editorLineColumn(int line, int column) {
    return 'Wiersz $line, kol $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Polecenie $index z $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Ustawienia';

  @override
  String get commandOpenSettingsDescription => 'Otwiera ustawienia.';

  @override
  String get commandNextBlockTitle => 'Następny blok';

  @override
  String get commandNextBlockDescription =>
      'Przekazuje klawiaturę do następnej części okna: drzewa baz danych, kart, paska narzędzi, edytora, siatki.';

  @override
  String get commandPreviousBlockTitle => 'Poprzedni blok';

  @override
  String get commandPreviousBlockDescription =>
      'Przekazuje klawiaturę do poprzedniej części okna.';

  @override
  String get commandGoToExplorerTitle => 'Przejdź do drzewa baz danych';

  @override
  String get commandGoToExplorerDescription =>
      'Przekazuje klawiaturę do drzewa baz danych, pokazując je, jeśli jest ukryte.';

  @override
  String get commandGoToTabsTitle => 'Przejdź do kart';

  @override
  String get commandGoToTabsDescription =>
      'Przekazuje klawiaturę do listy kart: strzałki przełączają karty, pisanie je wyszukuje, Enter wchodzi do karty.';

  @override
  String get commandGoToToolbarTitle => 'Przejdź do paska narzędzi';

  @override
  String get commandGoToToolbarDescription =>
      'Przekazuje klawiaturę do pierwszego przycisku nad zawartością karty; Tab przechodzi do kolejnych przycisków.';

  @override
  String get commandGoToEditorTitle => 'Przejdź do edytora';

  @override
  String get commandGoToEditorDescription =>
      'Przekazuje klawiaturę do edytora SQL konsoli lub do filtra tabeli.';

  @override
  String get commandGoToGridTitle => 'Przejdź do siatki';

  @override
  String get commandGoToGridDescription =>
      'Przekazuje klawiaturę do siatki wierszy.';

  @override
  String get commandZoomInTitle => 'Powiększ';

  @override
  String get commandZoomInDescription => 'Powiększa cały interfejs.';

  @override
  String get commandZoomOutTitle => 'Pomniejsz';

  @override
  String get commandZoomOutDescription => 'Pomniejsza cały interfejs.';

  @override
  String get commandZoomResetTitle => 'Przywróć powiększenie';

  @override
  String get commandZoomResetDescription => 'Pokazuje interfejs w skali 100%.';

  @override
  String get commandShowContextMenuTitle => 'Otwórz menu kontekstowe';

  @override
  String get commandShowContextMenuDescription =>
      'Otwiera menu zaznaczonego elementu, tak jak kliknięcie go prawym przyciskiem.';

  @override
  String get commandAddRowTitle => 'Dodaj wiersz';

  @override
  String get commandAddRowDescription => 'Dodaje wiersz do edytowanej tabeli.';

  @override
  String get commandDeleteRowsTitle => 'Usuń wiersze';

  @override
  String get commandDeleteRowsDescription =>
      'Oznacza zaznaczone wiersze do usunięcia lub je przywraca.';

  @override
  String get commandSetNullTitle => 'Ustaw NULL';

  @override
  String get commandSetNullDescription => 'Ustawia zaznaczone komórki na NULL.';

  @override
  String get commandRevertChangesTitle => 'Cofnij zmiany';

  @override
  String get commandRevertChangesDescription =>
      'Odrzuca oczekujące zmiany tabeli.';

  @override
  String get commandSelectAllCellsTitle => 'Zaznacz wszystkie komórki';

  @override
  String get commandSelectAllCellsDescription =>
      'Zaznacza wszystkie wiersze i kolumny siatki.';

  @override
  String get commandCopyCellsTitle => 'Kopiuj komórki';

  @override
  String get commandCopyCellsDescription =>
      'Kopiuje zaznaczone komórki, rozdzielone tabulatorami.';

  @override
  String get commandEditCellTitle => 'Edytuj komórkę';

  @override
  String get commandEditCellDescription => 'Otwiera edytor w aktywnej komórce.';

  @override
  String get cellMenuCopyAs => 'Kopiuj jako';

  @override
  String get cellMenuFilter => 'Filtruj według wartości';

  @override
  String get cellMenuRevertValues => 'Przywróć wartości';

  @override
  String get cellMenuShowValue => 'Pokaż wartość';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplikuj $count wiersza',
      many: 'Duplikuj $count wierszy',
      few: 'Duplikuj $count wiersze',
      one: 'Duplikuj wiersz',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usuń $count wiersza',
      many: 'Usuń $count wierszy',
      few: 'Usuń $count wiersze',
      one: 'Usuń wiersz',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywróć $count wiersza',
      many: 'Przywróć $count wierszy',
      few: 'Przywróć $count wiersze',
      one: 'Przywróć wiersz',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Przejdź do kolumny';

  @override
  String get columnListSearchHint => 'Szukaj kolumn';

  @override
  String get columnListPrimaryKey => 'klucz główny';

  @override
  String get globalSearchHint =>
      'Źródła danych, tabele, kolumny, karty, ustawienia';

  @override
  String get globalSearchPrompt => 'Pisz, aby szukać. Tab zmienia kategorię.';

  @override
  String get nothingFound => 'Nic nie znaleziono';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Nie przeszukano: $sources. Ich tabele i kolumny będą znajdowane po odczytaniu schematów, na przykład po otwarciu ich w drzewie baz danych.';
  }

  @override
  String get searchCategoryAll => 'Wszystko';

  @override
  String get searchCategoryDataSources => 'Źródła danych';

  @override
  String get searchCategoryTables => 'Tabele';

  @override
  String get searchCategoryColumns => 'Kolumny';

  @override
  String get searchCategoryTabs => 'Otwarte karty';

  @override
  String get searchCategorySettings => 'Ustawienia';

  @override
  String get consoleOutputTab => 'Wynik bazy danych';

  @override
  String get consoleHistoryTab => 'Historia';

  @override
  String get historyRunAgain => 'Wykonaj ponownie';

  @override
  String get consoleMessagesTab => 'Komunikaty';

  @override
  String get consoleOutputTitle => 'Wynik';

  @override
  String get consoleMaximizeOutput => 'Maksymalizuj wynik';

  @override
  String get consoleRestoreOutput => 'Przywróć wynik';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count polecenia',
      many: '$count poleceń',
      few: '$count polecenia',
      one: '$count polecenie',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count błędu',
      many: '$count błędów',
      few: '$count błędy',
      one: '$count błąd',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wiersza',
      many: 'wierszy',
      few: 'wiersze',
      one: 'wiersz',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wiersza',
      many: 'wierszy',
      few: 'wiersze',
      one: 'wiersz',
    );
    return 'pierwsze $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'błąd';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wiersza',
      many: 'wierszy',
      few: 'wiersze',
      one: 'wiersz',
    );
    return 'Zmieniono $rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Błąd';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Błąd $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Polecenie $index, wiersz $line.';
  }

  @override
  String get consoleErrorBefore => 'Polecenia przed nim zostały wykonane.';

  @override
  String consoleGoToLine(int line) {
    return 'Przejdź do wiersza $line';
  }

  @override
  String get consoleCopyError => 'Kopiuj błąd';

  @override
  String get consoleNoMessages => 'Brak komunikatów';

  @override
  String get consoleHintRun => 'wykonaj polecenie przy kursorze';

  @override
  String get consoleHintRunAll => 'wykonaj cały skrypt';

  @override
  String get consoleHintExplain => 'pokaż jego plan';

  @override
  String get consoleHintGutterRuns => 'na marginesie wykonuje jedno polecenie';

  @override
  String get commandToggleOutputTitle => 'Pokaż lub ukryj wynik';

  @override
  String get commandToggleOutputDescription =>
      'Ukrywa wynik pod edytorem konsoli albo pokazuje go ponownie.';

  @override
  String get consoleCutNote =>
      'Po nim wykonano inne polecenia, więc pobrano tylko pierwszą stronę wierszy: wykonaj je osobno, aby pobrać resztę.';

  @override
  String get consoleHideResults => 'Zwiń wyniki';

  @override
  String get consoleShowResults => 'Rozwiń wyniki';

  @override
  String get historyScopeTab => 'Ta karta';

  @override
  String get historyScopeDataSource => 'Całe źródło danych';

  @override
  String get historyScopeTooltip => 'Które zapytania pokazać';

  @override
  String get columnMenuCopyName => 'Kopiuj nazwę kolumny';

  @override
  String get columnMenuPin => 'Przypnij kolumnę';

  @override
  String get columnMenuUnpin => 'Odepnij kolumnę';

  @override
  String get columnMenuPinUpTo => 'Przypnij kolumny do tej';

  @override
  String get columnMenuUnpinAll => 'Odepnij wszystkie kolumny';

  @override
  String get columnMenuHide => 'Ukryj kolumnę';

  @override
  String get columnMenuHideOthers => 'Ukryj pozostałe kolumny';

  @override
  String get columnMenuShowAll => 'Pokaż wszystkie kolumny';

  @override
  String get columnMenuFitToWindow => 'Dopasuj kolumny do okna';

  @override
  String get columnMenuResetWidths => 'Resetuj szerokość kolumn';

  @override
  String get columnMenuSortAscending => 'ORDER BY rosnąco';

  @override
  String get columnMenuSortDescending => 'ORDER BY malejąco';

  @override
  String get tabMenuClose => 'Zamknij';

  @override
  String get tabMenuCloseOthers => 'Zamknij pozostałe karty';

  @override
  String get tabMenuCloseAll => 'Zamknij wszystkie karty';

  @override
  String get tabMenuCloseBelow => 'Zamknij karty poniżej';

  @override
  String get tabMenuCloseRight => 'Zamknij karty po prawej';

  @override
  String get tabMenuCopyReference => 'Kopiuj odwołanie';

  @override
  String get tabMenuPin => 'Przypnij kartę';

  @override
  String get tabMenuUnpin => 'Odepnij kartę';

  @override
  String get tabMenuReopenClosed => 'Otwórz ponownie zamkniętą kartę';

  @override
  String get tabMenuExport => 'Eksportuj dane do pliku';

  @override
  String get unpinTabTooltip => 'Odepnij';

  @override
  String get commandReopenClosedTabTitle => 'Otwórz ponownie zamkniętą kartę';

  @override
  String get commandReopenClosedTabDescription =>
      'Ponownie otwiera ostatnio zamkniętą kartę.';

  @override
  String get tabMenuUnpinAll => 'Odepnij wszystkie karty';

  @override
  String get actionModifyTable => 'Modyfikuj tabelę…';

  @override
  String get actionModifyColumn => 'Modyfikuj kolumnę…';

  @override
  String get actionModifyIndex => 'Modyfikuj indeks…';

  @override
  String get actionNew => 'Nowy';

  @override
  String get actionDrop => 'Usuń…';

  @override
  String get actionCopyName => 'Kopiuj nazwę';

  @override
  String get copyQualifiedName => 'Nazwa kwalifikowana';

  @override
  String get actionTruncate => 'Opróżnij…';

  @override
  String dropTableTitle(String name) {
    return 'Usunąć tabelę $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Usunąć widok $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Usunąć wszystkie wiersze z $name?';
  }

  @override
  String get dropTableWarning =>
      'Tabela zostanie usunięta ze wszystkimi wierszami, a jej karty zamknięte. Tego nie można cofnąć.';

  @override
  String get dropViewWarning =>
      'Widok zostanie usunięty, a jego karty zamknięte. Tego nie można cofnąć.';

  @override
  String get truncateWarning =>
      'Tabela pozostanie, wszystkie jej wiersze zostaną usunięte. Tego nie można cofnąć.';

  @override
  String get dropCascade =>
      'CASCADE: usuń też wszystko, co od niej zależy, np. widoki i klucze obce';

  @override
  String get truncateCascade =>
      'CASCADE: usuń też wszystkie wiersze tabel, które się do niej odwołują';

  @override
  String get dropConfirm => 'Usuń';

  @override
  String get truncateConfirm => 'Opróżnij';

  @override
  String removeSourceTitle(String name) {
    return 'Usunąć $name?';
  }

  @override
  String get removeSourceWarning =>
      'Źródło danych zostanie usunięte z listy wraz z ustawieniami połączenia i zapisanym hasłem. Sama baza danych się nie zmieni.';

  @override
  String get consoleSourceTooltip =>
      'Źródło danych, na którym działają zapytania';

  @override
  String get consoleWhereTooltip => 'Gdzie wykonywane są zapytania';

  @override
  String get consoleDatabaseTooltip =>
      'Baza danych, w której działają zapytania; USE w zapytaniu ją zmienia';

  @override
  String get consoleSchemaTooltip =>
      'Schemat, w którym działają zapytania; SET search_path w zapytaniu go zmienia';

  @override
  String get consoleNoDatabase => 'Brak bazy danych';

  @override
  String structureTabTitle(String name) {
    return 'Modyfikacja $name';
  }

  @override
  String get structureFolderColumns => 'kolumny';

  @override
  String get structureFolderKeys => 'klucze';

  @override
  String get structureFolderForeignKeys => 'klucze obce';

  @override
  String get structureFolderIndexes => 'indeksy';

  @override
  String get structureFolderChecks => 'checki';

  @override
  String get structureFolderTriggers => 'wyzwalacze';

  @override
  String get structureKindColumn => 'Kolumna';

  @override
  String get structureKindKey => 'Klucz';

  @override
  String get structureKindForeignKey => 'Klucz obcy';

  @override
  String get structureKindIndex => 'Indeks';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Wyzwalacz';

  @override
  String get structureAdd => 'Dodaj';

  @override
  String get structureRemove => 'Usuń';

  @override
  String get structureDuplicate => 'Duplikuj';

  @override
  String get structureMoveUp => 'Przenieś w górę';

  @override
  String get structureMoveDown => 'Przenieś w dół';

  @override
  String get structureUnnamed => 'bez nazwy';

  @override
  String get structureAutoIncrementTag => 'autoinkrementacja';

  @override
  String get structureName => 'Nazwa';

  @override
  String get structureComment => 'Komentarz';

  @override
  String get structureEngine => 'Silnik';

  @override
  String get structureCollation => 'Porównywanie';

  @override
  String get structureNextAutoIncrement => 'Następna wartość autoinkrementacji';

  @override
  String get structureOptions => 'Opcje';

  @override
  String get structureDataType => 'Typ danych';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Autoinkrementacja';

  @override
  String get structureColumnKind => 'Rodzaj kolumny';

  @override
  String get structureColumnKindNormal => 'Zwykła';

  @override
  String get structureColumnKindVirtual => 'Generowana, wirtualna';

  @override
  String get structureColumnKindStored => 'Generowana, przechowywana';

  @override
  String get structureDefault => 'Wyrażenie domyślne';

  @override
  String get structureExpression => 'Wyrażenie';

  @override
  String get structureHidden => 'Ukryta';

  @override
  String get structureOnUpdate => 'Przy aktualizacji';

  @override
  String get structureColumns => 'Kolumny';

  @override
  String get structurePrimaryKey => 'Klucz główny';

  @override
  String get structureUnique => 'Unikalny';

  @override
  String get structureTargetTable => 'Tabela docelowa';

  @override
  String get structureTargetColumns => 'Kolumny docelowe';

  @override
  String get structureOnDelete => 'Przy usunięciu';

  @override
  String get structureCondition => 'Warunek';

  @override
  String get structureTiming => 'Moment';

  @override
  String get structureEvents => 'Zdarzenia';

  @override
  String get structureForEachRow => 'Dla każdego wiersza';

  @override
  String get structureBody => 'Treść';

  @override
  String get structureAddColumnTo => 'Dodaj kolumnę';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Usuń $column';
  }

  @override
  String get structurePreview => 'Podgląd';

  @override
  String get structureNoChanges => 'Brak zmian';

  @override
  String get structureExecute => 'Wykonaj';

  @override
  String get structureOpenInConsole => 'Otwórz w konsoli';

  @override
  String get structureReset => 'Resetuj';

  @override
  String structureConnectFailed(String error) {
    return 'Nie udało się połączyć: $error';
  }

  @override
  String get hintRequired => 'wymagane';

  @override
  String get hintNone => 'brak';

  @override
  String get hintDatabaseDefault => 'domyślne dla bazy';

  @override
  String get hintNamedByDatabase => 'nazwę nada baza danych';

  @override
  String get hintNoDefault => 'brak wartości domyślnej';

  @override
  String get hintNoPassword => 'bez hasła';

  @override
  String get hintEmptyString => 'pusty ciąg';

  @override
  String get structureSearchHint => 'Szukaj w strukturze';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Wiersze: $rows, kolumny: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Wiersz $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Prywatność';

  @override
  String get settingPrivacyPolicyTitle => 'Polityka prywatności';

  @override
  String get settingPrivacyPolicyDescription =>
      'Co Rosebase przechowuje na tym komputerze i co wysyła przez sieć. Polityka jest po angielsku.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'prywatność, polityka, dane, dane osobowe, telemetria, śledzenie, statystyki, logi, hasła, sieć, RODO';

  @override
  String get readPrivacyPolicy => 'Czytaj';

  @override
  String get privacyPolicyUnreadable =>
      'Nie udało się odczytać polityki z plików aplikacji.';

  @override
  String cannotOpenLink(String url) {
    return 'Pulpit nie mógł otworzyć $url.';
  }

  @override
  String get settingsCategoryAbout => 'O programie';

  @override
  String get settingVersionTitle => 'Wersja';

  @override
  String get settingVersionDescription =>
      'Uruchomiona wersja Rosebase. Skopiuj ją razem z wersją systemu do zgłoszenia problemu.';

  @override
  String get settingVersionKeywords =>
      'wersja, kompilacja, wydanie, o programie';

  @override
  String updateButton(String version) {
    return 'Zaktualizuj do $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Masz wersję $version.';
  }

  @override
  String get updateDownload => 'Pobierz';

  @override
  String get updateReleasePage => 'Strona wydania';

  @override
  String get updateHowToAppImage =>
      'Pobierz nowy AppImage i uruchamiaj go zamiast tego.';

  @override
  String updateHowToDeb(String file) {
    return 'Pobierz pakiet i zainstaluj go na ten: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Pobierz pakiet i zainstaluj go na ten: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase pochodzi z flake’a Nix: zaktualizuj jego wejście (`nix flake update`) i przebuduj.';

  @override
  String get updateHowToArchive =>
      'Pobierz archiwum i rozpakuj je zamiast tego.';

  @override
  String get updateHowToMac =>
      'Pobierz obraz dysku i przeciągnij Rosebase do folderu Aplikacje, zastępując ten.';

  @override
  String get updateHowToWindows =>
      'Pobierz instalator i uruchom go: zastąpi tę wersję.';

  @override
  String get settingUpdatesTitle => 'Aktualizacje';

  @override
  String get settingUpdatesDescription =>
      'Rosebase pyta GitHub o nowe wydania przy starcie i raz dziennie, a nowszą wersję pokazuje w nagłówku. Wersja alfa lub beta jest proponowana tylko tym, którzy jej używają.';

  @override
  String get settingUpdatesKeywords =>
      'aktualizacja, nowa wersja, wydanie, sprawdź, pobierz';

  @override
  String get updateUpToDate => 'To najnowsza wersja.';

  @override
  String get updateCheckFailed =>
      'Nie udało się połączyć z GitHubem, aby sprawdzić aktualizacje.';

  @override
  String get updateChecking => 'Sprawdzanie aktualizacji…';

  @override
  String get checkForUpdatesNow => 'Sprawdź teraz';

  @override
  String get settingsCategoryBackup => 'Kopia zapasowa';

  @override
  String get settingSettingsFileTitle => 'Plik ustawień';

  @override
  String get settingSettingsFileDescription =>
      'Zapisuje ustawienia i skróty klawiszowe do pliku albo wczytuje je z pliku, np. zapisanego na innym komputerze. Nie ma w nim źródeł danych, haseł, historii zapytań ani otwartych kart.';

  @override
  String get settingSettingsFileKeywords =>
      'eksport, import, przeniesienie, przenieś, kopiuj, kopia zapasowa, plik, skróty';

  @override
  String get settingsExport => 'Eksportuj…';

  @override
  String get settingsImport => 'Importuj…';

  @override
  String get settingsRestore => 'Cofnij import';

  @override
  String get settingsRestored => 'Przywrócono ustawienia sprzed importu.';

  @override
  String get settingsFileType => 'Ustawienia Rosebase';

  @override
  String settingsExported(String path) {
    return 'Zapisano ustawienia w $path';
  }

  @override
  String get settingsNotSettingsFile => 'to nie jest plik ustawień Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'zawiera ustawienia $app';
  }

  @override
  String settingsNewer(String version) {
    return 'zapisała go nowsza wersja Rosebase $version: zaktualizuj Rosebase, aby go zaimportować';
  }

  @override
  String get settingsSame => 'Plik zawiera ustawienia, które już masz.';

  @override
  String get settingsImportTitle => 'Zaimportować ustawienia?';

  @override
  String get settingsImportWarning =>
      'Obecne ustawienia są zachowane do następnego importu: „Cofnij import” je przywraca.';

  @override
  String get settingsImportConfirm => 'Importuj';

  @override
  String get settingsImportChanges => 'Zmienią się te ustawienia:';

  @override
  String get settingsImported => 'Zaimportowano ustawienia.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Zapisuje plik ustawień w tajnym giście Twojego konta GitHub i przywraca go stamtąd, np. na innym komputerze. Tajny gist nie jest widoczny na listach ani w wyszukiwaniu, ale każdy, kto ma do niego link, może go przeczytać; nie ma w nim źródeł danych ani haseł.';

  @override
  String get settingGistKeywords =>
      'github, gist, kopia zapasowa, chmura, synchronizacja, przywróć, zaloguj';

  @override
  String get gistSignIn => 'Zaloguj się do GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Zalogowano do GitHub jako $login';
  }

  @override
  String get gistSave => 'Zapisz w giście';

  @override
  String get gistRestore => 'Przywróć z gista…';

  @override
  String get gistSignOut => 'Wyloguj';

  @override
  String get gistSaved => 'Zapisano ustawienia w Twoim tajnym giście.';

  @override
  String get gistEmpty =>
      'To konto GitHub nie ma jeszcze gista z ustawieniami: najpierw w nim zapisz.';

  @override
  String gistNotRead(String reason) {
    return 'Nie można odczytać gista: $reason';
  }

  @override
  String get gistFailed => 'Nie udało się połączyć z GitHub. Spróbuj później.';

  @override
  String get gistSignInAgain =>
      'GitHub nie przyjmuje już tego logowania: zaloguj się ponownie.';

  @override
  String get gistSignedOut =>
      'Wylogowano z GitHub. Gist zostaje na Twoim koncie.';

  @override
  String get gitHubSignInTitle => 'Logowanie do GitHub';

  @override
  String get gitHubSignInSteps =>
      'Otwórz GitHub i wpisz tam ten kod. Rosebase prosi tylko o odczyt i zapis Twoich gistów.';

  @override
  String get gitHubCopyCode => 'Kopiuj kod';

  @override
  String get gitHubOpen => 'Otwórz GitHub';

  @override
  String get gitHubConnecting => 'Pobieranie kodu z GitHub…';

  @override
  String get gitHubWaiting => 'Oczekiwanie na wpisanie kodu w GitHub…';

  @override
  String get gitHubDenied => 'Logowanie zostało odrzucone w GitHub.';

  @override
  String get gitHubExpired =>
      'Kod wygasł przed wpisaniem: anuluj i zaloguj się ponownie.';

  @override
  String get updateInstall => 'Zainstaluj i uruchom ponownie';

  @override
  String get updateHowToSelf =>
      'Rosebase pobiera nową wersję, sprawdza, że pochodzi z wydania, zastępuje nią tę i uruchamia się ponownie.';

  @override
  String get updateDownloading => 'Pobieranie nowej wersji…';

  @override
  String get updateRestarting => 'Ponowne uruchamianie…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase pobiera nową wersję do folderu Pobrane, sprawdza, że to plik wydania, i podaje polecenie, które ją instaluje.';

  @override
  String get updateDownloaded =>
      'Nowa wersja jest pobrana i sprawdzona. Zainstaluj ją tym poleceniem w terminalu, a potem uruchom ponownie Rosebase:';

  @override
  String get updateCommandCopied => 'Skopiowano';

  @override
  String get updateDownloadInBrowser => 'Pobierz w przeglądarce';

  @override
  String get updateFailedUnsaved =>
      'Rosebase nie może zapisać nowej wersji w folderze Pobrane. Pobierz ją w przeglądarce.';

  @override
  String get updateFailedNetwork =>
      'Nie udało się pobrać nowej wersji. Spróbuj ponownie albo pobierz ją samodzielnie.';

  @override
  String get updateFailedRejected =>
      'Pobrany plik nie zgadza się z podpisem wydania, więc nie został zainstalowany. Pobierz nową wersję ze strony wydania.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase nie może zapisywać w folderze, w którym jest zainstalowany. Pobierz nową wersję samodzielnie.';

  @override
  String get updateFailedInstall =>
      'Nie udało się zainstalować nowej wersji. Pobierz ją samodzielnie.';

  @override
  String get updateFailedRestart =>
      'Nowa wersja jest zainstalowana: uruchom Rosebase ponownie, aby z niej korzystać.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, kompilacja $build';
  }

  @override
  String get copyVersionTooltip => 'Kopiuj wersję i system';

  @override
  String get versionCopied => 'Skopiowano wersję i system';

  @override
  String get settingChangelogTitle => 'Lista zmian';

  @override
  String get settingChangelogDescription =>
      'Co zmieniło się w każdym wydaniu, na GitHubie.';

  @override
  String get settingChangelogKeywords =>
      'lista zmian, zmiany, informacje o wydaniu, nowości, historia';

  @override
  String get settingIssuesTitle => 'Zgłoszenia';

  @override
  String get settingIssuesDescription =>
      'Zgłoś problem lub zaproponuj funkcję na GitHubie.';

  @override
  String get settingIssuesKeywords =>
      'zgłoszenia, błąd, problem, zgłoś, opinia, prośba o funkcję, wsparcie';

  @override
  String get settingLicencesTitle => 'Licencje';

  @override
  String get settingLicencesDescription =>
      'Rosebase jest open source na licencji MIT i powstaje z pakietów open source, każdy na własnej licencji.';

  @override
  String get settingLicencesKeywords =>
      'licencja, open source, MIT, prawa autorskie, informacje prawne, strony trzecie';

  @override
  String get showLicences => 'Pokaż';

  @override
  String get openLinkButton => 'Otwórz';

  @override
  String get settingReportProblemTitle => 'Zgłoś problem';

  @override
  String get settingReportProblemDescription =>
      'Otwiera zgłoszenie błędu na GitHubie z wypełnioną wersją i systemem. Log trafia do niego tylko wtedy, gdy dodasz go po obejrzeniu.';

  @override
  String get settingReportProblemKeywords =>
      'zgłoś, problem, błąd, awaria, log, opinia, zgłoszenie';

  @override
  String get reportProblemButton => 'Zgłoś…';

  @override
  String get reportProblemIntro =>
      'Otwiera formularz zgłoszenia błędu na GitHubie z tym, co poniżej. Przeglądarka wysyła to do GitHuba przy otwarciu strony; zgłoszenie zostaje opublikowane dopiero, gdy wyślesz je tam, a zgłoszenia są publiczne.';

  @override
  String get reportVersionLabel => 'Wersja';

  @override
  String get reportSystemLabel => 'System';

  @override
  String get reportAddLog => 'Dodaj log tak, jak pokazano';

  @override
  String reportLogFits(int shown, int total) {
    return 'Ostatnie $shown z $total wierszy logu mieszczą się w zgłoszeniu. Aby wysłać całość, dołącz pliki z folderu logu.';
  }

  @override
  String get openLogFolder => 'Otwórz folder logu';

  @override
  String get openOnGitHub => 'Otwórz na GitHubie';

  @override
  String get logUnreadable => 'Nie udało się odczytać logu.';

  @override
  String get logEmpty => 'Log jest pusty.';

  @override
  String get sshTunnel => 'Połącz przez tunel SSH';

  @override
  String get sshTunnelHint =>
      'Host i port powyżej są takie, jak widzi je serwer SSH.';

  @override
  String get fieldSshHost => 'Host SSH';

  @override
  String get fieldSshPort => 'Port SSH';

  @override
  String get fieldSshUser => 'Użytkownik SSH';

  @override
  String get fieldSshAuth => 'Logowanie przez';

  @override
  String get sshAuthPassword => 'Hasło';

  @override
  String get sshAuthKey => 'Plik klucza';

  @override
  String get sshAuthAgent => 'Agent SSH';

  @override
  String get fieldKeyFile => 'Plik klucza';

  @override
  String get chooseKeyFile => 'Wybierz plik klucza';

  @override
  String get fieldSshPassword => 'Hasło SSH';

  @override
  String get fieldPassphrase => 'Hasło klucza';

  @override
  String get hintNoPassphrase => 'bez hasła';

  @override
  String get sshAgentNote => 'Loguje się kluczami działającego agenta SSH.';

  @override
  String get secretsInKeyring =>
      'Hasła i hasło klucza są przechowywane w pęku kluczy pulpitu.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full nie może sprawdzić certyfikatu przez tunel SSH: wybierz require.';

  @override
  String trustedHostKey(String key) {
    return 'Zaufany klucz hosta: $key';
  }

  @override
  String get forgetHostKey => 'Zapomnij';

  @override
  String hostKeyTitle(String server) {
    return 'Zaufać serwerowi SSH $server?';
  }

  @override
  String get hostKeyWarning =>
      'Jego klucz hosta nie jest jeszcze znany. Porównaj poniższy odcisk z tym, który poda administrator serwera: jeśli się różnią, ktoś może stać między tobą a serwerem.';

  @override
  String get hostKeyTrust => 'Zaufaj i połącz';

  @override
  String connectionLostNotice(String reason) {
    return 'Połączenie zostało utracone ($reason). Następne zapytanie połączy się ponownie; to, co miała sesja, np. otwarta transakcja lub wybrany schemat, przepadło.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'Połączenie zostało utracone przed zatwierdzeniem zmian ($reason), więc serwer je wycofał: nic nie zapisano. Zmiany wciąż tu są; Zastosuj połączy się ponownie.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'Połączenie zostało utracone podczas zatwierdzania zmian ($reason): mogły zostać zapisane albo nie. Odśwież wiersze, zanim zastosujesz je ponownie, bo mogłyby zostać zapisane dwa razy.';
  }

  @override
  String lostTransaction(String reason) {
    return 'Połączenie zostało utracone ($reason), a serwer wycofał otwartą transakcję: zmiany w niej zatwierdzone nie są w bazie. Wciąż widoczne zmiany też nie są zapisane; Zastosuj połączy się ponownie i rozpocznie nową transakcję.';
  }

  @override
  String get changesMayBeWritten => 'Zmiany mogły zostać zapisane';

  @override
  String get transactionRolledBack => 'Transakcja wycofana';

  @override
  String structureLostUnchanged(String reason) {
    return 'Połączenie zostało utracone przed zatwierdzeniem zmian ($reason): tabela się nie zmieniła. Wykonaj połączy się ponownie.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'Połączenie zostało utracone podczas zatwierdzania zmian ($reason): mogły zostać zastosowane albo nie. Tabela została odczytana ponownie; porównaj ją z zamierzoną.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'po zastosowaniu $applied instrukcji',
      one: 'po zastosowaniu 1 instrukcji',
      zero: 'zanim zadziałała jakakolwiek instrukcja',
    );
    return 'Połączenie zostało utracone ($reason) $_temp0; tabela została odczytana ponownie. Ta instrukcja mogła zostać zastosowana albo nie:';
  }

  @override
  String get structureNotRun => 'Te nie zostały wykonane:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver zatwierdza każdą instrukcję osobno: wcześniejsze zadziałały, a tabela została odczytana ponownie.';
  }

  @override
  String get readOnlySource => 'Tylko do odczytu';

  @override
  String get readOnlySourceHint =>
      'Baza odrzuca zmiany, by nic nie zmieniło się przypadkiem. Konsola może to wyłączyć poleceniem SQL; powstrzymają to tylko uprawnienia użytkownika.';

  @override
  String get readOnlySourceTooltip => 'Tylko do odczytu: baza odrzuca zmiany';

  @override
  String get readOnlyDetail => 'tylko do odczytu';

  @override
  String get readOnlySourceBlocked =>
      'Źródło danych jest tylko do odczytu: nie można tu zmieniać ani importować jego wierszy.';

  @override
  String get readOnlyStructure =>
      'Źródło danych jest tylko do odczytu: zmiany można przygotować i otworzyć w konsoli, ale nie wykonać tutaj.';

  @override
  String get actionMakeReadOnly => 'Ustaw tylko do odczytu';

  @override
  String get actionAllowChanges => 'Zezwól na zmiany';

  @override
  String get actionColour => 'Kolor';

  @override
  String get colourNone => 'Brak';

  @override
  String get colourRed => 'Czerwony';

  @override
  String get colourOrange => 'Pomarańczowy';

  @override
  String get colourYellow => 'Żółty';

  @override
  String get colourGreen => 'Zielony';

  @override
  String get colourTeal => 'Morski';

  @override
  String get colourBlue => 'Niebieski';

  @override
  String get colourPurple => 'Fioletowy';

  @override
  String get colourPink => 'Różowy';

  @override
  String get colourGrey => 'Szary';

  @override
  String dropSchemaTitle(String name) {
    return 'Usunąć schemat $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Usunąć bazę danych $name?';
  }

  @override
  String get dropSchemaWarning =>
      'Schemat zostanie usunięty z serwera, a karty jego tabel zamknięte. Tego nie można cofnąć.';

  @override
  String get dropDatabaseWarning =>
      'Baza danych zostanie usunięta z serwera ze wszystkimi tabelami i ich wierszami, a ich karty zamknięte. Tego nie można cofnąć.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name to domyślna baza danych tego źródła: źródło zostanie bez domyślnej bazy.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: usuń też całą zawartość i to, co od niej zależy. Bez tego można usunąć tylko pusty schemat';

  @override
  String dropTablesTitle(int count) {
    return 'Usunąć zaznaczone tabele ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Usunąć zaznaczone widoki ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Usunąć zaznaczone tabele i widoki ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Usunąć zaznaczone schematy ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Usunąć zaznaczone bazy danych ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Usunąć wszystkie wiersze z zaznaczonych tabel ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Usunąć zaznaczone źródła danych ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Zostaną usunięte z całą zawartością, a ich karty zamknięte. Tego nie można cofnąć.';

  @override
  String get truncateSeveralWarning =>
      'Tabele pozostaną, wszystkie ich wiersze zostaną usunięte. Tego nie można cofnąć.';

  @override
  String get removeSourcesWarning =>
      'Źródła danych zostaną usunięte z listy wraz z ustawieniami połączeń i zapisanymi hasłami. Same bazy danych się nie zmienią.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Wykonano: $done z $total. Tutaj są pozostałe instrukcje.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Ta tabela ma kolumny obliczeniowe, których tu się nie zapisuje.',
      'columnType': 'Ta tabela ma kolumnę typu, którego tu się nie zapisuje.',
      'oldFormat': 'Pliki Access 97 nie są tu zmieniane.',
      'openInAccess':
          'Access ma ten plik otwarty; zamknij go tam, aby zmieniać go tutaj.',
      'linkedTable': 'Ta tabela jest połączona z innego pliku, który jest tu czytany, ale nie zmieniany.',
      'other': 'Pliki Access 97 nie są tu zmieniane.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Definicje tabel w plikach $driver nie są tu zmieniane: zmiany można przygotować i otworzyć w konsoli.';
  }

  @override
  String get treeForms => 'Formularze';

  @override
  String get formFirstRecord => 'Pierwszy rekord';

  @override
  String get formPreviousRecord => 'Poprzedni rekord';

  @override
  String get formNextRecord => 'Następny rekord';

  @override
  String get formLastRecord => 'Ostatni rekord';

  @override
  String formRecordOf(int current, int count) {
    return 'Rekord $current z $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Sam formularz nie pozwala na edycję.',
      'source': 'Rekordy formularza nie są wierszami jednej tabeli tego pliku, więc są tylko wyświetlane.',
      'noKey': 'Klucza głównego tabeli formularza nie ma wśród jego pól, więc wierszy nie da się odnaleźć, by je zmienić.',
      'other': 'Tabeli formularza nie można tu zmieniać albo źródło danych jest tylko do odczytu.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'To uruchamia kod VBA ($handler), który nie jest tu wykonywany.';
  }

  @override
  String formActionNotRun(String action) {
    return 'Akcja makra $action nie jest tu wykonywana.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Nie udało się uruchomić makra: $message';
  }

  @override
  String get formNewRecord => 'Nowy rekord';

  @override
  String get formNewRecordShown => 'Nowy rekord';

  @override
  String get formSaveRecord => 'Zapisz rekord';

  @override
  String get formCancelRecord => 'Odrzuć nowy rekord';

  @override
  String get formDeleteRecord => 'Usuń rekord';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Usunąć ten rekord z $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'Wiersz zostanie od razu usunięty z pliku i nie da się go przywrócić.';

  @override
  String get treeModules => 'Moduły';

  @override
  String get vbaShownNotRun => 'Kod VBA jest tu pokazywany, nie wykonywany.';

  @override
  String vbaModuleMissing(String module) {
    return 'Plik nie ma modułu VBA o nazwie $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'Kod VBA pliku nie ma procedury $procedure.';
  }

  @override
  String get vbaOpenModule => 'Otwórz moduł';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Raporty';

  @override
  String get reportRefresh => 'Rozłóż ponownie';

  @override
  String get reportZoomOut => 'Pomniejsz';

  @override
  String get reportZoomIn => 'Powiększ';

  @override
  String get reportFitWidth => 'Dopasuj do szerokości';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stron',
      few: '$count strony',
      one: '$count strona',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nie udało się obliczyć $count wyrażeń; ich formanty pokazują #Error:',
      one:
          'Nie udało się obliczyć $count wyrażenia; jego formanty pokazują #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Strona $number';
  }

  @override
  String get macroChangeTitle => 'Wykonać instrukcję, która zmienia wiersze?';

  @override
  String get macroChangeWarning =>
      'Makro formularza wykona ją od razu w pliku; zmienionych wierszy nie da się przywrócić.';

  @override
  String get macroChangeRun => 'Wykonaj';

  @override
  String passwordTitle(String name) {
    return 'Hasło do $name';
  }

  @override
  String get passwordWrong => 'To hasło nie otwiera pliku.';

  @override
  String get passwordRemember => 'Zapamiętaj w pęku kluczy pulpitu';

  @override
  String get passwordOpen => 'Otwórz';

  @override
  String get cellMenuAttachFile => 'Dołącz plik…';

  @override
  String get cellMenuSaveAttachments => 'Zapisz załączniki…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pliku zapisano w $folder',
      many: '$count plików zapisano w $folder',
      few: '$count pliki zapisano w $folder',
      one: '1 plik zapisano w $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'wbudowana';

  @override
  String get fontDesktop => 'czcionka pulpitu';

  @override
  String get commandFieldHint => 'Przejdź do tabeli, karty lub ustawienia…';

  @override
  String get statusCommands => 'Polecenia';

  @override
  String get statusTransactionOpen => 'Transakcja otwarta';

  @override
  String get explorerTitle => 'Źródła danych';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Łączy się przez tunel SSH';

  @override
  String get sourceConnected => 'Połączone';

  @override
  String get sourceNotConnected => 'Niepołączone';

  @override
  String sourcesActive(int count) {
    return 'aktywne: $count';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count niezapisanych zmian',
      few: '$count niezapisane zmiany',
      one: '1 niezapisana zmiana',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count komórek',
      few: '$count komórki',
      one: '1 komórka',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nowych wierszy',
      few: '$count nowe wiersze',
      one: '1 nowy wiersz',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wierszy usuniętych',
      few: '$count wiersze usunięte',
      one: '1 wiersz usunięty',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Pokaż SQL';

  @override
  String get revertButton => 'Cofnij';

  @override
  String get pendingTabTooltip => 'Zmiany jeszcze nie przesłane';

  @override
  String get settingsAppearanceDescription =>
      'Motyw, kolory, czcionki i rozmiar interfejsu. Zmiany działają od razu.';

  @override
  String get settingsTabsDescription => 'Gdzie stoją karty.';

  @override
  String get settingsDataViewsDescription =>
      'Jak siatka danych pokazuje wiersze.';

  @override
  String get settingsEditorDescription => 'Czcionka edytora SQL.';

  @override
  String get settingsKeymapDescription =>
      'Klawisze każdego polecenia. Polecenie może mieć kilka; naciśnij jeden w wyszukiwaniu, by znaleźć jego polecenie.';

  @override
  String get settingsBackupDescription =>
      'Ustawienia w osobnym pliku, do zachowania lub przeniesienia na inny komputer.';

  @override
  String get settingsPrivacyDescription =>
      'Co aplikacja przechowuje na komputerze i co wysyła.';

  @override
  String get settingsAboutDescription =>
      'Wersja, jej aktualizacje i gdzie zgłosić problem.';

  @override
  String get settingChanged => 'zmienione';

  @override
  String get settingResetTooltip => 'Przywróć domyślne';

  @override
  String get settingsChangedNote =>
      'Zmienione ustawienia są oznaczone; każde oznaczenie przywraca wartość domyślną.';

  @override
  String get settingsResetAll => 'Przywróć wszystko';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywrócić domyślne dla $count ustawień?',
      few: 'Przywrócić domyślne dla $count ustawień?',
      one: 'Przywrócić domyślne dla 1 ustawienia?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Wybrane wartości zostaną utracone.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolumn',
      few: '$count kolumny',
      one: '1 kolumna',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Klucz główny';

  @override
  String get foreignKeyTooltip => 'Klucz obcy';

  @override
  String get noRelations =>
      'Żadna tabela nie odwołuje się do tej, a ta nie odwołuje się do żadnej.';

  @override
  String get referencesTitle => 'Odwołuje się do';

  @override
  String get referencedByTitle => 'Odwołują się do niej';

  @override
  String get structureTitle => 'Struktura';

  @override
  String get relationsTitle => 'Relacje';

  @override
  String get searchKeySelect => 'wybierz';

  @override
  String get searchKeyOpen => 'otwórz';

  @override
  String get searchKeyNextCategory => 'następna kategoria';

  @override
  String get actionPinTable => 'Przypnij na górze';

  @override
  String get actionUnpinTable => 'Odepnij';

  @override
  String get settingConfirmSubmitTitle => 'Potwierdzaj przed przesłaniem';

  @override
  String get settingConfirmSubmitDescription =>
      'Pokazuje instrukcje zapisujące zmiany tabeli, zanim zostaną wykonane.';

  @override
  String get settingConfirmSubmitKeywords =>
      'zapisz,commit,sql,podgląd,potwierdź';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wykonać $count instrukcji?',
      few: 'Wykonać $count instrukcje?',
      one: 'Wykonać 1 instrukcję?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning => 'Zapisują zmiany w bazie danych.';

  @override
  String get menuFile => 'Plik';

  @override
  String get menuEdit => 'Edycja';

  @override
  String get menuView => 'Widok';

  @override
  String get menuQuery => 'Zapytanie';

  @override
  String get menuWindow => 'Okno';

  @override
  String get settingsCategoryExplorer => 'Drzewo bazy danych';

  @override
  String get settingsExplorerDescription =>
      'Jak drzewo po lewej pokazuje źródła danych i ich zawartość.';

  @override
  String get settingGroupTablesTitle => 'Grupuj tabele według prefiksu';

  @override
  String get settingGroupTablesDescription =>
      'Folder z 30 lub więcej tabelami grupuje te o podobnym początku nazwy, np. members_….';

  @override
  String get settingGroupTablesKeywords => 'prefiks,grupa,folder,drzewo,tabele';

  @override
  String get settingGroupTabsTitle => 'Grupuj karty według źródła danych';

  @override
  String get settingGroupTabsDescription =>
      'Karty każdego źródła danych w kolumnie mają nad sobą jego nazwę.';

  @override
  String get settingGroupTabsKeywords =>
      'grupa,źródło danych,połączenie,karty,kolumna,tytuł';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Tylko dla kart w kolumnie po prawej: ustaw położenie kart na „Po prawej”.';

  @override
  String get settingWindowButtonsTitle => 'Przyciski okna';

  @override
  String get settingWindowButtonsDescription =>
      'Przyciski na pasku tytułu. W kafelkowym menedżerze okien okna rzadko się minimalizuje lub maksymalizuje i może wystarczyć Zamknij.';

  @override
  String get settingWindowButtonsKeywords =>
      'pasek tytułu, minimalizuj, maksymalizuj, zamknij, ukryj, kafelkowy, menedżer okien, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Pasek tytułu tego okna i jego przyciski rysuje pulpit.';
}
