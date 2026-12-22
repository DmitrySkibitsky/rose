// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Внешний вид';

  @override
  String get settingsCategoryTabs => 'Вкладки';

  @override
  String get settingsCategoryDataViews => 'Просмотр данных';

  @override
  String get settingsCategoryEditor => 'Редактор SQL';

  @override
  String get systemDefault => 'Как в системе';

  @override
  String get settingLanguageTitle => 'Язык';

  @override
  String get settingLanguageDescription =>
      'Язык интерфейса. «Как в системе» — язык рабочего стола.';

  @override
  String get settingLanguageKeywords =>
      'язык, перевод, локализация, язык интерфейса, русский';

  @override
  String get settingThemeTitle => 'Тема';

  @override
  String get settingThemeDescription =>
      'Светлые или тёмные цвета либо те, что выбраны в системе.';

  @override
  String get settingThemeKeywords =>
      'цвет, тёмная тема, ночной режим, оформление, светлая тема';

  @override
  String get themeModeSystem => 'Системная';

  @override
  String get themeModeLight => 'Светлая';

  @override
  String get themeModeDark => 'Тёмная';

  @override
  String get settingLightSchemeTitle => 'Светлая цветовая схема';

  @override
  String get settingLightSchemeDescription =>
      'Цвета интерфейса, таблицы данных и редактора SQL в светлой теме.';

  @override
  String get settingDarkSchemeTitle => 'Тёмная цветовая схема';

  @override
  String get settingDarkSchemeDescription =>
      'Цвета интерфейса, таблицы данных и редактора SQL в тёмной теме.';

  @override
  String get settingSchemeKeywords =>
      'цвет, палитра, синтаксис, подсветка, цветовая схема';

  @override
  String get settingHighContrastTitle => 'Высокий контраст';

  @override
  String get settingHighContrastDescription =>
      'Повышает контраст текста, линий и цветов синтаксиса в любой цветовой схеме.';

  @override
  String get settingHighContrastKeywords =>
      'контраст, контрастность, доступность, читаемость, цвет';

  @override
  String get settingInterfaceFontTitle => 'Шрифт интерфейса';

  @override
  String get settingInterfaceFontDescription =>
      'Панели, вкладки, меню и диалоги. По умолчанию — Inter, он встроен в приложение.';

  @override
  String get settingFontKeywords => 'шрифт, гарнитура, текст, начертание';

  @override
  String get settingInterfaceFontSizeTitle => 'Размер шрифта интерфейса';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Панели, вкладки, меню и диалоги, от $min до $max; у таблиц и редактора SQL свой размер.';
  }

  @override
  String get settingFontSizeKeywords =>
      'текст, шрифт, кегль, размер, крупнее, мельче';

  @override
  String get settingInterfaceScaleTitle => 'Масштаб интерфейса';

  @override
  String get settingInterfaceScaleDescription => 'Размер всего интерфейса.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'Размер всего интерфейса. $zoomIn и $zoomOut меняют масштаб, $reset сбрасывает.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'масштаб, увеличение, зум, dpi, крупнее, мельче';

  @override
  String get settingTabPlacementTitle => 'Расположение вкладок';

  @override
  String get settingTabPlacementDescription =>
      'Ряд вкладок над открытой вкладкой или столбец справа с изменяемой шириной.';

  @override
  String get settingTabPlacementKeywords =>
      'положение, расположение, сторона, вертикально, горизонтально';

  @override
  String get tabPlacementTop => 'Сверху';

  @override
  String get tabPlacementRight => 'Справа';

  @override
  String get settingGridFontTitle => 'Шрифт';

  @override
  String get settingGridFontDescription =>
      'Текст в таблице данных. По умолчанию — JetBrains Mono, он встроен в приложение.';

  @override
  String get settingGridFontKeywords => 'таблица, сетка, данные, грид';

  @override
  String get settingGridFontSizeTitle => 'Размер шрифта';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Текст в таблице данных, от $min до $max; в редакторе SQL на один пункт больше.';
  }

  @override
  String get settingRowHeightTitle => 'Высота строки';

  @override
  String get settingRowHeightDescription =>
      'Высота строки таблицы данных в логических пикселях; не меньше, чем нужно шрифту.';

  @override
  String get settingRowHeightKeywords =>
      'строка, интервал, плотность, компактно';

  @override
  String get settingPageSizeTitle => 'Размер страницы';

  @override
  String get settingPageSizeDescription =>
      'Сколько строк запрос получает до паузы; у вкладки таблицы может быть свой размер.';

  @override
  String get settingPageSizeKeywords =>
      'лимит, выборка, пагинация, страницы, результаты';

  @override
  String get pageSizeAll => 'Все';

  @override
  String get settingEditorFontTitle => 'Шрифт';

  @override
  String get settingEditorFontDescription =>
      'Редактор SQL и SQL в других местах: фильтры, DDL, значения. По умолчанию — JetBrains Mono, он встроен в приложение.';

  @override
  String get settingEditorFontKeywords =>
      'консоль, код, моноширинный, редактор';

  @override
  String get settingSoftWrapTitle => 'Переносить длинные строки';

  @override
  String get settingSoftWrapDescription =>
      'Строка, не помещающаяся в SQL-редактор, продолжается ниже; если выключено, редактор прокручивается вбок, а его полоса прокрутки в длинных скриптах остаётся точной.';

  @override
  String get settingSoftWrapKeywords =>
      'перенос, мягкий перенос, длинные строки';

  @override
  String get settingInlineHintsTitle => 'Показывать имена в выражениях';

  @override
  String get settingInlineHintsDescription =>
      'Показывает в SQL-редакторе перед значением колонку, в которую оно попадает, а перед литералом — параметр, которому он передаётся.';

  @override
  String get settingInlineHintsKeywords =>
      'подсказки, inlay, имена параметров, имена колонок, insert';

  @override
  String settingsNoMatch(String query) {
    return 'Нет настроек по запросу «$query»';
  }

  @override
  String get settingsSearchHint => 'Поиск настроек';

  @override
  String get clearSearchTooltip => 'Очистить (Esc)';

  @override
  String get fontSearchHint => 'Поиск шрифтов';

  @override
  String get fontListFailed =>
      'Не удалось получить список установленных шрифтов.';

  @override
  String get fontNoMatch => 'Шрифты не найдены.';

  @override
  String get tabSearchHint => 'Поиск вкладок';

  @override
  String get noTabsHint =>
      'Дважды щёлкните источник данных, чтобы открыть консоль, или таблицу, чтобы увидеть её данные';

  @override
  String get settingsButtonTooltip => 'Настройки';

  @override
  String get hideSettingsCategoriesTooltip => 'Скрыть категории';

  @override
  String get showSettingsCategoriesTooltip => 'Показать категории';

  @override
  String get allTabsTooltip => 'Все вкладки';

  @override
  String get noMatchingTabs => 'Вкладки не найдены';

  @override
  String get closeTabTooltip => 'Закрыть';

  @override
  String get fileTypeAll => 'Все файлы';

  @override
  String get fileTypeSqlite => 'Базы данных SQLite';

  @override
  String get fileTypeAccess => 'Базы данных Microsoft Access';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite нужна папка этого файла, а Flatpak не даёт Rosebase её открыть. Разрешите папку в терминале и запустите Rosebase снова: flatpak override --user --filesystem=<папка> dev.rosebase.rosebase';

  @override
  String get cancel => 'Отмена';

  @override
  String get close => 'Закрыть';

  @override
  String get copy => 'Копировать';

  @override
  String get editorCut => 'Вырезать';

  @override
  String get editorPaste => 'Вставить';

  @override
  String get editorUndo => 'Отменить';

  @override
  String get editorRedo => 'Повторить';

  @override
  String get save => 'Сохранить';

  @override
  String get search => 'Поиск';

  @override
  String get renameDataSourceTitle => 'Переименовать источник данных';

  @override
  String get rename => 'Переименовать';

  @override
  String get addDataSourceTooltip => 'Добавить источник данных';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Файл $driver…';
  }

  @override
  String get openSqliteFile => 'Открыть файл базы данных…';

  @override
  String get treeSearchHint => 'Поиск в базе данных';

  @override
  String get treeNoTables => 'Нет таблиц';

  @override
  String get treeTables => 'таблицы';

  @override
  String get treeViews => 'представления';

  @override
  String get treeRoutines => 'подпрограммы';

  @override
  String get treeIndexes => 'индексы';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'уникальный';

  @override
  String get loading => 'Загрузка…';

  @override
  String get chooseSchemasTooltip => 'Выбрать отображаемые схемы';

  @override
  String get chooseDatabasesTooltip => 'Выбрать отображаемые базы данных';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown из $all';
  }

  @override
  String get actionOpenConsole => 'Открыть консоль';

  @override
  String get actionRefresh => 'Обновить';

  @override
  String get actionEdit => 'Изменить…';

  @override
  String get actionRename => 'Переименовать…';

  @override
  String get actionRemove => 'Удалить';

  @override
  String get actionOpenData => 'Открыть данные';

  @override
  String get shownSchemas => 'Отображаемые схемы';

  @override
  String get allSchemas => 'Все схемы';

  @override
  String get shownDatabases => 'Отображаемые базы данных';

  @override
  String get allDatabases => 'Все базы данных';

  @override
  String fillIn(String fields) {
    return 'Заполните: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Подключено · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Не удалось сохранить пароль в связке ключей: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return 'Изменить источник $driver';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Новый источник $driver';
  }

  @override
  String get fieldName => 'Имя';

  @override
  String get fieldHost => 'Хост';

  @override
  String get fieldPort => 'Порт';

  @override
  String get fieldDatabase => 'База данных';

  @override
  String get fieldUser => 'Пользователь';

  @override
  String get fieldPassword => 'Пароль';

  @override
  String get fieldDefaultSchema => 'Схема по умолчанию';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'нет: указывайте базу данных в имени таблицы';

  @override
  String get passwordUnchangedHint => 'без изменений';

  @override
  String get passwordInKeyring =>
      'Пароль хранится в связке ключей рабочего стола.';

  @override
  String get testConnection => 'Проверить подключение';

  @override
  String copiedTruncated(String size, int rows) {
    return 'Скопированы первые $size ячеек (всего строк: $rows): выделение превышает лимит копирования';
  }

  @override
  String copiedCells(String size) {
    return 'Скопировано ячеек: $size';
  }

  @override
  String get connecting => 'Подключение…';

  @override
  String cannotOpen(String name, String error) {
    return 'Не удаётся открыть $name: $error';
  }

  @override
  String get running => 'Выполнение…';

  @override
  String get noResultSet => 'Запрос не вернул результат';

  @override
  String runQueryHint(String shortcut) {
    return 'Выполните запрос с помощью $shortcut';
  }

  @override
  String get noRows => 'Нет строк';

  @override
  String get noRowsMatchFilter => 'Нет строк, подходящих под фильтр';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки',
      many: 'строк',
      few: 'строки',
      one: 'строка',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки затронуто',
      many: 'строк затронуто',
      few: 'строки затронуты',
      one: 'строка затронута',
    );
    return '$rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms мс';
  }

  @override
  String get valuePanelTooltip => 'Панель значения (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Параметры вида';

  @override
  String get viewTranspose => 'Транспонировать';

  @override
  String errorPosition(int line, int column) {
    return 'строка $line, столбец $column';
  }

  @override
  String get error => 'Ошибка';

  @override
  String errorAt(String position) {
    return 'Ошибка: $position';
  }

  @override
  String cannotCount(String error) {
    return 'Не удаётся подсчитать: $error';
  }

  @override
  String get fileTypeDelimited => 'Файлы CSV и TSV';

  @override
  String cannotRead(String path, String reason) {
    return 'Не удаётся прочитать $path: $reason';
  }

  @override
  String get csvUnclosedQuote => 'поле в кавычках не закрыто';

  @override
  String get csvQuoteInUnquotedField => 'кавычка внутри поля без кавычек';

  @override
  String get csvTextAfterQuotedField => 'текст после поля в кавычках';

  @override
  String fileIsEmpty(String path) {
    return '$path пуст';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return 'В $table нет столбцов: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return 'В строке $row полей: $fields, в заголовке: $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count строки',
      many: 'Добавлено $count строк',
      few: 'Добавлены $count строки',
      one: 'Добавлена $count строка',
    );
    return '$_temp0: примените изменения, чтобы записать их в таблицу';
  }

  @override
  String get submitBeforeSorting =>
      'Примените или отмените изменения, чтобы отсортировать строки';

  @override
  String get zeroRows => '0 строк';

  @override
  String get ofCounting => 'из …';

  @override
  String ofTotal(String total) {
    return 'из $total';
  }

  @override
  String ofAtLeast(String total) {
    return 'из $total+';
  }

  @override
  String get changesNotWritten => 'Изменения не записаны';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds с';
  }

  @override
  String get firstPage => 'Первая страница';

  @override
  String get previousPage => 'Предыдущая страница';

  @override
  String get nextPage => 'Следующая страница';

  @override
  String get lastPage => 'Последняя страница';

  @override
  String get pageSize => 'Размер страницы';

  @override
  String get countRows => 'Подсчитать строки';

  @override
  String get reloadTooltip => 'Перезагрузить';

  @override
  String get autoRefresh => 'Автообновление';

  @override
  String autoRefreshEvery(String interval) {
    return 'Автообновление каждые $interval';
  }

  @override
  String get autoRefreshOff => 'Выкл.';

  @override
  String everyInterval(String interval) {
    return 'Каждые $interval';
  }

  @override
  String get stopTooltip => 'Остановить';

  @override
  String get addRowTooltip => 'Добавить строку';

  @override
  String get deleteRowsTooltip => 'Удалить или восстановить выбранные строки';

  @override
  String get revertTooltip => 'Отменить изменения';

  @override
  String get previewChangesTooltip => 'Просмотреть изменения';

  @override
  String get tablePanelChanges => 'Изменения';

  @override
  String queryConsoleTitle(String table) {
    return '$table: консоль';
  }

  @override
  String get toConsole => 'В консоль';

  @override
  String get toConsoleTooltip => 'Добавляет запрос в конец консоли таблицы';

  @override
  String get submitTooltip => 'Применить';

  @override
  String get transactionAuto => 'Tx: Авто';

  @override
  String get transactionManual => 'Tx: Вручную';

  @override
  String get commit => 'Зафиксировать';

  @override
  String get rollback => 'Откатить';

  @override
  String get importTooltip => 'Импортировать строки из файла CSV или TSV';

  @override
  String get blockedDefinitionLoading => 'Чтение определения таблицы…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Не удаётся прочитать определение таблицы: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'У таблицы нет первичного ключа и нет столбцов, по которым можно найти строку, поэтому редактирование отключено.';

  @override
  String get rowsFoundByValues =>
      'У таблицы нет первичного ключа: строка ищется по всем своим значениям. Изменение, которое затрагивает несколько одинаковых строк, отклоняется.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'В результате нет ключевого столбца $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nизменено строк: $changed вместо одной, поэтому ничего не записано. Возможно, строка изменилась после чтения: перезагрузите данные и попробуйте снова.';
  }

  @override
  String get refusedNotConnected => 'Нет подключения';

  @override
  String get refusedQueryRunning => 'Выполняется запрос';

  @override
  String get runStatementTooltip => 'Выполнить выражение под курсором';

  @override
  String get runAllTooltip => 'Выполнить все выражения';

  @override
  String get historyTooltip => 'История запросов';

  @override
  String get historyEmpty =>
      'В этом источнике данных ещё не выполнялись запросы';

  @override
  String get historyEmptyTab => 'В этой вкладке ещё не выполняли запросов';

  @override
  String get nothingMatches => 'Нет совпадений';

  @override
  String get insert => 'Вставить';

  @override
  String get valueTitle => 'Значение';

  @override
  String get recordTitle => 'Запись';

  @override
  String get openInValueTab => 'Открыть во вкладке «Значение»';

  @override
  String get selectCell => 'Выберите ячейку';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · строка $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count символа',
      many: '$count символов',
      few: '$count символа',
      one: '$count символ',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'показаны первые $count';
  }

  @override
  String get formatJson => 'Форматировать JSON';

  @override
  String get rawValue => 'Исходное';

  @override
  String cannotSave(String reason) {
    return 'Не удаётся сохранить: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return 'Заменить $name?';
  }

  @override
  String get overwriteWarning =>
      'Файл уже существует. Его содержимое будет потеряно.';

  @override
  String get actionReplace => 'Заменить';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сохранено $count строки',
      many: 'Сохранено $count строк',
      few: 'Сохранены $count строки',
      one: 'Сохранена $count строка',
    );
    return '$_temp0 в $path';
  }

  @override
  String get export => 'Экспорт';

  @override
  String get exportSqlInserts => 'Выражения SQL INSERT';

  @override
  String get pickerToggleTooltip =>
      'Показать или скрыть панель выбора (Alt+Down)';

  @override
  String get pickerNow => 'Сейчас';

  @override
  String get pickerToday => 'Сегодня';

  @override
  String get pickerCloseTooltip =>
      'Закрыть панель выбора и ввести значение (Esc)';

  @override
  String get previousMonth => 'Предыдущий месяц';

  @override
  String get nextMonth => 'Следующий месяц';

  @override
  String get previousYear => 'Предыдущий год';

  @override
  String get nextYear => 'Следующий год';

  @override
  String get earlierYears => 'Более ранние годы';

  @override
  String get laterYears => 'Более поздние годы';

  @override
  String get chooseMonth => 'Выберите месяц';

  @override
  String get chooseYear => 'Выберите год';

  @override
  String get settingsTabTitle => 'Настройки';

  @override
  String get keyringDismissed => 'запрос связки ключей был закрыт';

  @override
  String get defaultSchemaTag => 'по умолчанию';

  @override
  String get monospaceTag => 'моно';

  @override
  String get settingsCategoryKeymap => 'Сочетания клавиш';

  @override
  String get keymapKeywords =>
      'горячие клавиши, сочетание клавиш, шорткат, клавиатура, привязка';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => 'Выполните запрос кнопкой ▶';

  @override
  String get noShortcut => 'Нет сочетания';

  @override
  String get addShortcutTooltip => 'Добавить сочетание';

  @override
  String removeShortcutTooltip(String shortcut) {
    return 'Удалить $shortcut';
  }

  @override
  String get resetShortcutsTooltip => 'Вернуть сочетания по умолчанию';

  @override
  String get pressShortcut => 'Нажмите сочетание…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut нужно нажимать с $control, $alt или $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut уже назначено на «$command».';
  }

  @override
  String get reassignShortcut => 'Переназначить';

  @override
  String get findByShortcutTooltip => 'Найти действие по сочетанию клавиш';

  @override
  String shortcutNotBound(String shortcut) {
    return 'На $shortcut ничего не назначено';
  }

  @override
  String get commandOpenFileTitle => 'Открыть файл';

  @override
  String get commandOpenFileDescription =>
      'Запрашивает файл базы данных, чтобы добавить его как источник данных, или SQL-файл, чтобы редактировать его в консоли.';

  @override
  String get commandGlobalSearchTitle => 'Искать везде';

  @override
  String get commandGlobalSearchDescription =>
      'Находит источники данных, уже прочитанные таблицы и столбцы, открытые вкладки и настройки.';

  @override
  String get commandNewConsoleTitle => 'Новая консоль';

  @override
  String get commandNewConsoleDescription =>
      'Открывает консоль для источника данных текущей вкладки.';

  @override
  String get commandSaveFileTitle => 'Сохранить';

  @override
  String get commandSaveFileDescription =>
      'Сохраняет текст консоли в её SQL-файл или спрашивает, куда сохранить.';

  @override
  String get commandSaveFileAsTitle => 'Сохранить как';

  @override
  String get commandSaveFileAsDescription =>
      'Сохраняет текст консоли в новый SQL-файл, который консоль затем редактирует.';

  @override
  String get fileTypeSql => 'SQL-файлы';

  @override
  String get unsavedChanges => 'Несохранённые изменения';

  @override
  String get closeUnsavedTitle => 'Закрыть без сохранения?';

  @override
  String get closeUnsavedWarning =>
      'Несохранённые изменения этих файлов будут потеряны:';

  @override
  String get sqlFileNeedsSource =>
      'Сначала добавьте источник данных: SQL-файл открывается в консоли на нём.';

  @override
  String get dropFilesHint =>
      'Перетащите SQL-файл или файл базы данных, чтобы открыть его';

  @override
  String get commandCloseTabTitle => 'Закрыть вкладку';

  @override
  String get commandCloseTabDescription => 'Закрывает текущую вкладку.';

  @override
  String get commandNextTabTitle => 'Следующая вкладка';

  @override
  String get commandNextTabDescription => 'Переходит на следующую вкладку.';

  @override
  String get commandPreviousTabTitle => 'Предыдущая вкладка';

  @override
  String get commandPreviousTabDescription =>
      'Переходит на предыдущую вкладку.';

  @override
  String get commandRunQueryTitle => 'Выполнить';

  @override
  String get commandRunQueryDescription =>
      'Выполняет выражение под курсором. Во вкладке таблицы применяет изменения или перезагружает строки.';

  @override
  String get commandRunScriptTitle => 'Выполнить все';

  @override
  String get commandRunScriptDescription =>
      'Выполняет все выражения в консоли.';

  @override
  String get commandStopQueryTitle => 'Остановить';

  @override
  String get commandStopQueryDescription => 'Останавливает выполняемый запрос.';

  @override
  String get commandOpenHistoryTitle => 'История запросов';

  @override
  String get commandOpenHistoryDescription =>
      'Показывает запросы, выполненные в консоли.';

  @override
  String get commandRefreshSchemaTitle => 'Обновить дерево базы данных';

  @override
  String get commandRefreshSchemaDescription =>
      'Перезагружает дерево источника данных текущей вкладки.';

  @override
  String get commandToggleSoftWrapTitle => 'Переключить перенос строк';

  @override
  String get commandToggleSoftWrapDescription =>
      'Переносит длинные строки SQL-редактора или прокручивает его вбок.';

  @override
  String get commandFormatSqlTitle => 'Форматировать SQL';

  @override
  String get commandFormatSqlDescription =>
      'Раскладывает выделение или весь текст консоли для чтения: предложения с новой строки, элементы списков по одному на строку.';

  @override
  String get commandCompactSqlTitle => 'Сжать SQL';

  @override
  String get commandCompactSqlDescription =>
      'Ставит каждое выражение выделения или всего текста консоли в одну строку.';

  @override
  String get commandExplainPlanTitle => 'План выполнения';

  @override
  String get commandExplainPlanDescription =>
      'Показывает, как база данных выполнила бы выделение или выражение у каретки.';

  @override
  String get consoleNoDatabaseWarning => 'Имена таблиц без схемы не найдутся';

  @override
  String get runThisStatement => 'Выполнить это выражение';

  @override
  String editorLineColumn(int line, int column) {
    return 'Стр $line, кол $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'Выражение $index из $count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Настройки';

  @override
  String get commandOpenSettingsDescription => 'Открывает настройки.';

  @override
  String get commandNextBlockTitle => 'Следующий блок';

  @override
  String get commandNextBlockDescription =>
      'Передаёт клавиатуру следующей части окна: дереву баз данных, вкладкам, панели инструментов, редактору, таблице.';

  @override
  String get commandPreviousBlockTitle => 'Предыдущий блок';

  @override
  String get commandPreviousBlockDescription =>
      'Передаёт клавиатуру предыдущей части окна.';

  @override
  String get commandGoToExplorerTitle => 'Перейти к дереву баз данных';

  @override
  String get commandGoToExplorerDescription =>
      'Передаёт клавиатуру дереву баз данных и показывает его, если оно скрыто.';

  @override
  String get commandGoToTabsTitle => 'Перейти к вкладкам';

  @override
  String get commandGoToTabsDescription =>
      'Передаёт клавиатуру списку вкладок: стрелки переключают вкладки, ввод текста ищет по ним, Enter переходит внутрь вкладки.';

  @override
  String get commandGoToToolbarTitle => 'Перейти к панели инструментов';

  @override
  String get commandGoToToolbarDescription =>
      'Передаёт клавиатуру первой кнопке над содержимым вкладки; Tab переходит к следующим кнопкам.';

  @override
  String get commandGoToEditorTitle => 'Перейти к редактору';

  @override
  String get commandGoToEditorDescription =>
      'Передаёт клавиатуру SQL-редактору консоли или фильтру таблицы.';

  @override
  String get commandGoToGridTitle => 'Перейти к таблице';

  @override
  String get commandGoToGridDescription => 'Передаёт клавиатуру таблице строк.';

  @override
  String get commandZoomInTitle => 'Увеличить';

  @override
  String get commandZoomInDescription => 'Увеличивает весь интерфейс.';

  @override
  String get commandZoomOutTitle => 'Уменьшить';

  @override
  String get commandZoomOutDescription => 'Уменьшает весь интерфейс.';

  @override
  String get commandZoomResetTitle => 'Сбросить масштаб';

  @override
  String get commandZoomResetDescription =>
      'Показывает интерфейс в масштабе 100%.';

  @override
  String get commandShowContextMenuTitle => 'Открыть контекстное меню';

  @override
  String get commandShowContextMenuDescription =>
      'Открывает меню выбранного элемента, как щелчок по нему правой кнопкой.';

  @override
  String get commandAddRowTitle => 'Добавить строку';

  @override
  String get commandAddRowDescription =>
      'Добавляет строку в редактируемую таблицу.';

  @override
  String get commandDeleteRowsTitle => 'Удалить строки';

  @override
  String get commandDeleteRowsDescription =>
      'Помечает выбранные строки на удаление или восстанавливает их.';

  @override
  String get commandSetNullTitle => 'Установить NULL';

  @override
  String get commandSetNullDescription => 'Записывает NULL в выбранные ячейки.';

  @override
  String get commandRevertChangesTitle => 'Отменить изменения';

  @override
  String get commandRevertChangesDescription =>
      'Отбрасывает несохранённые изменения таблицы.';

  @override
  String get commandSelectAllCellsTitle => 'Выделить все ячейки';

  @override
  String get commandSelectAllCellsDescription =>
      'Выделяет все строки и столбцы таблицы.';

  @override
  String get commandCopyCellsTitle => 'Копировать ячейки';

  @override
  String get commandCopyCellsDescription =>
      'Копирует выделенные ячейки, разделяя их табуляцией.';

  @override
  String get commandEditCellTitle => 'Редактировать ячейку';

  @override
  String get commandEditCellDescription =>
      'Открывает редактор в текущей ячейке.';

  @override
  String get cellMenuCopyAs => 'Копировать как';

  @override
  String get cellMenuFilter => 'Фильтровать по значению';

  @override
  String get cellMenuRevertValues => 'Вернуть значения';

  @override
  String get cellMenuShowValue => 'Показать значение';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Дублировать $count строки',
      many: 'Дублировать $count строк',
      few: 'Дублировать $count строки',
      one: 'Дублировать $count строку',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count строки',
      many: 'Удалить $count строк',
      few: 'Удалить $count строки',
      one: 'Удалить $count строку',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Восстановить $count строки',
      many: 'Восстановить $count строк',
      few: 'Восстановить $count строки',
      one: 'Восстановить $count строку',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Перейти к столбцу';

  @override
  String get columnListSearchHint => 'Поиск столбцов';

  @override
  String get columnListPrimaryKey => 'первичный ключ';

  @override
  String get globalSearchHint =>
      'Источники данных, таблицы, столбцы, вкладки, настройки';

  @override
  String get globalSearchPrompt =>
      'Начните вводить для поиска. Tab меняет категорию.';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Не просмотрены: $sources. Их таблицы и столбцы находятся, когда схемы прочитаны, например после открытия в дереве баз данных.';
  }

  @override
  String get searchCategoryAll => 'Все';

  @override
  String get searchCategoryDataSources => 'Источники данных';

  @override
  String get searchCategoryTables => 'Таблицы';

  @override
  String get searchCategoryColumns => 'Столбцы';

  @override
  String get searchCategoryTabs => 'Открытые вкладки';

  @override
  String get searchCategorySettings => 'Настройки';

  @override
  String get consoleOutputTab => 'Вывод базы данных';

  @override
  String get consoleHistoryTab => 'История';

  @override
  String get historyRunAgain => 'Выполнить снова';

  @override
  String get consoleMessagesTab => 'Сообщения';

  @override
  String get consoleOutputTitle => 'Вывод';

  @override
  String get consoleMaximizeOutput => 'Развернуть вывод';

  @override
  String get consoleRestoreOutput => 'Вернуть вывод';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выражения',
      many: '$count выражений',
      few: '$count выражения',
      one: '$count выражение',
    );
    return '$_temp0 · $ms мс';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ошибки',
      many: '$count ошибок',
      few: '$count ошибки',
      one: '$count ошибка',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки',
      many: 'строк',
      few: 'строки',
      one: 'строка',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки',
      many: 'строк',
      few: 'строки',
      one: 'строка',
    );
    return 'первые $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'ошибка';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки изменено',
      many: 'строк изменено',
      few: 'строки изменены',
      one: 'строка изменена',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Ошибка';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Ошибка $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'Выражение $index, строка $line.';
  }

  @override
  String get consoleErrorBefore => 'Выражения до него выполнены.';

  @override
  String consoleGoToLine(int line) {
    return 'Перейти к строке $line';
  }

  @override
  String get consoleCopyError => 'Копировать ошибку';

  @override
  String get consoleNoMessages => 'Сообщений пока нет';

  @override
  String get consoleHintRun => 'выполнить выражение у каретки';

  @override
  String get consoleHintRunAll => 'выполнить весь скрипт';

  @override
  String get consoleHintExplain => 'показать его план';

  @override
  String get consoleHintGutterRuns => 'в поле номеров выполняет одно выражение';

  @override
  String get commandToggleOutputTitle => 'Показать или скрыть вывод';

  @override
  String get commandToggleOutputDescription =>
      'Скрывает вывод под редактором консоли или показывает его снова.';

  @override
  String get consoleCutNote =>
      'После него выполнялись другие выражения, поэтому получена только первая страница строк: выполните его отдельно, чтобы получить остальные.';

  @override
  String get consoleHideResults => 'Свернуть результаты';

  @override
  String get consoleShowResults => 'Развернуть результаты';

  @override
  String get historyScopeTab => 'Эта вкладка';

  @override
  String get historyScopeDataSource => 'Весь источник данных';

  @override
  String get historyScopeTooltip => 'Какие запросы показывать';

  @override
  String get columnMenuCopyName => 'Копировать имя колонки';

  @override
  String get columnMenuPin => 'Закрепить колонку';

  @override
  String get columnMenuUnpin => 'Открепить колонку';

  @override
  String get columnMenuPinUpTo => 'Закрепить колонки до этой';

  @override
  String get columnMenuUnpinAll => 'Открепить все колонки';

  @override
  String get columnMenuHide => 'Скрыть колонку';

  @override
  String get columnMenuHideOthers => 'Скрыть остальные колонки';

  @override
  String get columnMenuShowAll => 'Показать все колонки';

  @override
  String get columnMenuFitToWindow => 'Вписать колонки в окно';

  @override
  String get columnMenuResetWidths => 'Сбросить ширину колонок';

  @override
  String get columnMenuSortAscending => 'ORDER BY по возрастанию';

  @override
  String get columnMenuSortDescending => 'ORDER BY по убыванию';

  @override
  String get tabMenuClose => 'Закрыть';

  @override
  String get tabMenuCloseOthers => 'Закрыть другие вкладки';

  @override
  String get tabMenuCloseAll => 'Закрыть все вкладки';

  @override
  String get tabMenuCloseBelow => 'Закрыть вкладки ниже';

  @override
  String get tabMenuCloseRight => 'Закрыть вкладки справа';

  @override
  String get tabMenuCopyReference => 'Копировать ссылку';

  @override
  String get tabMenuPin => 'Закрепить вкладку';

  @override
  String get tabMenuUnpin => 'Открепить вкладку';

  @override
  String get tabMenuReopenClosed => 'Открыть закрытую вкладку';

  @override
  String get tabMenuExport => 'Экспортировать данные в файл';

  @override
  String get unpinTabTooltip => 'Открепить';

  @override
  String get commandReopenClosedTabTitle => 'Открыть закрытую вкладку';

  @override
  String get commandReopenClosedTabDescription =>
      'Снова открывает последнюю закрытую вкладку.';

  @override
  String get tabMenuUnpinAll => 'Открепить все вкладки';

  @override
  String get actionModifyTable => 'Изменить таблицу…';

  @override
  String get actionModifyColumn => 'Изменить колонку…';

  @override
  String get actionModifyIndex => 'Изменить индекс…';

  @override
  String get actionNew => 'Создать';

  @override
  String get actionDrop => 'Удалить…';

  @override
  String get actionCopyName => 'Копировать имя';

  @override
  String get copyQualifiedName => 'Полное имя';

  @override
  String get actionTruncate => 'Очистить…';

  @override
  String dropTableTitle(String name) {
    return 'Удалить таблицу $name?';
  }

  @override
  String dropViewTitle(String name) {
    return 'Удалить представление $name?';
  }

  @override
  String truncateTitle(String name) {
    return 'Удалить все строки из $name?';
  }

  @override
  String get dropTableWarning =>
      'Таблица будет удалена со всеми строками, а её вкладки закрыты. Отменить это нельзя.';

  @override
  String get dropViewWarning =>
      'Представление будет удалено, а его вкладки закрыты. Отменить это нельзя.';

  @override
  String get truncateWarning =>
      'Таблица останется, все её строки будут удалены. Отменить это нельзя.';

  @override
  String get dropCascade =>
      'CASCADE: удалить и всё, что от неё зависит, например представления и внешние ключи';

  @override
  String get truncateCascade =>
      'CASCADE: удалить и все строки таблиц, которые на неё ссылаются';

  @override
  String get dropConfirm => 'Удалить';

  @override
  String get truncateConfirm => 'Очистить';

  @override
  String removeSourceTitle(String name) {
    return 'Убрать $name?';
  }

  @override
  String get removeSourceWarning =>
      'Источник данных будет убран из списка вместе с настройками подключения и сохранённым паролем. Сама база данных не изменится.';

  @override
  String get consoleSourceTooltip =>
      'Источник данных, на котором выполняются запросы';

  @override
  String get consoleWhereTooltip => 'Где выполняются запросы';

  @override
  String get consoleDatabaseTooltip =>
      'База данных, в которой выполняются запросы; USE в запросе меняет её';

  @override
  String get consoleSchemaTooltip =>
      'Схема, в которой выполняются запросы; SET search_path в запросе меняет её';

  @override
  String get consoleNoDatabase => 'Без базы данных';

  @override
  String structureTabTitle(String name) {
    return 'Изменение $name';
  }

  @override
  String get structureFolderColumns => 'колонки';

  @override
  String get structureFolderKeys => 'ключи';

  @override
  String get structureFolderForeignKeys => 'внешние ключи';

  @override
  String get structureFolderIndexes => 'индексы';

  @override
  String get structureFolderChecks => 'проверки';

  @override
  String get structureFolderTriggers => 'триггеры';

  @override
  String get structureKindColumn => 'Колонка';

  @override
  String get structureKindKey => 'Ключ';

  @override
  String get structureKindForeignKey => 'Внешний ключ';

  @override
  String get structureKindIndex => 'Индекс';

  @override
  String get structureKindCheck => 'Проверка';

  @override
  String get structureKindTrigger => 'Триггер';

  @override
  String get structureAdd => 'Добавить';

  @override
  String get structureRemove => 'Удалить';

  @override
  String get structureDuplicate => 'Дублировать';

  @override
  String get structureMoveUp => 'Переместить вверх';

  @override
  String get structureMoveDown => 'Переместить вниз';

  @override
  String get structureUnnamed => 'без имени';

  @override
  String get structureAutoIncrementTag => 'автоинкремент';

  @override
  String get structureName => 'Имя';

  @override
  String get structureComment => 'Комментарий';

  @override
  String get structureEngine => 'Движок';

  @override
  String get structureCollation => 'Сопоставление';

  @override
  String get structureNextAutoIncrement => 'Следующий автоинкремент';

  @override
  String get structureOptions => 'Параметры';

  @override
  String get structureDataType => 'Тип данных';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Автоинкремент';

  @override
  String get structureColumnKind => 'Вид колонки';

  @override
  String get structureColumnKindNormal => 'Обычная';

  @override
  String get structureColumnKindVirtual => 'Вычисляемая, виртуальная';

  @override
  String get structureColumnKindStored => 'Вычисляемая, хранимая';

  @override
  String get structureDefault => 'Значение по умолчанию';

  @override
  String get structureExpression => 'Выражение';

  @override
  String get structureHidden => 'Скрытая';

  @override
  String get structureOnUpdate => 'При обновлении';

  @override
  String get structureColumns => 'Колонки';

  @override
  String get structurePrimaryKey => 'Первичный ключ';

  @override
  String get structureUnique => 'Уникальный';

  @override
  String get structureTargetTable => 'Целевая таблица';

  @override
  String get structureTargetColumns => 'Целевые колонки';

  @override
  String get structureOnDelete => 'При удалении';

  @override
  String get structureCondition => 'Условие';

  @override
  String get structureTiming => 'Момент';

  @override
  String get structureEvents => 'События';

  @override
  String get structureForEachRow => 'Для каждой строки';

  @override
  String get structureBody => 'Тело';

  @override
  String get structureAddColumnTo => 'Добавить колонку';

  @override
  String structureRemoveColumnFrom(String column) {
    return 'Убрать $column';
  }

  @override
  String get structurePreview => 'Предпросмотр';

  @override
  String get structureNoChanges => 'Нет изменений';

  @override
  String get structureExecute => 'Выполнить';

  @override
  String get structureOpenInConsole => 'Открыть в консоли';

  @override
  String get structureReset => 'Сбросить';

  @override
  String structureConnectFailed(String error) {
    return 'Не удалось подключиться: $error';
  }

  @override
  String get hintRequired => 'обязательно';

  @override
  String get hintNone => 'нет';

  @override
  String get hintDatabaseDefault => 'по умолчанию в базе';

  @override
  String get hintNamedByDatabase => 'имя даст база данных';

  @override
  String get hintNoDefault => 'нет значения по умолчанию';

  @override
  String get hintNoPassword => 'без пароля';

  @override
  String get hintEmptyString => 'пустая строка';

  @override
  String get structureSearchHint => 'Поиск по структуре';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Строк: $rows, столбцов: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Строка $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Конфиденциальность';

  @override
  String get settingPrivacyPolicyTitle => 'Политика конфиденциальности';

  @override
  String get settingPrivacyPolicyDescription =>
      'Что Rosebase хранит на этом компьютере и что отправляет по сети. Политика на английском.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'конфиденциальность, приватность, политика, данные, персональные данные, телеметрия, слежка, статистика, логи, пароли, сеть';

  @override
  String get readPrivacyPolicy => 'Прочитать';

  @override
  String get privacyPolicyUnreadable =>
      'Не удалось прочитать политику из файлов приложения.';

  @override
  String cannotOpenLink(String url) {
    return 'Рабочий стол не смог открыть $url.';
  }

  @override
  String get settingsCategoryAbout => 'О программе';

  @override
  String get settingVersionTitle => 'Версия';

  @override
  String get settingVersionDescription =>
      'Запущенная версия Rosebase. Скопируйте её вместе с версией системы для сообщения о проблеме.';

  @override
  String get settingVersionKeywords => 'версия, сборка, релиз, о программе';

  @override
  String updateButton(String version) {
    return 'Обновить до $version';
  }

  @override
  String updateRunningVersion(String version) {
    return 'У вас версия $version.';
  }

  @override
  String get updateDownload => 'Скачать';

  @override
  String get updateReleasePage => 'Страница релиза';

  @override
  String get updateHowToAppImage =>
      'Скачайте новый AppImage и запускайте его вместо этого.';

  @override
  String updateHowToDeb(String file) {
    return 'Скачайте пакет и установите его поверх этого: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Скачайте пакет и установите его поверх этого: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase установлен из Nix flake: обновите его input (`nix flake update`) и пересоберите.';

  @override
  String get updateHowToArchive =>
      'Скачайте архив и распакуйте его вместо этого.';

  @override
  String get updateHowToMac =>
      'Скачайте образ диска и перетащите Rosebase в «Программы», заменив этот.';

  @override
  String get updateHowToWindows =>
      'Скачайте установщик и запустите его: он заменит эту версию.';

  @override
  String get settingUpdatesTitle => 'Обновления';

  @override
  String get settingUpdatesDescription =>
      'Rosebase спрашивает GitHub о новых релизах при запуске и раз в день и показывает более новую версию в шапке. Альфа или бета предлагается только тем, кто ею пользуется.';

  @override
  String get settingUpdatesKeywords =>
      'обновление, новая версия, релиз, проверить, скачать';

  @override
  String get updateUpToDate => 'Это последняя версия.';

  @override
  String get updateCheckFailed =>
      'Не удалось связаться с GitHub, чтобы проверить обновления.';

  @override
  String get updateChecking => 'Проверка обновлений…';

  @override
  String get checkForUpdatesNow => 'Проверить сейчас';

  @override
  String get settingsCategoryBackup => 'Резервная копия';

  @override
  String get settingSettingsFileTitle => 'Файл настроек';

  @override
  String get settingSettingsFileDescription =>
      'Сохраняет настройки и сочетания клавиш в файл или берёт их из файла, например сохранённого на другом компьютере. Источников данных, паролей, истории запросов и открытых вкладок в нём нет.';

  @override
  String get settingSettingsFileKeywords =>
      'экспорт, импорт, перенос, перенести, копировать, резервная копия, файл, сочетания клавиш';

  @override
  String get settingsExport => 'Экспорт…';

  @override
  String get settingsImport => 'Импорт…';

  @override
  String get settingsRestore => 'Отменить импорт';

  @override
  String get settingsRestored => 'Настройки до импорта возвращены.';

  @override
  String get settingsFileType => 'Настройки Rosebase';

  @override
  String settingsExported(String path) {
    return 'Настройки сохранены в $path';
  }

  @override
  String get settingsNotSettingsFile => 'это не файл настроек Rosebase';

  @override
  String settingsOtherApp(String app) {
    return 'в нём настройки $app';
  }

  @override
  String settingsNewer(String version) {
    return 'он сохранён в Rosebase $version, более новой версии: обновите Rosebase, чтобы импортировать его';
  }

  @override
  String get settingsSame => 'В файле те же настройки, что у вас сейчас.';

  @override
  String get settingsImportTitle => 'Импортировать настройки?';

  @override
  String get settingsImportWarning =>
      'Текущие настройки сохраняются до следующего импорта: «Отменить импорт» вернёт их.';

  @override
  String get settingsImportConfirm => 'Импортировать';

  @override
  String get settingsImportChanges => 'Изменятся эти настройки:';

  @override
  String get settingsImported => 'Настройки импортированы.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Сохраняет файл настроек в секретный gist вашего аккаунта GitHub и восстанавливает его оттуда, например на другом компьютере. Секретный gist не виден в списках и поиске, но его может прочитать любой, у кого есть ссылка; источников данных и паролей в нём нет.';

  @override
  String get settingGistKeywords =>
      'github, gist, резервная копия, облако, синхронизация, восстановить, войти';

  @override
  String get gistSignIn => 'Войти в GitHub…';

  @override
  String gistSignedIn(String login) {
    return 'Вход в GitHub выполнен как $login';
  }

  @override
  String get gistSave => 'Сохранить в gist';

  @override
  String get gistRestore => 'Восстановить из gist…';

  @override
  String get gistSignOut => 'Выйти';

  @override
  String get gistSaved => 'Настройки сохранены в ваш секретный gist.';

  @override
  String get gistEmpty =>
      'В этом аккаунте GitHub ещё нет gist с настройками: сначала сохраните в него.';

  @override
  String gistNotRead(String reason) {
    return 'Не удаётся прочитать gist: $reason';
  }

  @override
  String get gistFailed => 'Не удалось связаться с GitHub. Попробуйте позже.';

  @override
  String get gistSignInAgain =>
      'GitHub больше не принимает этот вход: войдите снова.';

  @override
  String get gistSignedOut =>
      'Выход из GitHub выполнен. Gist остаётся в вашем аккаунте.';

  @override
  String get gitHubSignInTitle => 'Вход в GitHub';

  @override
  String get gitHubSignInSteps =>
      'Откройте GitHub и введите там этот код. Rosebase просит только чтение и запись ваших gist.';

  @override
  String get gitHubCopyCode => 'Скопировать код';

  @override
  String get gitHubOpen => 'Открыть GitHub';

  @override
  String get gitHubConnecting => 'Запрашиваем код у GitHub…';

  @override
  String get gitHubWaiting => 'Ждём, пока код введут на GitHub…';

  @override
  String get gitHubDenied => 'Вход отклонён на GitHub.';

  @override
  String get gitHubExpired =>
      'Код истёк, прежде чем его ввели: отмените и войдите снова.';

  @override
  String get updateInstall => 'Установить и перезапустить';

  @override
  String get updateHowToSelf =>
      'Rosebase скачивает новую версию, проверяет, что это файл релиза, ставит его на место этой версии и перезапускается.';

  @override
  String get updateDownloading => 'Скачивается новая версия…';

  @override
  String get updateRestarting => 'Перезапуск…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase скачивает новую версию в папку «Загрузки», проверяет, что это файл релиза, и даёт команду, которая её устанавливает.';

  @override
  String get updateDownloaded =>
      'Новая версия скачана и проверена. Установите её этой командой в терминале, затем перезапустите Rosebase:';

  @override
  String get updateCommandCopied => 'Скопировано';

  @override
  String get updateDownloadInBrowser => 'Скачать в браузере';

  @override
  String get updateFailedUnsaved =>
      'Rosebase не может сохранить новую версию в папку «Загрузки». Скачайте её в браузере.';

  @override
  String get updateFailedNetwork =>
      'Не удалось скачать новую версию. Попробуйте ещё раз или скачайте её сами.';

  @override
  String get updateFailedRejected =>
      'Скачанный файл не совпадает с подписью релиза, поэтому он не установлен. Скачайте новую версию со страницы релиза.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase не может писать в папку, где он установлен. Скачайте новую версию сами.';

  @override
  String get updateFailedInstall =>
      'Не удалось установить новую версию. Скачайте её сами.';

  @override
  String get updateFailedRestart =>
      'Новая версия установлена: запустите Rosebase снова, чтобы начать с ней работать.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, сборка $build';
  }

  @override
  String get copyVersionTooltip => 'Скопировать версию и систему';

  @override
  String get versionCopied => 'Версия и система скопированы';

  @override
  String get settingChangelogTitle => 'Список изменений';

  @override
  String get settingChangelogDescription =>
      'Что менялось в каждом релизе, на GitHub.';

  @override
  String get settingChangelogKeywords =>
      'список изменений, изменения, заметки о выпуске, что нового, история, changelog';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription =>
      'Сообщить о проблеме или предложить функцию на GitHub.';

  @override
  String get settingIssuesKeywords =>
      'issues, баг, ошибка, проблема, сообщить, отзыв, предложение, поддержка';

  @override
  String get settingLicencesTitle => 'Лицензии';

  @override
  String get settingLicencesDescription =>
      'Rosebase — открытое ПО под лицензией MIT, собранное из пакетов с открытым кодом, у каждого из которых своя лицензия.';

  @override
  String get settingLicencesKeywords =>
      'лицензия, открытый код, open source, MIT, авторское право, правовая информация, сторонние';

  @override
  String get showLicences => 'Показать';

  @override
  String get openLinkButton => 'Открыть';

  @override
  String get settingReportProblemTitle => 'Сообщить о проблеме';

  @override
  String get settingReportProblemDescription =>
      'Открывает отчёт об ошибке на GitHub с заполненными версией и системой. Лог попадает в него, только если вы добавите его, увидев.';

  @override
  String get settingReportProblemKeywords =>
      'сообщить, проблема, ошибка, баг, сбой, лог, журнал, отзыв, issue';

  @override
  String get reportProblemButton => 'Сообщить…';

  @override
  String get reportProblemIntro =>
      'Открывает форму отчёта об ошибке на GitHub с тем, что ниже. Браузер отправляет это на GitHub при открытии страницы; отчёт публикуется, только когда вы отправите его там, и issues публичны.';

  @override
  String get reportVersionLabel => 'Версия';

  @override
  String get reportSystemLabel => 'Система';

  @override
  String get reportAddLog => 'Добавить лог как показано';

  @override
  String reportLogFits(int shown, int total) {
    return 'В отчёт помещаются последние $shown из $total строк лога. Чтобы отправить всё, приложите файлы из папки лога.';
  }

  @override
  String get openLogFolder => 'Открыть папку лога';

  @override
  String get openOnGitHub => 'Открыть на GitHub';

  @override
  String get logUnreadable => 'Не удалось прочитать лог.';

  @override
  String get logEmpty => 'Лог пуст.';

  @override
  String get sshTunnel => 'Подключаться через SSH-туннель';

  @override
  String get sshTunnelHint =>
      'Хост и порт выше — такие, какими их видит SSH-сервер.';

  @override
  String get fieldSshHost => 'SSH-хост';

  @override
  String get fieldSshPort => 'SSH-порт';

  @override
  String get fieldSshUser => 'SSH-пользователь';

  @override
  String get fieldSshAuth => 'Вход';

  @override
  String get sshAuthPassword => 'Пароль';

  @override
  String get sshAuthKey => 'Файл ключа';

  @override
  String get sshAuthAgent => 'SSH-агент';

  @override
  String get fieldKeyFile => 'Файл ключа';

  @override
  String get chooseKeyFile => 'Выбрать файл ключа';

  @override
  String get fieldSshPassword => 'SSH-пароль';

  @override
  String get fieldPassphrase => 'Пароль ключа';

  @override
  String get hintNoPassphrase => 'без пароля';

  @override
  String get sshAgentNote => 'Вход выполняется ключами запущенного SSH-агента.';

  @override
  String get secretsInKeyring =>
      'Пароли и пароль ключа хранятся в связке ключей рабочего стола.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full не может проверить сертификат через SSH-туннель: выберите require.';

  @override
  String trustedHostKey(String key) {
    return 'Доверенный ключ хоста: $key';
  }

  @override
  String get forgetHostKey => 'Забыть';

  @override
  String hostKeyTitle(String server) {
    return 'Доверять SSH-серверу $server?';
  }

  @override
  String get hostKeyWarning =>
      'Его ключ хоста пока неизвестен. Сравните отпечаток ниже с тем, что даст администратор сервера: если они различаются, между вами и сервером может кто-то стоять.';

  @override
  String get hostKeyTrust => 'Доверять и подключиться';

  @override
  String connectionLostNotice(String reason) {
    return 'Соединение потеряно ($reason). Следующий запрос подключится заново; то, что было в сессии, например открытая транзакция или выбранная схема, пропало.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'Соединение потеряно до фиксации изменений ($reason), поэтому сервер их откатил: ничего не записано. Изменения остались здесь; «Применить» подключится заново.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'Соединение потеряно во время фиксации изменений ($reason): неизвестно, записаны они или нет. Перечитайте строки, прежде чем отправлять снова: иначе изменения могут записаться дважды.';
  }

  @override
  String lostTransaction(String reason) {
    return 'Соединение потеряно ($reason), и сервер откатил открытую транзакцию: изменения, отправленные в неё, не попали в базу. Изменения, которые ещё видны, тоже не записаны; «Применить» подключится заново и начнёт новую транзакцию.';
  }

  @override
  String get changesMayBeWritten => 'Изменения могли записаться';

  @override
  String get transactionRolledBack => 'Транзакция откачена';

  @override
  String structureLostUnchanged(String reason) {
    return 'Соединение потеряно до фиксации изменений ($reason): таблица не изменилась. Выполнить подключится заново.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'Соединение потеряно во время фиксации изменений ($reason): неизвестно, применены они или нет. Таблица прочитана заново; сравните её с тем, что задумывали.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: 'после $applied сработавших операторов',
      one: 'после 1 сработавшего оператора',
      zero: 'до того, как сработал хоть один оператор',
    );
    return 'Соединение потеряно ($reason) $_temp0; таблица прочитана заново. Этот оператор мог примениться, а мог и нет:';
  }

  @override
  String get structureNotRun => 'Эти не выполнялись:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver фиксирует каждый оператор: предыдущие сработали, и таблица прочитана заново.';
  }

  @override
  String get readOnlySource => 'Только чтение';

  @override
  String get readOnlySourceHint =>
      'База отклоняет изменения, чтобы ничего не изменилось случайно. Консоль может отключить это через SQL; помешают только права пользователя.';

  @override
  String get readOnlySourceTooltip => 'Только чтение: база отклоняет изменения';

  @override
  String get readOnlyDetail => 'только чтение';

  @override
  String get readOnlySourceBlocked =>
      'Источник данных только для чтения: его строки здесь нельзя изменять или импортировать.';

  @override
  String get readOnlyStructure =>
      'Источник данных только для чтения: изменения можно подготовить и открыть в консоли, но не выполнить здесь.';

  @override
  String get actionMakeReadOnly => 'Сделать только для чтения';

  @override
  String get actionAllowChanges => 'Разрешить изменения';

  @override
  String get actionColour => 'Цвет';

  @override
  String get colourNone => 'Нет';

  @override
  String get colourRed => 'Красный';

  @override
  String get colourOrange => 'Оранжевый';

  @override
  String get colourYellow => 'Жёлтый';

  @override
  String get colourGreen => 'Зелёный';

  @override
  String get colourTeal => 'Бирюзовый';

  @override
  String get colourBlue => 'Синий';

  @override
  String get colourPurple => 'Фиолетовый';

  @override
  String get colourPink => 'Розовый';

  @override
  String get colourGrey => 'Серый';

  @override
  String dropSchemaTitle(String name) {
    return 'Удалить схему $name?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'Удалить базу данных $name?';
  }

  @override
  String get dropSchemaWarning =>
      'Схема будет удалена на сервере, а вкладки её таблиц закрыты. Отменить это нельзя.';

  @override
  String get dropDatabaseWarning =>
      'База данных будет удалена на сервере со всеми таблицами и их строками, а их вкладки закрыты. Отменить это нельзя.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name — база данных по умолчанию для этого источника: он останется без неё.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: удалить и всё содержимое, и то, что от него зависит. Без этого можно удалить только пустую схему';

  @override
  String dropTablesTitle(int count) {
    return 'Удалить выбранные таблицы ($count)?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Удалить выбранные представления ($count)?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Удалить выбранные таблицы и представления ($count)?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Удалить выбранные схемы ($count)?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Удалить выбранные базы данных ($count)?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Удалить все строки из выбранных таблиц ($count)?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Убрать выбранные источники данных ($count)?';
  }

  @override
  String get dropSeveralWarning =>
      'Они будут удалены со всем содержимым, а их вкладки закрыты. Отменить это нельзя.';

  @override
  String get truncateSeveralWarning =>
      'Таблицы останутся, все их строки будут удалены. Отменить это нельзя.';

  @override
  String get removeSourcesWarning =>
      'Источники данных будут убраны из списка вместе с настройками подключения и сохранёнными паролями. Сами базы данных не изменятся.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Выполнено: $done из $total. Здесь показаны оставшиеся запросы.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'В таблице есть вычисляемые колонки, они здесь не записываются.',
      'columnType':
          'В таблице есть колонка типа, который здесь не записывается.',
      'oldFormat': 'Файлы Access 97 здесь не меняются.',
      'openInAccess':
          'Файл открыт в Access; закройте его там, чтобы менять здесь.',
      'linkedTable': 'Эта таблица связана из другого файла: здесь она читается, но не меняется.',
      'other': 'Файлы Access 97 здесь не меняются.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return 'Определения таблиц в файлах $driver здесь не меняются: изменения можно подготовить и открыть в консоли.';
  }

  @override
  String get treeForms => 'Формы';

  @override
  String get formFirstRecord => 'Первая запись';

  @override
  String get formPreviousRecord => 'Предыдущая запись';

  @override
  String get formNextRecord => 'Следующая запись';

  @override
  String get formLastRecord => 'Последняя запись';

  @override
  String formRecordOf(int current, int count) {
    return 'Запись $current из $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Сама форма запрещает правку.',
      'source': 'Записи формы — не строки одной таблицы этого файла, поэтому они только показываются.',
      'noKey': 'Первичного ключа таблицы формы нет среди её полей, поэтому строки нельзя найти для правки.',
      'other':
          'Таблицу формы здесь нельзя менять, или источник только для чтения.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Здесь выполняется код VBA ($handler), а он здесь не запускается.';
  }

  @override
  String formActionNotRun(String action) {
    return 'Действие макроса $action здесь не выполняется.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Макрос не удалось выполнить: $message';
  }

  @override
  String get formNewRecord => 'Новая запись';

  @override
  String get formNewRecordShown => 'Новая запись';

  @override
  String get formSaveRecord => 'Сохранить запись';

  @override
  String get formCancelRecord => 'Отменить новую запись';

  @override
  String get formDeleteRecord => 'Удалить запись';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Удалить эту запись из $table?';
  }

  @override
  String get formDeleteRecordWarning =>
      'Строка сразу удаляется из файла, и её нельзя восстановить.';

  @override
  String get treeModules => 'Модули';

  @override
  String get vbaShownNotRun => 'Код VBA здесь показывается, но не выполняется.';

  @override
  String vbaModuleMissing(String module) {
    return 'В файле нет модуля VBA $module.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'В коде VBA файла нет процедуры $procedure.';
  }

  @override
  String get vbaOpenModule => 'Открыть модуль';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Отчёты';

  @override
  String get reportRefresh => 'Разложить заново';

  @override
  String get reportZoomOut => 'Уменьшить';

  @override
  String get reportZoomIn => 'Увеличить';

  @override
  String get reportFitWidth => 'По ширине';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count выражений не удалось вычислить, их элементы показывают #Error:',
      few:
          '$count выражения не удалось вычислить, их элементы показывают #Error:',
      one:
          '$count выражение не удалось вычислить, его элементы показывают #Error:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Страница $number';
  }

  @override
  String get macroChangeTitle => 'Выполнить оператор, который меняет строки?';

  @override
  String get macroChangeWarning =>
      'Макрос формы выполнит его в файле сразу; изменённые строки не восстановить.';

  @override
  String get macroChangeRun => 'Выполнить';

  @override
  String passwordTitle(String name) {
    return 'Пароль для $name';
  }

  @override
  String get passwordWrong => 'Этот пароль не открывает файл.';

  @override
  String get passwordRemember => 'Запомнить в связке ключей';

  @override
  String get passwordOpen => 'Открыть';

  @override
  String get cellMenuAttachFile => 'Приложить файл…';

  @override
  String get cellMenuSaveAttachments => 'Сохранить вложения…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлов сохранено в $folder',
      few: '$count файла сохранены в $folder',
      one: '$count файл сохранён в $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'встроенный';

  @override
  String get fontDesktop => 'шрифт рабочего стола';

  @override
  String get commandFieldHint => 'Перейти к таблице, вкладке, настройке…';

  @override
  String get statusCommands => 'Команды';

  @override
  String get statusTransactionOpen => 'Транзакция открыта';

  @override
  String get explorerTitle => 'Источники данных';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'Подключается через SSH-туннель';

  @override
  String get sourceConnected => 'Подключено';

  @override
  String get sourceNotConnected => 'Не подключено';

  @override
  String sourcesActive(int count) {
    return 'активных: $count';
  }

  @override
  String pendingChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count несохранённых изменений',
      few: '$count несохранённых изменения',
      one: '$count несохранённое изменение',
    );
    return '$_temp0';
  }

  @override
  String pendingCells(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ячеек',
      few: '$count ячейки',
      one: '$count ячейка',
    );
    return '$_temp0';
  }

  @override
  String pendingAddedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count новых строк',
      few: '$count новые строки',
      one: '$count новая строка',
    );
    return '$_temp0';
  }

  @override
  String pendingDeletedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count строк удалено',
      few: '$count строки удалены',
      one: '$count строка удалена',
    );
    return '$_temp0';
  }

  @override
  String get showSqlButton => 'Показать SQL';

  @override
  String get revertButton => 'Откатить';

  @override
  String get pendingTabTooltip => 'Есть неотправленные изменения';

  @override
  String get settingsAppearanceDescription =>
      'Тема, цвета, шрифты и размер интерфейса. Изменения применяются сразу.';

  @override
  String get settingsTabsDescription => 'Где стоят вкладки.';

  @override
  String get settingsDataViewsDescription => 'Как таблица показывает строки.';

  @override
  String get settingsEditorDescription => 'Шрифт редактора SQL.';

  @override
  String get settingsKeymapDescription =>
      'Клавиши каждой команды. У команды их может быть несколько; нажмите сочетание в поиске, чтобы найти его команду.';

  @override
  String get settingsBackupDescription =>
      'Настройки в отдельном файле — чтобы сохранить их или перенести на другой компьютер.';

  @override
  String get settingsPrivacyDescription =>
      'Что приложение хранит на компьютере и что отправляет.';

  @override
  String get settingsAboutDescription =>
      'Версия, обновления и куда сообщить о проблеме.';

  @override
  String get settingChanged => 'изменено';

  @override
  String get settingResetTooltip => 'Вернуть значение по умолчанию';

  @override
  String get settingsChangedNote =>
      'Изменённые настройки отмечены; отметка возвращает значение по умолчанию.';

  @override
  String get settingsResetAll => 'Сбросить всё';

  @override
  String settingsResetAllTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сбросить $count настроек к значениям по умолчанию?',
      few: 'Сбросить $count настройки к значениям по умолчанию?',
      one: 'Сбросить $count настройку к значению по умолчанию?',
    );
    return '$_temp0';
  }

  @override
  String get settingsResetAllWarning => 'Выбранные значения будут потеряны.';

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
  String get primaryKeyTooltip => 'Первичный ключ';

  @override
  String get foreignKeyTooltip => 'Внешний ключ';

  @override
  String get noRelations =>
      'На таблицу никто не ссылается, и она ни на кого не ссылается.';

  @override
  String get referencesTitle => 'Ссылается на';

  @override
  String get referencedByTitle => 'На неё ссылаются';

  @override
  String get structureTitle => 'Структура';

  @override
  String get relationsTitle => 'Связи';

  @override
  String get searchKeySelect => 'выбрать';

  @override
  String get searchKeyOpen => 'открыть';

  @override
  String get searchKeyNextCategory => 'следующая категория';

  @override
  String get actionPinTable => 'Закрепить наверху';

  @override
  String get actionUnpinTable => 'Открепить';

  @override
  String get settingConfirmSubmitTitle => 'Подтверждать отправку';

  @override
  String get settingConfirmSubmitDescription =>
      'Показывает операторы, которые запишут изменения таблицы, перед их выполнением.';

  @override
  String get settingConfirmSubmitKeywords =>
      'сохранить,commit,sql,предпросмотр,подтвердить';

  @override
  String confirmSubmitTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выполнить $count операторов?',
      few: 'Выполнить $count оператора?',
      one: 'Выполнить $count оператор?',
    );
    return '$_temp0';
  }

  @override
  String get confirmSubmitWarning => 'Они запишут изменения в базу данных.';

  @override
  String get menuFile => 'Файл';

  @override
  String get menuEdit => 'Правка';

  @override
  String get menuView => 'Вид';

  @override
  String get menuQuery => 'Запрос';

  @override
  String get menuWindow => 'Окно';

  @override
  String get settingsCategoryExplorer => 'Дерево базы данных';

  @override
  String get settingsExplorerDescription =>
      'Как дерево слева показывает источники данных и их содержимое.';

  @override
  String get settingGroupTablesTitle => 'Группировать таблицы по префиксу';

  @override
  String get settingGroupTablesDescription =>
      'Папка из 30 таблиц и больше собирает в группы таблицы с одинаковым началом имени, например members_….';

  @override
  String get settingGroupTablesKeywords =>
      'префикс,группа,папка,дерево,таблицы';

  @override
  String get settingGroupTabsTitle => 'Группировать вкладки по источнику';

  @override
  String get settingGroupTabsDescription =>
      'Над вкладками каждого источника в колонке стоит его имя.';

  @override
  String get settingGroupTabsKeywords =>
      'группа,источник,подключение,вкладки,колонка,заголовок';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Только для вкладок в колонке справа: выберите расположение вкладок «Справа».';

  @override
  String get settingWindowButtonsTitle => 'Кнопки окна';

  @override
  String get settingWindowButtonsDescription =>
      'Кнопки в заголовке окна. В тайловых оконных менеджерах окна редко сворачивают и разворачивают, и может хватить одной кнопки «Закрыть».';

  @override
  String get settingWindowButtonsKeywords =>
      'заголовок, свернуть, развернуть, закрыть, скрыть, тайловый, оконный менеджер, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Заголовок этого окна и его кнопки рисует рабочий стол.';
}
