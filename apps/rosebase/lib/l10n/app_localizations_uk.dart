// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Вигляд';

  @override
  String get settingsCategoryTabs => 'Вкладки';

  @override
  String get settingsCategoryDataViews => 'Перегляд даних';

  @override
  String get settingsCategoryEditor => 'Редактор SQL';

  @override
  String get systemDefault => 'Як у системі';

  @override
  String get settingLanguageTitle => 'Мова';

  @override
  String get settingLanguageDescription =>
      'Мова інтерфейсу. «Як у системі» — мова робочого столу.';

  @override
  String get settingLanguageKeywords =>
      'мова, переклад, локалізація, мова інтерфейсу, українська';

  @override
  String get settingThemeTitle => 'Тема';

  @override
  String get settingThemeDescription =>
      'Світлі або темні кольори чи ті, що вибрано в системі.';

  @override
  String get settingThemeKeywords =>
      'колір, темна тема, нічний режим, оформлення, світла тема';

  @override
  String get themeModeSystem => 'Системна';

  @override
  String get themeModeLight => 'Світла';

  @override
  String get themeModeDark => 'Темна';

  @override
  String get settingLightSchemeTitle => 'Світла колірна схема';

  @override
  String get settingLightSchemeDescription =>
      'Кольори інтерфейсу, таблиці даних і редактора SQL у світлій темі.';

  @override
  String get settingDarkSchemeTitle => 'Темна колірна схема';

  @override
  String get settingDarkSchemeDescription =>
      'Кольори інтерфейсу, таблиці даних і редактора SQL у темній темі.';

  @override
  String get settingSchemeKeywords =>
      'колір, палітра, синтаксис, підсвічування, колірна схема';

  @override
  String get settingHighContrastTitle => 'Висока контрастність';

  @override
  String get settingHighContrastDescription =>
      'Підвищує контрастність тексту, ліній і кольорів синтаксису в будь-якій колірній схемі.';

  @override
  String get settingHighContrastKeywords =>
      'контраст, контрастність, доступність, читабельність, колір';

  @override
  String get settingInterfaceFontTitle => 'Шрифт інтерфейсу';

  @override
  String get settingInterfaceFontDescription =>
      'Панелі, вкладки, меню й діалоги. Типово — Inter, вбудований у застосунок.';

  @override
  String get settingFontKeywords => 'шрифт, гарнітура, текст, накреслення';

  @override
  String get settingInterfaceFontSizeTitle => 'Розмір шрифту інтерфейсу';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Панелі, вкладки, меню та діалоги, від $min до $max; у таблиць і редактора SQL свій розмір.';
  }

  @override
  String get settingFontSizeKeywords =>
      'текст, шрифт, кегль, розмір, більше, менше';

  @override
  String get settingInterfaceScaleTitle => 'Масштаб інтерфейсу';

  @override
  String get settingInterfaceScaleDescription => 'Розмір усього інтерфейсу.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'Розмір усього інтерфейсу. $zoomIn і $zoomOut змінюють масштаб, $reset скидає.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'масштаб, збільшення, зум, dpi, більше, менше';

  @override
  String get settingTabPlacementTitle => 'Розташування вкладок';

  @override
  String get settingTabPlacementDescription =>
      'Ряд вкладок над відкритою вкладкою або стовпець праворуч зі змінною шириною.';

  @override
  String get settingTabPlacementKeywords =>
      'положення, розташування, бік, вертикально, горизонтально';

  @override
  String get tabPlacementTop => 'Згори';

  @override
  String get tabPlacementRight => 'Праворуч';

  @override
  String get settingGridFontTitle => 'Шрифт';

  @override
  String get settingGridFontDescription =>
      'Текст у таблиці даних. Типово — JetBrains Mono, вбудований у застосунок.';

  @override
  String get settingGridFontKeywords => 'таблиця, сітка, дані, грід';

  @override
  String get settingGridFontSizeTitle => 'Розмір шрифту';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Текст у таблиці даних, від $min до $max; у редакторі SQL на один пункт більше.';
  }

  @override
  String get settingRowHeightTitle => 'Висота рядка';

  @override
  String get settingRowHeightDescription =>
      'Висота рядка таблиці даних у логічних пікселях; не менша, ніж потрібно шрифту.';

  @override
  String get settingRowHeightKeywords =>
      'рядок, інтервал, щільність, компактно';

  @override
  String get settingPageSizeTitle => 'Розмір сторінки';

  @override
  String get settingPageSizeDescription =>
      'Скільки рядків запит отримує до паузи; вкладка таблиці може мати свій розмір.';

  @override
  String get settingPageSizeKeywords =>
      'ліміт, вибірка, пагінація, сторінки, результати';

  @override
  String get pageSizeAll => 'Усі';

  @override
  String get settingEditorFontTitle => 'Шрифт';

  @override
  String get settingEditorFontDescription =>
      'Редактор SQL і SQL в інших місцях: фільтри, DDL, значення. Типово — JetBrains Mono, вбудований у застосунок.';

  @override
  String get settingEditorFontKeywords =>
      'консоль, код, моноширинний, редактор';

  @override
  String get settingSoftWrapTitle => 'Переносити довгі рядки';

  @override
  String get settingSoftWrapDescription =>
      'Рядок, що не вміщується в SQL-редактор, продовжується нижче; якщо вимкнено, редактор прокручується вбік, а його смуга прокрутки в довгих скриптах залишається точною.';

  @override
  String get settingSoftWrapKeywords =>
      'перенесення, м\'яке перенесення, довгі рядки';

  @override
  String get settingInlineHintsTitle => 'Показувати імена у виразах';

  @override
  String get settingInlineHintsDescription =>
      'Показує в SQL-редакторі перед значенням колонку, до якої воно потрапляє, а перед літералом — параметр, якому його передано.';

  @override
  String get settingInlineHintsKeywords =>
      'підказки, inlay, імена параметрів, імена колонок, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Немає налаштувань за запитом «$query»';
  }

  @override
  String get settingsSearchHint => 'Пошук налаштувань';

  @override
  String get clearSearchTooltip => 'Очистити (Esc)';

  @override
  String get fontSearchHint => 'Пошук шрифтів';

  @override
  String get fontListFailed =>
      'Не вдалося отримати список встановлених шрифтів.';

  @override
  String get fontNoMatch => 'Шрифтів не знайдено.';

  @override
  String get tabSearchHint => 'Пошук вкладок';

  @override
  String get noTabsHint =>
      'Двічі клацніть джерело даних, щоб відкрити консоль, або таблицю, щоб переглянути її дані';

  @override
  String get settingsButtonTooltip => 'Налаштування';

  @override
  String get hideSettingsCategoriesTooltip => 'Сховати категорії';

  @override
  String get showSettingsCategoriesTooltip => 'Показати категорії';

  @override
  String get allTabsTooltip => 'Усі вкладки';

  @override
  String get noMatchingTabs => 'Вкладок не знайдено';

  @override
  String get closeTabTooltip => 'Закрити';

  @override
  String get fileTypeAll => 'Усі файли';

  @override
  String get fileTypeSqlite => 'Бази даних SQLite';

  @override
  String get fileTypeAccess => 'Бази даних Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite потрібна папка цього файлу, а Flatpak не дає Rosebase її відкрити. Дозвольте папку в терміналі й запустіть Rosebase знову: flatpak override --user --filesystem=<папка> dev.rosebase.rosebase';

  @override
  String get cancel => 'Скасувати';

  @override
  String get close => 'Закрити';

  @override
  String get copy => 'Копіювати';

  @override
  String get editorCut => 'Вирізати';

  @override
  String get editorPaste => 'Вставити';

  @override
  String get editorUndo => 'Скасувати';

  @override
  String get editorRedo => 'Повторити';

  @override
  String get save => 'Зберегти';

  @override
  String get search => 'Пошук';

  @override
  String get renameDataSourceTitle => 'Перейменувати джерело даних';

  @override
  String get rename => 'Перейменувати';

  @override
  String get addDataSourceTooltip => 'Додати джерело даних';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Файл $driver…';
  }

  @override
  String get openSqliteFile => 'Відкрити файл бази даних…';

  @override
  String get treeSearchHint => 'Пошук у базі даних';

  @override
  String get treeNoTables => 'Немає таблиць';

  @override
  String get treeTables => 'таблиці';

  @override
  String get treeViews => 'представлення';

  @override
  String get treeRoutines => 'підпрограми';

  @override
  String get treeIndexes => 'індекси';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'унікальний';

  @override
  String get loading => 'Завантаження…';

  @override
  String get chooseSchemasTooltip => 'Вибрати схеми для показу';

  @override
  String get chooseDatabasesTooltip => 'Вибрати бази даних для показу';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown з $all';
  }

  @override
  String get actionOpenConsole => 'Відкрити консоль';

  @override
  String get actionRefresh => 'Оновити';

  @override
  String get actionEdit => 'Змінити…';

  @override
  String get actionRename => 'Перейменувати…';

  @override
  String get actionRemove => 'Вилучити';

  @override
  String get actionOpenData => 'Відкрити дані';

  @override
  String get shownSchemas => 'Показані схеми';

  @override
  String get allSchemas => 'Усі схеми';

  @override
  String get shownDatabases => 'Показані бази даних';

  @override
  String get allDatabases => 'Усі бази даних';

  @override
  String fillIn(String fields) {
    return 'Заповніть: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Підключено · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Не вдалося зберегти пароль у в\'язці ключів: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Змінити джерело $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Нове джерело $driver';
  }

  @override
  String get fieldName => 'Назва';

  @override
  String get fieldHost => 'Хост';

  @override
  String get fieldPort => 'Порт';

  @override
  String get fieldDatabase => 'База даних';

  @override
  String get fieldUser => 'Користувач';

  @override
  String get fieldPassword => 'Пароль';

  @override
  String get fieldDefaultSchema => 'Схема за замовчуванням';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'немає: вказуйте базу даних в імені таблиці';

  @override
  String get passwordUnchangedHint => 'без змін';

  @override
  String get passwordInKeyring =>
      'Пароль зберігається у в\'язці ключів робочого столу.';

  @override
  String get testConnection => 'Перевірити підключення';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Скопійовано перші $size клітинок (усього рядків: $rows): виділення перевищує ліміт копіювання';
  }

  @override
  String copiedCells(String size) {
    return 'Скопійовано клітинок: $size';
  }

  @override
  String get connecting => 'Підключення…';

  @override
  String cannotOpen(String name, String error) {
    return 'Не вдається відкрити $name: $error';
  }

  @override
  String get running => 'Виконання…';

  @override
  String get noResultSet => 'Запит не повернув результату';

  @override
  String runQueryHint(String shortcut) {
    return 'Виконайте запит за допомогою $shortcut';
  }

  @override
  String get noRows => 'Немає рядків';

  @override
  String get noRowsMatchFilter => 'Немає рядків, що відповідають фільтру';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рядка',
      many: 'рядків',
      few: 'рядки',
      one: 'рядок',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рядка',
      many: 'рядків',
      few: 'рядки',
      one: 'рядок',
    );
    return 'Змінено $rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms мс';
  }

  @override
  String get valuePanelTooltip => 'Панель значення (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Параметри вигляду';

  @override
  String get viewTranspose => 'Транспонувати';

  @override
  String errorPosition(int line, int column) {
    return 'рядок $line, стовпець $column';
  }

  @override
  String get error => 'Помилка';

  @override
  String errorAt(String position) {
    return 'Помилка: $position';
  }

  @override
  String cannotCount(String error) {
    return 'Не вдається підрахувати: $error';
  }

  @override
  String get fileTypeDelimited => 'Файли CSV і TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Не вдається прочитати $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'поле в лапках не закрито';

  @override
  String get csvQuoteInUnquotedField => 'лапка всередині поля без лапок';

  @override
  String get csvTextAfterQuotedField => 'текст після поля в лапках';

  @override
  String fileIsEmpty(String path) {
    return '$path порожній';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'У $table немає стовпців: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'У рядку $row полів: $fields, у заголовку: $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рядка',
      many: '$count рядків',
      few: '$count рядки',
      one: '$count рядок',
    );
    return 'Додано $_temp0: застосуйте зміни, щоб записати їх у таблицю';
  }

  @override
  String get submitBeforeSorting =>
      'Застосуйте або скасуйте зміни, щоб відсортувати рядки';

  @override
  String get zeroRows => '0 рядків';

  @override
  String get ofCounting => 'з …';

  @override
  String ofTotal(String total) {
    return 'з $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'з $total+';
  }

  @override
  String get changesNotWritten => 'Зміни не записано';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes хв';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds с';
  }

  @override
  String get firstPage => 'Перша сторінка';

  @override
  String get previousPage => 'Попередня сторінка';

  @override
  String get nextPage => 'Наступна сторінка';

  @override
  String get lastPage => 'Остання сторінка';

  @override
  String get pageSize => 'Розмір сторінки';

  @override
  String get countRows => 'Підрахувати рядки';

  @override
  String get reloadTooltip => 'Перезавантажити';

  @override
  String get autoRefresh => 'Автооновлення';

  @override
  String autoRefreshEvery(String interval) {
    return 'Автооновлення кожні $interval';
  }

  @override
  String get autoRefreshOff => 'Вимк.';

  @override
  String everyInterval(String interval) {
    return 'Кожні $interval';
  }

  @override
  String get stopTooltip => 'Зупинити';

  @override
  String get addRowTooltip => 'Додати рядок';

  @override
  String get deleteRowsTooltip => 'Видалити або відновити вибрані рядки';

  @override
  String get revertTooltip => 'Скасувати зміни';

  @override
  String get previewChangesTooltip => 'Переглянути зміни';

  @override
  String get tablePanelChanges => 'Зміни';

  @override
  String queryConsoleTitle(String table) {
    return '$table: консоль';
  }

  @override
  String get toConsole => 'У консоль';

  @override
  String get toConsoleTooltip => 'Додає запит у кінець консолі таблиці';

  @override
  String get submitTooltip => 'Застосувати';

  @override
  String get transactionAuto => 'Tx: Авто';

  @override
  String get transactionManual => 'Tx: Вручну';

  @override
  String get commit => 'Зафіксувати';

  @override
  String get rollback => 'Відкотити';

  @override
  String get importTooltip => 'Імпортувати рядки з файлу CSV або TSV';

  @override
  String get blockedDefinitionLoading => 'Читання визначення таблиці…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Не вдається прочитати визначення таблиці: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'Таблиця не має первинного ключа і стовпців, за якими можна знайти рядок, тому редагування вимкнено.';

  @override
  String get rowsFoundByValues =>
      'Таблиця не має первинного ключа: рядок шукається за всіма своїми значеннями. Зміна, що зачіпає кілька однакових рядків, відхиляється.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'У результаті немає ключового стовпця $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nзмінено рядків: $changed замість одного, тому нічого не записано. Можливо, рядок змінився після читання: перезавантажте дані й спробуйте знову.';
  }

  @override
  String get refusedNotConnected => 'Немає підключення';

  @override
  String get refusedQueryRunning => 'Виконується запит';

  @override
  String get runStatementTooltip => 'Виконати вираз під курсором';

  @override
  String get runAllTooltip => 'Виконати всі вирази';

  @override
  String get historyTooltip => 'Історія запитів';

  @override
  String get historyEmpty => 'У цьому джерелі даних ще не виконувалися запити';

  @override
  String get historyEmptyTab => 'У цій вкладці ще не виконували запитів';

  @override
  String get nothingMatches => 'Немає збігів';

  @override
  String get insert => 'Вставити';

  @override
  String get valueTitle => 'Значення';

  @override
  String get recordTitle => 'Запис';

  @override
  String get openInValueTab => 'Відкрити у вкладці «Значення»';

  @override
  String get selectCell => 'Виберіть клітинку';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · рядок $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count символу',
      many: '$count символів',
      few: '$count символи',
      one: '$count символ',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'показано перші $count';
  }

  @override
  String get formatJson => 'Форматувати JSON';

  @override
  String get rawValue => 'Без форматування';

  @override
  String cannotSave(String reason) {
    return 'Не вдається зберегти: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Замінити $name?';
  }

  @override
  String get overwriteWarning => 'Файл уже існує. Його вміст буде втрачено.';

  @override
  String get actionReplace => 'Замінити';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рядка',
      many: '$count рядків',
      few: '$count рядки',
      one: '$count рядок',
    );
    return 'Збережено $_temp0 у $path';
  }

  @override
  String get export => 'Експорт';

  @override
  String get exportSqlInserts => 'Вирази SQL INSERT';

  @override
  String get pickerToggleTooltip =>
      'Показати або сховати панель вибору (Alt+Down)';

  @override
  String get pickerNow => 'Зараз';

  @override
  String get pickerToday => 'Сьогодні';

  @override
  String get pickerCloseTooltip =>
      'Закрити панель вибору й ввести значення (Esc)';

  @override
  String get previousMonth => 'Попередній місяць';

  @override
  String get nextMonth => 'Наступний місяць';

  @override
  String get previousYear => 'Попередній рік';

  @override
  String get nextYear => 'Наступний рік';

  @override
  String get earlierYears => 'Раніші роки';

  @override
  String get laterYears => 'Пізніші роки';

  @override
  String get chooseMonth => 'Виберіть місяць';

  @override
  String get chooseYear => 'Виберіть рік';

  @override
  String get settingsTabTitle => 'Налаштування';

  @override
  String get keyringDismissed => 'запит в\'язки ключів було закрито';

  @override
  String get defaultSchemaTag => 'за замовчуванням';

  @override
  String get monospaceTag => 'моно';

  @override
  String get settingsCategoryKeymap => 'Сполучення клавіш';

  @override
  String get keymapKeywords =>
      'гарячі клавіші, сполучення клавіш, шорткат, клавіатура, прив’язка';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Виконайте запит кнопкою ▶';

  @override
  String get noShortcut => 'Немає сполучення';

  @override
  String get addShortcutTooltip => 'Додати сполучення';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Видалити $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Повернути типові сполучення';

  @override
  String get pressShortcut => 'Натисніть сполучення…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut треба натискати з $control, $alt або $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut вже призначено на «$command».';
  }

  @override
  String get reassignShortcut => 'Перепризначити';

  @override
  String get findByShortcutTooltip => 'Знайти дію за сполученням клавіш';

  @override
  String shortcutNotBound(String shortcut) {
    return 'На $shortcut нічого не призначено';
  }

  @override
  String get commandOpenFileTitle => 'Відкрити файл';

  @override
  String get commandOpenFileDescription =>
      'Запитує файл бази даних, щоб додати його як джерело даних, або SQL-файл, щоб редагувати його в консолі.';

  @override
  String get commandGlobalSearchTitle => 'Шукати всюди';

  @override
  String get commandGlobalSearchDescription =>
      'Знаходить джерела даних, уже прочитані таблиці й стовпці, відкриті вкладки та налаштування.';

  @override
  String get commandNewConsoleTitle => 'Нова консоль';

  @override
  String get commandNewConsoleDescription =>
      'Відкриває консоль для джерела даних поточної вкладки.';

  @override
  String get commandSaveFileTitle => 'Зберегти';

  @override
  String get commandSaveFileDescription =>
      'Зберігає текст консолі в її SQL-файл або питає, куди зберегти.';

  @override
  String get commandSaveFileAsTitle => 'Зберегти як';

  @override
  String get commandSaveFileAsDescription =>
      'Зберігає текст консолі в новий SQL-файл, який консоль далі редагує.';

  @override
  String get fileTypeSql => 'SQL-файли';

  @override
  String get unsavedChanges => 'Незбережені зміни';

  @override
  String get closeUnsavedTitle => 'Закрити без збереження?';

  @override
  String get closeUnsavedWarning =>
      'Незбережені зміни цих файлів буде втрачено:';

  @override
  String get sqlFileNeedsSource =>
      'Спершу додайте джерело даних: SQL-файл відкривається в консолі на ньому.';

  @override
  String get dropFilesHint =>
      'Перетягніть SQL-файл або файл бази даних, щоб відкрити його';

  @override
  String get commandCloseTabTitle => 'Закрити вкладку';

  @override
  String get commandCloseTabDescription => 'Закриває поточну вкладку.';

  @override
  String get commandNextTabTitle => 'Наступна вкладка';

  @override
  String get commandNextTabDescription => 'Переходить на наступну вкладку.';

  @override
  String get commandPreviousTabTitle => 'Попередня вкладка';

  @override
  String get commandPreviousTabDescription =>
      'Переходить на попередню вкладку.';

  @override
  String get commandRunQueryTitle => 'Виконати';

  @override
  String get commandRunQueryDescription =>
      'Виконує вираз під курсором. У вкладці таблиці застосовує зміни або перезавантажує рядки.';

  @override
  String get commandRunScriptTitle => 'Виконати всі';

  @override
  String get commandRunScriptDescription => 'Виконує всі вирази в консолі.';

  @override
  String get commandStopQueryTitle => 'Зупинити';

  @override
  String get commandStopQueryDescription => 'Зупиняє запит, що виконується.';

  @override
  String get commandOpenHistoryTitle => 'Історія запитів';

  @override
  String get commandOpenHistoryDescription =>
      'Показує запити, виконані в консолі.';

  @override
  String get commandRefreshSchemaTitle => 'Оновити дерево бази даних';

  @override
  String get commandRefreshSchemaDescription =>
      'Перезавантажує дерево джерела даних поточної вкладки.';

  @override
  String get commandToggleSoftWrapTitle => 'Перемкнути перенесення рядків';

  @override
  String get commandToggleSoftWrapDescription =>
      'Переносить довгі рядки SQL-редактора або прокручує його вбік.';

  @override
  String get commandFormatSqlTitle => 'Форматувати SQL';

  @override
  String get commandFormatSqlDescription =>
      'Розкладає виділення або весь текст консолі для читання: речення з нового рядка, елементи списків по одному на рядок.';

  @override
  String get commandCompactSqlTitle => 'Стиснути SQL';

  @override
  String get commandCompactSqlDescription =>
      'Ставить кожен вираз виділення або всього тексту консолі в один рядок.';

  @override
  String get commandExplainPlanTitle => 'План виконання';

  @override
  String get commandExplainPlanDescription =>
      'Показує, як база даних виконала б виділення або вираз біля каретки.';

  @override
  String get consoleNoDatabaseWarning =>
      'Імена таблиць без схеми не знайдуться';

  @override
  String get runThisStatement => 'Виконати цей вираз';

  @override
  String editorLineColumn(int line, int column) {
    return 'Рядок $line, кол $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Вираз $index з $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Налаштування';

  @override
  String get commandOpenSettingsDescription => 'Відкриває налаштування.';

  @override
  String get commandNextBlockTitle => 'Наступний блок';

  @override
  String get commandNextBlockDescription =>
      'Передає клавіатуру наступній частині вікна: дереву баз даних, вкладкам, панелі інструментів, редактору, таблиці.';

  @override
  String get commandPreviousBlockTitle => 'Попередній блок';

  @override
  String get commandPreviousBlockDescription =>
      'Передає клавіатуру попередній частині вікна.';

  @override
  String get commandGoToExplorerTitle => 'Перейти до дерева баз даних';

  @override
  String get commandGoToExplorerDescription =>
      'Передає клавіатуру дереву баз даних і показує його, якщо воно сховане.';

  @override
  String get commandGoToTabsTitle => 'Перейти до вкладок';

  @override
  String get commandGoToTabsDescription =>
      'Передає клавіатуру списку вкладок: стрілки перемикають вкладки, введення тексту шукає їх, Enter переходить усередину вкладки.';

  @override
  String get commandGoToToolbarTitle => 'Перейти до панелі інструментів';

  @override
  String get commandGoToToolbarDescription =>
      'Передає клавіатуру першій кнопці над вмістом вкладки; Tab переходить до наступних кнопок.';

  @override
  String get commandGoToEditorTitle => 'Перейти до редактора';

  @override
  String get commandGoToEditorDescription =>
      'Передає клавіатуру SQL-редактору консолі або фільтру таблиці.';

  @override
  String get commandGoToGridTitle => 'Перейти до таблиці';

  @override
  String get commandGoToGridDescription => 'Передає клавіатуру таблиці рядків.';

  @override
  String get commandZoomInTitle => 'Збільшити';

  @override
  String get commandZoomInDescription => 'Збільшує весь інтерфейс.';

  @override
  String get commandZoomOutTitle => 'Зменшити';

  @override
  String get commandZoomOutDescription => 'Зменшує весь інтерфейс.';

  @override
  String get commandZoomResetTitle => 'Скинути масштаб';

  @override
  String get commandZoomResetDescription =>
      'Показує інтерфейс у масштабі 100%.';

  @override
  String get commandShowContextMenuTitle => 'Відкрити контекстне меню';

  @override
  String get commandShowContextMenuDescription =>
      'Відкриває меню вибраного елемента, як клацання по ньому правою кнопкою.';

  @override
  String get commandAddRowTitle => 'Додати рядок';

  @override
  String get commandAddRowDescription =>
      'Додає рядок до таблиці, що редагується.';

  @override
  String get commandDeleteRowsTitle => 'Видалити рядки';

  @override
  String get commandDeleteRowsDescription =>
      'Позначає вибрані рядки для видалення або відновлює їх.';

  @override
  String get commandSetNullTitle => 'Встановити NULL';

  @override
  String get commandSetNullDescription => 'Записує NULL у вибрані клітинки.';

  @override
  String get commandRevertChangesTitle => 'Скасувати зміни';

  @override
  String get commandRevertChangesDescription =>
      'Відкидає незбережені зміни таблиці.';

  @override
  String get commandSelectAllCellsTitle => 'Виділити всі клітинки';

  @override
  String get commandSelectAllCellsDescription =>
      'Виділяє всі рядки й стовпці таблиці.';

  @override
  String get commandCopyCellsTitle => 'Копіювати клітинки';

  @override
  String get commandCopyCellsDescription =>
      'Копіює виділені клітинки, розділяючи їх табуляцією.';

  @override
  String get commandEditCellTitle => 'Редагувати клітинку';

  @override
  String get commandEditCellDescription =>
      'Відкриває редактор у поточній клітинці.';

  @override
  String get cellMenuCopyAs => 'Копіювати як';

  @override
  String get cellMenuFilter => 'Фільтрувати за значенням';

  @override
  String get cellMenuRevertValues => 'Повернути значення';

  @override
  String get cellMenuShowValue => 'Показати значення';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Дублювати $count рядка',
      many: 'Дублювати $count рядків',
      few: 'Дублювати $count рядки',
      one: 'Дублювати $count рядок',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Видалити $count рядка',
      many: 'Видалити $count рядків',
      few: 'Видалити $count рядки',
      one: 'Видалити $count рядок',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Відновити $count рядка',
      many: 'Відновити $count рядків',
      few: 'Відновити $count рядки',
      one: 'Відновити $count рядок',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Перейти до стовпця';

  @override
  String get columnListSearchHint => 'Пошук стовпців';

  @override
  String get columnListPrimaryKey => 'первинний ключ';

  @override
  String get globalSearchHint =>
      'Джерела даних, таблиці, стовпці, вкладки, налаштування';

  @override
  String get globalSearchPrompt =>
      'Почніть вводити для пошуку. Tab змінює категорію.';

  @override
  String get nothingFound => 'Нічого не знайдено';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Не переглянуто: $sources. Їхні таблиці й стовпці знаходяться, коли схеми прочитано, наприклад після відкриття в дереві баз даних.';
  }

  @override
  String get searchCategoryAll => 'Усе';

  @override
  String get searchCategoryDataSources => 'Джерела даних';

  @override
  String get searchCategoryTables => 'Таблиці';

  @override
  String get searchCategoryColumns => 'Стовпці';

  @override
  String get searchCategoryTabs => 'Відкриті вкладки';

  @override
  String get searchCategorySettings => 'Налаштування';

  @override
  String get consoleOutputTab => 'Вивід бази даних';

  @override
  String get consoleHistoryTab => 'Історія';

  @override
  String get historyRunAgain => 'Виконати знову';

  @override
  String get consoleMessagesTab => 'Повідомлення';

  @override
  String get consoleOutputTitle => 'Вивід';

  @override
  String get consoleMaximizeOutput => 'Розгорнути вивід';

  @override
  String get consoleRestoreOutput => 'Повернути вивід';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count виразу',
      many: '$count виразів',
      few: '$count вирази',
      one: '$count вираз',
    );
    return '$_temp0 · $ms мс';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count помилки',
      many: '$count помилок',
      few: '$count помилки',
      one: '$count помилка',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рядка',
      many: 'рядків',
      few: 'рядки',
      one: 'рядок',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рядка',
      many: 'рядків',
      few: 'рядки',
      one: 'рядок',
    );
    return 'перші $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'помилка';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'рядка змінено',
      many: 'рядків змінено',
      few: 'рядки змінено',
      one: 'рядок змінено',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Помилка';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Помилка $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Вираз $index, рядок $line.';
  }

  @override
  String get consoleErrorBefore => 'Вирази до нього виконано.';

  @override
  String consoleGoToLine(int line) {
    return 'Перейти до рядка $line';
  }

  @override
  String get consoleCopyError => 'Копіювати помилку';

  @override
  String get consoleNoMessages => 'Повідомлень поки немає';

  @override
  String get consoleHintRun => 'виконати вираз біля каретки';

  @override
  String get consoleHintRunAll => 'виконати весь скрипт';

  @override
  String get consoleHintExplain => 'показати його план';

  @override
  String get consoleHintGutterRuns => 'у полі номерів виконує один вираз';

  @override
  String get commandToggleOutputTitle => 'Показати або сховати вивід';

  @override
  String get commandToggleOutputDescription =>
      'Ховає вивід під редактором консолі або показує його знову.';

  @override
  String get consoleCutNote =>
      'Після нього виконувалися інші вирази, тому отримано лише першу сторінку рядків: виконайте його окремо, щоб отримати решту.';

  @override
  String get consoleHideResults => 'Згорнути результати';

  @override
  String get consoleShowResults => 'Розгорнути результати';

  @override
  String get historyScopeTab => 'Ця вкладка';

  @override
  String get historyScopeDataSource => 'Усе джерело даних';

  @override
  String get historyScopeTooltip => 'Які запити показувати';

  @override
  String get columnMenuCopyName => 'Копіювати назву колонки';

  @override
  String get columnMenuPin => 'Закріпити колонку';

  @override
  String get columnMenuUnpin => 'Відкріпити колонку';

  @override
  String get columnMenuPinUpTo => 'Закріпити колонки до цієї';

  @override
  String get columnMenuUnpinAll => 'Відкріпити всі колонки';

  @override
  String get columnMenuHide => 'Сховати колонку';

  @override
  String get columnMenuHideOthers => 'Сховати інші колонки';

  @override
  String get columnMenuShowAll => 'Показати всі колонки';

  @override
  String get columnMenuFitToWindow => 'Вписати колонки у вікно';

  @override
  String get columnMenuResetWidths => 'Скинути ширину колонок';

  @override
  String get columnMenuSortAscending => 'ORDER BY за зростанням';

  @override
  String get columnMenuSortDescending => 'ORDER BY за спаданням';

  @override
  String get tabMenuClose => 'Закрити';

  @override
  String get tabMenuCloseOthers => 'Закрити інші вкладки';

  @override
  String get tabMenuCloseAll => 'Закрити всі вкладки';

  @override
  String get tabMenuCloseBelow => 'Закрити вкладки нижче';

  @override
  String get tabMenuCloseRight => 'Закрити вкладки праворуч';

  @override
  String get tabMenuCopyReference => 'Копіювати посилання';

  @override
  String get tabMenuPin => 'Закріпити вкладку';

  @override
  String get tabMenuUnpin => 'Відкріпити вкладку';

  @override
  String get tabMenuReopenClosed => 'Відкрити закриту вкладку';

  @override
  String get tabMenuExport => 'Експортувати дані у файл';

  @override
  String get unpinTabTooltip => 'Відкріпити';

  @override
  String get commandReopenClosedTabTitle => 'Відкрити закриту вкладку';

  @override
  String get commandReopenClosedTabDescription =>
      'Знову відкриває останню закриту вкладку.';

  @override
  String get tabMenuUnpinAll => 'Відкріпити всі вкладки';

  @override
  String get actionModifyTable => 'Змінити таблицю…';

  @override
  String get actionModifyColumn => 'Змінити стовпець…';

  @override
  String get actionModifyIndex => 'Змінити індекс…';

  @override
  String get actionNew => 'Створити';

  @override
  String get actionDrop => 'Видалити…';

  @override
  String get actionCopyName => 'Копіювати назву';

  @override
  String get copyQualifiedName => 'Повна назва';

  @override
  String get actionTruncate => 'Очистити…';

  @override
  String dropTableTitle(String name) {
    return 'Видалити таблицю $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Видалити подання $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Видалити всі рядки з $name?';
  }

  @override
  String get dropTableWarning =>
      'Таблицю буде видалено з усіма рядками, а її вкладки закрито. Скасувати це неможливо.';

  @override
  String get dropViewWarning =>
      'Подання буде видалено, а його вкладки закрито. Скасувати це неможливо.';

  @override
  String get truncateWarning =>
      'Таблиця залишиться, усі її рядки буде видалено. Скасувати це неможливо.';

  @override
  String get dropCascade =>
      'CASCADE: видалити й усе, що від неї залежить, наприклад подання та зовнішні ключі';

  @override
  String get truncateCascade =>
      'CASCADE: видалити й усі рядки таблиць, які на неї посилаються';

  @override
  String get dropConfirm => 'Видалити';

  @override
  String get truncateConfirm => 'Очистити';

  @override
  String removeSourceTitle(String name) {
    return 'Прибрати $name?';
  }

  @override
  String get removeSourceWarning =>
      'Джерело даних буде прибрано зі списку разом із налаштуваннями підключення та збереженим паролем. Сама база даних не зміниться.';

  @override
  String get consoleSourceTooltip =>
      'Джерело даних, на якому виконуються запити';

  @override
  String get consoleWhereTooltip => 'Де виконуються запити';

  @override
  String get consoleDatabaseTooltip =>
      'База даних, у якій виконуються запити; USE у запиті змінює її';

  @override
  String get consoleSchemaTooltip =>
      'Схема, у якій виконуються запити; SET search_path у запиті змінює її';

  @override
  String get consoleNoDatabase => 'Без бази даних';

  @override
  String structureTabTitle(String name) {
    return 'Зміна $name';
  }

  @override
  String get structureFolderColumns => 'стовпці';

  @override
  String get structureFolderKeys => 'ключі';

  @override
  String get structureFolderForeignKeys => 'зовнішні ключі';

  @override
  String get structureFolderIndexes => 'індекси';

  @override
  String get structureFolderChecks => 'перевірки';

  @override
  String get structureFolderTriggers => 'тригери';

  @override
  String get structureKindColumn => 'Стовпець';

  @override
  String get structureKindKey => 'Ключ';

  @override
  String get structureKindForeignKey => 'Зовнішній ключ';

  @override
  String get structureKindIndex => 'Індекс';

  @override
  String get structureKindCheck => 'Перевірка';

  @override
  String get structureKindTrigger => 'Тригер';

  @override
  String get structureAdd => 'Додати';

  @override
  String get structureRemove => 'Вилучити';

  @override
  String get structureDuplicate => 'Дублювати';

  @override
  String get structureMoveUp => 'Перемістити вгору';

  @override
  String get structureMoveDown => 'Перемістити вниз';

  @override
  String get structureUnnamed => 'без назви';

  @override
  String get structureAutoIncrementTag => 'автоінкремент';

  @override
  String get structureName => 'Назва';

  @override
  String get structureComment => 'Коментар';

  @override
  String get structureEngine => 'Рушій';

  @override
  String get structureCollation => 'Порівняння';

  @override
  String get structureNextAutoIncrement => 'Наступний автоінкремент';

  @override
  String get structureOptions => 'Параметри';

  @override
  String get structureDataType => 'Тип даних';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Автоінкремент';

  @override
  String get structureColumnKind => 'Вид стовпця';

  @override
  String get structureColumnKindNormal => 'Звичайний';

  @override
  String get structureColumnKindVirtual => 'Обчислюваний, віртуальний';

  @override
  String get structureColumnKindStored => 'Обчислюваний, збережений';

  @override
  String get structureDefault => 'Значення за замовчуванням';

  @override
  String get structureExpression => 'Вираз';

  @override
  String get structureHidden => 'Прихований';

  @override
  String get structureOnUpdate => 'Під час оновлення';

  @override
  String get structureColumns => 'Стовпці';

  @override
  String get structurePrimaryKey => 'Первинний ключ';

  @override
  String get structureUnique => 'Унікальний';

  @override
  String get structureTargetTable => 'Цільова таблиця';

  @override
  String get structureTargetColumns => 'Цільові стовпці';

  @override
  String get structureOnDelete => 'Під час видалення';

  @override
  String get structureCondition => 'Умова';

  @override
  String get structureTiming => 'Момент';

  @override
  String get structureEvents => 'Події';

  @override
  String get structureForEachRow => 'Для кожного рядка';

  @override
  String get structureBody => 'Тіло';

  @override
  String get structureAddColumnTo => 'Додати стовпець';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Прибрати $column';
  }

  @override
  String get structurePreview => 'Попередній перегляд';

  @override
  String get structureNoChanges => 'Немає змін';

  @override
  String get structureExecute => 'Виконати';

  @override
  String get structureOpenInConsole => 'Відкрити в консолі';

  @override
  String get structureReset => 'Скинути';

  @override
  String structureConnectFailed(String error) {
    return 'Не вдалося під\'єднатися: $error';
  }

  @override
  String get hintRequired => 'обовʼязково';

  @override
  String get hintNone => 'немає';

  @override
  String get hintDatabaseDefault => 'типово для бази';

  @override
  String get hintNamedByDatabase => 'імʼя дасть база даних';

  @override
  String get hintNoDefault => 'немає типового значення';

  @override
  String get hintNoPassword => 'без пароля';

  @override
  String get hintEmptyString => 'порожній рядок';

  @override
  String get structureSearchHint => 'Пошук у структурі';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Рядків: $rows, стовпців: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Рядок $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Конфіденційність';

  @override
  String get settingPrivacyPolicyTitle => 'Політика конфіденційності';

  @override
  String get settingPrivacyPolicyDescription =>
      'Що Rosebase зберігає на цьому комп\'ютері і що надсилає мережею. Політика англійською.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'конфіденційність, приватність, політика, дані, персональні дані, телеметрія, стеження, статистика, логи, паролі, мережа';

  @override
  String get readPrivacyPolicy => 'Прочитати';

  @override
  String get privacyPolicyUnreadable =>
      'Не вдалося прочитати політику з файлів застосунку.';

  @override
  String cannotOpenLink(String url) {
    return 'Робочий стіл не зміг відкрити $url.';
  }

  @override
  String get settingsCategoryAbout => 'Про програму';

  @override
  String get settingVersionTitle => 'Версія';

  @override
  String get settingVersionDescription =>
      'Запущена версія Rosebase. Скопіюйте її разом із версією системи для повідомлення про проблему.';

  @override
  String get settingVersionKeywords => 'версія, збірка, реліз, про програму';

  @override
  String updateButton(String version) {
    return 'Оновити до $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'У вас версія $version.';
  }

  @override
  String get updateDownload => 'Завантажити';

  @override
  String get updateReleasePage => 'Сторінка релізу';

  @override
  String get updateHowToAppImage =>
      'Завантажте новий AppImage і запускайте його замість цього.';

  @override
  String updateHowToDeb(String file) {
    return 'Завантажте пакет і встановіть його поверх цього: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Завантажте пакет і встановіть його поверх цього: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase встановлено з Nix flake: оновіть його input (`nix flake update`) і перезберіть.';

  @override
  String get updateHowToArchive =>
      'Завантажте архів і розпакуйте його замість цього.';

  @override
  String get updateHowToMac =>
      'Завантажте образ диска й перетягніть Rosebase у «Програми», замінивши цей.';

  @override
  String get updateHowToWindows =>
      'Завантажте інсталятор і запустіть його: він замінить цю версію.';

  @override
  String get settingUpdatesTitle => 'Оновлення';

  @override
  String get settingUpdatesDescription =>
      'Rosebase питає GitHub про нові релізи під час запуску й раз на день і показує новішу версію в шапці. Альфу чи бету пропонують лише тим, хто нею користується.';

  @override
  String get settingUpdatesKeywords =>
      'оновлення, нова версія, реліз, перевірити, завантажити';

  @override
  String get updateUpToDate => 'Це остання версія.';

  @override
  String get updateCheckFailed =>
      'Не вдалося зв’язатися з GitHub, щоб перевірити оновлення.';

  @override
  String get updateChecking => 'Перевірка оновлень…';

  @override
  String get checkForUpdatesNow => 'Перевірити зараз';

  @override
  String get settingsCategoryBackup => 'Резервна копія';

  @override
  String get settingSettingsFileTitle => 'Файл налаштувань';

  @override
  String get settingSettingsFileDescription =>
      'Зберігає налаштування й сполучення клавіш у файл або бере їх із файлу, наприклад збереженого на іншому комп\'ютері. Джерел даних, паролів, історії запитів і відкритих вкладок у ньому немає.';

  @override
  String get settingSettingsFileKeywords =>
      'експорт, імпорт, перенесення, перенести, копіювати, резервна копія, файл, сполучення клавіш';

  @override
  String get settingsExport => 'Експорт…';

  @override
  String get settingsImport => 'Імпорт…';

  @override
  String get settingsRestore => 'Скасувати імпорт';

  @override
  String get settingsRestored => 'Налаштування до імпорту повернуто.';

  @override
  String get settingsFileType => 'Налаштування Rosebase';

  @override
  String settingsExported(String path) {
    return 'Налаштування збережено в $path';
  }

  @override
  String get settingsNotSettingsFile => 'це не файл налаштувань Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'у ньому налаштування $app';
  }

  @override
  String settingsNewer(String version) {
    return 'його збережено в Rosebase $version, новішій версії: оновіть Rosebase, щоб імпортувати його';
  }

  @override
  String get settingsSame => 'У файлі ті самі налаштування, що у вас зараз.';

  @override
  String get settingsImportTitle => 'Імпортувати налаштування?';

  @override
  String get settingsImportWarning =>
      'Поточні налаштування зберігаються до наступного імпорту: «Скасувати імпорт» поверне їх.';

  @override
  String get settingsImportConfirm => 'Імпортувати';

  @override
  String get settingsImportChanges => 'Зміняться ці налаштування:';

  @override
  String get settingsImported => 'Налаштування імпортовано.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Зберігає файл налаштувань у секретний gist вашого облікового запису GitHub і відновлює його звідти, наприклад на іншому комп\'ютері. Секретний gist не видно в списках і пошуку, але його може прочитати будь-хто, хто має посилання; джерел даних і паролів у ньому немає.';

  @override
  String get settingGistKeywords =>
      'github, gist, резервна копія, хмара, синхронізація, відновити, увійти';

  @override
  String get gistSignIn => 'Увійти в GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Вхід у GitHub виконано як $login';
  }

  @override
  String get gistSave => 'Зберегти в gist';

  @override
  String get gistRestore => 'Відновити з gist…';

  @override
  String get gistSignOut => 'Вийти';

  @override
  String get gistSaved => 'Налаштування збережено у ваш секретний gist.';

  @override
  String get gistEmpty =>
      'У цьому обліковому записі GitHub ще немає gist із налаштуваннями: спершу збережіть у нього.';

  @override
  String gistNotRead(String reason) {
    return 'Не вдається прочитати gist: $reason';
  }

  @override
  String get gistFailed =>
      'Не вдалося зв\'язатися з GitHub. Спробуйте пізніше.';

  @override
  String get gistSignInAgain =>
      'GitHub більше не приймає цей вхід: увійдіть знову.';

  @override
  String get gistSignedOut =>
      'Вихід із GitHub виконано. Gist лишається у вашому обліковому записі.';

  @override
  String get gitHubSignInTitle => 'Вхід у GitHub';

  @override
  String get gitHubSignInSteps =>
      'Відкрийте GitHub і введіть там цей код. Rosebase просить лише читання й запис ваших gist.';

  @override
  String get gitHubCopyCode => 'Скопіювати код';

  @override
  String get gitHubOpen => 'Відкрити GitHub';

  @override
  String get gitHubConnecting => 'Запитуємо код у GitHub…';

  @override
  String get gitHubWaiting => 'Чекаємо, поки код введуть на GitHub…';

  @override
  String get gitHubDenied => 'Вхід відхилено на GitHub.';

  @override
  String get gitHubExpired =>
      'Код сплив, перш ніж його ввели: скасуйте й увійдіть знову.';

  @override
  String get updateInstall => 'Встановити й перезапустити';

  @override
  String get updateHowToSelf =>
      'Rosebase завантажує нову версію, перевіряє, що це файл релізу, ставить його на місце цієї версії й перезапускається.';

  @override
  String get updateDownloading => 'Завантажується нова версія…';

  @override
  String get updateRestarting => 'Перезапуск…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase завантажує нову версію в теку «Завантаження», перевіряє, що це файл релізу, і дає команду, яка її встановлює.';

  @override
  String get updateDownloaded =>
      'Нову версію завантажено й перевірено. Встановіть її цією командою в терміналі, потім перезапустіть Rosebase:';

  @override
  String get updateCommandCopied => 'Скопійовано';

  @override
  String get updateDownloadInBrowser => 'Завантажити в браузері';

  @override
  String get updateFailedUnsaved =>
      'Rosebase не може зберегти нову версію в теку «Завантаження». Завантажте її в браузері.';

  @override
  String get updateFailedNetwork =>
      'Не вдалося завантажити нову версію. Спробуйте ще раз або завантажте її самостійно.';

  @override
  String get updateFailedRejected =>
      'Завантажений файл не збігається з підписом релізу, тому його не встановлено. Завантажте нову версію зі сторінки релізу.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase не може записувати в теку, де його встановлено. Завантажте нову версію самостійно.';

  @override
  String get updateFailedInstall =>
      'Не вдалося встановити нову версію. Завантажте її самостійно.';

  @override
  String get updateFailedRestart =>
      'Нову версію встановлено: запустіть Rosebase знову, щоб нею користуватися.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, збірка $build';
  }

  @override
  String get copyVersionTooltip => 'Скопіювати версію і систему';

  @override
  String get versionCopied => 'Версію і систему скопійовано';

  @override
  String get settingChangelogTitle => 'Список змін';

  @override
  String get settingChangelogDescription =>
      'Що змінювалося в кожному релізі, на GitHub.';

  @override
  String get settingChangelogKeywords =>
      'список змін, зміни, нотатки до випуску, що нового, історія, changelog';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription =>
      'Повідомити про проблему або запропонувати функцію на GitHub.';

  @override
  String get settingIssuesKeywords =>
      'issues, баг, помилка, проблема, повідомити, відгук, пропозиція, підтримка';

  @override
  String get settingLicencesTitle => 'Ліцензії';

  @override
  String get settingLicencesDescription =>
      'Rosebase — відкрите ПЗ за ліцензією MIT, зібране з пакетів з відкритим кодом, кожен з яких має власну ліцензію.';

  @override
  String get settingLicencesKeywords =>
      'ліцензія, відкритий код, open source, MIT, авторське право, правова інформація, сторонні';

  @override
  String get showLicences => 'Показати';

  @override
  String get openLinkButton => 'Відкрити';

  @override
  String get settingReportProblemTitle => 'Повідомити про проблему';

  @override
  String get settingReportProblemDescription =>
      'Відкриває звіт про помилку на GitHub із заповненими версією і системою. Лог потрапляє до нього, лише якщо ви додасте його, побачивши.';

  @override
  String get settingReportProblemKeywords =>
      'повідомити, проблема, помилка, баг, збій, лог, журнал, відгук, issue';

  @override
  String get reportProblemButton => 'Повідомити…';

  @override
  String get reportProblemIntro =>
      'Відкриває форму звіту про помилку на GitHub з тим, що нижче. Браузер надсилає це на GitHub під час відкриття сторінки; звіт публікується, лише коли ви надішлете його там, і issues публічні.';

  @override
  String get reportVersionLabel => 'Версія';

  @override
  String get reportSystemLabel => 'Система';

  @override
  String get reportAddLog => 'Додати лог як показано';

  @override
  String reportLogFits(int shown, int total) {
    return 'До звіту вміщуються останні $shown з $total рядків логу. Щоб надіслати все, додайте файли з теки логу.';
  }

  @override
  String get openLogFolder => 'Відкрити теку логу';

  @override
  String get openOnGitHub => 'Відкрити на GitHub';

  @override
  String get logUnreadable => 'Не вдалося прочитати лог.';

  @override
  String get logEmpty => 'Лог порожній.';

  @override
  String get sshTunnel => 'Підключатися через SSH-тунель';

  @override
  String get sshTunnelHint =>
      'Хост і порт вище — такі, якими їх бачить SSH-сервер.';

  @override
  String get fieldSshHost => 'SSH-хост';

  @override
  String get fieldSshPort => 'SSH-порт';

  @override
  String get fieldSshUser => 'SSH-користувач';

  @override
  String get fieldSshAuth => 'Вхід';

  @override
  String get sshAuthPassword => 'Пароль';

  @override
  String get sshAuthKey => 'Файл ключа';

  @override
  String get sshAuthAgent => 'SSH-агент';

  @override
  String get fieldKeyFile => 'Файл ключа';

  @override
  String get chooseKeyFile => 'Вибрати файл ключа';

  @override
  String get fieldSshPassword => 'SSH-пароль';

  @override
  String get fieldPassphrase => 'Пароль ключа';

  @override
  String get hintNoPassphrase => 'без пароля';

  @override
  String get sshAgentNote => 'Вхід виконується ключами запущеного SSH-агента.';

  @override
  String get secretsInKeyring =>
      'Паролі та пароль ключа зберігаються у в’язці ключів робочого столу.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full не може перевірити сертифікат через SSH-тунель: виберіть require.';

  @override
  String trustedHostKey(String key) {
    return 'Довірений ключ хоста: $key';
  }

  @override
  String get forgetHostKey => 'Забути';

  @override
  String hostKeyTitle(String server) {
    return 'Довіряти SSH-серверу $server?';
  }

  @override
  String get hostKeyWarning =>
      'Його ключ хоста ще невідомий. Порівняйте відбиток нижче з тим, що дасть адміністратор сервера: якщо вони різняться, між вами та сервером може хтось стояти.';

  @override
  String get hostKeyTrust => 'Довіряти й підключитися';

  @override
  String connectionLostNotice(String reason) {
    return 'З’єднання втрачено ($reason). Наступний запит підключиться знову; те, що було в сесії, наприклад відкрита транзакція або вибрана схема, зникло.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'З’єднання втрачено до фіксації змін ($reason), тому сервер їх відкотив: нічого не записано. Зміни лишилися тут; «Застосувати» підключиться знову.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'З’єднання втрачено під час фіксації змін ($reason): невідомо, записані вони чи ні. Перечитайте рядки, перш ніж надсилати знову: інакше зміни можуть записатися двічі.';
  }

  @override
  String lostTransaction(String reason) {
    return 'З’єднання втрачено ($reason), і сервер відкотив відкриту транзакцію: зміни, надіслані в неї, не потрапили до бази. Зміни, які ще видно, теж не записані; «Застосувати» підключиться знову й почне нову транзакцію.';
  }

  @override
  String get changesMayBeWritten => 'Зміни могли записатися';

  @override
  String get transactionRolledBack => 'Транзакцію відкочено';

  @override
  String structureLostUnchanged(String reason) {
    return 'З’єднання втрачено до фіксації змін ($reason): таблиця не змінилася. Виконати підключиться знову.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'З’єднання втрачено під час фіксації змін ($reason): невідомо, застосовані вони чи ні. Таблицю прочитано знову; порівняйте її з тим, що задумували.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'після $applied операторів, що спрацювали',
      one: 'після 1 оператора, що спрацював',
      zero: 'до того, як спрацював хоч один оператор',
    );
    return 'З’єднання втрачено ($reason) $_temp0; таблицю прочитано знову. Цей оператор міг застосуватися, а міг і ні:';
  }

  @override
  String get structureNotRun => 'Ці не виконувалися:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver фіксує кожен оператор: попередні спрацювали, і таблицю прочитано знову.';
  }

  @override
  String get readOnlySource => 'Лише читання';

  @override
  String get readOnlySourceHint =>
      'База відхиляє зміни, щоб нічого не змінилося випадково. Консоль може вимкнути це через SQL; завадять лише права користувача.';

  @override
  String get readOnlySourceTooltip => 'Лише читання: база відхиляє зміни';

  @override
  String get readOnlyDetail => 'лише читання';

  @override
  String get readOnlySourceBlocked =>
      'Джерело даних лише для читання: його рядки тут не можна змінювати чи імпортувати.';

  @override
  String get readOnlyStructure =>
      'Джерело даних лише для читання: зміни можна підготувати й відкрити в консолі, але не виконати тут.';

  @override
  String get actionMakeReadOnly => 'Зробити лише для читання';

  @override
  String get actionAllowChanges => 'Дозволити зміни';

  @override
  String get actionColour => 'Колір';

  @override
  String get colourNone => 'Немає';

  @override
  String get colourRed => 'Червоний';

  @override
  String get colourOrange => 'Помаранчевий';

  @override
  String get colourYellow => 'Жовтий';

  @override
  String get colourGreen => 'Зелений';

  @override
  String get colourTeal => 'Бірюзовий';

  @override
  String get colourBlue => 'Синій';

  @override
  String get colourPurple => 'Фіолетовий';

  @override
  String get colourPink => 'Рожевий';

  @override
  String get colourGrey => 'Сірий';

  @override
  String dropSchemaTitle(String name) {
    return 'Видалити схему $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Видалити базу даних $name?';
  }

  @override
  String get dropSchemaWarning =>
      'Схему буде видалено на сервері, а вкладки її таблиць закрито. Скасувати це неможливо.';

  @override
  String get dropDatabaseWarning =>
      'Базу даних буде видалено на сервері з усіма таблицями та їхніми рядками, а їхні вкладки закрито. Скасувати це неможливо.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name — база даних за замовчуванням для цього джерела: воно залишиться без неї.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: видалити й увесь вміст, і те, що від нього залежить. Без цього можна видалити лише порожню схему';

  @override
  String dropTablesTitle(int count) {
    return 'Видалити вибрані таблиці ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Видалити вибрані подання ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Видалити вибрані таблиці та подання ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Видалити вибрані схеми ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Видалити вибрані бази даних ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Видалити всі рядки з вибраних таблиць ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Прибрати вибрані джерела даних ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Їх буде видалено з усім вмістом, а їхні вкладки закрито. Скасувати це неможливо.';

  @override
  String get truncateSeveralWarning =>
      'Таблиці залишаться, усі їхні рядки буде видалено. Скасувати це неможливо.';

  @override
  String get removeSourcesWarning =>
      'Джерела даних буде прибрано зі списку разом із налаштуваннями підключення та збереженими паролями. Самі бази даних не зміняться.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Виконано: $done з $total. Тут показано решту запитів.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'У таблиці є обчислювані колонки, вони тут не записуються.',
      'columnType': 'У таблиці є колонка типу, який тут не записується.',
      'oldFormat': 'Файли Access 97 тут не змінюються.',
      'openInAccess':
          'Файл відкрито в Access; закрийте його там, щоб змінювати тут.',
      'linkedTable': 'Ця таблиця пов\'язана з іншого файлу: тут вона читається, але не змінюється.',
      'other': 'Файли Access 97 тут не змінюються.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Визначення таблиць у файлах $driver тут не змінюються: зміни можна підготувати й відкрити в консолі.';
  }

  @override
  String get treeForms => 'Форми';

  @override
  String get formFirstRecord => 'Перший запис';

  @override
  String get formPreviousRecord => 'Попередній запис';

  @override
  String get formNextRecord => 'Наступний запис';

  @override
  String get formLastRecord => 'Останній запис';

  @override
  String formRecordOf(int current, int count) {
    return 'Запис $current з $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Сама форма забороняє редагування.',
      'source': 'Записи форми — не рядки однієї таблиці цього файлу, тому вони лише показуються.',
      'noKey': 'Первинного ключа таблиці форми немає серед її полів, тому рядки не можна знайти для редагування.',
      'other':
          'Таблицю форми тут не можна змінювати, або джерело лише для читання.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Тут виконується код VBA ($handler), а він тут не запускається.';
  }

  @override
  String formActionNotRun(String action) {
    return 'Дія макросу $action тут не виконується.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Макрос не вдалося виконати: $message';
  }

  @override
  String get formNewRecord => 'Новий запис';

  @override
  String get formNewRecordShown => 'Новий запис';

  @override
  String get formSaveRecord => 'Зберегти запис';

  @override
  String get formCancelRecord => 'Скасувати новий запис';

  @override
  String get formDeleteRecord => 'Видалити запис';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Видалити цей запис із $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'Рядок одразу видаляється з файлу, і його не можна відновити.';

  @override
  String get treeModules => 'Модулі';

  @override
  String get vbaShownNotRun => 'Код VBA тут показується, але не виконується.';

  @override
  String vbaModuleMissing(String module) {
    return 'У файлі немає модуля VBA $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'У коді VBA файлу немає процедури $procedure.';
  }

  @override
  String get vbaOpenModule => 'Відкрити модуль';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Звіти';

  @override
  String get reportRefresh => 'Розкласти знову';

  @override
  String get reportZoomOut => 'Зменшити';

  @override
  String get reportZoomIn => 'Збільшити';

  @override
  String get reportFitWidth => 'За шириною';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сторінок',
      few: '$count сторінки',
      one: '$count сторінка',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count виразів не вдалося обчислити, їхні елементи показують #Error:',
      few:
          '$count вирази не вдалося обчислити, їхні елементи показують #Error:',
      one: '$count вираз не вдалося обчислити, його елементи показують #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Сторінка $number';
  }

  @override
  String get macroChangeTitle => 'Виконати оператор, що змінює рядки?';

  @override
  String get macroChangeWarning =>
      'Макрос форми виконає його у файлі одразу; змінені рядки не відновити.';

  @override
  String get macroChangeRun => 'Виконати';

  @override
  String passwordTitle(String name) {
    return 'Пароль для $name';
  }

  @override
  String get passwordWrong => 'Цей пароль не відкриває файл.';

  @override
  String get passwordRemember => 'Запам\'ятати у зв\'язці ключів';

  @override
  String get passwordOpen => 'Відкрити';

  @override
  String get cellMenuAttachFile => 'Прикласти файл…';

  @override
  String get cellMenuSaveAttachments => 'Зберегти вкладення…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлів збережено в $folder',
      few: '$count файли збережено в $folder',
      one: '$count файл збережено в $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'вбудований';

  @override
  String get fontDesktop => 'шрифт робочого столу';

  @override
  String get commandFieldHint => 'Перейти до таблиці, вкладки, налаштування…';

  @override
  String get statusCommands => 'Команди';

  @override
  String get statusTransactionOpen => 'Транзакцію відкрито';

  @override
  String get explorerTitle => 'Джерела даних';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Підключається через SSH-тунель';

  @override
  String get sourceConnected => 'Підключено';

  @override
  String get sourceNotConnected => 'Не підключено';

  @override
  String sourcesActive(int count) {
    return 'активних: $count';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count незбережених змін',
      few: '$count незбережені зміни',
      one: '$count незбережена зміна',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count клітинок',
      few: '$count клітинки',
      one: '$count клітинка',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нових рядків',
      few: '$count нові рядки',
      one: '$count новий рядок',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count рядків видалено',
      few: '$count рядки видалено',
      one: '$count рядок видалено',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Показати SQL';

  @override
  String get revertButton => 'Відкотити';

  @override
  String get pendingTabTooltip => 'Є невідправлені зміни';

  @override
  String get settingsAppearanceDescription =>
      'Тема, кольори, шрифти й розмір інтерфейсу. Зміни застосовуються одразу.';

  @override
  String get settingsTabsDescription => 'Де стоять вкладки.';

  @override
  String get settingsDataViewsDescription => 'Як таблиця показує рядки.';

  @override
  String get settingsEditorDescription => 'Шрифт редактора SQL.';

  @override
  String get settingsKeymapDescription =>
      'Клавіші кожної команди. Команда може мати кілька; натисніть сполучення в пошуку, щоб знайти його команду.';

  @override
  String get settingsBackupDescription =>
      'Налаштування в окремому файлі — щоб зберегти їх або перенести на інший комп’ютер.';

  @override
  String get settingsPrivacyDescription =>
      'Що застосунок зберігає на комп’ютері й що надсилає.';

  @override
  String get settingsAboutDescription =>
      'Версія, оновлення та куди повідомити про проблему.';

  @override
  String get settingChanged => 'змінено';

  @override
  String get settingResetTooltip => 'Повернути типове значення';

  @override
  String get settingsChangedNote =>
      'Змінені налаштування позначено; позначка повертає типове значення.';

  @override
  String get settingsResetAll => 'Скинути все';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скинути $count налаштувань до типових?',
      few: 'Скинути $count налаштування до типових?',
      one: 'Скинути $count налаштування до типового?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Вибрані значення буде втрачено.';

  @override
  String columnCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count колонок',
      few: '$count колонки',
      one: '$count колонка',
    );
    return '$_temp0';
  }

  @override
  String get primaryKeyTooltip => 'Первинний ключ';

  @override
  String get foreignKeyTooltip => 'Зовнішній ключ';

  @override
  String get noRelations =>
      'На таблицю ніхто не посилається, і вона ні на кого не посилається.';

  @override
  String get referencesTitle => 'Посилається на';

  @override
  String get referencedByTitle => 'На неї посилаються';

  @override
  String get structureTitle => 'Структура';

  @override
  String get relationsTitle => 'Зв’язки';

  @override
  String get searchKeySelect => 'вибрати';

  @override
  String get searchKeyOpen => 'відкрити';

  @override
  String get searchKeyNextCategory => 'наступна категорія';

  @override
  String get actionPinTable => 'Закріпити вгорі';

  @override
  String get actionUnpinTable => 'Відкріпити';

  @override
  String get settingConfirmSubmitTitle => 'Підтверджувати надсилання';

  @override
  String get settingConfirmSubmitDescription =>
      'Показує оператори, що запишуть зміни таблиці, перед їх виконанням.';

  @override
  String get settingConfirmSubmitKeywords =>
      'зберегти,commit,sql,попередній перегляд,підтвердити';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Виконати $count операторів?',
      few: 'Виконати $count оператори?',
      one: 'Виконати $count оператор?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning => 'Вони запишуть зміни в базу даних.';

  @override
  String get menuFile => 'Файл';

  @override
  String get menuEdit => 'Редагування';

  @override
  String get menuView => 'Вигляд';

  @override
  String get menuQuery => 'Запит';

  @override
  String get menuWindow => 'Вікно';

  @override
  String get settingsCategoryExplorer => 'Дерево бази даних';

  @override
  String get settingsExplorerDescription =>
      'Як дерево ліворуч показує джерела даних та їх вміст.';

  @override
  String get settingGroupTablesTitle => 'Групувати таблиці за префіксом';

  @override
  String get settingGroupTablesDescription =>
      'Тека з 30 таблиць і більше збирає в групи таблиці з однаковим початком імені, наприклад members_….';

  @override
  String get settingGroupTablesKeywords => 'префікс,група,тека,дерево,таблиці';

  @override
  String get settingGroupTabsTitle => 'Групувати вкладки за джерелом';

  @override
  String get settingGroupTabsDescription =>
      'Над вкладками кожного джерела в колонці стоїть його ім’я.';

  @override
  String get settingGroupTabsKeywords =>
      'група,джерело,підключення,вкладки,колонка,заголовок';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Лише для вкладок у колонці праворуч: виберіть розташування вкладок «Праворуч».';

  @override
  String get settingWindowButtonsTitle => 'Кнопки вікна';

  @override
  String get settingWindowButtonsDescription =>
      'Кнопки в заголовку вікна. У тайлових віконних менеджерах вікна рідко згортають і розгортають, і може вистачити однієї кнопки «Закрити».';

  @override
  String get settingWindowButtonsKeywords =>
      'заголовок, згорнути, розгорнути, закрити, сховати, тайловий, віконний менеджер, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Заголовок цього вікна та його кнопки малює робочий стіл.';
}
