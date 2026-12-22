// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get settingsCategoryAppearance => '外观';

  @override
  String get settingsCategoryTabs => '标签页';

  @override
  String get settingsCategoryDataViews => '数据视图';

  @override
  String get settingsCategoryEditor => 'SQL 编辑器';

  @override
  String get systemDefault => '跟随系统';

  @override
  String get settingLanguageTitle => '语言';

  @override
  String get settingLanguageDescription => '界面语言。“跟随系统”使用桌面的语言。';

  @override
  String get settingLanguageKeywords => '语言, 语种, 翻译, 本地化, 界面语言, 中文';

  @override
  String get settingThemeTitle => '主题';

  @override
  String get settingThemeDescription => '浅色或深色，或跟随系统。';

  @override
  String get settingThemeKeywords => '颜色, 深色模式, 暗色, 夜间, 外观';

  @override
  String get themeModeSystem => '跟随系统';

  @override
  String get themeModeLight => '浅色';

  @override
  String get themeModeDark => '深色';

  @override
  String get settingLightSchemeTitle => '浅色配色方案';

  @override
  String get settingLightSchemeDescription => '浅色主题下界面、数据网格和 SQL 编辑器的颜色。';

  @override
  String get settingDarkSchemeTitle => '深色配色方案';

  @override
  String get settingDarkSchemeDescription => '深色主题下界面、数据网格和 SQL 编辑器的颜色。';

  @override
  String get settingSchemeKeywords => '颜色, 配色, 调色板, 语法, 高亮';

  @override
  String get settingHighContrastTitle => '高对比度';

  @override
  String get settingHighContrastDescription => '在任一配色方案中提高文本、线条和语法颜色的对比度。';

  @override
  String get settingHighContrastKeywords => '对比度, 无障碍, 辅助功能, 可读性, 颜色';

  @override
  String get settingInterfaceFontTitle => '界面字体';

  @override
  String get settingInterfaceFontDescription =>
      '面板、标签页、菜单和对话框。默认使用应用自带的 Inter。';

  @override
  String get settingFontKeywords => '字体, 字型, 文字, 文本';

  @override
  String get settingInterfaceFontSizeTitle => '界面字号';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return '面板、标签页、菜单和对话框，范围 $min 到 $max；表格和 SQL 编辑器另有设置。';
  }

  @override
  String get settingFontSizeKeywords => '字号, 字体大小, 文字, 磅, 放大, 缩小';

  @override
  String get settingInterfaceScaleTitle => '界面缩放';

  @override
  String get settingInterfaceScaleDescription => '整个界面的大小。';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return '整个界面的大小。$zoomIn 和 $zoomOut 缩放，$reset 重置。';
  }

  @override
  String get settingInterfaceScaleKeywords => '缩放, 放大, 缩小, 比例, 大小';

  @override
  String get settingTabPlacementTitle => '标签页位置';

  @override
  String get settingTabPlacementDescription =>
      '在打开的标签页上方显示一行标签，或在右侧显示一列可调整宽度的标签。';

  @override
  String get settingTabPlacementKeywords => '位置, 布局, 侧边, 垂直, 水平';

  @override
  String get tabPlacementTop => '顶部';

  @override
  String get tabPlacementRight => '右侧';

  @override
  String get settingGridFontTitle => '字体';

  @override
  String get settingGridFontDescription => '数据网格中的文本。默认使用应用自带的 JetBrains Mono。';

  @override
  String get settingGridFontKeywords => '网格, 表格, 数据';

  @override
  String get settingGridFontSizeTitle => '字号';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return '数据网格中的文本，范围 $min 到 $max；SQL 编辑器比它大一磅。';
  }

  @override
  String get settingRowHeightTitle => '行高';

  @override
  String get settingRowHeightDescription => '数据网格中一行的高度，单位为逻辑像素；不会小于字号所需的高度。';

  @override
  String get settingRowHeightKeywords => '行, 间距, 密度, 紧凑';

  @override
  String get settingPageSizeTitle => '页面大小';

  @override
  String get settingPageSizeDescription => '查询暂停前获取的行数；表标签页可以单独设置。';

  @override
  String get settingPageSizeKeywords => '限制, 获取, 分页, 翻页, 结果';

  @override
  String get pageSizeAll => '全部';

  @override
  String get settingEditorFontTitle => '字体';

  @override
  String get settingEditorFontDescription =>
      'SQL 编辑器及其他位置的 SQL：筛选、DDL、值。默认使用应用自带的 JetBrains Mono。';

  @override
  String get settingEditorFontKeywords => '控制台, 代码, 等宽';

  @override
  String get settingSoftWrapTitle => '长行自动换行';

  @override
  String get settingSoftWrapDescription =>
      'SQL 编辑器放不下的行在下方继续显示；关闭后编辑器横向滚动，长脚本中滚动条保持准确。';

  @override
  String get settingSoftWrapKeywords => '换行, 自动换行, 长行';

  @override
  String get settingInlineHintsTitle => '在语句中显示名称';

  @override
  String get settingInlineHintsDescription =>
      '在 SQL 编辑器中，于值前显示它写入的列，于字面量前显示它传入的参数。';

  @override
  String get settingInlineHintsKeywords => '提示, 内嵌提示, 参数名, 列名, insert';

  @override
  String settingsNoMatch(String query) {
    return '没有与“$query”匹配的设置';
  }

  @override
  String get settingsSearchHint => '搜索设置';

  @override
  String get clearSearchTooltip => '清除 (Esc)';

  @override
  String get fontSearchHint => '搜索字体';

  @override
  String get fontListFailed => '无法列出已安装的字体。';

  @override
  String get fontNoMatch => '没有匹配的字体。';

  @override
  String get tabSearchHint => '搜索标签页';

  @override
  String get noTabsHint => '双击数据源打开控制台，或双击表查看其数据';

  @override
  String get settingsButtonTooltip => '设置';

  @override
  String get hideSettingsCategoriesTooltip => '隐藏类别';

  @override
  String get showSettingsCategoriesTooltip => '显示类别';

  @override
  String get allTabsTooltip => '所有标签页';

  @override
  String get noMatchingTabs => '没有匹配的标签页';

  @override
  String get closeTabTooltip => '关闭';

  @override
  String get fileTypeAll => '所有文件';

  @override
  String get fileTypeSqlite => 'SQLite 数据库';

  @override
  String get fileTypeAccess => 'Microsoft Access 数据库';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite 需要访问此文件所在的文件夹，但 Flatpak 不允许 Rosebase 打开它。请在终端中允许该文件夹，然后重新启动 Rosebase：flatpak override --user --filesystem=<文件夹> dev.rosebase.rosebase';

  @override
  String get cancel => '取消';

  @override
  String get close => '关闭';

  @override
  String get copy => '复制';

  @override
  String get editorCut => '剪切';

  @override
  String get editorPaste => '粘贴';

  @override
  String get editorUndo => '撤销';

  @override
  String get editorRedo => '重做';

  @override
  String get save => '保存';

  @override
  String get search => '搜索';

  @override
  String get renameDataSourceTitle => '重命名数据源';

  @override
  String get rename => '重命名';

  @override
  String get addDataSourceTooltip => '添加数据源';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver 文件…';
  }

  @override
  String get openSqliteFile => '打开数据库文件…';

  @override
  String get treeSearchHint => '搜索数据库';

  @override
  String get treeNoTables => '没有表';

  @override
  String get treeTables => '表';

  @override
  String get treeViews => '视图';

  @override
  String get treeRoutines => '例程';

  @override
  String get treeIndexes => '索引';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => '唯一';

  @override
  String get loading => '正在加载…';

  @override
  String get chooseSchemasTooltip => '选择要显示的模式';

  @override
  String get chooseDatabasesTooltip => '选择要显示的数据库';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown / $all';
  }

  @override
  String get actionOpenConsole => '打开控制台';

  @override
  String get actionRefresh => '刷新';

  @override
  String get actionEdit => '编辑…';

  @override
  String get actionRename => '重命名…';

  @override
  String get actionRemove => '移除';

  @override
  String get actionOpenData => '打开数据';

  @override
  String get shownSchemas => '显示的模式';

  @override
  String get allSchemas => '所有模式';

  @override
  String get shownDatabases => '显示的数据库';

  @override
  String get allDatabases => '所有数据库';

  @override
  String fillIn(String fields) {
    return '请填写：$fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return '已连接 · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return '无法将密码保存到密钥环：$error';
  }

  @override
  String editSourceTitle(String driver) {
    return '编辑 $driver 数据源';
  }

  @override
  String newSourceTitle(String driver) {
    return '新建 $driver 数据源';
  }

  @override
  String get fieldName => '名称';

  @override
  String get fieldHost => '主机';

  @override
  String get fieldPort => '端口';

  @override
  String get fieldDatabase => '数据库';

  @override
  String get fieldUser => '用户';

  @override
  String get fieldPassword => '密码';

  @override
  String get fieldDefaultSchema => '默认模式';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => '无：表名需带上数据库名';

  @override
  String get passwordUnchangedHint => '未更改';

  @override
  String get passwordInKeyring => '密码保存在桌面密钥环中。';

  @override
  String get testConnection => '测试连接';

  @override
  String copiedTruncated(String size, int rows) {
    return '已复制 $rows 行中的前 $size 个单元格：选区超出了复制上限';
  }

  @override
  String copiedCells(String size) {
    return '已复制 $size 个单元格';
  }

  @override
  String get connecting => '正在连接…';

  @override
  String cannotOpen(String name, String error) {
    return '无法打开 $name：$error';
  }

  @override
  String get running => '正在运行…';

  @override
  String get noResultSet => '查询未返回结果集';

  @override
  String runQueryHint(String shortcut) {
    return '按 $shortcut 运行查询';
  }

  @override
  String get noRows => '没有行';

  @override
  String get noRowsMatchFilter => '没有符合筛选条件的行';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行',
    );
    return '影响了 $rows $_temp0';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => '值面板 (Shift+Enter)';

  @override
  String get viewOptionsTooltip => '视图选项';

  @override
  String get viewTranspose => '转置';

  @override
  String errorPosition(int line, int column) {
    return '第 $line 行，第 $column 列';
  }

  @override
  String get error => '错误';

  @override
  String errorAt(String position) {
    return '错误位置：$position';
  }

  @override
  String cannotCount(String error) {
    return '无法计数：$error';
  }

  @override
  String get fileTypeDelimited => 'CSV 和 TSV 文件';

  @override
  String cannotRead(String path, String reason) {
    return '无法读取 $path：$reason';
  }

  @override
  String get csvUnclosedQuote => '带引号的字段未闭合';

  @override
  String get csvQuoteInUnquotedField => '未加引号的字段中出现引号';

  @override
  String get csvTextAfterQuotedField => '带引号的字段后有多余文本';

  @override
  String fileIsEmpty(String path) {
    return '$path 为空';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return '$table 中没有这些列：$columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return '第 $row 行有 $fields 个字段，而表头有 $header 个';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '已添加 $_temp0：提交后才会写入表中';
  }

  @override
  String get submitBeforeSorting => '请先提交或撤销更改，再对行排序';

  @override
  String get zeroRows => '0 行';

  @override
  String get ofCounting => '共 …';

  @override
  String ofTotal(String total) {
    return '共 $total';
  }

  @override
  String ofAtLeast(String total) {
    return '共 $total+';
  }

  @override
  String get changesNotWritten => '更改未写入';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get firstPage => '第一页';

  @override
  String get previousPage => '上一页';

  @override
  String get nextPage => '下一页';

  @override
  String get lastPage => '最后一页';

  @override
  String get pageSize => '页面大小';

  @override
  String get countRows => '统计行数';

  @override
  String get reloadTooltip => '重新加载';

  @override
  String get autoRefresh => '自动刷新';

  @override
  String autoRefreshEvery(String interval) {
    return '每 $interval 自动刷新';
  }

  @override
  String get autoRefreshOff => '关闭';

  @override
  String everyInterval(String interval) {
    return '每 $interval';
  }

  @override
  String get stopTooltip => '停止';

  @override
  String get addRowTooltip => '添加行';

  @override
  String get deleteRowsTooltip => '删除或恢复所选行';

  @override
  String get revertTooltip => '撤销更改';

  @override
  String get previewChangesTooltip => '预览更改';

  @override
  String get tablePanelChanges => '更改';

  @override
  String queryConsoleTitle(String table) {
    return '$table 的控制台';
  }

  @override
  String get toConsole => '到控制台';

  @override
  String get toConsoleTooltip => '将查询添加到该表控制台的末尾';

  @override
  String get submitTooltip => '提交';

  @override
  String get transactionAuto => 'Tx：自动';

  @override
  String get transactionManual => 'Tx：手动';

  @override
  String get commit => '提交事务';

  @override
  String get rollback => '回滚';

  @override
  String get importTooltip => '从 CSV 或 TSV 文件导入行';

  @override
  String get blockedDefinitionLoading => '正在读取表定义…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return '无法读取表定义：$error';
  }

  @override
  String get blockedNoPrimaryKey => '该表没有主键，也没有可用于查找行的列，因此已禁用编辑。';

  @override
  String get rowsFoundByValues => '该表没有主键：按行的所有值查找行。匹配到多个相同行的更改会被拒绝。';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return '结果中缺少键列 $columns。';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\n更改了 $changed 行而不是一行，因此未写入任何内容。该行可能在读取后已被修改：请重新加载后重试。';
  }

  @override
  String get refusedNotConnected => '未连接';

  @override
  String get refusedQueryRunning => '查询正在运行';

  @override
  String get runStatementTooltip => '运行光标处的语句';

  @override
  String get runAllTooltip => '运行所有语句';

  @override
  String get historyTooltip => '查询历史记录';

  @override
  String get historyEmpty => '尚未在此数据源上运行过查询';

  @override
  String get historyEmptyTab => '此标签页尚未运行任何查询';

  @override
  String get nothingMatches => '没有匹配项';

  @override
  String get insert => '插入';

  @override
  String get valueTitle => '值';

  @override
  String get recordTitle => '记录';

  @override
  String get openInValueTab => '在“值”标签页中打开';

  @override
  String get selectCell => '请选择单元格';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · 第 $row 行';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个字符',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return '显示前 $count 个字符';
  }

  @override
  String get formatJson => '格式化 JSON';

  @override
  String get rawValue => '原始';

  @override
  String cannotSave(String reason) {
    return '无法保存：$reason';
  }

  @override
  String overwriteTitle(String name) {
    return '替换 $name？';
  }

  @override
  String get overwriteWarning => '文件已存在，其内容将丢失。';

  @override
  String get actionReplace => '替换';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '已将 $_temp0保存到 $path';
  }

  @override
  String get export => '导出';

  @override
  String get exportSqlInserts => 'SQL INSERT 语句';

  @override
  String get pickerToggleTooltip => '显示或隐藏选择器 (Alt+Down)';

  @override
  String get pickerNow => '现在';

  @override
  String get pickerToday => '今天';

  @override
  String get pickerCloseTooltip => '关闭选择器并直接输入值 (Esc)';

  @override
  String get previousMonth => '上个月';

  @override
  String get nextMonth => '下个月';

  @override
  String get previousYear => '上一年';

  @override
  String get nextYear => '下一年';

  @override
  String get earlierYears => '更早的年份';

  @override
  String get laterYears => '更晚的年份';

  @override
  String get chooseMonth => '选择月份';

  @override
  String get chooseYear => '选择年份';

  @override
  String get settingsTabTitle => '设置';

  @override
  String get keyringDismissed => '密钥环提示已被关闭';

  @override
  String get defaultSchemaTag => '默认';

  @override
  String get monospaceTag => '等宽';

  @override
  String get settingsCategoryKeymap => '快捷键';

  @override
  String get keymapKeywords => '快捷键, 键盘快捷键, 热键, 按键绑定, 键盘';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => '用 ▶ 按钮运行查询';

  @override
  String get noShortcut => '无快捷键';

  @override
  String get addShortcutTooltip => '添加快捷键';

  @override
  String removeShortcutTooltip(String shortcut) {
    return '移除 $shortcut';
  }

  @override
  String get resetShortcutsTooltip => '恢复默认快捷键';

  @override
  String get pressShortcut => '请按快捷键…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut 需要配合 $control、$alt 或 $meta';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut 已分配给“$command”。';
  }

  @override
  String get reassignShortcut => '重新分配';

  @override
  String get findByShortcutTooltip => '按快捷键查找操作';

  @override
  String shortcutNotBound(String shortcut) {
    return '没有操作使用 $shortcut';
  }

  @override
  String get commandOpenFileTitle => '打开文件';

  @override
  String get commandOpenFileDescription => '选择要添加为数据源的数据库文件，或要在控制台中编辑的 SQL 文件。';

  @override
  String get commandGlobalSearchTitle => '随处搜索';

  @override
  String get commandGlobalSearchDescription => '查找数据源、已读取的表和列、打开的标签页以及设置。';

  @override
  String get commandNewConsoleTitle => '新建控制台';

  @override
  String get commandNewConsoleDescription => '在当前标签页的数据源上打开控制台。';

  @override
  String get commandSaveFileTitle => '保存';

  @override
  String get commandSaveFileDescription => '将控制台的文本保存到其 SQL 文件，或询问保存位置。';

  @override
  String get commandSaveFileAsTitle => '另存为';

  @override
  String get commandSaveFileAsDescription => '将控制台的文本保存到新的 SQL 文件，此后控制台编辑该文件。';

  @override
  String get fileTypeSql => 'SQL 文件';

  @override
  String get unsavedChanges => '未保存的更改';

  @override
  String get closeUnsavedTitle => '不保存就关闭？';

  @override
  String get closeUnsavedWarning => '这些文件未保存的更改将丢失：';

  @override
  String get sqlFileNeedsSource => '请先添加数据源：SQL 文件在数据源的控制台中打开。';

  @override
  String get dropFilesHint => '拖放 SQL 文件或数据库文件以打开';

  @override
  String get commandCloseTabTitle => '关闭标签页';

  @override
  String get commandCloseTabDescription => '关闭当前标签页。';

  @override
  String get commandNextTabTitle => '下一个标签页';

  @override
  String get commandNextTabDescription => '切换到下一个标签页。';

  @override
  String get commandPreviousTabTitle => '上一个标签页';

  @override
  String get commandPreviousTabDescription => '切换到上一个标签页。';

  @override
  String get commandRunQueryTitle => '运行';

  @override
  String get commandRunQueryDescription => '运行光标处的语句。在表标签页中，提交待处理的更改或重新加载行。';

  @override
  String get commandRunScriptTitle => '全部运行';

  @override
  String get commandRunScriptDescription => '运行控制台中的所有语句。';

  @override
  String get commandStopQueryTitle => '停止';

  @override
  String get commandStopQueryDescription => '停止正在运行的查询。';

  @override
  String get commandOpenHistoryTitle => '查询历史';

  @override
  String get commandOpenHistoryDescription => '显示在控制台中运行过的查询。';

  @override
  String get commandRefreshSchemaTitle => '刷新数据库树';

  @override
  String get commandRefreshSchemaDescription => '重新加载当前标签页数据源的树。';

  @override
  String get commandToggleSoftWrapTitle => '切换自动换行';

  @override
  String get commandToggleSoftWrapDescription => '让 SQL 编辑器的长行自动换行，或改为横向滚动。';

  @override
  String get commandFormatSqlTitle => '格式化 SQL';

  @override
  String get commandFormatSqlDescription =>
      '将选中内容或控制台全部文本排版以便阅读：子句各占一行，列表每行一项。';

  @override
  String get commandCompactSqlTitle => '压缩 SQL';

  @override
  String get commandCompactSqlDescription => '将选中内容或控制台全部文本的每条语句放在一行。';

  @override
  String get commandExplainPlanTitle => '执行计划';

  @override
  String get commandExplainPlanDescription => '显示数据库将如何执行所选内容或光标处的语句。';

  @override
  String get consoleNoDatabaseWarning => '不带架构的表名将无法解析';

  @override
  String get runThisStatement => '运行此语句';

  @override
  String editorLineColumn(int line, int column) {
    return '第 $line 行，第 $column 列';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return '语句 $index/$count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => '设置';

  @override
  String get commandOpenSettingsDescription => '打开设置。';

  @override
  String get commandNextBlockTitle => '下一个区域';

  @override
  String get commandNextBlockDescription =>
      '将键盘焦点移到窗口的下一部分：数据库树、标签页、工具栏、编辑器、表格。';

  @override
  String get commandPreviousBlockTitle => '上一个区域';

  @override
  String get commandPreviousBlockDescription => '将键盘焦点移到窗口的上一部分。';

  @override
  String get commandGoToExplorerTitle => '转到数据库树';

  @override
  String get commandGoToExplorerDescription => '将键盘焦点移到数据库树；如已隐藏则将其显示。';

  @override
  String get commandGoToTabsTitle => '转到标签页';

  @override
  String get commandGoToTabsDescription =>
      '将键盘焦点移到标签页列表：方向键切换标签页，输入可搜索，Enter 进入标签页。';

  @override
  String get commandGoToToolbarTitle => '转到工具栏';

  @override
  String get commandGoToToolbarDescription =>
      '将键盘焦点移到标签页内容上方的第一个按钮；按 Tab 依次切换按钮。';

  @override
  String get commandGoToEditorTitle => '转到编辑器';

  @override
  String get commandGoToEditorDescription => '将键盘焦点移到控制台的 SQL 编辑器或表的筛选条件。';

  @override
  String get commandGoToGridTitle => '转到表格';

  @override
  String get commandGoToGridDescription => '将键盘焦点移到行表格。';

  @override
  String get commandZoomInTitle => '放大';

  @override
  String get commandZoomInDescription => '放大整个界面。';

  @override
  String get commandZoomOutTitle => '缩小';

  @override
  String get commandZoomOutDescription => '缩小整个界面。';

  @override
  String get commandZoomResetTitle => '重置缩放';

  @override
  String get commandZoomResetDescription => '以 100% 显示界面。';

  @override
  String get commandShowContextMenuTitle => '打开上下文菜单';

  @override
  String get commandShowContextMenuDescription => '打开所选项的菜单，与右键单击它相同。';

  @override
  String get commandAddRowTitle => '添加行';

  @override
  String get commandAddRowDescription => '向正在编辑的表添加一行。';

  @override
  String get commandDeleteRowsTitle => '删除行';

  @override
  String get commandDeleteRowsDescription => '将所选行标记为删除，或将其恢复。';

  @override
  String get commandSetNullTitle => '设为 NULL';

  @override
  String get commandSetNullDescription => '将所选单元格设为 NULL。';

  @override
  String get commandRevertChangesTitle => '撤销更改';

  @override
  String get commandRevertChangesDescription => '丢弃表的待处理更改。';

  @override
  String get commandSelectAllCellsTitle => '全选单元格';

  @override
  String get commandSelectAllCellsDescription => '选择表格的所有行和列。';

  @override
  String get commandCopyCellsTitle => '复制单元格';

  @override
  String get commandCopyCellsDescription => '以制表符分隔复制所选单元格。';

  @override
  String get commandEditCellTitle => '编辑单元格';

  @override
  String get commandEditCellDescription => '在当前单元格中打开编辑器。';

  @override
  String get cellMenuCopyAs => '复制为';

  @override
  String get cellMenuFilter => '按值筛选';

  @override
  String get cellMenuRevertValues => '还原值';

  @override
  String get cellMenuShowValue => '显示值';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '克隆 $count 行',
      one: '克隆行',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 行',
      one: '删除行',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '恢复 $count 行',
      one: '恢复行',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => '转到列';

  @override
  String get columnListSearchHint => '搜索列';

  @override
  String get columnListPrimaryKey => '主键';

  @override
  String get globalSearchHint => '数据源、表、列、标签页、设置';

  @override
  String get globalSearchPrompt => '输入以搜索。按 Tab 切换类别。';

  @override
  String get nothingFound => '未找到任何内容';

  @override
  String globalSearchNotSearched(String sources) {
    return '未搜索：$sources。读取其架构后（例如在数据库树中展开）即可找到其中的表和列。';
  }

  @override
  String get searchCategoryAll => '全部';

  @override
  String get searchCategoryDataSources => '数据源';

  @override
  String get searchCategoryTables => '表';

  @override
  String get searchCategoryColumns => '列';

  @override
  String get searchCategoryTabs => '打开的标签页';

  @override
  String get searchCategorySettings => '设置';

  @override
  String get consoleOutputTab => '数据库输出';

  @override
  String get consoleHistoryTab => '历史';

  @override
  String get historyRunAgain => '再次运行';

  @override
  String get consoleMessagesTab => '消息';

  @override
  String get consoleOutputTitle => '输出';

  @override
  String get consoleMaximizeOutput => '最大化输出';

  @override
  String get consoleRestoreOutput => '还原输出';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条语句',
      one: '1 条语句',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个错误',
      one: '1 个错误',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行',
      one: '行',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行',
      one: '行',
    );
    return '前 $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => '错误';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行',
      one: '行',
    );
    return '已更改 $rows $_temp0';
  }

  @override
  String get consoleErrorTitle => '错误';

  @override
  String consoleErrorCodeTitle(String code) {
    return '错误 $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return '第 $index 条语句，第 $line 行。';
  }

  @override
  String get consoleErrorBefore => '它之前的语句已执行。';

  @override
  String consoleGoToLine(int line) {
    return '转到第 $line 行';
  }

  @override
  String get consoleCopyError => '复制错误';

  @override
  String get consoleNoMessages => '暂无消息';

  @override
  String get consoleHintRun => '运行光标处的语句';

  @override
  String get consoleHintRunAll => '运行整个脚本';

  @override
  String get consoleHintExplain => '显示其执行计划';

  @override
  String get consoleHintGutterRuns => '在行号旁运行一条语句';

  @override
  String get commandToggleOutputTitle => '显示或隐藏输出';

  @override
  String get commandToggleOutputDescription => '隐藏控制台编辑器下方的输出，或再次显示。';

  @override
  String get consoleCutNote => '其后还运行了其他语句，因此只读取了第一页的行：单独运行它以获取其余行。';

  @override
  String get consoleHideResults => '折叠结果';

  @override
  String get consoleShowResults => '展开结果';

  @override
  String get historyScopeTab => '此标签页';

  @override
  String get historyScopeDataSource => '整个数据源';

  @override
  String get historyScopeTooltip => '显示哪些查询';

  @override
  String get columnMenuCopyName => '复制列名';

  @override
  String get columnMenuPin => '固定列';

  @override
  String get columnMenuUnpin => '取消固定列';

  @override
  String get columnMenuPinUpTo => '固定到此列';

  @override
  String get columnMenuUnpinAll => '取消固定所有列';

  @override
  String get columnMenuHide => '隐藏列';

  @override
  String get columnMenuHideOthers => '隐藏其他列';

  @override
  String get columnMenuShowAll => '显示所有列';

  @override
  String get columnMenuFitToWindow => '列适应窗口';

  @override
  String get columnMenuResetWidths => '重置列宽';

  @override
  String get columnMenuSortAscending => 'ORDER BY 升序';

  @override
  String get columnMenuSortDescending => 'ORDER BY 降序';

  @override
  String get tabMenuClose => '关闭';

  @override
  String get tabMenuCloseOthers => '关闭其他标签页';

  @override
  String get tabMenuCloseAll => '关闭所有标签页';

  @override
  String get tabMenuCloseBelow => '关闭下方标签页';

  @override
  String get tabMenuCloseRight => '关闭右侧标签页';

  @override
  String get tabMenuCopyReference => '复制引用';

  @override
  String get tabMenuPin => '固定标签页';

  @override
  String get tabMenuUnpin => '取消固定标签页';

  @override
  String get tabMenuReopenClosed => '重新打开已关闭的标签页';

  @override
  String get tabMenuExport => '将数据导出到文件';

  @override
  String get unpinTabTooltip => '取消固定';

  @override
  String get commandReopenClosedTabTitle => '重新打开已关闭的标签页';

  @override
  String get commandReopenClosedTabDescription => '重新打开最后关闭的标签页。';

  @override
  String get tabMenuUnpinAll => '取消固定所有标签页';

  @override
  String get actionModifyTable => '修改表…';

  @override
  String get actionModifyColumn => '修改列…';

  @override
  String get actionModifyIndex => '修改索引…';

  @override
  String get actionNew => '新建';

  @override
  String get actionDrop => '删除…';

  @override
  String get actionCopyName => '复制名称';

  @override
  String get copyQualifiedName => '限定名称';

  @override
  String get actionTruncate => '清空…';

  @override
  String dropTableTitle(String name) {
    return '删除表 $name？';
  }

  @override
  String dropViewTitle(String name) {
    return '删除视图 $name？';
  }

  @override
  String truncateTitle(String name) {
    return '删除 $name 的所有行？';
  }

  @override
  String get dropTableWarning => '表及其所有行将被删除，相关标签页将关闭。此操作无法撤销。';

  @override
  String get dropViewWarning => '视图将被删除，相关标签页将关闭。此操作无法撤销。';

  @override
  String get truncateWarning => '表会保留，其所有行将被删除。此操作无法撤销。';

  @override
  String get dropCascade => 'CASCADE：同时删除依赖它的所有对象，例如视图和外键';

  @override
  String get truncateCascade => 'CASCADE：同时删除引用它的表中的所有行';

  @override
  String get dropConfirm => '删除';

  @override
  String get truncateConfirm => '清空';

  @override
  String removeSourceTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get removeSourceWarning => '数据源及其连接设置和保存的密码将从列表中移除。数据库本身不会改变。';

  @override
  String get consoleSourceTooltip => '运行查询的数据源';

  @override
  String get consoleWhereTooltip => '查询的运行位置';

  @override
  String get consoleDatabaseTooltip => '查询运行所在的数据库；查询中的 USE 会更改它';

  @override
  String get consoleSchemaTooltip => '查询运行所在的模式；查询中的 SET search_path 会更改它';

  @override
  String get consoleNoDatabase => '无数据库';

  @override
  String structureTabTitle(String name) {
    return '修改 $name';
  }

  @override
  String get structureFolderColumns => '列';

  @override
  String get structureFolderKeys => '键';

  @override
  String get structureFolderForeignKeys => '外键';

  @override
  String get structureFolderIndexes => '索引';

  @override
  String get structureFolderChecks => '检查约束';

  @override
  String get structureFolderTriggers => '触发器';

  @override
  String get structureKindColumn => '列';

  @override
  String get structureKindKey => '键';

  @override
  String get structureKindForeignKey => '外键';

  @override
  String get structureKindIndex => '索引';

  @override
  String get structureKindCheck => '检查约束';

  @override
  String get structureKindTrigger => '触发器';

  @override
  String get structureAdd => '添加';

  @override
  String get structureRemove => '移除';

  @override
  String get structureDuplicate => '复制';

  @override
  String get structureMoveUp => '上移';

  @override
  String get structureMoveDown => '下移';

  @override
  String get structureUnnamed => '未命名';

  @override
  String get structureAutoIncrementTag => '自增';

  @override
  String get structureName => '名称';

  @override
  String get structureComment => '注释';

  @override
  String get structureEngine => '引擎';

  @override
  String get structureCollation => '排序规则';

  @override
  String get structureNextAutoIncrement => '下一个自增值';

  @override
  String get structureOptions => '选项';

  @override
  String get structureDataType => '数据类型';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => '自增';

  @override
  String get structureColumnKind => '列类型';

  @override
  String get structureColumnKindNormal => '普通';

  @override
  String get structureColumnKindVirtual => '生成列，虚拟';

  @override
  String get structureColumnKindStored => '生成列，存储';

  @override
  String get structureDefault => '默认表达式';

  @override
  String get structureExpression => '表达式';

  @override
  String get structureHidden => '隐藏';

  @override
  String get structureOnUpdate => '更新时';

  @override
  String get structureColumns => '列';

  @override
  String get structurePrimaryKey => '主键';

  @override
  String get structureUnique => '唯一';

  @override
  String get structureTargetTable => '目标表';

  @override
  String get structureTargetColumns => '目标列';

  @override
  String get structureOnDelete => '删除时';

  @override
  String get structureCondition => '条件';

  @override
  String get structureTiming => '时机';

  @override
  String get structureEvents => '事件';

  @override
  String get structureForEachRow => '逐行';

  @override
  String get structureBody => '主体';

  @override
  String get structureAddColumnTo => '添加列';

  @override
  String structureRemoveColumnFrom(String column) {
    return '移除 $column';
  }

  @override
  String get structurePreview => '预览';

  @override
  String get structureNoChanges => '无更改';

  @override
  String get structureExecute => '执行';

  @override
  String get structureOpenInConsole => '在控制台中打开';

  @override
  String get structureReset => '重置';

  @override
  String structureConnectFailed(String error) {
    return '无法连接：$error';
  }

  @override
  String get hintRequired => '必填';

  @override
  String get hintNone => '无';

  @override
  String get hintDatabaseDefault => '数据库默认值';

  @override
  String get hintNamedByDatabase => '由数据库命名';

  @override
  String get hintNoDefault => '无默认值';

  @override
  String get hintNoPassword => '无密码';

  @override
  String get hintEmptyString => '空字符串';

  @override
  String get structureSearchHint => '搜索结构';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return '行数：$rows，列数：$columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return '第 $row 行，$column：$value';
  }

  @override
  String get settingsCategoryPrivacy => '隐私';

  @override
  String get settingPrivacyPolicyTitle => '隐私政策';

  @override
  String get settingPrivacyPolicyDescription =>
      'Rosebase 在这台计算机上保存什么，以及通过网络发送什么。政策为英文。';

  @override
  String get settingPrivacyPolicyKeywords =>
      '隐私, 政策, 数据, 个人数据, 遥测, 跟踪, 统计, 日志, 密码, 网络';

  @override
  String get readPrivacyPolicy => '阅读';

  @override
  String get privacyPolicyUnreadable => '无法从应用文件中读取隐私政策。';

  @override
  String cannotOpenLink(String url) {
    return '桌面无法打开 $url。';
  }

  @override
  String get settingsCategoryAbout => '关于';

  @override
  String get settingVersionTitle => '版本';

  @override
  String get settingVersionDescription => '正在运行的 Rosebase 版本。报告问题时请连同系统信息一起复制。';

  @override
  String get settingVersionKeywords => '版本, 构建, 发布, 关于';

  @override
  String updateButton(String version) {
    return '更新到 $version';
  }

  @override
  String updateRunningVersion(String version) {
    return '当前版本为 $version。';
  }

  @override
  String get updateDownload => '下载';

  @override
  String get updateReleasePage => '发布页面';

  @override
  String get updateHowToAppImage => '下载新的 AppImage，并用它代替当前这个启动。';

  @override
  String updateHowToDeb(String file) {
    return '下载软件包并覆盖安装当前版本：`sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return '下载软件包并覆盖安装当前版本：`flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase 来自 Nix flake：请更新其输入（`nix flake update`）并重新构建。';

  @override
  String get updateHowToArchive => '下载压缩包，并解压以替换当前这个。';

  @override
  String get updateHowToMac => '下载磁盘映像，将 Rosebase 拖到“应用程序”中以替换当前版本。';

  @override
  String get updateHowToWindows => '下载安装程序并运行：它会替换当前版本。';

  @override
  String get settingUpdatesTitle => '更新';

  @override
  String get settingUpdatesDescription =>
      'Rosebase 会在启动时以及每天一次向 GitHub 查询新版本，并在标题栏中显示更新的版本。只有正在使用 Alpha 或 Beta 版的用户才会收到 Alpha 或 Beta 版。';

  @override
  String get settingUpdatesKeywords => '更新, 新版本, 发布, 检查, 下载';

  @override
  String get updateUpToDate => '这是最新版本。';

  @override
  String get updateCheckFailed => '无法连接 GitHub 检查更新。';

  @override
  String get updateChecking => '正在检查更新…';

  @override
  String get checkForUpdatesNow => '立即检查';

  @override
  String get settingsCategoryBackup => '备份';

  @override
  String get settingSettingsFileTitle => '设置文件';

  @override
  String get settingSettingsFileDescription =>
      '将设置和键盘快捷键保存到文件，或从文件（例如在另一台电脑上保存的文件）中读取。数据源、密码、查询历史和打开的标签页不在其中。';

  @override
  String get settingSettingsFileKeywords => '导出, 导入, 迁移, 移动, 复制, 备份, 文件, 快捷键';

  @override
  String get settingsExport => '导出…';

  @override
  String get settingsImport => '导入…';

  @override
  String get settingsRestore => '撤销导入';

  @override
  String get settingsRestored => '已恢复导入前的设置。';

  @override
  String get settingsFileType => 'Rosebase 设置';

  @override
  String settingsExported(String path) {
    return '设置已保存到 $path';
  }

  @override
  String get settingsNotSettingsFile => '这不是 Rosebase 设置文件';

  @override
  String settingsOtherApp(String app) {
    return '其中是 $app 的设置';
  }

  @override
  String settingsNewer(String version) {
    return '它由更新的 Rosebase $version 保存：请更新 Rosebase 后再导入';
  }

  @override
  String get settingsSame => '文件中的设置与当前设置相同。';

  @override
  String get settingsImportTitle => '导入设置？';

  @override
  String get settingsImportWarning => '当前设置会保留到下一次导入：“撤销导入”可将其恢复。';

  @override
  String get settingsImportConfirm => '导入';

  @override
  String get settingsImportChanges => '以下设置将会改变：';

  @override
  String get settingsImported => '设置已导入。';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      '将设置文件保存到你 GitHub 账号的私密 gist，并可从那里恢复，例如在另一台电脑上。私密 gist 不会出现在列表或搜索中，但任何拥有其链接的人都能读取；其中不含数据源或密码。';

  @override
  String get settingGistKeywords => 'github, gist, 备份, 云, 同步, 恢复, 登录';

  @override
  String get gistSignIn => '登录 GitHub…';

  @override
  String gistSignedIn(String login) {
    return '已以 $login 身份登录 GitHub';
  }

  @override
  String get gistSave => '保存到 gist';

  @override
  String get gistRestore => '从 gist 恢复…';

  @override
  String get gistSignOut => '退出登录';

  @override
  String get gistSaved => '设置已保存到你的私密 gist。';

  @override
  String get gistEmpty => '此 GitHub 账号还没有设置 gist：请先保存。';

  @override
  String gistNotRead(String reason) {
    return '无法读取 gist：$reason';
  }

  @override
  String get gistFailed => '无法连接 GitHub。请稍后再试。';

  @override
  String get gistSignInAgain => 'GitHub 不再接受此次登录：请重新登录。';

  @override
  String get gistSignedOut => '已退出 GitHub。gist 仍保留在你的账号中。';

  @override
  String get gitHubSignInTitle => '登录 GitHub';

  @override
  String get gitHubSignInSteps => '打开 GitHub 并在那里输入此代码。Rosebase 只请求读写你的 gist。';

  @override
  String get gitHubCopyCode => '复制代码';

  @override
  String get gitHubOpen => '打开 GitHub';

  @override
  String get gitHubConnecting => '正在向 GitHub 请求代码…';

  @override
  String get gitHubWaiting => '正在等待在 GitHub 上输入代码…';

  @override
  String get gitHubDenied => '登录在 GitHub 上被拒绝。';

  @override
  String get gitHubExpired => '代码在输入前已过期：请取消并重新登录。';

  @override
  String get updateInstall => '安装并重启';

  @override
  String get updateHowToSelf => 'Rosebase 会下载新版本，确认它是发布的文件，用它替换当前版本并重启。';

  @override
  String get updateDownloading => '正在下载新版本…';

  @override
  String get updateRestarting => '正在重启…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase 会把新版本下载到“下载”文件夹，确认它是发布的文件，并给出安装它的命令。';

  @override
  String get updateDownloaded => '新版本已下载并通过校验。请在终端中运行此命令安装，然后重启 Rosebase：';

  @override
  String get updateCommandCopied => '已复制';

  @override
  String get updateDownloadInBrowser => '在浏览器中下载';

  @override
  String get updateFailedUnsaved => 'Rosebase 无法将新版本保存到“下载”文件夹。请在浏览器中下载。';

  @override
  String get updateFailedNetwork => '无法下载新版本。请重试，或自行下载。';

  @override
  String get updateFailedRejected => '下载的文件与发布的签名不符，因此未安装。请从发布页面下载新版本。';

  @override
  String get updateFailedUnwritable => 'Rosebase 无法写入其安装所在的文件夹。请自行下载新版本。';

  @override
  String get updateFailedInstall => '无法安装新版本。请自行下载。';

  @override
  String get updateFailedRestart => '新版本已安装：重新启动 Rosebase 即可使用。';

  @override
  String versionWithBuild(String version, String build) {
    return '$version，构建 $build';
  }

  @override
  String get copyVersionTooltip => '复制版本和系统信息';

  @override
  String get versionCopied => '已复制版本和系统信息';

  @override
  String get settingChangelogTitle => '更新日志';

  @override
  String get settingChangelogDescription => '每个版本的变化（GitHub）。';

  @override
  String get settingChangelogKeywords => '更新日志, 变更, 发布说明, 新功能, 历史';

  @override
  String get settingIssuesTitle => '问题';

  @override
  String get settingIssuesDescription => '在 GitHub 上报告问题或建议功能。';

  @override
  String get settingIssuesKeywords => '问题, issues, 错误, 缺陷, 报告, 反馈, 功能请求, 支持';

  @override
  String get settingLicencesTitle => '许可证';

  @override
  String get settingLicencesDescription =>
      'Rosebase 以 MIT 许可证开源，并使用各自拥有许可证的开源软件包构建。';

  @override
  String get settingLicencesKeywords => '许可证, 开源, MIT, 版权, 法律, 第三方';

  @override
  String get showLicences => '显示';

  @override
  String get openLinkButton => '打开';

  @override
  String get settingReportProblemTitle => '报告问题';

  @override
  String get settingReportProblemDescription =>
      '在 GitHub 上打开已填好版本和系统的错误报告。只有在你查看日志并添加后，日志才会包含在内。';

  @override
  String get settingReportProblemKeywords =>
      '报告, 问题, 错误, 缺陷, 崩溃, 日志, 反馈, issue';

  @override
  String get reportProblemButton => '报告…';

  @override
  String get reportProblemIntro =>
      '用下方内容打开 GitHub 上的错误报告表单。打开页面时浏览器就会把这些内容发送给 GitHub；只有在你在那里提交后报告才会发布，而 issues 是公开的。';

  @override
  String get reportVersionLabel => '版本';

  @override
  String get reportSystemLabel => '系统';

  @override
  String get reportAddLog => '按显示内容添加日志';

  @override
  String reportLogFits(int shown, int total) {
    return '日志的 $total 行中，最后 $shown 行可放入报告。要发送全部内容，请附上日志文件夹中的文件。';
  }

  @override
  String get openLogFolder => '打开日志文件夹';

  @override
  String get openOnGitHub => '在 GitHub 上打开';

  @override
  String get logUnreadable => '无法读取日志。';

  @override
  String get logEmpty => '日志为空。';

  @override
  String get sshTunnel => '通过 SSH 隧道连接';

  @override
  String get sshTunnelHint => '上面的主机和端口以 SSH 服务器看到的为准。';

  @override
  String get fieldSshHost => 'SSH 主机';

  @override
  String get fieldSshPort => 'SSH 端口';

  @override
  String get fieldSshUser => 'SSH 用户';

  @override
  String get fieldSshAuth => '登录方式';

  @override
  String get sshAuthPassword => '密码';

  @override
  String get sshAuthKey => '密钥文件';

  @override
  String get sshAuthAgent => 'SSH 代理';

  @override
  String get fieldKeyFile => '密钥文件';

  @override
  String get chooseKeyFile => '选择密钥文件';

  @override
  String get fieldSshPassword => 'SSH 密码';

  @override
  String get fieldPassphrase => '密钥口令';

  @override
  String get hintNoPassphrase => '无口令';

  @override
  String get sshAgentNote => '使用正在运行的 SSH 代理中的密钥登录。';

  @override
  String get secretsInKeyring => '密码和密钥口令保存在桌面密钥环中。';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full 无法通过 SSH 隧道验证证书：请选择 require。';

  @override
  String trustedHostKey(String key) {
    return '受信任的主机密钥：$key';
  }

  @override
  String get forgetHostKey => '忘记';

  @override
  String hostKeyTitle(String server) {
    return '信任 SSH 服务器 $server 吗？';
  }

  @override
  String get hostKeyWarning =>
      '其主机密钥尚不为人所知。请将下面的指纹与服务器管理员提供的指纹进行比较：如果不同，可能有人位于你和服务器之间。';

  @override
  String get hostKeyTrust => '信任并连接';

  @override
  String connectionLostNotice(String reason) {
    return '连接已断开（$reason）。下一个查询会重新连接；会话中的内容（如打开的事务或切换到的架构）已丢失。';
  }

  @override
  String lostBeforeCommit(String reason) {
    return '提交更改之前连接已断开（$reason），因此服务器已将其回滚：未写入任何内容。更改仍保留在此；提交时会重新连接。';
  }

  @override
  String lostDuringCommit(String reason) {
    return '提交更改时连接已断开（$reason）：更改可能已写入，也可能没有。再次提交前请先重新加载行查看，否则可能写入两次。';
  }

  @override
  String lostTransaction(String reason) {
    return '连接已断开（$reason），服务器已回滚打开的事务：其中提交的更改不在数据库中。仍显示的更改也未写入；提交时会重新连接并开始新事务。';
  }

  @override
  String get changesMayBeWritten => '更改可能已写入';

  @override
  String get transactionRolledBack => '事务已回滚';

  @override
  String structureLostUnchanged(String reason) {
    return '提交更改之前连接已断开（$reason）：表未改变。执行时会重新连接。';
  }

  @override
  String structureLostCommit(String reason) {
    return '提交更改时连接已断开（$reason）：更改可能已应用，也可能没有。已重新读取表，请与预期进行比较。';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: '在 $applied 条语句生效之后',
      zero: '在任何语句生效之前',
    );
    return '$_temp0连接已断开（$reason）；已重新读取表。下面这条语句可能已应用，也可能没有：';
  }

  @override
  String get structureNotRun => '以下语句未执行：';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver 会逐条提交语句：此前的语句已生效，并已重新读取表。';
  }

  @override
  String get readOnlySource => '只读';

  @override
  String get readOnlySourceHint =>
      '数据库会拒绝更改，以免误改任何内容。控制台可以用 SQL 关闭此限制；只有用户权限能阻止这一点。';

  @override
  String get readOnlySourceTooltip => '只读：数据库会拒绝更改';

  @override
  String get readOnlyDetail => '只读';

  @override
  String get readOnlySourceBlocked => '数据源为只读：无法在此更改或导入其行。';

  @override
  String get readOnlyStructure => '数据源为只读：可以准备更改并在控制台中打开，但不能在此执行。';

  @override
  String get actionMakeReadOnly => '设为只读';

  @override
  String get actionAllowChanges => '允许更改';

  @override
  String get actionColour => '颜色';

  @override
  String get colourNone => '无';

  @override
  String get colourRed => '红色';

  @override
  String get colourOrange => '橙色';

  @override
  String get colourYellow => '黄色';

  @override
  String get colourGreen => '绿色';

  @override
  String get colourTeal => '青色';

  @override
  String get colourBlue => '蓝色';

  @override
  String get colourPurple => '紫色';

  @override
  String get colourPink => '粉色';

  @override
  String get colourGrey => '灰色';

  @override
  String dropSchemaTitle(String name) {
    return '删除架构 $name？';
  }

  @override
  String dropDatabaseTitle(String name) {
    return '删除数据库 $name？';
  }

  @override
  String get dropSchemaWarning => '架构将从服务器上删除，其表的标签页将关闭。此操作无法撤销。';

  @override
  String get dropDatabaseWarning => '数据库及其所有表和行将从服务器上删除，相关标签页将关闭。此操作无法撤销。';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name 是该数据源的默认数据库：删除后数据源将没有默认数据库。';
  }

  @override
  String get dropSchemaCascade => 'CASCADE：同时删除其中的所有内容及依赖它们的对象。不勾选时只能删除空架构';

  @override
  String dropTablesTitle(int count) {
    return '删除所选的表（$count）？';
  }

  @override
  String dropViewsTitle(int count) {
    return '删除所选的视图（$count）？';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return '删除所选的表和视图（$count）？';
  }

  @override
  String dropSchemasTitle(int count) {
    return '删除所选的架构（$count）？';
  }

  @override
  String dropDatabasesTitle(int count) {
    return '删除所选的数据库（$count）？';
  }

  @override
  String truncateTablesTitle(int count) {
    return '删除所选表（$count）的所有行？';
  }

  @override
  String removeSourcesTitle(int count) {
    return '移除所选的数据源（$count）？';
  }

  @override
  String get dropSeveralWarning => '它们及其全部内容将被删除，相关标签页将关闭。此操作无法撤销。';

  @override
  String get truncateSeveralWarning => '表会保留，其所有行将被删除。此操作无法撤销。';

  @override
  String get removeSourcesWarning => '数据源及其连接设置和保存的密码将从列表中移除。数据库本身不会改变。';

  @override
  String changePartlyMade(int done, int total) {
    return '已完成 $done/$total。此处显示剩余的语句。';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns': '此表有计算列，此处不写入。',
      'columnType': '此表有一列的类型此处不写入。',
      'oldFormat': '此处不更改 Access 97 文件。',
      'openInAccess': 'Access 已打开此文件；请在那里关闭它后再在此处更改。',
      'linkedTable': '此表链接自另一个文件，此处只读取，不更改。',
      'other': '此处不更改 Access 97 文件。',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return '此处不更改 $driver 文件的表定义：可以准备更改并在控制台中打开。';
  }

  @override
  String get treeForms => '窗体';

  @override
  String get formFirstRecord => '第一条记录';

  @override
  String get formPreviousRecord => '上一条记录';

  @override
  String get formNextRecord => '下一条记录';

  @override
  String get formLastRecord => '最后一条记录';

  @override
  String formRecordOf(int current, int count) {
    return '第 $current 条记录，共 $count 条';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': '窗体本身不允许编辑。',
      'source': '窗体的记录不是此文件中某一个表的行，因此只显示。',
      'noKey': '窗体所用表的主键不在其字段中，因此无法找到要更改的行。',
      'other': '此处无法更改窗体所用的表，或者数据源为只读。',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return '这会运行 VBA 代码（$handler），此处不运行。';
  }

  @override
  String formActionNotRun(String action) {
    return '此处不执行宏操作 $action。';
  }

  @override
  String formMacroFailed(String message) {
    return '无法运行宏：$message';
  }

  @override
  String get formNewRecord => '新记录';

  @override
  String get formNewRecordShown => '新记录';

  @override
  String get formSaveRecord => '保存记录';

  @override
  String get formCancelRecord => '放弃新记录';

  @override
  String get formDeleteRecord => '删除记录';

  @override
  String formDeleteRecordTitle(String table) {
    return '从 $table 删除此记录？';
  }

  @override
  String get formDeleteRecordWarning => '该行会立即从文件中删除，且无法恢复。';

  @override
  String get treeModules => '模块';

  @override
  String get vbaShownNotRun => '此处只显示 VBA 代码，不运行。';

  @override
  String vbaModuleMissing(String module) {
    return '文件中没有名为 $module 的 VBA 模块。';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return '文件的 VBA 中没有过程 $procedure。';
  }

  @override
  String get vbaOpenModule => '打开模块';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA：$procedure';
  }

  @override
  String get treeReports => '报表';

  @override
  String get reportRefresh => '重新排版';

  @override
  String get reportZoomOut => '缩小';

  @override
  String get reportZoomIn => '放大';

  @override
  String get reportFitWidth => '适合宽度';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个表达式无法计算，其控件显示 #Error：',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return '第 $number 页';
  }

  @override
  String get macroChangeTitle => '运行会更改行的语句？';

  @override
  String get macroChangeWarning => '窗体的宏会立即在文件上运行它；更改的行无法恢复。';

  @override
  String get macroChangeRun => '运行';

  @override
  String passwordTitle(String name) {
    return '$name 的密码';
  }

  @override
  String get passwordWrong => '此密码无法打开该文件。';

  @override
  String get passwordRemember => '记住在桌面密钥环中';

  @override
  String get passwordOpen => '打开';

  @override
  String get cellMenuAttachFile => '附加文件…';

  @override
  String get cellMenuSaveAttachments => '保存附件…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个文件保存到 $folder',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => '内置';

  @override
  String get fontDesktop => '桌面字体';

  @override
  String get commandFieldHint => '转到表、标签页或设置…';

  @override
  String get statusCommands => '命令';

  @override
  String get statusTransactionOpen => '事务进行中';

  @override
  String get explorerTitle => '数据源';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => '通过 SSH 隧道连接';

  @override
  String get sourceConnected => '已连接';

  @override
  String get sourceNotConnected => '未连接';

  @override
  String sourcesActive(int count) {
    return '$count 个活动';
  }

  @override
  String pendingChanges(int count) {
    return '$count 项未保存的更改';
  }

  @override
  String pendingCells(int count) {
    return '$count 个单元格';
  }

  @override
  String pendingAddedRows(int count) {
    return '$count 个新行';
  }

  @override
  String pendingDeletedRows(int count) {
    return '已删除 $count 行';
  }

  @override
  String get showSqlButton => '显示 SQL';

  @override
  String get revertButton => '撤销';

  @override
  String get pendingTabTooltip => '有尚未提交的更改';

  @override
  String get settingsAppearanceDescription => '主题、颜色、字体与界面大小。更改立即生效。';

  @override
  String get settingsTabsDescription => '标签页的位置。';

  @override
  String get settingsDataViewsDescription => '数据网格如何显示行。';

  @override
  String get settingsEditorDescription => 'SQL 编辑器的字体。';

  @override
  String get settingsKeymapDescription => '每个命令的按键。一个命令可有多个按键；在搜索中按下按键即可找到其命令。';

  @override
  String get settingsBackupDescription => '把设置单独存成文件，用于保存或带到另一台电脑。';

  @override
  String get settingsPrivacyDescription => '应用在电脑上保存什么、发送什么。';

  @override
  String get settingsAboutDescription => '版本、更新以及报告问题的地方。';

  @override
  String get settingChanged => '已更改';

  @override
  String get settingResetTooltip => '恢复默认值';

  @override
  String get settingsChangedNote => '已更改的设置会有标记；点击标记即可恢复默认值。';

  @override
  String get settingsResetAll => '全部重置';

  @override
  String settingsResetAllTitle(int count) {
    return '将 $count 项设置恢复为默认值？';
  }

  @override
  String get settingsResetAllWarning => '你选择的值将丢失。';

  @override
  String columnCount(int count) {
    return '$count 列';
  }

  @override
  String get primaryKeyTooltip => '主键';

  @override
  String get foreignKeyTooltip => '外键';

  @override
  String get noRelations => '没有表引用此表，此表也不引用其他表。';

  @override
  String get referencesTitle => '引用';

  @override
  String get referencedByTitle => '被引用';

  @override
  String get structureTitle => '结构';

  @override
  String get relationsTitle => '关系';

  @override
  String get searchKeySelect => '选择';

  @override
  String get searchKeyOpen => '打开';

  @override
  String get searchKeyNextCategory => '下一类别';

  @override
  String get actionPinTable => '固定到顶部';

  @override
  String get actionUnpinTable => '取消固定';

  @override
  String get settingConfirmSubmitTitle => '提交前确认';

  @override
  String get settingConfirmSubmitDescription => '在执行前显示写入表更改的语句。';

  @override
  String get settingConfirmSubmitKeywords => '保存,commit,sql,预览,确认';

  @override
  String confirmSubmitTitle(int count) {
    return '执行 $count 条语句？';
  }

  @override
  String get confirmSubmitWarning => '它们会把更改写入数据库。';

  @override
  String get menuFile => '文件';

  @override
  String get menuEdit => '编辑';

  @override
  String get menuView => '视图';

  @override
  String get menuQuery => '查询';

  @override
  String get menuWindow => '窗口';

  @override
  String get settingsCategoryExplorer => '数据库树';

  @override
  String get settingsExplorerDescription => '左侧树如何显示数据源及其内容。';

  @override
  String get settingGroupTablesTitle => '按前缀分组表';

  @override
  String get settingGroupTablesDescription =>
      '包含 30 个及以上表的文件夹会把名称开头相同的表（如 members_…）分为一组。';

  @override
  String get settingGroupTablesKeywords => '前缀,分组,文件夹,树,表';

  @override
  String get settingGroupTabsTitle => '按数据源分组标签页';

  @override
  String get settingGroupTabsDescription => '右侧列中每个数据源的标签页上方显示其名称。';

  @override
  String get settingGroupTabsKeywords => '分组,数据源,连接,标签页,列,标题';

  @override
  String get settingGroupTabsOnlyInColumn => '仅适用于右侧列中的标签页：请将标签页位置设为“右侧”。';

  @override
  String get settingWindowButtonsTitle => '窗口按钮';

  @override
  String get settingWindowButtonsDescription =>
      '标题栏中的按钮。在平铺式窗口管理器中，窗口很少最小化或最大化，可能只需要“关闭”。';

  @override
  String get settingWindowButtonsKeywords =>
      '标题栏, 最小化, 最大化, 关闭, 隐藏, 平铺, 窗口管理器, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar => '此窗口的标题栏及其按钮由桌面绘制。';
}
