// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get settingsCategoryAppearance => '外観';

  @override
  String get settingsCategoryTabs => 'タブ';

  @override
  String get settingsCategoryDataViews => 'データビュー';

  @override
  String get settingsCategoryEditor => 'SQL エディター';

  @override
  String get systemDefault => 'システムのデフォルト';

  @override
  String get settingLanguageTitle => '言語';

  @override
  String get settingLanguageDescription =>
      'インターフェースの言語。「システムのデフォルト」はデスクトップの言語に従います。';

  @override
  String get settingLanguageKeywords => '言語, ロケール, 翻訳, ローカライズ, 日本語';

  @override
  String get settingThemeTitle => 'テーマ';

  @override
  String get settingThemeDescription => 'ライトまたはダーク、あるいはシステムの設定に従います。';

  @override
  String get settingThemeKeywords => '色, カラー, ダークモード, 夜間, 外観';

  @override
  String get themeModeSystem => 'システム';

  @override
  String get themeModeLight => 'ライト';

  @override
  String get themeModeDark => 'ダーク';

  @override
  String get settingLightSchemeTitle => 'ライトの配色';

  @override
  String get settingLightSchemeDescription =>
      'ライトテーマでのインターフェース、データグリッド、SQL エディターの色。';

  @override
  String get settingDarkSchemeTitle => 'ダークの配色';

  @override
  String get settingDarkSchemeDescription =>
      'ダークテーマでのインターフェース、データグリッド、SQL エディターの色。';

  @override
  String get settingSchemeKeywords => '色, カラー, 配色, パレット, 構文, ハイライト';

  @override
  String get settingHighContrastTitle => 'ハイコントラスト';

  @override
  String get settingHighContrastDescription =>
      'どちらの配色でも、テキスト、線、構文の色のコントラストを高めます。';

  @override
  String get settingHighContrastKeywords => 'コントラスト, アクセシビリティ, 見やすさ, 読みやすさ, 色';

  @override
  String get settingInterfaceFontTitle => 'インターフェースのフォント';

  @override
  String get settingInterfaceFontDescription =>
      'パネル、タブ、メニュー、ダイアログ。既定はアプリに同梱の Inter です。';

  @override
  String get settingFontKeywords => 'フォント, 書体, 文字, テキスト';

  @override
  String get settingInterfaceFontSizeTitle => 'インターフェースのフォントサイズ';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'パネル、タブ、メニュー、ダイアログ（$min〜$max）。テーブルと SQL エディターには個別の設定があります。';
  }

  @override
  String get settingFontSizeKeywords => '文字サイズ, 大きさ, ポイント, 拡大, 縮小';

  @override
  String get settingInterfaceScaleTitle => 'インターフェースのスケール';

  @override
  String get settingInterfaceScaleDescription => 'インターフェース全体のサイズ。';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'インターフェース全体のサイズ。$zoomIn と $zoomOut で拡大・縮小、$reset でリセットします。';
  }

  @override
  String get settingInterfaceScaleKeywords => 'ズーム, 拡大, 縮小, 倍率, 大きさ';

  @override
  String get settingTabPlacementTitle => 'タブの位置';

  @override
  String get settingTabPlacementDescription =>
      '開いているタブの上にタブを 1 行に並べるか、右側にサイズ変更できる列として並べます。';

  @override
  String get settingTabPlacementKeywords => '位置, 配置, レイアウト, 縦, 横';

  @override
  String get tabPlacementTop => '上';

  @override
  String get tabPlacementRight => '右';

  @override
  String get settingGridFontTitle => 'フォント';

  @override
  String get settingGridFontDescription =>
      'データグリッドのテキスト。既定はアプリに同梱の JetBrains Mono です。';

  @override
  String get settingGridFontKeywords => 'グリッド, テーブル, 表';

  @override
  String get settingGridFontSizeTitle => 'フォントサイズ';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'データグリッドのテキスト（$min〜$max）。SQL エディターは 1 ポイント大きくなります。';
  }

  @override
  String get settingRowHeightTitle => '行の高さ';

  @override
  String get settingRowHeightDescription =>
      'データグリッドの行の高さ（論理ピクセル）。フォントサイズに必要な高さより低くはなりません。';

  @override
  String get settingRowHeightKeywords => '行, 間隔, 密度, コンパクト';

  @override
  String get settingPageSizeTitle => 'ページサイズ';

  @override
  String get settingPageSizeDescription =>
      'クエリが一時停止するまでに取得する行数。テーブルタブでは個別に選べます。';

  @override
  String get settingPageSizeKeywords => '制限, 取得, ページ, ページング, 結果';

  @override
  String get pageSizeAll => 'すべて';

  @override
  String get settingEditorFontTitle => 'フォント';

  @override
  String get settingEditorFontDescription =>
      'SQL エディターとその他の場所の SQL（フィルター、DDL、値）。既定はアプリに同梱の JetBrains Mono です。';

  @override
  String get settingEditorFontKeywords => 'コンソール, コード, 等幅';

  @override
  String get settingSoftWrapTitle => '長い行を折り返す';

  @override
  String get settingSoftWrapDescription =>
      'SQL エディターに収まらない行を次の行に続けます。オフにすると横にスクロールし、長いスクリプトでもスクロールバーが正確になります。';

  @override
  String get settingSoftWrapKeywords => '折り返し, ソフトラップ, 長い行';

  @override
  String get settingInlineHintsTitle => '文中に名前を表示';

  @override
  String get settingInlineHintsDescription =>
      'SQL エディターで、値の前にその値が入る列を、リテラルの前にそれが渡されるパラメーターを表示します。';

  @override
  String get settingInlineHintsKeywords => 'ヒント, インレイヒント, パラメーター名, 列名, insert';

  @override
  String settingsNoMatch(String query) {
    return '「$query」に一致する設定はありません';
  }

  @override
  String get settingsSearchHint => '設定を検索';

  @override
  String get clearSearchTooltip => 'クリア (Esc)';

  @override
  String get fontSearchHint => 'フォントを検索';

  @override
  String get fontListFailed => 'インストール済みのフォントを一覧表示できませんでした。';

  @override
  String get fontNoMatch => '一致するフォントはありません。';

  @override
  String get tabSearchHint => 'タブを検索';

  @override
  String get noTabsHint => 'データソースをダブルクリックするとコンソールが、テーブルをダブルクリックするとデータが開きます';

  @override
  String get settingsButtonTooltip => '設定';

  @override
  String get hideSettingsCategoriesTooltip => 'カテゴリを隠す';

  @override
  String get showSettingsCategoriesTooltip => 'カテゴリを表示';

  @override
  String get allTabsTooltip => 'すべてのタブ';

  @override
  String get noMatchingTabs => '一致するタブはありません';

  @override
  String get closeTabTooltip => '閉じる';

  @override
  String get fileTypeAll => 'すべてのファイル';

  @override
  String get fileTypeSqlite => 'SQLite データベース';

  @override
  String get fileTypeAccess => 'Microsoft Access データベース';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite にはこのファイルのフォルダーが必要ですが、Flatpak により Rosebase はそれを開けません。ターミナルでフォルダーを許可し、Rosebase を再起動してください: flatpak override --user --filesystem=<フォルダー> dev.rosebase.rosebase';

  @override
  String get cancel => 'キャンセル';

  @override
  String get close => '閉じる';

  @override
  String get copy => 'コピー';

  @override
  String get editorCut => '切り取り';

  @override
  String get editorPaste => '貼り付け';

  @override
  String get editorUndo => '元に戻す';

  @override
  String get editorRedo => 'やり直す';

  @override
  String get save => '保存';

  @override
  String get search => '検索';

  @override
  String get renameDataSourceTitle => 'データソースの名前を変更';

  @override
  String get rename => '名前を変更';

  @override
  String get addDataSourceTooltip => 'データソースを追加';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver ファイル…';
  }

  @override
  String get openSqliteFile => 'データベース ファイルを開く…';

  @override
  String get treeSearchHint => 'データベースを検索';

  @override
  String get treeNoTables => 'テーブルなし';

  @override
  String get treeTables => 'テーブル';

  @override
  String get treeViews => 'ビュー';

  @override
  String get treeRoutines => 'ルーチン';

  @override
  String get treeIndexes => 'インデックス';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => '一意';

  @override
  String get loading => '読み込み中…';

  @override
  String get chooseSchemasTooltip => '表示するスキーマを選択';

  @override
  String get chooseDatabasesTooltip => '表示するデータベースを選択';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown / $all';
  }

  @override
  String get actionOpenConsole => 'コンソールを開く';

  @override
  String get actionRefresh => '更新';

  @override
  String get actionEdit => '編集…';

  @override
  String get actionRename => '名前を変更…';

  @override
  String get actionRemove => '削除';

  @override
  String get actionOpenData => 'データを開く';

  @override
  String get shownSchemas => '表示するスキーマ';

  @override
  String get allSchemas => 'すべてのスキーマ';

  @override
  String get shownDatabases => '表示するデータベース';

  @override
  String get allDatabases => 'すべてのデータベース';

  @override
  String fillIn(String fields) {
    return '入力してください：$fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return '接続済み · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'パスワードをキーリングに保存できませんでした：$error';
  }

  @override
  String editSourceTitle(String driver) {
    return '$driver データソースを編集';
  }

  @override
  String newSourceTitle(String driver) {
    return '新しい $driver データソース';
  }

  @override
  String get fieldName => '名前';

  @override
  String get fieldHost => 'ホスト';

  @override
  String get fieldPort => 'ポート';

  @override
  String get fieldDatabase => 'データベース';

  @override
  String get fieldUser => 'ユーザー';

  @override
  String get fieldPassword => 'パスワード';

  @override
  String get fieldDefaultSchema => 'デフォルトスキーマ';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => 'なし：テーブル名にデータベース名を付けます';

  @override
  String get passwordUnchangedHint => '変更なし';

  @override
  String get passwordInKeyring => 'パスワードはデスクトップのキーリングに保存されます。';

  @override
  String get testConnection => '接続のテスト';

  @override
  String copiedTruncated(String size, int rows) {
    return '$rows 行のうち最初の $size セルをコピーしました：選択範囲がコピーの上限を超えています';
  }

  @override
  String copiedCells(String size) {
    return '$size セルをコピーしました';
  }

  @override
  String get connecting => '接続中…';

  @override
  String cannotOpen(String name, String error) {
    return '$name を開けません：$error';
  }

  @override
  String get running => '実行中…';

  @override
  String get noResultSet => 'クエリは結果セットを返しませんでした';

  @override
  String runQueryHint(String shortcut) {
    return '$shortcut でクエリを実行';
  }

  @override
  String get noRows => '行がありません';

  @override
  String get noRowsMatchFilter => 'フィルターに一致する行はありません';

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
    return '$rows $_temp0に影響';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => '値パネル (Shift+Enter)';

  @override
  String get viewOptionsTooltip => '表示オプション';

  @override
  String get viewTranspose => '転置';

  @override
  String errorPosition(int line, int column) {
    return '$line 行目、$column 列目';
  }

  @override
  String get error => 'エラー';

  @override
  String errorAt(String position) {
    return '$position でエラー';
  }

  @override
  String cannotCount(String error) {
    return 'カウントできません：$error';
  }

  @override
  String get fileTypeDelimited => 'CSV および TSV ファイル';

  @override
  String cannotRead(String path, String reason) {
    return '$path を読み取れません：$reason';
  }

  @override
  String get csvUnclosedQuote => '引用符で囲まれたフィールドが閉じていません';

  @override
  String get csvQuoteInUnquotedField => '引用符で囲まれていないフィールドに引用符があります';

  @override
  String get csvTextAfterQuotedField => '引用符で囲まれたフィールドの後にテキストがあります';

  @override
  String fileIsEmpty(String path) {
    return '$path は空です';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return '$table に次の列はありません：$columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return '$row 行目のフィールド数は $fields ですが、ヘッダーは $header です';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0を追加しました：送信するとテーブルに書き込まれます';
  }

  @override
  String get submitBeforeSorting => '行を並べ替えるには、変更を送信するか元に戻してください';

  @override
  String get zeroRows => '0 行';

  @override
  String get ofCounting => '/ …';

  @override
  String ofTotal(String total) {
    return '/ $total';
  }

  @override
  String ofAtLeast(String total) {
    return '/ $total+';
  }

  @override
  String get changesNotWritten => '変更は書き込まれませんでした';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes 分';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get firstPage => '最初のページ';

  @override
  String get previousPage => '前のページ';

  @override
  String get nextPage => '次のページ';

  @override
  String get lastPage => '最後のページ';

  @override
  String get pageSize => 'ページサイズ';

  @override
  String get countRows => '行数をカウント';

  @override
  String get reloadTooltip => '再読み込み';

  @override
  String get autoRefresh => '自動更新';

  @override
  String autoRefreshEvery(String interval) {
    return '$interval ごとに自動更新';
  }

  @override
  String get autoRefreshOff => 'オフ';

  @override
  String everyInterval(String interval) {
    return '$interval ごと';
  }

  @override
  String get stopTooltip => '停止';

  @override
  String get addRowTooltip => '行を追加';

  @override
  String get deleteRowsTooltip => '選択した行を削除または復元';

  @override
  String get revertTooltip => '変更を元に戻す';

  @override
  String get previewChangesTooltip => '変更をプレビュー';

  @override
  String get tablePanelChanges => '変更';

  @override
  String queryConsoleTitle(String table) {
    return '$table のコンソール';
  }

  @override
  String get toConsole => 'コンソールへ';

  @override
  String get toConsoleTooltip => 'クエリをテーブルのコンソールの末尾に追加します';

  @override
  String get submitTooltip => '送信';

  @override
  String get transactionAuto => 'Tx：自動';

  @override
  String get transactionManual => 'Tx：手動';

  @override
  String get commit => 'コミット';

  @override
  String get rollback => 'ロールバック';

  @override
  String get importTooltip => 'CSV または TSV ファイルから行をインポート';

  @override
  String get blockedDefinitionLoading => 'テーブル定義を読み取り中…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'テーブル定義を読み取れません：$error';
  }

  @override
  String get blockedNoPrimaryKey => 'テーブルに主キーも行を特定できる列もないため、編集は無効です。';

  @override
  String get rowsFoundByValues =>
      'テーブルに主キーがありません：行はすべての値で検索されます。同一の行が複数該当する変更は拒否されます。';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return '結果にキー列 $columns がありません。';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\n1 行ではなく $changed 行が変更されるため、何も書き込みませんでした。読み取り後に行が変更された可能性があります：再読み込みしてもう一度お試しください。';
  }

  @override
  String get refusedNotConnected => '未接続';

  @override
  String get refusedQueryRunning => 'クエリを実行中です';

  @override
  String get runStatementTooltip => 'キャレット位置のステートメントを実行';

  @override
  String get runAllTooltip => 'すべてのステートメントを実行';

  @override
  String get historyTooltip => 'クエリ履歴';

  @override
  String get historyEmpty => 'このデータソースではまだクエリを実行していません';

  @override
  String get historyEmptyTab => 'このタブではまだクエリを実行していません';

  @override
  String get nothingMatches => '一致するものはありません';

  @override
  String get insert => '挿入';

  @override
  String get valueTitle => '値';

  @override
  String get recordTitle => 'レコード';

  @override
  String get openInValueTab => '「値」タブで開く';

  @override
  String get selectCell => 'セルを選択してください';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · $row 行目';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 文字',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return '先頭 $count 文字を表示';
  }

  @override
  String get formatJson => 'JSON を整形';

  @override
  String get rawValue => '未整形';

  @override
  String cannotSave(String reason) {
    return '保存できません：$reason';
  }

  @override
  String overwriteTitle(String name) {
    return '$name を置き換えますか？';
  }

  @override
  String get overwriteWarning => 'ファイルは既に存在します。内容は失われます。';

  @override
  String get actionReplace => '置き換える';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行',
    );
    return '$_temp0を $path に保存しました';
  }

  @override
  String get export => 'エクスポート';

  @override
  String get exportSqlInserts => 'SQL INSERT 文';

  @override
  String get pickerToggleTooltip => 'ピッカーの表示/非表示 (Alt+Down)';

  @override
  String get pickerNow => '現在';

  @override
  String get pickerToday => '今日';

  @override
  String get pickerCloseTooltip => 'ピッカーを閉じて値を入力 (Esc)';

  @override
  String get previousMonth => '前月';

  @override
  String get nextMonth => '翌月';

  @override
  String get previousYear => '前年';

  @override
  String get nextYear => '翌年';

  @override
  String get earlierYears => '以前の年';

  @override
  String get laterYears => '以降の年';

  @override
  String get chooseMonth => '月を選択';

  @override
  String get chooseYear => '年を選択';

  @override
  String get settingsTabTitle => '設定';

  @override
  String get keyringDismissed => 'キーリングのプロンプトが閉じられました';

  @override
  String get defaultSchemaTag => 'デフォルト';

  @override
  String get monospaceTag => '等幅';

  @override
  String get settingsCategoryKeymap => 'キーマップ';

  @override
  String get keymapKeywords => 'ショートカット, キーボードショートカット, ホットキー, キー割り当て, キーボード';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => '▶ ボタンでクエリを実行';

  @override
  String get noShortcut => 'ショートカットなし';

  @override
  String get addShortcutTooltip => 'ショートカットを追加';

  @override
  String removeShortcutTooltip(String shortcut) {
    return '$shortcut を削除';
  }

  @override
  String get resetShortcutsTooltip => '既定のショートカットに戻す';

  @override
  String get pressShortcut => 'ショートカットを押してください…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut には $control、$alt、$meta のいずれかが必要です';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut はすでに「$command」に割り当てられています。';
  }

  @override
  String get reassignShortcut => '割り当て直す';

  @override
  String get findByShortcutTooltip => 'ショートカットからアクションを検索';

  @override
  String shortcutNotBound(String shortcut) {
    return '$shortcut に割り当てられたアクションはありません';
  }

  @override
  String get commandOpenFileTitle => 'ファイルを開く';

  @override
  String get commandOpenFileDescription =>
      'データソースとして追加するデータベースファイル、またはコンソールで編集する SQL ファイルを選びます。';

  @override
  String get commandGlobalSearchTitle => 'どこでも検索';

  @override
  String get commandGlobalSearchDescription =>
      'データソース、読み込み済みのテーブルと列、開いているタブ、設定を検索します。';

  @override
  String get commandNewConsoleTitle => '新しいコンソール';

  @override
  String get commandNewConsoleDescription => '現在のタブのデータソースでコンソールを開きます。';

  @override
  String get commandSaveFileTitle => '保存';

  @override
  String get commandSaveFileDescription =>
      'コンソールのテキストを SQL ファイルに保存します。ファイルがなければ保存先を尋ねます。';

  @override
  String get commandSaveFileAsTitle => '名前を付けて保存';

  @override
  String get commandSaveFileAsDescription =>
      'コンソールのテキストを新しい SQL ファイルに保存し、以後そのファイルを編集します。';

  @override
  String get fileTypeSql => 'SQL ファイル';

  @override
  String get unsavedChanges => '未保存の変更';

  @override
  String get closeUnsavedTitle => '保存せずに閉じますか？';

  @override
  String get closeUnsavedWarning => 'これらのファイルの未保存の変更は失われます：';

  @override
  String get sqlFileNeedsSource =>
      '先にデータソースを追加してください。SQL ファイルはデータソースのコンソールで開きます。';

  @override
  String get dropFilesHint => 'SQL ファイルまたはデータベースファイルをドロップして開きます';

  @override
  String get commandCloseTabTitle => 'タブを閉じる';

  @override
  String get commandCloseTabDescription => '現在のタブを閉じます。';

  @override
  String get commandNextTabTitle => '次のタブ';

  @override
  String get commandNextTabDescription => '次のタブに切り替えます。';

  @override
  String get commandPreviousTabTitle => '前のタブ';

  @override
  String get commandPreviousTabDescription => '前のタブに切り替えます。';

  @override
  String get commandRunQueryTitle => '実行';

  @override
  String get commandRunQueryDescription =>
      'キャレット位置のステートメントを実行します。テーブルタブでは保留中の変更を送信するか、行を再読み込みします。';

  @override
  String get commandRunScriptTitle => 'すべて実行';

  @override
  String get commandRunScriptDescription => 'コンソールのすべてのステートメントを実行します。';

  @override
  String get commandStopQueryTitle => '停止';

  @override
  String get commandStopQueryDescription => '実行中のクエリを停止します。';

  @override
  String get commandOpenHistoryTitle => 'クエリ履歴';

  @override
  String get commandOpenHistoryDescription => 'コンソールで実行したクエリを表示します。';

  @override
  String get commandRefreshSchemaTitle => 'データベースツリーを更新';

  @override
  String get commandRefreshSchemaDescription => '現在のタブのデータソースのツリーを再読み込みします。';

  @override
  String get commandToggleSoftWrapTitle => '行の折り返しを切り替え';

  @override
  String get commandToggleSoftWrapDescription =>
      'SQL エディターの長い行を折り返すか、横スクロールにします。';

  @override
  String get commandFormatSqlTitle => 'SQL を整形';

  @override
  String get commandFormatSqlDescription =>
      '選択範囲、またはコンソールの全テキストを読みやすく整えます。句は行頭に、リストは 1 行に 1 項目。';

  @override
  String get commandCompactSqlTitle => 'SQL を圧縮';

  @override
  String get commandCompactSqlDescription =>
      '選択範囲、またはコンソールの全テキストの各文を 1 行にまとめます。';

  @override
  String get commandExplainPlanTitle => '実行計画';

  @override
  String get commandExplainPlanDescription =>
      '選択範囲、またはカーソル位置の文をデータベースがどう実行するかを表示します。';

  @override
  String get consoleNoDatabaseWarning => 'スキーマなしのテーブル名は解決されません';

  @override
  String get runThisStatement => 'この文を実行';

  @override
  String editorLineColumn(int line, int column) {
    return '$line 行、$column 列';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return '文 $index/$count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => '設定';

  @override
  String get commandOpenSettingsDescription => '設定を開きます。';

  @override
  String get commandNextBlockTitle => '次のブロック';

  @override
  String get commandNextBlockDescription =>
      'キーボード操作をウィンドウの次の部分に移します：データベースツリー、タブ、ツールバー、エディター、グリッド。';

  @override
  String get commandPreviousBlockTitle => '前のブロック';

  @override
  String get commandPreviousBlockDescription => 'キーボード操作をウィンドウの前の部分に移します。';

  @override
  String get commandGoToExplorerTitle => 'データベースツリーへ移動';

  @override
  String get commandGoToExplorerDescription =>
      'キーボード操作をデータベースツリーに移します。隠れている場合は表示します。';

  @override
  String get commandGoToTabsTitle => 'タブへ移動';

  @override
  String get commandGoToTabsDescription =>
      'キーボード操作をタブ一覧に移します。矢印キーでタブを切り替え、入力で検索し、Enter でタブの中に入ります。';

  @override
  String get commandGoToToolbarTitle => 'ツールバーへ移動';

  @override
  String get commandGoToToolbarDescription =>
      'キーボード操作をタブの内容の上にある最初のボタンに移します。Tab で次のボタンへ進みます。';

  @override
  String get commandGoToEditorTitle => 'エディターへ移動';

  @override
  String get commandGoToEditorDescription =>
      'キーボード操作をコンソールの SQL エディター、またはテーブルのフィルターに移します。';

  @override
  String get commandGoToGridTitle => 'グリッドへ移動';

  @override
  String get commandGoToGridDescription => 'キーボード操作を行のグリッドに移します。';

  @override
  String get commandZoomInTitle => '拡大';

  @override
  String get commandZoomInDescription => 'インターフェース全体を大きくします。';

  @override
  String get commandZoomOutTitle => '縮小';

  @override
  String get commandZoomOutDescription => 'インターフェース全体を小さくします。';

  @override
  String get commandZoomResetTitle => 'ズームをリセット';

  @override
  String get commandZoomResetDescription => 'インターフェースを 100% で表示します。';

  @override
  String get commandShowContextMenuTitle => 'コンテキストメニューを開く';

  @override
  String get commandShowContextMenuDescription =>
      '選択中の項目のメニューを、右クリックと同じように開きます。';

  @override
  String get commandAddRowTitle => '行を追加';

  @override
  String get commandAddRowDescription => '編集中のテーブルに行を追加します。';

  @override
  String get commandDeleteRowsTitle => '行を削除';

  @override
  String get commandDeleteRowsDescription => '選択した行に削除の印を付けるか、元に戻します。';

  @override
  String get commandSetNullTitle => 'NULL に設定';

  @override
  String get commandSetNullDescription => '選択したセルを NULL にします。';

  @override
  String get commandRevertChangesTitle => '変更を元に戻す';

  @override
  String get commandRevertChangesDescription => 'テーブルの保留中の変更を破棄します。';

  @override
  String get commandSelectAllCellsTitle => 'すべてのセルを選択';

  @override
  String get commandSelectAllCellsDescription => 'グリッドのすべての行と列を選択します。';

  @override
  String get commandCopyCellsTitle => 'セルをコピー';

  @override
  String get commandCopyCellsDescription => '選択したセルをタブ区切りでコピーします。';

  @override
  String get commandEditCellTitle => 'セルを編集';

  @override
  String get commandEditCellDescription => 'フォーカスのあるセルでエディターを開きます。';

  @override
  String get cellMenuCopyAs => '形式を指定してコピー';

  @override
  String get cellMenuFilter => '値で絞り込み';

  @override
  String get cellMenuRevertValues => '値を元に戻す';

  @override
  String get cellMenuShowValue => '値を表示';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行を複製',
      one: '行を複製',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行を削除',
      one: '行を削除',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 行を元に戻す',
      one: '行を元に戻す',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => '列へ移動';

  @override
  String get columnListSearchHint => '列を検索';

  @override
  String get columnListPrimaryKey => '主キー';

  @override
  String get globalSearchHint => 'データソース、テーブル、列、タブ、設定';

  @override
  String get globalSearchPrompt => '入力して検索します。Tab でカテゴリを切り替えます。';

  @override
  String get nothingFound => '見つかりません';

  @override
  String globalSearchNotSearched(String sources) {
    return '検索対象外: $sources。スキーマが読み込まれると（データベースツリーで開くなど）テーブルと列が見つかります。';
  }

  @override
  String get searchCategoryAll => 'すべて';

  @override
  String get searchCategoryDataSources => 'データソース';

  @override
  String get searchCategoryTables => 'テーブル';

  @override
  String get searchCategoryColumns => '列';

  @override
  String get searchCategoryTabs => '開いているタブ';

  @override
  String get searchCategorySettings => '設定';

  @override
  String get consoleOutputTab => 'データベース出力';

  @override
  String get consoleHistoryTab => '履歴';

  @override
  String get historyRunAgain => 'もう一度実行';

  @override
  String get consoleMessagesTab => 'メッセージ';

  @override
  String get consoleOutputTitle => '出力';

  @override
  String get consoleMaximizeOutput => '出力を最大化';

  @override
  String get consoleRestoreOutput => '出力を元に戻す';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 文',
      one: '1 文',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'エラー $count 件',
      one: 'エラー 1 件',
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
    return '先頭 $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'エラー';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '行を変更',
      one: '行を変更',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'エラー';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'エラー $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return '文 $index、$line 行目。';
  }

  @override
  String get consoleErrorBefore => 'それより前の文は実行されました。';

  @override
  String consoleGoToLine(int line) {
    return '$line 行目へ移動';
  }

  @override
  String get consoleCopyError => 'エラーをコピー';

  @override
  String get consoleNoMessages => 'メッセージはまだありません';

  @override
  String get consoleHintRun => 'カーソル位置の文を実行';

  @override
  String get consoleHintRunAll => 'スクリプト全体を実行';

  @override
  String get consoleHintExplain => '実行計画を表示';

  @override
  String get consoleHintGutterRuns => '行番号の横で 1 文を実行';

  @override
  String get commandToggleOutputTitle => '出力の表示を切り替え';

  @override
  String get commandToggleOutputDescription => 'コンソールのエディター下の出力を隠す、または再び表示します。';

  @override
  String get consoleCutNote =>
      'この後に他の文が実行されたため、最初のページの行だけを取得しました。残りはこの文だけを実行してください。';

  @override
  String get consoleHideResults => '結果を折りたたむ';

  @override
  String get consoleShowResults => '結果を表示';

  @override
  String get historyScopeTab => 'このタブ';

  @override
  String get historyScopeDataSource => 'データソース全体';

  @override
  String get historyScopeTooltip => '表示するクエリ';

  @override
  String get columnMenuCopyName => '列名をコピー';

  @override
  String get columnMenuPin => '列を固定';

  @override
  String get columnMenuUnpin => '列の固定を解除';

  @override
  String get columnMenuPinUpTo => 'ここまでの列を固定';

  @override
  String get columnMenuUnpinAll => 'すべての列の固定を解除';

  @override
  String get columnMenuHide => '列を非表示';

  @override
  String get columnMenuHideOthers => '他の列を非表示';

  @override
  String get columnMenuShowAll => 'すべての列を表示';

  @override
  String get columnMenuFitToWindow => '列をウィンドウに合わせる';

  @override
  String get columnMenuResetWidths => '列幅をリセット';

  @override
  String get columnMenuSortAscending => 'ORDER BY 昇順';

  @override
  String get columnMenuSortDescending => 'ORDER BY 降順';

  @override
  String get tabMenuClose => '閉じる';

  @override
  String get tabMenuCloseOthers => '他のタブを閉じる';

  @override
  String get tabMenuCloseAll => 'すべてのタブを閉じる';

  @override
  String get tabMenuCloseBelow => '下のタブを閉じる';

  @override
  String get tabMenuCloseRight => '右のタブを閉じる';

  @override
  String get tabMenuCopyReference => '参照をコピー';

  @override
  String get tabMenuPin => 'タブをピン留め';

  @override
  String get tabMenuUnpin => 'タブのピン留めを解除';

  @override
  String get tabMenuReopenClosed => '閉じたタブを再度開く';

  @override
  String get tabMenuExport => 'データをファイルにエクスポート';

  @override
  String get unpinTabTooltip => 'ピン留めを解除';

  @override
  String get commandReopenClosedTabTitle => '閉じたタブを再度開く';

  @override
  String get commandReopenClosedTabDescription => '最後に閉じたタブを再度開きます。';

  @override
  String get tabMenuUnpinAll => 'すべてのタブのピン留めを解除';

  @override
  String get actionModifyTable => 'テーブルを変更…';

  @override
  String get actionModifyColumn => '列を変更…';

  @override
  String get actionModifyIndex => 'インデックスを変更…';

  @override
  String get actionNew => '新規';

  @override
  String get actionDrop => '削除…';

  @override
  String get actionCopyName => '名前をコピー';

  @override
  String get copyQualifiedName => '修飾名';

  @override
  String get actionTruncate => '全行を削除…';

  @override
  String dropTableTitle(String name) {
    return 'テーブル $name を削除しますか？';
  }

  @override
  String dropViewTitle(String name) {
    return 'ビュー $name を削除しますか？';
  }

  @override
  String truncateTitle(String name) {
    return '$name のすべての行を削除しますか？';
  }

  @override
  String get dropTableWarning => 'テーブルとそのすべての行が削除され、タブが閉じられます。元に戻せません。';

  @override
  String get dropViewWarning => 'ビューが削除され、タブが閉じられます。元に戻せません。';

  @override
  String get truncateWarning => 'テーブルは残り、すべての行が削除されます。元に戻せません。';

  @override
  String get dropCascade => 'CASCADE：ビューや外部キーなど、依存するものもすべて削除';

  @override
  String get truncateCascade => 'CASCADE：参照しているテーブルのすべての行も削除';

  @override
  String get dropConfirm => '削除';

  @override
  String get truncateConfirm => '全行を削除';

  @override
  String removeSourceTitle(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get removeSourceWarning =>
      'データソースが、接続設定と保存されたパスワードとともに一覧から削除されます。データベース自体は変更されません。';

  @override
  String get consoleSourceTooltip => 'クエリを実行するデータソース';

  @override
  String get consoleWhereTooltip => 'クエリの実行先';

  @override
  String get consoleDatabaseTooltip => 'クエリを実行するデータベース。クエリ内の USE で切り替わります';

  @override
  String get consoleSchemaTooltip =>
      'クエリを実行するスキーマ。クエリ内の SET search_path で切り替わります';

  @override
  String get consoleNoDatabase => 'データベースなし';

  @override
  String structureTabTitle(String name) {
    return '$name の変更';
  }

  @override
  String get structureFolderColumns => '列';

  @override
  String get structureFolderKeys => 'キー';

  @override
  String get structureFolderForeignKeys => '外部キー';

  @override
  String get structureFolderIndexes => 'インデックス';

  @override
  String get structureFolderChecks => 'チェック';

  @override
  String get structureFolderTriggers => 'トリガー';

  @override
  String get structureKindColumn => '列';

  @override
  String get structureKindKey => 'キー';

  @override
  String get structureKindForeignKey => '外部キー';

  @override
  String get structureKindIndex => 'インデックス';

  @override
  String get structureKindCheck => 'チェック';

  @override
  String get structureKindTrigger => 'トリガー';

  @override
  String get structureAdd => '追加';

  @override
  String get structureRemove => '削除';

  @override
  String get structureDuplicate => '複製';

  @override
  String get structureMoveUp => '上へ移動';

  @override
  String get structureMoveDown => '下へ移動';

  @override
  String get structureUnnamed => '名前なし';

  @override
  String get structureAutoIncrementTag => '自動インクリメント';

  @override
  String get structureName => '名前';

  @override
  String get structureComment => 'コメント';

  @override
  String get structureEngine => 'エンジン';

  @override
  String get structureCollation => '照合順序';

  @override
  String get structureNextAutoIncrement => '次の自動インクリメント値';

  @override
  String get structureOptions => 'オプション';

  @override
  String get structureDataType => 'データ型';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => '自動インクリメント';

  @override
  String get structureColumnKind => '列の種類';

  @override
  String get structureColumnKindNormal => '通常';

  @override
  String get structureColumnKindVirtual => '生成列（仮想）';

  @override
  String get structureColumnKindStored => '生成列（格納）';

  @override
  String get structureDefault => 'デフォルト式';

  @override
  String get structureExpression => '式';

  @override
  String get structureHidden => '非表示';

  @override
  String get structureOnUpdate => '更新時';

  @override
  String get structureColumns => '列';

  @override
  String get structurePrimaryKey => '主キー';

  @override
  String get structureUnique => '一意';

  @override
  String get structureTargetTable => '参照先テーブル';

  @override
  String get structureTargetColumns => '参照先の列';

  @override
  String get structureOnDelete => '削除時';

  @override
  String get structureCondition => '条件';

  @override
  String get structureTiming => 'タイミング';

  @override
  String get structureEvents => 'イベント';

  @override
  String get structureForEachRow => '行ごと';

  @override
  String get structureBody => '本体';

  @override
  String get structureAddColumnTo => '列を追加';

  @override
  String structureRemoveColumnFrom(String column) {
    return '$column を削除';
  }

  @override
  String get structurePreview => 'プレビュー';

  @override
  String get structureNoChanges => '変更なし';

  @override
  String get structureExecute => '実行';

  @override
  String get structureOpenInConsole => 'コンソールで開く';

  @override
  String get structureReset => 'リセット';

  @override
  String structureConnectFailed(String error) {
    return '接続できませんでした：$error';
  }

  @override
  String get hintRequired => '必須';

  @override
  String get hintNone => 'なし';

  @override
  String get hintDatabaseDefault => 'データベースの既定値';

  @override
  String get hintNamedByDatabase => 'データベースが命名';

  @override
  String get hintNoDefault => '既定値なし';

  @override
  String get hintNoPassword => 'パスワードなし';

  @override
  String get hintEmptyString => '空文字列';

  @override
  String get structureSearchHint => '構造を検索';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return '行: $rows、列: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return '$row 行目、$column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'プライバシー';

  @override
  String get settingPrivacyPolicyTitle => 'プライバシーポリシー';

  @override
  String get settingPrivacyPolicyDescription =>
      'Rosebase がこのコンピューターに保存するものと、ネットワークに送信するもの。ポリシーは英語です。';

  @override
  String get settingPrivacyPolicyKeywords =>
      'プライバシー, ポリシー, データ, 個人データ, テレメトリ, トラッキング, 統計, ログ, パスワード, ネットワーク';

  @override
  String get readPrivacyPolicy => '読む';

  @override
  String get privacyPolicyUnreadable => 'アプリのファイルからポリシーを読み込めませんでした。';

  @override
  String cannotOpenLink(String url) {
    return 'デスクトップで $url を開けませんでした。';
  }

  @override
  String get settingsCategoryAbout => 'このアプリについて';

  @override
  String get settingVersionTitle => 'バージョン';

  @override
  String get settingVersionDescription =>
      '実行中の Rosebase のバージョン。問題を報告するときはシステムの情報と一緒にコピーしてください。';

  @override
  String get settingVersionKeywords => 'バージョン, ビルド, リリース, このアプリについて';

  @override
  String updateButton(String version) {
    return '$version に更新';
  }

  @override
  String updateRunningVersion(String version) {
    return '現在のバージョンは $version です。';
  }

  @override
  String get updateDownload => 'ダウンロード';

  @override
  String get updateReleasePage => 'リリースページ';

  @override
  String get updateHowToAppImage => '新しい AppImage をダウンロードし、これの代わりに起動してください。';

  @override
  String updateHowToDeb(String file) {
    return 'パッケージをダウンロードし、これに上書きしてインストールしてください: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'バンドルをダウンロードし、これに上書きしてインストールしてください: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase は Nix flake から入っています: その入力を更新し (`nix flake update`)、再ビルドしてください。';

  @override
  String get updateHowToArchive => 'アーカイブをダウンロードし、これの代わりに展開してください。';

  @override
  String get updateHowToMac =>
      'ディスクイメージをダウンロードし、Rosebase をアプリケーションにドラッグして置き換えてください。';

  @override
  String get updateHowToWindows => 'インストーラーをダウンロードして実行してください。このバージョンが置き換えられます。';

  @override
  String get settingUpdatesTitle => 'アップデート';

  @override
  String get settingUpdatesDescription =>
      'Rosebase は起動時と 1 日 1 回 GitHub に新しいリリースを問い合わせ、新しいバージョンがあればヘッダーに表示します。アルファ版とベータ版は、それらを使っている人にだけ提示されます。';

  @override
  String get settingUpdatesKeywords => 'アップデート, 更新, 新しいバージョン, リリース, 確認, ダウンロード';

  @override
  String get updateUpToDate => '最新のバージョンです。';

  @override
  String get updateCheckFailed => 'GitHub に接続できず、アップデートを確認できませんでした。';

  @override
  String get updateChecking => 'アップデートを確認しています…';

  @override
  String get checkForUpdatesNow => '今すぐ確認';

  @override
  String get settingsCategoryBackup => 'バックアップ';

  @override
  String get settingSettingsFileTitle => '設定ファイル';

  @override
  String get settingSettingsFileDescription =>
      '設定とキーボードショートカットをファイルに保存するか、別のコンピューターで保存したファイルなどから読み込みます。データソース、パスワード、クエリ履歴、開いているタブは含まれません。';

  @override
  String get settingSettingsFileKeywords =>
      'エクスポート, インポート, 移行, 移動, コピー, バックアップ, ファイル, ショートカット';

  @override
  String get settingsExport => 'エクスポート…';

  @override
  String get settingsImport => 'インポート…';

  @override
  String get settingsRestore => 'インポートを取り消す';

  @override
  String get settingsRestored => 'インポート前の設定に戻しました。';

  @override
  String get settingsFileType => 'Rosebase の設定';

  @override
  String settingsExported(String path) {
    return '設定を $path に保存しました';
  }

  @override
  String get settingsNotSettingsFile => 'Rosebase の設定ファイルではありません';

  @override
  String settingsOtherApp(String app) {
    return '$app の設定が入っています';
  }

  @override
  String settingsNewer(String version) {
    return 'より新しい Rosebase $version で保存されています。インポートするには Rosebase を更新してください';
  }

  @override
  String get settingsSame => 'このファイルの設定は現在の設定と同じです。';

  @override
  String get settingsImportTitle => '設定をインポートしますか？';

  @override
  String get settingsImportWarning => '現在の設定は次のインポートまで保持され、「インポートを取り消す」で戻せます。';

  @override
  String get settingsImportConfirm => 'インポート';

  @override
  String get settingsImportChanges => '次の設定が変わります：';

  @override
  String get settingsImported => '設定をインポートしました。';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      '設定ファイルを GitHub アカウントのシークレット gist に保存し、別のコンピューターなどでそこから復元します。シークレット gist は一覧や検索には出ませんが、リンクを知っている人は誰でも読めます。データソースやパスワードは含まれません。';

  @override
  String get settingGistKeywords => 'github, gist, バックアップ, クラウド, 同期, 復元, サインイン';

  @override
  String get gistSignIn => 'GitHub にサインイン…';

  @override
  String gistSignedIn(String login) {
    return '$login として GitHub にサインイン中';
  }

  @override
  String get gistSave => 'gist に保存';

  @override
  String get gistRestore => 'gist から復元…';

  @override
  String get gistSignOut => 'サインアウト';

  @override
  String get gistSaved => '設定をシークレット gist に保存しました。';

  @override
  String get gistEmpty => 'この GitHub アカウントにはまだ設定の gist がありません。先に保存してください。';

  @override
  String gistNotRead(String reason) {
    return 'gist を読み取れません：$reason';
  }

  @override
  String get gistFailed => 'GitHub に接続できませんでした。しばらくしてからもう一度お試しください。';

  @override
  String get gistSignInAgain => 'GitHub はこのサインインを受け付けなくなりました。もう一度サインインしてください。';

  @override
  String get gistSignedOut => 'GitHub からサインアウトしました。gist はアカウントに残ります。';

  @override
  String get gitHubSignInTitle => 'GitHub にサインイン';

  @override
  String get gitHubSignInSteps =>
      'GitHub を開いてこのコードを入力してください。Rosebase が求めるのは gist の読み書きだけです。';

  @override
  String get gitHubCopyCode => 'コードをコピー';

  @override
  String get gitHubOpen => 'GitHub を開く';

  @override
  String get gitHubConnecting => 'GitHub にコードを要求しています…';

  @override
  String get gitHubWaiting => 'GitHub でコードが入力されるのを待っています…';

  @override
  String get gitHubDenied => 'GitHub でサインインが拒否されました。';

  @override
  String get gitHubExpired => 'コードが入力される前に期限切れになりました。キャンセルしてもう一度サインインしてください。';

  @override
  String get updateInstall => 'インストールして再起動';

  @override
  String get updateHowToSelf =>
      'Rosebase は新しいバージョンをダウンロードし、リリースのものであることを確認してから、このバージョンと置き換えて再起動します。';

  @override
  String get updateDownloading => '新しいバージョンをダウンロードしています…';

  @override
  String get updateRestarting => '再起動しています…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase は新しいバージョンをダウンロードフォルダーに保存し、リリースのファイルであることを確認して、インストールするコマンドを示します。';

  @override
  String get updateDownloaded =>
      '新しいバージョンをダウンロードして確認しました。ターミナルでこのコマンドを実行してインストールし、Rosebase を再起動してください:';

  @override
  String get updateCommandCopied => 'コピーしました';

  @override
  String get updateDownloadInBrowser => 'ブラウザーでダウンロード';

  @override
  String get updateFailedUnsaved =>
      'Rosebase は新しいバージョンをダウンロードフォルダーに保存できません。ブラウザーでダウンロードしてください。';

  @override
  String get updateFailedNetwork =>
      '新しいバージョンをダウンロードできませんでした。もう一度試すか、手動でダウンロードしてください。';

  @override
  String get updateFailedRejected =>
      'ダウンロードしたファイルがリリースの署名と一致しないため、インストールしませんでした。リリースページから新しいバージョンをダウンロードしてください。';

  @override
  String get updateFailedUnwritable =>
      'Rosebase はインストール先のフォルダーに書き込めません。新しいバージョンを手動でダウンロードしてください。';

  @override
  String get updateFailedInstall => '新しいバージョンをインストールできませんでした。手動でダウンロードしてください。';

  @override
  String get updateFailedRestart =>
      '新しいバージョンをインストールしました。Rosebase をもう一度起動すると使えます。';

  @override
  String versionWithBuild(String version, String build) {
    return '$version、ビルド $build';
  }

  @override
  String get copyVersionTooltip => 'バージョンとシステムをコピー';

  @override
  String get versionCopied => 'バージョンとシステムをコピーしました';

  @override
  String get settingChangelogTitle => '変更履歴';

  @override
  String get settingChangelogDescription => '各リリースで変わったこと（GitHub）。';

  @override
  String get settingChangelogKeywords => '変更履歴, 変更, リリースノート, 新機能, 履歴';

  @override
  String get settingIssuesTitle => 'Issues';

  @override
  String get settingIssuesDescription => 'GitHub で問題を報告したり機能を提案したりします。';

  @override
  String get settingIssuesKeywords =>
      'issues, バグ, 不具合, 問題, 報告, フィードバック, 要望, サポート';

  @override
  String get settingLicencesTitle => 'ライセンス';

  @override
  String get settingLicencesDescription =>
      'Rosebase は MIT ライセンスのオープンソースで、それぞれ独自のライセンスを持つオープンソースのパッケージで作られています。';

  @override
  String get settingLicencesKeywords =>
      'ライセンス, オープンソース, MIT, 著作権, 法的情報, サードパーティ';

  @override
  String get showLicences => '表示';

  @override
  String get openLinkButton => '開く';

  @override
  String get settingReportProblemTitle => '問題を報告';

  @override
  String get settingReportProblemDescription =>
      'バージョンとシステムを記入済みのバグ報告を GitHub で開きます。ログは内容を確認して追加した場合にのみ含まれます。';

  @override
  String get settingReportProblemKeywords =>
      '報告, 問題, バグ, 不具合, クラッシュ, エラー, ログ, フィードバック, issue';

  @override
  String get reportProblemButton => '報告…';

  @override
  String get reportProblemIntro =>
      '下の内容で GitHub のバグ報告フォームを開きます。ページを開いた時点でブラウザーが内容を GitHub に送信します。報告は GitHub で送信したときにのみ公開され、Issues は公開されます。';

  @override
  String get reportVersionLabel => 'バージョン';

  @override
  String get reportSystemLabel => 'システム';

  @override
  String get reportAddLog => '表示どおりにログを追加';

  @override
  String reportLogFits(int shown, int total) {
    return 'ログ $total 行のうち最後の $shown 行が報告に入ります。すべて送るには、ログフォルダーのファイルを添付してください。';
  }

  @override
  String get openLogFolder => 'ログフォルダーを開く';

  @override
  String get openOnGitHub => 'GitHub で開く';

  @override
  String get logUnreadable => 'ログを読み込めませんでした。';

  @override
  String get logEmpty => 'ログは空です。';

  @override
  String get sshTunnel => 'SSH トンネル経由で接続';

  @override
  String get sshTunnelHint => '上のホストとポートは SSH サーバーから見たものです。';

  @override
  String get fieldSshHost => 'SSH ホスト';

  @override
  String get fieldSshPort => 'SSH ポート';

  @override
  String get fieldSshUser => 'SSH ユーザー';

  @override
  String get fieldSshAuth => '認証方法';

  @override
  String get sshAuthPassword => 'パスワード';

  @override
  String get sshAuthKey => '鍵ファイル';

  @override
  String get sshAuthAgent => 'SSH エージェント';

  @override
  String get fieldKeyFile => '鍵ファイル';

  @override
  String get chooseKeyFile => '鍵ファイルを選択';

  @override
  String get fieldSshPassword => 'SSH パスワード';

  @override
  String get fieldPassphrase => '鍵のパスフレーズ';

  @override
  String get hintNoPassphrase => 'パスフレーズなし';

  @override
  String get sshAgentNote => '実行中の SSH エージェントの鍵で認証します。';

  @override
  String get secretsInKeyring => 'パスワードと鍵のパスフレーズはデスクトップのキーリングに保存されます。';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full は SSH トンネル越しに証明書を検証できません。require を選んでください。';

  @override
  String trustedHostKey(String key) {
    return '信頼済みのホスト鍵: $key';
  }

  @override
  String get forgetHostKey => '削除';

  @override
  String hostKeyTitle(String server) {
    return 'SSH サーバー $server を信頼しますか?';
  }

  @override
  String get hostKeyWarning =>
      'このホスト鍵はまだ知られていません。下のフィンガープリントをサーバー管理者から伝えられたものと比べてください。異なる場合、あなたとサーバーの間に第三者がいる可能性があります。';

  @override
  String get hostKeyTrust => '信頼して接続';

  @override
  String connectionLostNotice(String reason) {
    return '接続が失われました ($reason)。次のクエリで再接続します。開いていたトランザクションや切り替えたスキーマなど、セッションの状態は失われています。';
  }

  @override
  String lostBeforeCommit(String reason) {
    return '変更をコミットする前に接続が失われたため ($reason)、サーバーはロールバックしました。何も書き込まれていません。変更はまだここにあります。送信で再接続します。';
  }

  @override
  String lostDuringCommit(String reason) {
    return '変更のコミット中に接続が失われました ($reason)。書き込まれたかどうかは分かりません。再送信すると二重に書き込まれる可能性があるため、先に行を再読み込みして確認してください。';
  }

  @override
  String lostTransaction(String reason) {
    return '接続が失われ ($reason)、サーバーは開いていたトランザクションをロールバックしました。そこで送信した変更はデータベースにありません。表示中の変更も書き込まれていません。送信で再接続し、新しいトランザクションを開始します。';
  }

  @override
  String get changesMayBeWritten => '変更が書き込まれた可能性があります';

  @override
  String get transactionRolledBack => 'トランザクションがロールバックされました';

  @override
  String structureLostUnchanged(String reason) {
    return '変更をコミットする前に接続が失われました ($reason)。テーブルは変更されていません。実行で再接続します。';
  }

  @override
  String structureLostCommit(String reason) {
    return '変更のコミット中に接続が失われました ($reason)。適用されたかどうかは分かりません。テーブルを読み直したので、意図した内容と比べてください。';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: '$applied 個のステートメントが適用された後に',
      zero: 'どのステートメントも適用される前に',
    );
    return '$_temp0接続が失われました ($reason)。テーブルを読み直しました。次のステートメントは適用されたかどうか分かりません:';
  }

  @override
  String get structureNotRun => '次は実行されていません:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver はステートメントごとにコミットします。これより前のものは適用され、テーブルを読み直しました。';
  }

  @override
  String get readOnlySource => '読み取り専用';

  @override
  String get readOnlySourceHint =>
      '誤って変更しないよう、データベースが変更を拒否します。コンソールから SQL で解除できます。それを防げるのはユーザーの権限だけです。';

  @override
  String get readOnlySourceTooltip => '読み取り専用: データベースは変更を拒否します';

  @override
  String get readOnlyDetail => '読み取り専用';

  @override
  String get readOnlySourceBlocked => 'データソースは読み取り専用です。ここでは行の変更やインポートはできません。';

  @override
  String get readOnlyStructure =>
      'データソースは読み取り専用です。変更を準備してコンソールで開くことはできますが、ここでは実行できません。';

  @override
  String get actionMakeReadOnly => '読み取り専用にする';

  @override
  String get actionAllowChanges => '変更を許可';

  @override
  String get actionColour => '色';

  @override
  String get colourNone => 'なし';

  @override
  String get colourRed => '赤';

  @override
  String get colourOrange => 'オレンジ';

  @override
  String get colourYellow => '黄';

  @override
  String get colourGreen => '緑';

  @override
  String get colourTeal => '青緑';

  @override
  String get colourBlue => '青';

  @override
  String get colourPurple => '紫';

  @override
  String get colourPink => 'ピンク';

  @override
  String get colourGrey => '灰';

  @override
  String dropSchemaTitle(String name) {
    return 'スキーマ $name を削除しますか？';
  }

  @override
  String dropDatabaseTitle(String name) {
    return 'データベース $name を削除しますか？';
  }

  @override
  String get dropSchemaWarning => 'スキーマがサーバーから削除され、そのテーブルのタブが閉じられます。元に戻せません。';

  @override
  String get dropDatabaseWarning =>
      'データベースが、すべてのテーブルとその行とともにサーバーから削除され、タブが閉じられます。元に戻せません。';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name はこのデータソースのデフォルトのデータベースです。削除後、データソースにはデフォルトがなくなります。';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE：中身すべてと、それに依存するものも削除。指定しない場合、空のスキーマしか削除できません';

  @override
  String dropTablesTitle(int count) {
    return '選択したテーブル ($count) を削除しますか？';
  }

  @override
  String dropViewsTitle(int count) {
    return '選択したビュー ($count) を削除しますか？';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return '選択したテーブルとビュー ($count) を削除しますか？';
  }

  @override
  String dropSchemasTitle(int count) {
    return '選択したスキーマ ($count) を削除しますか？';
  }

  @override
  String dropDatabasesTitle(int count) {
    return '選択したデータベース ($count) を削除しますか？';
  }

  @override
  String truncateTablesTitle(int count) {
    return '選択したテーブル ($count) のすべての行を削除しますか？';
  }

  @override
  String removeSourcesTitle(int count) {
    return '選択したデータソース ($count) を一覧から削除しますか？';
  }

  @override
  String get dropSeveralWarning => '中身もすべて削除され、タブが閉じられます。元に戻せません。';

  @override
  String get truncateSeveralWarning => 'テーブルは残り、すべての行が削除されます。元に戻せません。';

  @override
  String get removeSourcesWarning =>
      'データソースが、接続設定と保存されたパスワードとともに一覧から削除されます。データベース自体は変更されません。';

  @override
  String changePartlyMade(int done, int total) {
    return '$total 件中 $done 件が完了しました。残りの文をここに表示しています。';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns': 'このテーブルには集計列があり、ここでは書き込みません。',
      'columnType': 'このテーブルには、ここでは書き込まない型の列があります。',
      'oldFormat': 'Access 97 のファイルはここでは変更しません。',
      'openInAccess': 'このファイルは Access で開かれています。ここで変更するには、Access で閉じてください。',
      'linkedTable': 'このテーブルは別のファイルからリンクされています。ここでは読み取るだけで変更しません。',
      'other': 'Access 97 のファイルはここでは変更しません。',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return '$driver ファイルのテーブル定義はここでは変更しません。変更を準備してコンソールで開くことはできます。';
  }

  @override
  String get treeForms => 'フォーム';

  @override
  String get formFirstRecord => '最初のレコード';

  @override
  String get formPreviousRecord => '前のレコード';

  @override
  String get formNextRecord => '次のレコード';

  @override
  String get formLastRecord => '最後のレコード';

  @override
  String formRecordOf(int current, int count) {
    return 'レコード $current/$count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'フォーム自体が編集を許可していません。',
      'source': 'フォームのレコードはこのファイルの 1 つのテーブルの行ではないため、表示のみです。',
      'noKey': 'フォームのテーブルの主キーがフィールドに含まれていないため、変更する行を特定できません。',
      'other': 'フォームのテーブルはここでは変更できないか、データ ソースが読み取り専用です。',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'これは VBA コード ($handler) を実行しますが、ここでは実行しません。';
  }

  @override
  String formActionNotRun(String action) {
    return 'マクロ アクション $action はここでは実行しません。';
  }

  @override
  String formMacroFailed(String message) {
    return 'マクロを実行できませんでした: $message';
  }

  @override
  String get formNewRecord => '新しいレコード';

  @override
  String get formNewRecordShown => '新しいレコード';

  @override
  String get formSaveRecord => 'レコードを保存';

  @override
  String get formCancelRecord => '新しいレコードを破棄';

  @override
  String get formDeleteRecord => 'レコードを削除';

  @override
  String formDeleteRecordTitle(String table) {
    return 'このレコードを $table から削除しますか?';
  }

  @override
  String get formDeleteRecordWarning => '行はすぐにファイルから削除され、元に戻せません。';

  @override
  String get treeModules => 'モジュール';

  @override
  String get vbaShownNotRun => 'VBA コードはここでは表示のみで、実行しません。';

  @override
  String vbaModuleMissing(String module) {
    return 'ファイルに $module という VBA モジュールはありません。';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'ファイルの VBA にプロシージャ $procedure はありません。';
  }

  @override
  String get vbaOpenModule => 'モジュールを開く';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'レポート';

  @override
  String get reportRefresh => 'レイアウトし直す';

  @override
  String get reportZoomOut => '縮小';

  @override
  String get reportZoomIn => '拡大';

  @override
  String get reportFitWidth => '幅に合わせる';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ページ',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の式を計算できませんでした。そのコントロールは #Error を表示します:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return '$number ページ';
  }

  @override
  String get macroChangeTitle => '行を変更するステートメントを実行しますか?';

  @override
  String get macroChangeWarning => 'フォームのマクロがファイルに対してすぐに実行します。変更された行は元に戻せません。';

  @override
  String get macroChangeRun => '実行';

  @override
  String passwordTitle(String name) {
    return '$name のパスワード';
  }

  @override
  String get passwordWrong => 'このパスワードではファイルを開けません。';

  @override
  String get passwordRemember => 'デスクトップのキーリングに保存する';

  @override
  String get passwordOpen => '開く';

  @override
  String get cellMenuAttachFile => 'ファイルを添付…';

  @override
  String get cellMenuSaveAttachments => '添付ファイルを保存…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個のファイルを $folder に保存しました',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => '同梱';

  @override
  String get fontDesktop => 'デスクトップのフォント';

  @override
  String get commandFieldHint => 'テーブル、タブ、設定へ移動…';

  @override
  String get statusCommands => 'コマンド';

  @override
  String get statusTransactionOpen => 'トランザクション実行中';

  @override
  String get explorerTitle => 'データソース';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'SSH トンネル経由で接続します';

  @override
  String get sourceConnected => '接続中';

  @override
  String get sourceNotConnected => '未接続';

  @override
  String sourcesActive(int count) {
    return '$count 件接続中';
  }

  @override
  String pendingChanges(int count) {
    return '$count 件の未保存の変更';
  }

  @override
  String pendingCells(int count) {
    return '$count セル';
  }

  @override
  String pendingAddedRows(int count) {
    return '$count 行追加';
  }

  @override
  String pendingDeletedRows(int count) {
    return '$count 行削除';
  }

  @override
  String get showSqlButton => 'SQL を表示';

  @override
  String get revertButton => '元に戻す';

  @override
  String get pendingTabTooltip => '未送信の変更があります';

  @override
  String get settingsAppearanceDescription =>
      'テーマ、色、フォント、インターフェースのサイズ。変更はすぐに反映されます。';

  @override
  String get settingsTabsDescription => 'タブの位置。';

  @override
  String get settingsDataViewsDescription => 'データグリッドでの行の表示。';

  @override
  String get settingsEditorDescription => 'SQL エディターのフォント。';

  @override
  String get settingsKeymapDescription =>
      '各コマンドのキー。コマンドには複数のキーを割り当てられます。検索でキーを押すとそのコマンドが見つかります。';

  @override
  String get settingsBackupDescription =>
      '設定を専用のファイルにまとめ、保存したり別のコンピューターへ移したりします。';

  @override
  String get settingsPrivacyDescription => 'アプリがコンピューターに保存するものと送信するもの。';

  @override
  String get settingsAboutDescription => 'バージョン、アップデート、問題の報告先。';

  @override
  String get settingChanged => '変更済み';

  @override
  String get settingResetTooltip => '既定値に戻す';

  @override
  String get settingsChangedNote => '変更した設定には印が付き、印から既定値に戻せます。';

  @override
  String get settingsResetAll => 'すべてリセット';

  @override
  String settingsResetAllTitle(int count) {
    return '$count 件の設定を既定値に戻しますか?';
  }

  @override
  String get settingsResetAllWarning => '選んだ値は失われます。';

  @override
  String columnCount(int count) {
    return '$count 列';
  }

  @override
  String get primaryKeyTooltip => '主キー';

  @override
  String get foreignKeyTooltip => '外部キー';

  @override
  String get noRelations => 'このテーブルを参照するテーブルはなく、このテーブルも他を参照していません。';

  @override
  String get referencesTitle => '参照先';

  @override
  String get referencedByTitle => '参照元';

  @override
  String get structureTitle => '構造';

  @override
  String get relationsTitle => 'リレーション';

  @override
  String get searchKeySelect => '選択';

  @override
  String get searchKeyOpen => '開く';

  @override
  String get searchKeyNextCategory => '次のカテゴリー';

  @override
  String get actionPinTable => '上部に固定';

  @override
  String get actionUnpinTable => '固定を解除';

  @override
  String get settingConfirmSubmitTitle => '送信前に確認';

  @override
  String get settingConfirmSubmitDescription => 'テーブルの変更を書き込む文を、実行前に表示します。';

  @override
  String get settingConfirmSubmitKeywords => '保存,commit,sql,プレビュー,確認';

  @override
  String confirmSubmitTitle(int count) {
    return '$count 個の文を実行しますか?';
  }

  @override
  String get confirmSubmitWarning => '変更がデータベースに書き込まれます。';

  @override
  String get menuFile => 'ファイル';

  @override
  String get menuEdit => '編集';

  @override
  String get menuView => '表示';

  @override
  String get menuQuery => 'クエリ';

  @override
  String get menuWindow => 'ウィンドウ';

  @override
  String get settingsCategoryExplorer => 'データベースツリー';

  @override
  String get settingsExplorerDescription => '左のツリーでのデータソースとその内容の表示。';

  @override
  String get settingGroupTablesTitle => 'テーブルを接頭辞でまとめる';

  @override
  String get settingGroupTablesDescription =>
      '30 個以上のテーブルがあるフォルダーで、名前の始まりが同じもの (members_… など) をまとめます。';

  @override
  String get settingGroupTablesKeywords => '接頭辞,グループ,フォルダー,ツリー,テーブル';

  @override
  String get settingGroupTabsTitle => 'タブをデータソースでまとめる';

  @override
  String get settingGroupTabsDescription => '列の中で、各データソースのタブの上にその名前を表示します。';

  @override
  String get settingGroupTabsKeywords => 'グループ,データソース,接続,タブ,列,タイトル';

  @override
  String get settingGroupTabsOnlyInColumn =>
      '右側の列に並ぶタブでのみ使えます。タブの位置を「右」にしてください。';

  @override
  String get settingWindowButtonsTitle => 'ウィンドウのボタン';

  @override
  String get settingWindowButtonsDescription =>
      'タイトルバーのボタン。タイル型ウィンドウマネージャーではウィンドウを最小化・最大化することはまれで、「閉じる」だけで足りることがあります。';

  @override
  String get settingWindowButtonsKeywords =>
      'タイトルバー, 最小化, 最大化, 閉じる, 非表示, タイル, ウィンドウマネージャー, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'このウィンドウのタイトルバーとボタンはデスクトップが描画します。';
}
