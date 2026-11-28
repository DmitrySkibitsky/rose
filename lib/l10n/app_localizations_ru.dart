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
      'Панели, вкладки, меню и диалоги. «Как в системе» — шрифт интерфейса рабочего стола.';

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
  String get settingInterfaceScaleDescription =>
      'Размер всего интерфейса. Ctrl+= и Ctrl+- меняют масштаб, Ctrl+0 сбрасывает.';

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
      'Текст в таблице данных. «Как в системе» — шрифт интерфейса рабочего стола.';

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
      'Редактор SQL и SQL в других местах: фильтры, DDL, значения. «Как в системе» — моноширинный шрифт рабочего стола.';

  @override
  String get settingEditorFontKeywords =>
      'консоль, код, моноширинный, редактор';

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
  String get settingsButtonTooltip => 'Настройки (Ctrl+Alt+S)';

  @override
  String get allTabsTooltip => 'Все вкладки';

  @override
  String get noMatchingTabs => 'Вкладки не найдены';

  @override
  String get closeTabTooltip => 'Закрыть (Ctrl+F4)';

  @override
  String get numberSmaller => 'Меньше';

  @override
  String get numberLarger => 'Больше';

  @override
  String get fileTypeAll => 'Все файлы';

  @override
  String get fileTypeSqlite => 'Базы данных SQLite';

  @override
  String get cancel => 'Отмена';

  @override
  String get close => 'Закрыть';

  @override
  String get copy => 'Копировать';

  @override
  String get save => 'Сохранить';

  @override
  String get search => 'Поиск';

  @override
  String get renameDataSourceTitle => 'Переименовать источник данных';

  @override
  String get rename => 'Переименовать';

  @override
  String get explorerTitle => 'База данных';

  @override
  String get addDataSourceTooltip => 'Добавить источник данных';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return 'Файл $driver…  (Ctrl+O)';
  }

  @override
  String get openSqliteFile => 'Открыть файл SQLite…';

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
  String get nothingFound => 'Ничего не найдено';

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
  String get runQueryHint => 'Выполните запрос с помощью Ctrl+Enter';

  @override
  String get noRows => 'Нет строк';

  @override
  String get noRowsMatchFilter => 'Нет строк, подходящих под фильтр';

  @override
  String runningRows(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки',
      many: 'строк',
      few: 'строки',
      one: 'строка',
    );
    return 'Выполнение… $rows $_temp0';
  }

  @override
  String rowsFetchedMore(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'строки получено',
      many: 'строк получено',
      few: 'строки получены',
      one: 'строка получена',
    );
    return '$rows $_temp0, есть ещё';
  }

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
  String get queryFailed => 'Ошибка';

  @override
  String get queryCancelled => 'отменено';

  @override
  String statementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выражения',
      many: '$count выражений',
      few: '$count выражения',
      one: '$count выражение',
    );
    return '$_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms мс';
  }

  @override
  String get fetchMore => 'Получить ещё';

  @override
  String get fetchAll => 'Получить все';

  @override
  String get valuePanelTooltip => 'Панель значения (Shift+Enter)';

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
  String get reloadTooltip => 'Перезагрузить (Ctrl+Enter)';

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
  String get stopTooltip => 'Остановить (Ctrl+F2)';

  @override
  String get addRowTooltip => 'Добавить строку (Alt+Insert)';

  @override
  String get deleteRowsTooltip =>
      'Удалить или восстановить выбранные строки (Ctrl+Y)';

  @override
  String get revertTooltip => 'Отменить изменения (Ctrl+Alt+Z)';

  @override
  String get previewChangesTooltip => 'Просмотреть изменения';

  @override
  String get submitTooltip => 'Применить (Ctrl+Enter)';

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
      'У таблицы нет первичного ключа: строки нельзя различить, поэтому редактирование отключено.';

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
  String get runStatementTooltip =>
      'Выполнить выражение под курсором (Ctrl+Enter)';

  @override
  String get runAllTooltip => 'Выполнить все выражения (Ctrl+Shift+Enter)';

  @override
  String get historyTooltip => 'История запросов (Ctrl+H)';

  @override
  String get historyTitle => 'История запросов';

  @override
  String get historyEmpty =>
      'В этом источнике данных ещё не выполнялись запросы';

  @override
  String get nothingMatches => 'Нет совпадений';

  @override
  String get insert => 'Вставить';

  @override
  String ddlTitle(String table) {
    return 'DDL $table';
  }

  @override
  String get reading => 'Чтение…';

  @override
  String get pendingChangesTitle => 'Ожидающие изменения';

  @override
  String pendingChangesAuto(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выражения, выполняются в одной транзакции и фиксируются.',
      many: '$count выражений, выполняются в одной транзакции и фиксируются.',
      few: '$count выражения, выполняются в одной транзакции и фиксируются.',
      one: '$count выражение, выполняется в одной транзакции и фиксируется.',
    );
    return '$_temp0';
  }

  @override
  String pendingChangesManual(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count выражения, выполняются в открытой транзакции; зафиксируйте или откатите её позже.',
      many:
          '$count выражений, выполняются в открытой транзакции; зафиксируйте или откатите её позже.',
      few:
          '$count выражения, выполняются в открытой транзакции; зафиксируйте или откатите её позже.',
      one:
          '$count выражение, выполняется в открытой транзакции; зафиксируйте или откатите её позже.',
    );
    return '$_temp0';
  }

  @override
  String get submit => 'Применить';

  @override
  String get valueTitle => 'Значение';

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
  String matchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count совпадения',
      many: '$count совпадений',
      few: '$count совпадения',
      one: '$count совпадение',
      zero: 'Нет совпадений',
    );
    return '$_temp0';
  }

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
}
