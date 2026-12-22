// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get settingsCategoryAppearance => '모양';

  @override
  String get settingsCategoryTabs => '탭';

  @override
  String get settingsCategoryDataViews => '데이터 뷰';

  @override
  String get settingsCategoryEditor => 'SQL 편집기';

  @override
  String get systemDefault => '시스템 기본값';

  @override
  String get settingLanguageTitle => '언어';

  @override
  String get settingLanguageDescription =>
      '인터페이스 언어입니다. 시스템 기본값은 데스크톱의 언어를 따릅니다.';

  @override
  String get settingLanguageKeywords => '언어, 로캘, 번역, 지역화, 한국어';

  @override
  String get settingThemeTitle => '테마';

  @override
  String get settingThemeDescription => '라이트 또는 다크 색상, 또는 시스템 설정을 따릅니다.';

  @override
  String get settingThemeKeywords => '색, 색상, 다크 모드, 어두운, 야간';

  @override
  String get themeModeSystem => '시스템';

  @override
  String get themeModeLight => '라이트';

  @override
  String get themeModeDark => '다크';

  @override
  String get settingLightSchemeTitle => '라이트 색 구성표';

  @override
  String get settingLightSchemeDescription =>
      '라이트 테마에서 인터페이스, 데이터 그리드, SQL 편집기의 색상입니다.';

  @override
  String get settingDarkSchemeTitle => '다크 색 구성표';

  @override
  String get settingDarkSchemeDescription =>
      '다크 테마에서 인터페이스, 데이터 그리드, SQL 편집기의 색상입니다.';

  @override
  String get settingSchemeKeywords => '색, 색상, 팔레트, 구문, 강조';

  @override
  String get settingHighContrastTitle => '고대비';

  @override
  String get settingHighContrastDescription =>
      '어느 색 구성표에서든 텍스트, 선, 구문 색상의 대비를 높입니다.';

  @override
  String get settingHighContrastKeywords => '대비, 접근성, 가독성, 색상';

  @override
  String get settingInterfaceFontTitle => '인터페이스 글꼴';

  @override
  String get settingInterfaceFontDescription =>
      '패널, 탭, 메뉴, 대화상자. 기본값은 앱에 포함된 Inter입니다.';

  @override
  String get settingFontKeywords => '글꼴, 폰트, 서체, 텍스트';

  @override
  String get settingInterfaceFontSizeTitle => '인터페이스 글꼴 크기';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return '패널, 탭, 메뉴, 대화 상자($min~$max). 테이블과 SQL 편집기는 따로 설정합니다.';
  }

  @override
  String get settingFontSizeKeywords => '글자 크기, 폰트 크기, 포인트, 크게, 작게';

  @override
  String get settingInterfaceScaleTitle => '인터페이스 배율';

  @override
  String get settingInterfaceScaleDescription => '전체 인터페이스의 크기입니다.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return '전체 인터페이스의 크기입니다. $zoomIn 및 $zoomOut 키로 확대/축소하고 $reset 키로 초기화합니다.';
  }

  @override
  String get settingInterfaceScaleKeywords => '확대, 축소, 줌, 배율, 크기';

  @override
  String get settingTabPlacementTitle => '탭 위치';

  @override
  String get settingTabPlacementDescription =>
      '열린 탭 위에 탭을 한 줄로 표시하거나, 오른쪽에 크기를 조절할 수 있는 열로 표시합니다.';

  @override
  String get settingTabPlacementKeywords => '위치, 배치, 레이아웃, 세로, 가로';

  @override
  String get tabPlacementTop => '위쪽';

  @override
  String get tabPlacementRight => '오른쪽';

  @override
  String get settingGridFontTitle => '글꼴';

  @override
  String get settingGridFontDescription =>
      '데이터 그리드의 텍스트. 기본값은 앱에 포함된 JetBrains Mono입니다.';

  @override
  String get settingGridFontKeywords => '그리드, 테이블, 표';

  @override
  String get settingGridFontSizeTitle => '글꼴 크기';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return '데이터 그리드의 텍스트($min~$max). SQL 편집기는 1포인트 더 큽니다.';
  }

  @override
  String get settingRowHeightTitle => '행 높이';

  @override
  String get settingRowHeightDescription =>
      '데이터 그리드 행의 높이(논리 픽셀). 글꼴 크기에 필요한 높이보다 낮아지지 않습니다.';

  @override
  String get settingRowHeightKeywords => '행, 줄, 간격, 밀도, 촘촘';

  @override
  String get settingPageSizeTitle => '페이지 크기';

  @override
  String get settingPageSizeDescription =>
      '쿼리가 일시 중지하기 전에 가져오는 행 수. 테이블 탭에서 따로 정할 수 있습니다.';

  @override
  String get settingPageSizeKeywords => '제한, 가져오기, 페이지, 페이징, 결과';

  @override
  String get pageSizeAll => '전체';

  @override
  String get settingEditorFontTitle => '글꼴';

  @override
  String get settingEditorFontDescription =>
      'SQL 편집기와 다른 곳의 SQL: 필터, DDL, 값. 기본값은 앱에 포함된 JetBrains Mono입니다.';

  @override
  String get settingEditorFontKeywords => '콘솔, 코드, 고정폭, 모노스페이스';

  @override
  String get settingSoftWrapTitle => '긴 줄 줄바꿈';

  @override
  String get settingSoftWrapDescription =>
      'SQL 편집기에 다 들어가지 않는 줄을 아래로 이어서 표시합니다. 끄면 편집기가 가로로 스크롤되고, 긴 스크립트에서도 스크롤바가 정확합니다.';

  @override
  String get settingSoftWrapKeywords => '줄바꿈, 자동 줄바꿈, 긴 줄';

  @override
  String get settingInlineHintsTitle => '문에 이름 표시';

  @override
  String get settingInlineHintsDescription =>
      'SQL 편집기에서 값 앞에 그 값이 들어가는 열을, 리터럴 앞에 그 값이 전달되는 매개변수를 표시합니다.';

  @override
  String get settingInlineHintsKeywords => '힌트, 인레이 힌트, 매개변수 이름, 열 이름, insert';

  @override
  String settingsNoMatch(String query) {
    return '\"$query\"와(과) 일치하는 설정이 없습니다';
  }

  @override
  String get settingsSearchHint => '설정 검색';

  @override
  String get clearSearchTooltip => '지우기 (Esc)';

  @override
  String get fontSearchHint => '글꼴 검색';

  @override
  String get fontListFailed => '설치된 글꼴 목록을 가져올 수 없습니다.';

  @override
  String get fontNoMatch => '일치하는 글꼴이 없습니다.';

  @override
  String get tabSearchHint => '탭 검색';

  @override
  String get noTabsHint => '데이터 소스를 더블 클릭하면 콘솔이, 테이블을 더블 클릭하면 데이터가 열립니다';

  @override
  String get settingsButtonTooltip => '설정';

  @override
  String get hideSettingsCategoriesTooltip => '카테고리 숨기기';

  @override
  String get showSettingsCategoriesTooltip => '카테고리 표시';

  @override
  String get allTabsTooltip => '모든 탭';

  @override
  String get noMatchingTabs => '일치하는 탭이 없습니다';

  @override
  String get closeTabTooltip => '닫기';

  @override
  String get fileTypeAll => '모든 파일';

  @override
  String get fileTypeSqlite => 'SQLite 데이터베이스';

  @override
  String get fileTypeAccess => 'Microsoft Access 데이터베이스';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite에는 이 파일의 폴더가 필요하지만 Flatpak이 Rosebase가 폴더를 여는 것을 허용하지 않습니다. 터미널에서 폴더를 허용하고 Rosebase를 다시 시작하세요: flatpak override --user --filesystem=<폴더> dev.rosebase.rosebase';

  @override
  String get cancel => '취소';

  @override
  String get close => '닫기';

  @override
  String get copy => '복사';

  @override
  String get editorCut => '잘라내기';

  @override
  String get editorPaste => '붙여넣기';

  @override
  String get editorUndo => '실행 취소';

  @override
  String get editorRedo => '다시 실행';

  @override
  String get save => '저장';

  @override
  String get search => '검색';

  @override
  String get renameDataSourceTitle => '데이터 소스 이름 바꾸기';

  @override
  String get rename => '이름 바꾸기';

  @override
  String get addDataSourceTooltip => '데이터 소스 추가';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver 파일…';
  }

  @override
  String get openSqliteFile => '데이터베이스 파일 열기…';

  @override
  String get treeSearchHint => '데이터베이스 검색';

  @override
  String get treeNoTables => '테이블 없음';

  @override
  String get treeTables => '테이블';

  @override
  String get treeViews => '뷰';

  @override
  String get treeRoutines => '루틴';

  @override
  String get treeIndexes => '인덱스';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => '고유';

  @override
  String get loading => '로드 중…';

  @override
  String get chooseSchemasTooltip => '표시할 스키마 선택';

  @override
  String get chooseDatabasesTooltip => '표시할 데이터베이스 선택';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown / $all';
  }

  @override
  String get actionOpenConsole => '콘솔 열기';

  @override
  String get actionRefresh => '새로 고침';

  @override
  String get actionEdit => '편집…';

  @override
  String get actionRename => '이름 바꾸기…';

  @override
  String get actionRemove => '제거';

  @override
  String get actionOpenData => '데이터 열기';

  @override
  String get shownSchemas => '표시할 스키마';

  @override
  String get allSchemas => '모든 스키마';

  @override
  String get shownDatabases => '표시할 데이터베이스';

  @override
  String get allDatabases => '모든 데이터베이스';

  @override
  String fillIn(String fields) {
    return '입력 필요: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return '연결됨 · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return '키링에 비밀번호를 저장할 수 없습니다: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return '$driver 데이터 소스 편집';
  }

  @override
  String newSourceTitle(String driver) {
    return '새 $driver 데이터 소스';
  }

  @override
  String get fieldName => '이름';

  @override
  String get fieldHost => '호스트';

  @override
  String get fieldPort => '포트';

  @override
  String get fieldDatabase => '데이터베이스';

  @override
  String get fieldUser => '사용자';

  @override
  String get fieldPassword => '비밀번호';

  @override
  String get fieldDefaultSchema => '기본 스키마';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint => '없음: 테이블 이름 앞에 데이터베이스를 붙입니다';

  @override
  String get passwordUnchangedHint => '변경 안 함';

  @override
  String get passwordInKeyring => '비밀번호는 데스크톱 키링에 보관됩니다.';

  @override
  String get testConnection => '연결 테스트';

  @override
  String copiedTruncated(String size, int rows) {
    return '$rows행 중 처음 $size개 셀을 복사했습니다: 선택 영역이 복사 한도보다 큽니다';
  }

  @override
  String copiedCells(String size) {
    return '$size개 셀을 복사했습니다';
  }

  @override
  String get connecting => '연결 중…';

  @override
  String cannotOpen(String name, String error) {
    return '$name을(를) 열 수 없습니다: $error';
  }

  @override
  String get running => '실행 중…';

  @override
  String get noResultSet => '쿼리가 결과 집합을 반환하지 않았습니다';

  @override
  String runQueryHint(String shortcut) {
    return '$shortcut 키로 쿼리 실행';
  }

  @override
  String get noRows => '행 없음';

  @override
  String get noRowsMatchFilter => '필터와 일치하는 행이 없습니다';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행',
    );
    return '$rows$_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행',
    );
    return '$rows$_temp0 영향받음';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => '값 패널 (Shift+Enter)';

  @override
  String get viewOptionsTooltip => '보기 옵션';

  @override
  String get viewTranspose => '전치';

  @override
  String errorPosition(int line, int column) {
    return '$line행 $column열';
  }

  @override
  String get error => '오류';

  @override
  String errorAt(String position) {
    return '$position에서 오류';
  }

  @override
  String cannotCount(String error) {
    return '개수를 셀 수 없습니다: $error';
  }

  @override
  String get fileTypeDelimited => 'CSV 및 TSV 파일';

  @override
  String cannotRead(String path, String reason) {
    return '$path을(를) 읽을 수 없습니다: $reason';
  }

  @override
  String get csvUnclosedQuote => '따옴표로 묶인 필드가 닫히지 않았습니다';

  @override
  String get csvQuoteInUnquotedField => '따옴표로 묶이지 않은 필드에 따옴표가 있습니다';

  @override
  String get csvTextAfterQuotedField => '따옴표로 묶인 필드 뒤에 텍스트가 있습니다';

  @override
  String fileIsEmpty(String path) {
    return '$path이(가) 비어 있습니다';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return '$table에 다음 열이 없습니다: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return '$row행의 필드는 $fields개이지만 헤더는 $header개입니다';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 행',
    );
    return '$_temp0을 추가했습니다: 제출하면 테이블에 기록됩니다';
  }

  @override
  String get submitBeforeSorting => '행을 정렬하려면 변경 사항을 제출하거나 되돌리세요';

  @override
  String get zeroRows => '0행';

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
  String get changesNotWritten => '변경 사항이 기록되지 않았습니다';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds초';
  }

  @override
  String get firstPage => '첫 페이지';

  @override
  String get previousPage => '이전 페이지';

  @override
  String get nextPage => '다음 페이지';

  @override
  String get lastPage => '마지막 페이지';

  @override
  String get pageSize => '페이지 크기';

  @override
  String get countRows => '행 수 세기';

  @override
  String get reloadTooltip => '다시 로드';

  @override
  String get autoRefresh => '자동 새로 고침';

  @override
  String autoRefreshEvery(String interval) {
    return '$interval마다 자동 새로 고침';
  }

  @override
  String get autoRefreshOff => '끄기';

  @override
  String everyInterval(String interval) {
    return '$interval마다';
  }

  @override
  String get stopTooltip => '중지';

  @override
  String get addRowTooltip => '행 추가';

  @override
  String get deleteRowsTooltip => '선택한 행 삭제 또는 복원';

  @override
  String get revertTooltip => '변경 사항 되돌리기';

  @override
  String get previewChangesTooltip => '변경 사항 미리 보기';

  @override
  String get tablePanelChanges => '변경 사항';

  @override
  String queryConsoleTitle(String table) {
    return '$table 콘솔';
  }

  @override
  String get toConsole => '콘솔로';

  @override
  String get toConsoleTooltip => '쿼리를 테이블 콘솔 끝에 추가합니다';

  @override
  String get submitTooltip => '제출';

  @override
  String get transactionAuto => 'Tx: 자동';

  @override
  String get transactionManual => 'Tx: 수동';

  @override
  String get commit => '커밋';

  @override
  String get rollback => '롤백';

  @override
  String get importTooltip => 'CSV 또는 TSV 파일에서 행 가져오기';

  @override
  String get blockedDefinitionLoading => '테이블 정의를 읽는 중…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return '테이블 정의를 읽을 수 없습니다: $error';
  }

  @override
  String get blockedNoPrimaryKey => '테이블에 기본 키도, 행을 찾을 수 있는 열도 없어 편집이 꺼져 있습니다.';

  @override
  String get rowsFoundByValues =>
      '테이블에 기본 키가 없습니다: 행은 모든 값으로 찾습니다. 동일한 행 여러 개에 해당하는 변경은 거부됩니다.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return '결과에 키 열 $columns이(가) 없습니다.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\n한 행이 아닌 $changed개 행이 변경되므로 아무것도 기록하지 않았습니다. 읽은 후 행이 바뀌었을 수 있습니다: 다시 로드한 후 다시 시도하세요.';
  }

  @override
  String get refusedNotConnected => '연결되지 않음';

  @override
  String get refusedQueryRunning => '쿼리가 실행 중입니다';

  @override
  String get runStatementTooltip => '캐럿 위치의 문 실행';

  @override
  String get runAllTooltip => '모든 문 실행';

  @override
  String get historyTooltip => '쿼리 기록';

  @override
  String get historyEmpty => '이 데이터 소스에서 아직 실행한 쿼리가 없습니다';

  @override
  String get historyEmptyTab => '이 탭에서 아직 실행한 쿼리가 없습니다';

  @override
  String get nothingMatches => '일치하는 항목 없음';

  @override
  String get insert => '삽입';

  @override
  String get valueTitle => '값';

  @override
  String get recordTitle => '레코드';

  @override
  String get openInValueTab => '값 탭에서 열기';

  @override
  String get selectCell => '셀을 선택하세요';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · $row행';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count자',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return '처음 $count자 표시';
  }

  @override
  String get formatJson => 'JSON 서식 지정';

  @override
  String get rawValue => '원본';

  @override
  String cannotSave(String reason) {
    return '저장할 수 없습니다: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return '$name을(를) 바꾸시겠습니까?';
  }

  @override
  String get overwriteWarning => '파일이 이미 있습니다. 내용이 사라집니다.';

  @override
  String get actionReplace => '바꾸기';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 행',
    );
    return '$_temp0을 $path에 저장했습니다';
  }

  @override
  String get export => '내보내기';

  @override
  String get exportSqlInserts => 'SQL INSERT 문';

  @override
  String get pickerToggleTooltip => '선택기 표시/숨기기 (Alt+Down)';

  @override
  String get pickerNow => '지금';

  @override
  String get pickerToday => '오늘';

  @override
  String get pickerCloseTooltip => '선택기를 닫고 값 입력 (Esc)';

  @override
  String get previousMonth => '이전 달';

  @override
  String get nextMonth => '다음 달';

  @override
  String get previousYear => '이전 연도';

  @override
  String get nextYear => '다음 연도';

  @override
  String get earlierYears => '더 이전 연도';

  @override
  String get laterYears => '더 이후 연도';

  @override
  String get chooseMonth => '월 선택';

  @override
  String get chooseYear => '연도 선택';

  @override
  String get settingsTabTitle => '설정';

  @override
  String get keyringDismissed => '키링 프롬프트가 닫혔습니다';

  @override
  String get defaultSchemaTag => '기본값';

  @override
  String get monospaceTag => '고정폭';

  @override
  String get settingsCategoryKeymap => '키맵';

  @override
  String get keymapKeywords => '단축키, 키보드 단축키, 핫키, 키 바인딩, 키보드';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => '▶ 버튼으로 쿼리 실행';

  @override
  String get noShortcut => '단축키 없음';

  @override
  String get addShortcutTooltip => '단축키 추가';

  @override
  String removeShortcutTooltip(String shortcut) {
    return '$shortcut 제거';
  }

  @override
  String get resetShortcutsTooltip => '기본 단축키로 복원';

  @override
  String get pressShortcut => '단축키를 누르세요…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut 키에는 $control, $alt 또는 $meta가 필요합니다';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut 키는 이미 \"$command\"에 할당되어 있습니다.';
  }

  @override
  String get reassignShortcut => '다시 할당';

  @override
  String get findByShortcutTooltip => '단축키로 작업 찾기';

  @override
  String shortcutNotBound(String shortcut) {
    return '$shortcut 키에 할당된 작업이 없습니다';
  }

  @override
  String get commandOpenFileTitle => '파일 열기';

  @override
  String get commandOpenFileDescription =>
      '데이터 소스로 추가할 데이터베이스 파일이나, 콘솔에서 편집할 SQL 파일을 묻습니다.';

  @override
  String get commandGlobalSearchTitle => '전체 검색';

  @override
  String get commandGlobalSearchDescription =>
      '데이터 소스, 이미 읽은 테이블과 열, 열린 탭, 설정을 찾습니다.';

  @override
  String get commandNewConsoleTitle => '새 콘솔';

  @override
  String get commandNewConsoleDescription => '현재 탭의 데이터 원본에서 콘솔을 엽니다.';

  @override
  String get commandSaveFileTitle => '저장';

  @override
  String get commandSaveFileDescription =>
      '콘솔의 텍스트를 SQL 파일에 저장하거나, 저장할 위치를 묻습니다.';

  @override
  String get commandSaveFileAsTitle => '다른 이름으로 저장';

  @override
  String get commandSaveFileAsDescription =>
      '콘솔의 텍스트를 새 SQL 파일에 저장하고, 이후 콘솔은 그 파일을 편집합니다.';

  @override
  String get fileTypeSql => 'SQL 파일';

  @override
  String get unsavedChanges => '저장하지 않은 변경 사항';

  @override
  String get closeUnsavedTitle => '저장하지 않고 닫으시겠습니까?';

  @override
  String get closeUnsavedWarning => '다음 파일의 저장하지 않은 변경 사항이 사라집니다:';

  @override
  String get sqlFileNeedsSource =>
      '먼저 데이터 소스를 추가하세요. SQL 파일은 데이터 소스의 콘솔에서 열립니다.';

  @override
  String get dropFilesHint => 'SQL 파일이나 데이터베이스 파일을 놓아서 여세요';

  @override
  String get commandCloseTabTitle => '탭 닫기';

  @override
  String get commandCloseTabDescription => '현재 탭을 닫습니다.';

  @override
  String get commandNextTabTitle => '다음 탭';

  @override
  String get commandNextTabDescription => '다음 탭으로 전환합니다.';

  @override
  String get commandPreviousTabTitle => '이전 탭';

  @override
  String get commandPreviousTabDescription => '이전 탭으로 전환합니다.';

  @override
  String get commandRunQueryTitle => '실행';

  @override
  String get commandRunQueryDescription =>
      '캐럿 위치의 문을 실행합니다. 테이블 탭에서는 보류 중인 변경 사항을 제출하거나 행을 다시 로드합니다.';

  @override
  String get commandRunScriptTitle => '모두 실행';

  @override
  String get commandRunScriptDescription => '콘솔의 모든 문을 실행합니다.';

  @override
  String get commandStopQueryTitle => '중지';

  @override
  String get commandStopQueryDescription => '실행 중인 쿼리를 중지합니다.';

  @override
  String get commandOpenHistoryTitle => '쿼리 기록';

  @override
  String get commandOpenHistoryDescription => '콘솔에서 실행한 쿼리를 표시합니다.';

  @override
  String get commandRefreshSchemaTitle => '데이터베이스 트리 새로 고침';

  @override
  String get commandRefreshSchemaDescription => '현재 탭 데이터 원본의 트리를 다시 로드합니다.';

  @override
  String get commandToggleSoftWrapTitle => '줄바꿈 전환';

  @override
  String get commandToggleSoftWrapDescription =>
      'SQL 편집기의 긴 줄을 줄바꿈하거나 가로로 스크롤합니다.';

  @override
  String get commandFormatSqlTitle => 'SQL 서식 지정';

  @override
  String get commandFormatSqlDescription =>
      '선택 영역 또는 콘솔 전체 텍스트를 읽기 쉽게 배치합니다. 절은 새 줄에, 목록은 한 줄에 한 항목씩.';

  @override
  String get commandCompactSqlTitle => 'SQL 압축';

  @override
  String get commandCompactSqlDescription =>
      '선택 영역 또는 콘솔 전체 텍스트의 각 문을 한 줄로 만듭니다.';

  @override
  String get commandExplainPlanTitle => '실행 계획';

  @override
  String get commandExplainPlanDescription =>
      '선택 영역 또는 커서 위치의 문을 데이터베이스가 어떻게 실행할지 보여 줍니다.';

  @override
  String get consoleNoDatabaseWarning => '스키마 없는 테이블 이름은 찾을 수 없습니다';

  @override
  String get runThisStatement => '이 문 실행';

  @override
  String editorLineColumn(int line, int column) {
    return '$line행, $column열';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return '문 $index/$count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => '설정';

  @override
  String get commandOpenSettingsDescription => '설정을 엽니다.';

  @override
  String get commandNextBlockTitle => '다음 영역';

  @override
  String get commandNextBlockDescription =>
      '키보드를 창의 다음 부분으로 옮깁니다: 데이터베이스 트리, 탭, 도구 모음, 편집기, 그리드.';

  @override
  String get commandPreviousBlockTitle => '이전 영역';

  @override
  String get commandPreviousBlockDescription => '키보드를 창의 이전 부분으로 옮깁니다.';

  @override
  String get commandGoToExplorerTitle => '데이터베이스 트리로 이동';

  @override
  String get commandGoToExplorerDescription =>
      '키보드를 데이터베이스 트리로 옮기며, 숨겨져 있으면 표시합니다.';

  @override
  String get commandGoToTabsTitle => '탭으로 이동';

  @override
  String get commandGoToTabsDescription =>
      '키보드를 탭 목록으로 옮깁니다. 화살표로 탭을 바꾸고, 입력하면 검색하며, Enter로 탭 안으로 들어갑니다.';

  @override
  String get commandGoToToolbarTitle => '도구 모음으로 이동';

  @override
  String get commandGoToToolbarDescription =>
      '키보드를 탭 내용 위의 첫 번째 버튼으로 옮깁니다. Tab으로 다음 버튼으로 이동합니다.';

  @override
  String get commandGoToEditorTitle => '편집기로 이동';

  @override
  String get commandGoToEditorDescription => '키보드를 콘솔의 SQL 편집기나 테이블의 필터로 옮깁니다.';

  @override
  String get commandGoToGridTitle => '그리드로 이동';

  @override
  String get commandGoToGridDescription => '키보드를 행 그리드로 옮깁니다.';

  @override
  String get commandZoomInTitle => '확대';

  @override
  String get commandZoomInDescription => '전체 인터페이스를 크게 합니다.';

  @override
  String get commandZoomOutTitle => '축소';

  @override
  String get commandZoomOutDescription => '전체 인터페이스를 작게 합니다.';

  @override
  String get commandZoomResetTitle => '확대/축소 초기화';

  @override
  String get commandZoomResetDescription => '인터페이스를 100%로 표시합니다.';

  @override
  String get commandShowContextMenuTitle => '컨텍스트 메뉴 열기';

  @override
  String get commandShowContextMenuDescription => '선택한 항목의 메뉴를 오른쪽 클릭과 같이 엽니다.';

  @override
  String get commandAddRowTitle => '행 추가';

  @override
  String get commandAddRowDescription => '편집 중인 테이블에 행을 추가합니다.';

  @override
  String get commandDeleteRowsTitle => '행 삭제';

  @override
  String get commandDeleteRowsDescription => '선택한 행을 삭제 대상으로 표시하거나 복원합니다.';

  @override
  String get commandSetNullTitle => 'NULL로 설정';

  @override
  String get commandSetNullDescription => '선택한 셀을 NULL로 설정합니다.';

  @override
  String get commandRevertChangesTitle => '변경 사항 되돌리기';

  @override
  String get commandRevertChangesDescription => '테이블의 보류 중인 변경 사항을 버립니다.';

  @override
  String get commandSelectAllCellsTitle => '모든 셀 선택';

  @override
  String get commandSelectAllCellsDescription => '그리드의 모든 행과 열을 선택합니다.';

  @override
  String get commandCopyCellsTitle => '셀 복사';

  @override
  String get commandCopyCellsDescription => '선택한 셀을 탭으로 구분해 복사합니다.';

  @override
  String get commandEditCellTitle => '셀 편집';

  @override
  String get commandEditCellDescription => '포커스된 셀에서 편집기를 엽니다.';

  @override
  String get cellMenuCopyAs => '다른 형식으로 복사';

  @override
  String get cellMenuFilter => '값으로 필터';

  @override
  String get cellMenuRevertValues => '값 되돌리기';

  @override
  String get cellMenuShowValue => '값 보기';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 행 복제',
      one: '행 복제',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 행 삭제',
      one: '행 삭제',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 행 복원',
      one: '행 복원',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => '열로 이동';

  @override
  String get columnListSearchHint => '열 검색';

  @override
  String get columnListPrimaryKey => '기본 키';

  @override
  String get globalSearchHint => '데이터 소스, 테이블, 열, 탭, 설정';

  @override
  String get globalSearchPrompt => '입력하여 검색합니다. Tab으로 범주를 바꿉니다.';

  @override
  String get nothingFound => '찾은 항목이 없습니다';

  @override
  String globalSearchNotSearched(String sources) {
    return '검색되지 않음: $sources. 스키마를 읽으면(예: 데이터베이스 트리에서 열기) 테이블과 열이 검색됩니다.';
  }

  @override
  String get searchCategoryAll => '전체';

  @override
  String get searchCategoryDataSources => '데이터 소스';

  @override
  String get searchCategoryTables => '테이블';

  @override
  String get searchCategoryColumns => '열';

  @override
  String get searchCategoryTabs => '열린 탭';

  @override
  String get searchCategorySettings => '설정';

  @override
  String get consoleOutputTab => '데이터베이스 출력';

  @override
  String get consoleHistoryTab => '기록';

  @override
  String get historyRunAgain => '다시 실행';

  @override
  String get consoleMessagesTab => '메시지';

  @override
  String get consoleOutputTitle => '출력';

  @override
  String get consoleMaximizeOutput => '출력 최대화';

  @override
  String get consoleRestoreOutput => '출력 복원';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '문 $count개',
      one: '문 1개',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '오류 $count개',
      one: '오류 1개',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행',
      one: '행',
    );
    return '$rows$_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행',
      one: '행',
    );
    return '처음 $rows$_temp0';
  }

  @override
  String get consoleErrorMeta => '오류';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '행 변경됨',
      one: '행 변경됨',
    );
    return '$rows$_temp0';
  }

  @override
  String get consoleErrorTitle => '오류';

  @override
  String consoleErrorCodeTitle(String code) {
    return '오류 $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return '문 $index, $line행.';
  }

  @override
  String get consoleErrorBefore => '그 앞의 문은 실행되었습니다.';

  @override
  String consoleGoToLine(int line) {
    return '$line행으로 이동';
  }

  @override
  String get consoleCopyError => '오류 복사';

  @override
  String get consoleNoMessages => '아직 메시지가 없습니다';

  @override
  String get consoleHintRun => '커서 위치의 문 실행';

  @override
  String get consoleHintRunAll => '전체 스크립트 실행';

  @override
  String get consoleHintExplain => '실행 계획 보기';

  @override
  String get consoleHintGutterRuns => '여백에서 문 하나를 실행';

  @override
  String get commandToggleOutputTitle => '출력 표시 전환';

  @override
  String get commandToggleOutputDescription => '콘솔 편집기 아래의 출력을 숨기거나 다시 표시합니다.';

  @override
  String get consoleCutNote =>
      '그 뒤에 다른 문이 실행되어 첫 페이지의 행만 가져왔습니다. 나머지는 이 문만 따로 실행하세요.';

  @override
  String get consoleHideResults => '결과 접기';

  @override
  String get consoleShowResults => '결과 펼치기';

  @override
  String get historyScopeTab => '이 탭';

  @override
  String get historyScopeDataSource => '전체 데이터 소스';

  @override
  String get historyScopeTooltip => '표시할 쿼리';

  @override
  String get columnMenuCopyName => '열 이름 복사';

  @override
  String get columnMenuPin => '열 고정';

  @override
  String get columnMenuUnpin => '열 고정 해제';

  @override
  String get columnMenuPinUpTo => '여기까지 열 고정';

  @override
  String get columnMenuUnpinAll => '모든 열 고정 해제';

  @override
  String get columnMenuHide => '열 숨기기';

  @override
  String get columnMenuHideOthers => '다른 열 숨기기';

  @override
  String get columnMenuShowAll => '모든 열 표시';

  @override
  String get columnMenuFitToWindow => '창에 맞게 열 조정';

  @override
  String get columnMenuResetWidths => '열 너비 초기화';

  @override
  String get columnMenuSortAscending => 'ORDER BY 오름차순';

  @override
  String get columnMenuSortDescending => 'ORDER BY 내림차순';

  @override
  String get tabMenuClose => '닫기';

  @override
  String get tabMenuCloseOthers => '다른 탭 닫기';

  @override
  String get tabMenuCloseAll => '모든 탭 닫기';

  @override
  String get tabMenuCloseBelow => '아래 탭 닫기';

  @override
  String get tabMenuCloseRight => '오른쪽 탭 닫기';

  @override
  String get tabMenuCopyReference => '참조 복사';

  @override
  String get tabMenuPin => '탭 고정';

  @override
  String get tabMenuUnpin => '탭 고정 해제';

  @override
  String get tabMenuReopenClosed => '닫은 탭 다시 열기';

  @override
  String get tabMenuExport => '데이터를 파일로 내보내기';

  @override
  String get unpinTabTooltip => '고정 해제';

  @override
  String get commandReopenClosedTabTitle => '닫은 탭 다시 열기';

  @override
  String get commandReopenClosedTabDescription => '마지막으로 닫은 탭을 다시 엽니다.';

  @override
  String get tabMenuUnpinAll => '모든 탭 고정 해제';

  @override
  String get actionModifyTable => '테이블 수정…';

  @override
  String get actionModifyColumn => '열 수정…';

  @override
  String get actionModifyIndex => '인덱스 수정…';

  @override
  String get actionNew => '새로 만들기';

  @override
  String get actionDrop => '삭제…';

  @override
  String get actionCopyName => '이름 복사';

  @override
  String get copyQualifiedName => '정규화된 이름';

  @override
  String get actionTruncate => '비우기…';

  @override
  String dropTableTitle(String name) {
    return '테이블 $name을(를) 삭제할까요?';
  }

  @override
  String dropViewTitle(String name) {
    return '뷰 $name을(를) 삭제할까요?';
  }

  @override
  String truncateTitle(String name) {
    return '$name의 모든 행을 삭제할까요?';
  }

  @override
  String get dropTableWarning => '테이블과 모든 행이 삭제되고 해당 탭이 닫힙니다. 되돌릴 수 없습니다.';

  @override
  String get dropViewWarning => '뷰가 삭제되고 해당 탭이 닫힙니다. 되돌릴 수 없습니다.';

  @override
  String get truncateWarning => '테이블은 남고 모든 행이 삭제됩니다. 되돌릴 수 없습니다.';

  @override
  String get dropCascade => 'CASCADE: 뷰와 외래 키 등 종속된 항목도 모두 삭제';

  @override
  String get truncateCascade => 'CASCADE: 이 테이블을 참조하는 테이블의 모든 행도 삭제';

  @override
  String get dropConfirm => '삭제';

  @override
  String get truncateConfirm => '비우기';

  @override
  String removeSourceTitle(String name) {
    return '$name을(를) 제거할까요?';
  }

  @override
  String get removeSourceWarning =>
      '데이터 소스가 연결 설정 및 저장된 비밀번호와 함께 목록에서 제거됩니다. 데이터베이스 자체는 변경되지 않습니다.';

  @override
  String get consoleSourceTooltip => '쿼리를 실행할 데이터 소스';

  @override
  String get consoleWhereTooltip => '쿼리를 실행하는 곳';

  @override
  String get consoleDatabaseTooltip => '쿼리가 실행되는 데이터베이스. 쿼리의 USE로 변경됩니다';

  @override
  String get consoleSchemaTooltip => '쿼리가 실행되는 스키마. 쿼리의 SET search_path로 변경됩니다';

  @override
  String get consoleNoDatabase => '데이터베이스 없음';

  @override
  String structureTabTitle(String name) {
    return '$name 수정';
  }

  @override
  String get structureFolderColumns => '열';

  @override
  String get structureFolderKeys => '키';

  @override
  String get structureFolderForeignKeys => '외래 키';

  @override
  String get structureFolderIndexes => '인덱스';

  @override
  String get structureFolderChecks => '검사';

  @override
  String get structureFolderTriggers => '트리거';

  @override
  String get structureKindColumn => '열';

  @override
  String get structureKindKey => '키';

  @override
  String get structureKindForeignKey => '외래 키';

  @override
  String get structureKindIndex => '인덱스';

  @override
  String get structureKindCheck => '검사';

  @override
  String get structureKindTrigger => '트리거';

  @override
  String get structureAdd => '추가';

  @override
  String get structureRemove => '제거';

  @override
  String get structureDuplicate => '복제';

  @override
  String get structureMoveUp => '위로 이동';

  @override
  String get structureMoveDown => '아래로 이동';

  @override
  String get structureUnnamed => '이름 없음';

  @override
  String get structureAutoIncrementTag => '자동 증가';

  @override
  String get structureName => '이름';

  @override
  String get structureComment => '주석';

  @override
  String get structureEngine => '엔진';

  @override
  String get structureCollation => '콜레이션';

  @override
  String get structureNextAutoIncrement => '다음 자동 증가 값';

  @override
  String get structureOptions => '옵션';

  @override
  String get structureDataType => '데이터 형식';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => '자동 증가';

  @override
  String get structureColumnKind => '열 종류';

  @override
  String get structureColumnKindNormal => '일반';

  @override
  String get structureColumnKindVirtual => '생성됨, 가상';

  @override
  String get structureColumnKindStored => '생성됨, 저장';

  @override
  String get structureDefault => '기본값 식';

  @override
  String get structureExpression => '식';

  @override
  String get structureHidden => '숨김';

  @override
  String get structureOnUpdate => '업데이트 시';

  @override
  String get structureColumns => '열';

  @override
  String get structurePrimaryKey => '기본 키';

  @override
  String get structureUnique => '고유';

  @override
  String get structureTargetTable => '대상 테이블';

  @override
  String get structureTargetColumns => '대상 열';

  @override
  String get structureOnDelete => '삭제 시';

  @override
  String get structureCondition => '조건';

  @override
  String get structureTiming => '타이밍';

  @override
  String get structureEvents => '이벤트';

  @override
  String get structureForEachRow => '각 행마다';

  @override
  String get structureBody => '본문';

  @override
  String get structureAddColumnTo => '열 추가';

  @override
  String structureRemoveColumnFrom(String column) {
    return '$column 제거';
  }

  @override
  String get structurePreview => '미리 보기';

  @override
  String get structureNoChanges => '변경 사항 없음';

  @override
  String get structureExecute => '실행';

  @override
  String get structureOpenInConsole => '콘솔에서 열기';

  @override
  String get structureReset => '초기화';

  @override
  String structureConnectFailed(String error) {
    return '연결할 수 없습니다: $error';
  }

  @override
  String get hintRequired => '필수';

  @override
  String get hintNone => '없음';

  @override
  String get hintDatabaseDefault => '데이터베이스 기본값';

  @override
  String get hintNamedByDatabase => '데이터베이스가 이름 지정';

  @override
  String get hintNoDefault => '기본값 없음';

  @override
  String get hintNoPassword => '비밀번호 없음';

  @override
  String get hintEmptyString => '빈 문자열';

  @override
  String get structureSearchHint => '구조 검색';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return '행: $rows, 열: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return '$row행, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => '개인정보';

  @override
  String get settingPrivacyPolicyTitle => '개인정보 처리방침';

  @override
  String get settingPrivacyPolicyDescription =>
      'Rosebase가 이 컴퓨터에 저장하는 것과 네트워크로 보내는 것. 처리방침은 영어로 되어 있습니다.';

  @override
  String get settingPrivacyPolicyKeywords =>
      '개인정보, 프라이버시, 처리방침, 데이터, 개인 데이터, 텔레메트리, 추적, 통계, 로그, 비밀번호, 네트워크';

  @override
  String get readPrivacyPolicy => '읽기';

  @override
  String get privacyPolicyUnreadable => '앱 파일에서 처리방침을 읽을 수 없습니다.';

  @override
  String cannotOpenLink(String url) {
    return '데스크톱에서 $url을(를) 열 수 없습니다.';
  }

  @override
  String get settingsCategoryAbout => '정보';

  @override
  String get settingVersionTitle => '버전';

  @override
  String get settingVersionDescription =>
      '실행 중인 Rosebase의 버전입니다. 문제를 보고할 때 시스템 정보와 함께 복사하세요.';

  @override
  String get settingVersionKeywords => '버전, 빌드, 릴리스, 정보';

  @override
  String updateButton(String version) {
    return '$version(으)로 업데이트';
  }

  @override
  String updateRunningVersion(String version) {
    return '현재 버전은 $version입니다.';
  }

  @override
  String get updateDownload => '다운로드';

  @override
  String get updateReleasePage => '릴리스 페이지';

  @override
  String get updateHowToAppImage => '새 AppImage를 다운로드하여 이것 대신 실행하세요.';

  @override
  String updateHowToDeb(String file) {
    return '패키지를 다운로드하여 이것 위에 설치하세요: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return '번들을 다운로드하여 이것 위에 설치하세요: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase는 Nix flake에서 설치되었습니다: 해당 입력을 업데이트하고(`nix flake update`) 다시 빌드하세요.';

  @override
  String get updateHowToArchive => '압축 파일을 다운로드하여 이것 대신 풀어 놓으세요.';

  @override
  String get updateHowToMac =>
      '디스크 이미지를 다운로드하고 Rosebase를 응용 프로그램으로 끌어 이것을 대체하세요.';

  @override
  String get updateHowToWindows => '설치 프로그램을 다운로드하여 실행하세요. 이 버전을 대체합니다.';

  @override
  String get settingUpdatesTitle => '업데이트';

  @override
  String get settingUpdatesDescription =>
      'Rosebase는 시작할 때와 하루에 한 번 GitHub에 새 릴리스를 확인하고, 더 새로운 버전이 있으면 헤더에 표시합니다. 알파 또는 베타는 그것을 사용하는 사람에게만 제공됩니다.';

  @override
  String get settingUpdatesKeywords => '업데이트, 새 버전, 릴리스, 확인, 다운로드';

  @override
  String get updateUpToDate => '최신 버전입니다.';

  @override
  String get updateCheckFailed => '업데이트를 확인하기 위해 GitHub에 연결할 수 없습니다.';

  @override
  String get updateChecking => '업데이트 확인 중…';

  @override
  String get checkForUpdatesNow => '지금 확인';

  @override
  String get settingsCategoryBackup => '백업';

  @override
  String get settingSettingsFileTitle => '설정 파일';

  @override
  String get settingSettingsFileDescription =>
      '설정과 키보드 단축키를 파일로 저장하거나, 다른 컴퓨터에서 저장한 파일 등에서 가져옵니다. 데이터 소스, 비밀번호, 쿼리 기록, 열린 탭은 들어 있지 않습니다.';

  @override
  String get settingSettingsFileKeywords =>
      '내보내기, 가져오기, 이전, 옮기기, 복사, 백업, 파일, 단축키';

  @override
  String get settingsExport => '내보내기…';

  @override
  String get settingsImport => '가져오기…';

  @override
  String get settingsRestore => '가져오기 취소';

  @override
  String get settingsRestored => '가져오기 전의 설정으로 되돌렸습니다.';

  @override
  String get settingsFileType => 'Rosebase 설정';

  @override
  String settingsExported(String path) {
    return '설정을 $path에 저장했습니다';
  }

  @override
  String get settingsNotSettingsFile => 'Rosebase 설정 파일이 아닙니다';

  @override
  String settingsOtherApp(String app) {
    return '$app의 설정이 들어 있습니다';
  }

  @override
  String settingsNewer(String version) {
    return '더 새로운 Rosebase $version에서 저장되었습니다. 가져오려면 Rosebase를 업데이트하세요';
  }

  @override
  String get settingsSame => '파일의 설정이 지금 설정과 같습니다.';

  @override
  String get settingsImportTitle => '설정을 가져올까요?';

  @override
  String get settingsImportWarning =>
      '지금 설정은 다음 가져오기 전까지 보관되며, ‘가져오기 취소’로 되돌릴 수 있습니다.';

  @override
  String get settingsImportConfirm => '가져오기';

  @override
  String get settingsImportChanges => '다음 설정이 바뀝니다:';

  @override
  String get settingsImported => '설정을 가져왔습니다.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      '설정 파일을 GitHub 계정의 비밀 gist에 저장하고, 다른 컴퓨터 등에서 그곳으로부터 복원합니다. 비밀 gist는 목록이나 검색에 나오지 않지만 링크가 있는 사람은 누구나 읽을 수 있습니다. 데이터 소스나 비밀번호는 들어 있지 않습니다.';

  @override
  String get settingGistKeywords => 'github, gist, 백업, 클라우드, 동기화, 복원, 로그인';

  @override
  String get gistSignIn => 'GitHub에 로그인…';

  @override
  String gistSignedIn(String login) {
    return '$login(으)로 GitHub에 로그인됨';
  }

  @override
  String get gistSave => 'gist에 저장';

  @override
  String get gistRestore => 'gist에서 복원…';

  @override
  String get gistSignOut => '로그아웃';

  @override
  String get gistSaved => '설정을 비밀 gist에 저장했습니다.';

  @override
  String get gistEmpty => '이 GitHub 계정에는 아직 설정 gist가 없습니다. 먼저 저장하세요.';

  @override
  String gistNotRead(String reason) {
    return 'gist를 읽을 수 없습니다: $reason';
  }

  @override
  String get gistFailed => 'GitHub에 연결하지 못했습니다. 나중에 다시 시도하세요.';

  @override
  String get gistSignInAgain => 'GitHub가 이 로그인을 더 이상 받지 않습니다. 다시 로그인하세요.';

  @override
  String get gistSignedOut => 'GitHub에서 로그아웃했습니다. gist는 계정에 남아 있습니다.';

  @override
  String get gitHubSignInTitle => 'GitHub에 로그인';

  @override
  String get gitHubSignInSteps =>
      'GitHub를 열고 이 코드를 입력하세요. Rosebase는 gist 읽기와 쓰기만 요청합니다.';

  @override
  String get gitHubCopyCode => '코드 복사';

  @override
  String get gitHubOpen => 'GitHub 열기';

  @override
  String get gitHubConnecting => 'GitHub에 코드를 요청하는 중…';

  @override
  String get gitHubWaiting => 'GitHub에서 코드가 입력되기를 기다리는 중…';

  @override
  String get gitHubDenied => 'GitHub에서 로그인이 거부되었습니다.';

  @override
  String get gitHubExpired => '코드를 입력하기 전에 만료되었습니다. 취소하고 다시 로그인하세요.';

  @override
  String get updateInstall => '설치 후 다시 시작';

  @override
  String get updateHowToSelf =>
      'Rosebase가 새 버전을 내려받아 릴리스의 파일인지 확인한 뒤 이 버전과 바꾸고 다시 시작합니다.';

  @override
  String get updateDownloading => '새 버전을 내려받는 중…';

  @override
  String get updateRestarting => '다시 시작하는 중…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase가 새 버전을 다운로드 폴더에 받고, 릴리스의 파일인지 확인한 뒤 설치하는 명령을 알려 줍니다.';

  @override
  String get updateDownloaded =>
      '새 버전을 받고 확인했습니다. 터미널에서 이 명령으로 설치한 다음 Rosebase를 다시 시작하세요:';

  @override
  String get updateCommandCopied => '복사됨';

  @override
  String get updateDownloadInBrowser => '브라우저에서 다운로드';

  @override
  String get updateFailedUnsaved =>
      'Rosebase가 새 버전을 다운로드 폴더에 저장할 수 없습니다. 브라우저에서 받으세요.';

  @override
  String get updateFailedNetwork => '새 버전을 내려받지 못했습니다. 다시 시도하거나 직접 내려받으세요.';

  @override
  String get updateFailedRejected =>
      '내려받은 파일이 릴리스의 서명과 맞지 않아 설치하지 않았습니다. 릴리스 페이지에서 새 버전을 내려받으세요.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase가 설치된 폴더에 쓸 수 없습니다. 새 버전을 직접 내려받으세요.';

  @override
  String get updateFailedInstall => '새 버전을 설치하지 못했습니다. 직접 내려받으세요.';

  @override
  String get updateFailedRestart => '새 버전이 설치되었습니다. Rosebase를 다시 시작하면 실행됩니다.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, 빌드 $build';
  }

  @override
  String get copyVersionTooltip => '버전과 시스템 복사';

  @override
  String get versionCopied => '버전과 시스템을 복사했습니다';

  @override
  String get settingChangelogTitle => '변경 기록';

  @override
  String get settingChangelogDescription => '각 릴리스에서 바뀐 내용(GitHub).';

  @override
  String get settingChangelogKeywords => '변경 기록, 변경 사항, 릴리스 노트, 새로운 기능, 기록';

  @override
  String get settingIssuesTitle => '이슈';

  @override
  String get settingIssuesDescription => 'GitHub에서 문제를 보고하거나 기능을 제안합니다.';

  @override
  String get settingIssuesKeywords => '이슈, 버그, 문제, 보고, 피드백, 기능 요청, 지원';

  @override
  String get settingLicencesTitle => '라이선스';

  @override
  String get settingLicencesDescription =>
      'Rosebase는 MIT 라이선스의 오픈 소스이며, 각자의 라이선스를 가진 오픈 소스 패키지로 만들어졌습니다.';

  @override
  String get settingLicencesKeywords => '라이선스, 오픈 소스, MIT, 저작권, 법적 고지, 서드파티';

  @override
  String get showLicences => '보기';

  @override
  String get openLinkButton => '열기';

  @override
  String get settingReportProblemTitle => '문제 보고';

  @override
  String get settingReportProblemDescription =>
      '버전과 시스템이 채워진 버그 보고서를 GitHub에서 엽니다. 로그는 확인한 뒤 추가한 경우에만 포함됩니다.';

  @override
  String get settingReportProblemKeywords => '보고, 문제, 버그, 충돌, 오류, 로그, 피드백, 이슈';

  @override
  String get reportProblemButton => '보고…';

  @override
  String get reportProblemIntro =>
      '아래 내용으로 GitHub의 버그 보고 양식을 엽니다. 페이지가 열릴 때 브라우저가 내용을 GitHub에 보냅니다. 보고서는 그곳에서 제출할 때만 게시되며, 이슈는 공개됩니다.';

  @override
  String get reportVersionLabel => '버전';

  @override
  String get reportSystemLabel => '시스템';

  @override
  String get reportAddLog => '표시된 대로 로그 추가';

  @override
  String reportLogFits(int shown, int total) {
    return '로그 $total줄 중 마지막 $shown줄이 보고서에 들어갑니다. 전부 보내려면 로그 폴더의 파일을 첨부하세요.';
  }

  @override
  String get openLogFolder => '로그 폴더 열기';

  @override
  String get openOnGitHub => 'GitHub에서 열기';

  @override
  String get logUnreadable => '로그를 읽을 수 없습니다.';

  @override
  String get logEmpty => '로그가 비어 있습니다.';

  @override
  String get sshTunnel => 'SSH 터널을 통해 연결';

  @override
  String get sshTunnelHint => '위의 호스트와 포트는 SSH 서버에서 본 값입니다.';

  @override
  String get fieldSshHost => 'SSH 호스트';

  @override
  String get fieldSshPort => 'SSH 포트';

  @override
  String get fieldSshUser => 'SSH 사용자';

  @override
  String get fieldSshAuth => '로그인 방법';

  @override
  String get sshAuthPassword => '비밀번호';

  @override
  String get sshAuthKey => '키 파일';

  @override
  String get sshAuthAgent => 'SSH 에이전트';

  @override
  String get fieldKeyFile => '키 파일';

  @override
  String get chooseKeyFile => '키 파일 선택';

  @override
  String get fieldSshPassword => 'SSH 비밀번호';

  @override
  String get fieldPassphrase => '키 암호';

  @override
  String get hintNoPassphrase => '암호 없음';

  @override
  String get sshAgentNote => '실행 중인 SSH 에이전트의 키로 로그인합니다.';

  @override
  String get secretsInKeyring => '비밀번호와 키 암호는 데스크톱 키링에 보관됩니다.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full은 SSH 터널을 통해 인증서를 확인할 수 없습니다. require를 선택하세요.';

  @override
  String trustedHostKey(String key) {
    return '신뢰하는 호스트 키: $key';
  }

  @override
  String get forgetHostKey => '삭제';

  @override
  String hostKeyTitle(String server) {
    return 'SSH 서버 $server을(를) 신뢰하시겠습니까?';
  }

  @override
  String get hostKeyWarning =>
      '이 호스트 키는 아직 알려지지 않았습니다. 아래 지문을 서버 관리자가 알려 준 지문과 비교하세요. 다르면 누군가 사용자와 서버 사이에 있을 수 있습니다.';

  @override
  String get hostKeyTrust => '신뢰하고 연결';

  @override
  String connectionLostNotice(String reason) {
    return '연결이 끊어졌습니다 ($reason). 다음 쿼리에서 다시 연결합니다. 열려 있던 트랜잭션이나 바꾼 스키마 등 세션의 상태는 사라졌습니다.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return '변경 사항을 커밋하기 전에 연결이 끊어져 ($reason) 서버가 롤백했습니다. 아무것도 기록되지 않았습니다. 변경 사항은 그대로 있으며, 제출하면 다시 연결합니다.';
  }

  @override
  String lostDuringCommit(String reason) {
    return '변경 사항을 커밋하는 중에 연결이 끊어졌습니다 ($reason). 기록되었는지 알 수 없습니다. 다시 제출하면 두 번 기록될 수 있으니 먼저 행을 다시 불러와 확인하세요.';
  }

  @override
  String lostTransaction(String reason) {
    return '연결이 끊어져 ($reason) 서버가 열려 있던 트랜잭션을 롤백했습니다. 그 안에서 제출한 변경 사항은 데이터베이스에 없습니다. 아직 표시된 변경 사항도 기록되지 않았으며, 제출하면 다시 연결해 새 트랜잭션을 시작합니다.';
  }

  @override
  String get changesMayBeWritten => '변경 사항이 기록되었을 수 있습니다';

  @override
  String get transactionRolledBack => '트랜잭션이 롤백되었습니다';

  @override
  String structureLostUnchanged(String reason) {
    return '변경 사항을 커밋하기 전에 연결이 끊어졌습니다 ($reason). 테이블은 바뀌지 않았습니다. 실행하면 다시 연결합니다.';
  }

  @override
  String structureLostCommit(String reason) {
    return '변경 사항을 커밋하는 중에 연결이 끊어졌습니다 ($reason). 적용되었는지 알 수 없습니다. 테이블을 다시 읽었으니 의도한 내용과 비교해 보세요.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: '문 $applied개가 적용된 후',
      zero: '어떤 문도 적용되기 전에',
    );
    return '$_temp0 연결이 끊어졌습니다 ($reason). 테이블을 다시 읽었습니다. 다음 문은 적용되었는지 알 수 없습니다:';
  }

  @override
  String get structureNotRun => '다음은 실행되지 않았습니다:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver는 문마다 커밋합니다. 이전 문들은 적용되었고 테이블을 다시 읽었습니다.';
  }

  @override
  String get readOnlySource => '읽기 전용';

  @override
  String get readOnlySourceHint =>
      '실수로 바뀌지 않도록 데이터베이스가 변경을 거부합니다. 콘솔에서 SQL로 해제할 수 있으며, 이를 막는 것은 사용자 권한뿐입니다.';

  @override
  String get readOnlySourceTooltip => '읽기 전용: 데이터베이스가 변경을 거부합니다';

  @override
  String get readOnlyDetail => '읽기 전용';

  @override
  String get readOnlySourceBlocked =>
      '데이터 소스가 읽기 전용입니다. 여기서는 행을 변경하거나 가져올 수 없습니다.';

  @override
  String get readOnlyStructure =>
      '데이터 소스가 읽기 전용입니다. 변경 사항을 준비해 콘솔에서 열 수는 있지만 여기서 실행할 수는 없습니다.';

  @override
  String get actionMakeReadOnly => '읽기 전용으로 설정';

  @override
  String get actionAllowChanges => '변경 허용';

  @override
  String get actionColour => '색상';

  @override
  String get colourNone => '없음';

  @override
  String get colourRed => '빨강';

  @override
  String get colourOrange => '주황';

  @override
  String get colourYellow => '노랑';

  @override
  String get colourGreen => '초록';

  @override
  String get colourTeal => '청록';

  @override
  String get colourBlue => '파랑';

  @override
  String get colourPurple => '보라';

  @override
  String get colourPink => '분홍';

  @override
  String get colourGrey => '회색';

  @override
  String dropSchemaTitle(String name) {
    return '스키마 $name을(를) 삭제할까요?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return '데이터베이스 $name을(를) 삭제할까요?';
  }

  @override
  String get dropSchemaWarning => '스키마가 서버에서 삭제되고 해당 테이블의 탭이 닫힙니다. 되돌릴 수 없습니다.';

  @override
  String get dropDatabaseWarning =>
      '데이터베이스가 모든 테이블 및 행과 함께 서버에서 삭제되고 해당 탭이 닫힙니다. 되돌릴 수 없습니다.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name은(는) 이 데이터 소스의 기본 데이터베이스입니다. 삭제하면 데이터 소스에 기본 데이터베이스가 없게 됩니다.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: 안의 모든 항목과 이에 종속된 항목도 삭제. 선택하지 않으면 빈 스키마만 삭제할 수 있습니다';

  @override
  String dropTablesTitle(int count) {
    return '선택한 테이블($count)을 삭제할까요?';
  }

  @override
  String dropViewsTitle(int count) {
    return '선택한 뷰($count)를 삭제할까요?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return '선택한 테이블과 뷰($count)를 삭제할까요?';
  }

  @override
  String dropSchemasTitle(int count) {
    return '선택한 스키마($count)를 삭제할까요?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return '선택한 데이터베이스($count)를 삭제할까요?';
  }

  @override
  String truncateTablesTitle(int count) {
    return '선택한 테이블($count)의 모든 행을 삭제할까요?';
  }

  @override
  String removeSourcesTitle(int count) {
    return '선택한 데이터 소스($count)를 제거할까요?';
  }

  @override
  String get dropSeveralWarning => '모든 내용과 함께 삭제되고 해당 탭이 닫힙니다. 되돌릴 수 없습니다.';

  @override
  String get truncateSeveralWarning => '테이블은 남고 모든 행이 삭제됩니다. 되돌릴 수 없습니다.';

  @override
  String get removeSourcesWarning =>
      '데이터 소스가 연결 설정 및 저장된 비밀번호와 함께 목록에서 제거됩니다. 데이터베이스 자체는 변경되지 않습니다.';

  @override
  String changePartlyMade(int done, int total) {
    return '$total개 중 $done개 완료. 남은 명령문이 여기에 표시됩니다.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns': '이 테이블에는 여기서 쓰지 않는 계산 열이 있습니다.',
      'columnType': '이 테이블에는 여기서 쓰지 않는 형식의 열이 있습니다.',
      'oldFormat': 'Access 97 파일은 여기서 변경하지 않습니다.',
      'openInAccess': '이 파일이 Access에서 열려 있습니다. 여기서 변경하려면 Access에서 닫으세요.',
      'linkedTable': '이 테이블은 다른 파일에서 연결되어 있어 여기서는 읽기만 하고 변경하지 않습니다.',
      'other': 'Access 97 파일은 여기서 변경하지 않습니다.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return '$driver 파일의 테이블 정의는 여기서 변경하지 않습니다. 변경 내용을 준비해 콘솔에서 열 수 있습니다.';
  }

  @override
  String get treeForms => '폼';

  @override
  String get formFirstRecord => '첫 레코드';

  @override
  String get formPreviousRecord => '이전 레코드';

  @override
  String get formNextRecord => '다음 레코드';

  @override
  String get formLastRecord => '마지막 레코드';

  @override
  String formRecordOf(int current, int count) {
    return '레코드 $current/$count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': '폼 자체가 편집을 허용하지 않습니다.',
      'source': '폼의 레코드가 이 파일의 한 테이블 행이 아니어서 표시만 합니다.',
      'noKey': '폼 테이블의 기본 키가 필드에 없어 변경할 행을 찾을 수 없습니다.',
      'other': '폼의 테이블을 여기서 변경할 수 없거나 데이터 원본이 읽기 전용입니다.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return '이 동작은 VBA 코드($handler)를 실행하지만 여기서는 실행하지 않습니다.';
  }

  @override
  String formActionNotRun(String action) {
    return '매크로 동작 $action은(는) 여기서 실행하지 않습니다.';
  }

  @override
  String formMacroFailed(String message) {
    return '매크로를 실행하지 못했습니다: $message';
  }

  @override
  String get formNewRecord => '새 레코드';

  @override
  String get formNewRecordShown => '새 레코드';

  @override
  String get formSaveRecord => '레코드 저장';

  @override
  String get formCancelRecord => '새 레코드 취소';

  @override
  String get formDeleteRecord => '레코드 삭제';

  @override
  String formDeleteRecordTitle(String table) {
    return '$table에서 이 레코드를 삭제할까요?';
  }

  @override
  String get formDeleteRecordWarning => '행이 파일에서 즉시 삭제되며 복원할 수 없습니다.';

  @override
  String get treeModules => '모듈';

  @override
  String get vbaShownNotRun => 'VBA 코드는 여기서 표시만 하고 실행하지 않습니다.';

  @override
  String vbaModuleMissing(String module) {
    return '파일에 $module VBA 모듈이 없습니다.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return '파일의 VBA에 $procedure 프로시저가 없습니다.';
  }

  @override
  String get vbaOpenModule => '모듈 열기';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => '보고서';

  @override
  String get reportRefresh => '다시 배치';

  @override
  String get reportZoomOut => '축소';

  @override
  String get reportZoomIn => '확대';

  @override
  String get reportFitWidth => '너비에 맞춤';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count페이지',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '식 $count개를 계산하지 못했습니다. 해당 컨트롤에 #Error가 표시됩니다:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return '$number페이지';
  }

  @override
  String get macroChangeTitle => '행을 변경하는 문을 실행할까요?';

  @override
  String get macroChangeWarning => '폼의 매크로가 파일에서 즉시 실행합니다. 변경된 행은 복원할 수 없습니다.';

  @override
  String get macroChangeRun => '실행';

  @override
  String passwordTitle(String name) {
    return '$name의 암호';
  }

  @override
  String get passwordWrong => '이 암호로는 파일을 열 수 없습니다.';

  @override
  String get passwordRemember => '데스크톱 키링에 기억';

  @override
  String get passwordOpen => '열기';

  @override
  String get cellMenuAttachFile => '파일 첨부…';

  @override
  String get cellMenuSaveAttachments => '첨부 파일 저장…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개를 $folder에 저장했습니다',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => '내장';

  @override
  String get fontDesktop => '데스크톱 글꼴';

  @override
  String get commandFieldHint => '테이블, 탭, 설정으로 이동…';

  @override
  String get statusCommands => '명령';

  @override
  String get statusTransactionOpen => '트랜잭션 진행 중';

  @override
  String get explorerTitle => '데이터 소스';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'SSH 터널로 연결합니다';

  @override
  String get sourceConnected => '연결됨';

  @override
  String get sourceNotConnected => '연결 안 됨';

  @override
  String sourcesActive(int count) {
    return '$count개 활성';
  }

  @override
  String pendingChanges(int count) {
    return '저장되지 않은 변경 $count개';
  }

  @override
  String pendingCells(int count) {
    return '셀 $count개';
  }

  @override
  String pendingAddedRows(int count) {
    return '새 행 $count개';
  }

  @override
  String pendingDeletedRows(int count) {
    return '삭제된 행 $count개';
  }

  @override
  String get showSqlButton => 'SQL 보기';

  @override
  String get revertButton => '되돌리기';

  @override
  String get pendingTabTooltip => '아직 제출하지 않은 변경 사항';

  @override
  String get settingsAppearanceDescription =>
      '테마, 색, 글꼴, 인터페이스 크기. 변경 사항은 바로 적용됩니다.';

  @override
  String get settingsTabsDescription => '탭의 위치.';

  @override
  String get settingsDataViewsDescription => '데이터 그리드가 행을 보여 주는 방식.';

  @override
  String get settingsEditorDescription => 'SQL 편집기 글꼴.';

  @override
  String get settingsKeymapDescription =>
      '각 명령의 키. 명령에는 여러 키를 지정할 수 있으며, 검색에서 키를 누르면 해당 명령을 찾습니다.';

  @override
  String get settingsBackupDescription => '설정을 별도 파일로 보관하거나 다른 컴퓨터로 옮깁니다.';

  @override
  String get settingsPrivacyDescription => '앱이 컴퓨터에 저장하는 것과 보내는 것.';

  @override
  String get settingsAboutDescription => '버전, 업데이트, 문제를 알리는 곳.';

  @override
  String get settingChanged => '변경됨';

  @override
  String get settingResetTooltip => '기본값으로 되돌리기';

  @override
  String get settingsChangedNote => '변경된 설정에는 표시가 있으며, 표시를 누르면 기본값으로 돌아갑니다.';

  @override
  String get settingsResetAll => '모두 초기화';

  @override
  String settingsResetAllTitle(int count) {
    return '설정 $count개를 기본값으로 되돌릴까요?';
  }

  @override
  String get settingsResetAllWarning => '선택한 값이 사라집니다.';

  @override
  String columnCount(int count) {
    return '열 $count개';
  }

  @override
  String get primaryKeyTooltip => '기본 키';

  @override
  String get foreignKeyTooltip => '외래 키';

  @override
  String get noRelations => '이 테이블을 참조하는 테이블이 없고, 이 테이블도 다른 테이블을 참조하지 않습니다.';

  @override
  String get referencesTitle => '참조 대상';

  @override
  String get referencedByTitle => '참조하는 테이블';

  @override
  String get structureTitle => '구조';

  @override
  String get relationsTitle => '관계';

  @override
  String get searchKeySelect => '선택';

  @override
  String get searchKeyOpen => '열기';

  @override
  String get searchKeyNextCategory => '다음 범주';

  @override
  String get actionPinTable => '맨 위에 고정';

  @override
  String get actionUnpinTable => '고정 해제';

  @override
  String get settingConfirmSubmitTitle => '제출 전에 확인';

  @override
  String get settingConfirmSubmitDescription => '테이블 변경을 쓰는 문을 실행하기 전에 보여 줍니다.';

  @override
  String get settingConfirmSubmitKeywords => '저장,commit,sql,미리 보기,확인';

  @override
  String confirmSubmitTitle(int count) {
    return '문 $count개를 실행할까요?';
  }

  @override
  String get confirmSubmitWarning => '변경 사항이 데이터베이스에 기록됩니다.';

  @override
  String get menuFile => '파일';

  @override
  String get menuEdit => '편집';

  @override
  String get menuView => '보기';

  @override
  String get menuQuery => '쿼리';

  @override
  String get menuWindow => '창';

  @override
  String get settingsCategoryExplorer => '데이터베이스 트리';

  @override
  String get settingsExplorerDescription => '왼쪽 트리가 데이터 소스와 그 내용을 보여 주는 방식.';

  @override
  String get settingGroupTablesTitle => '접두사로 테이블 묶기';

  @override
  String get settingGroupTablesDescription =>
      '테이블이 30개 이상인 폴더에서 이름이 같게 시작하는 테이블(members_… 등)을 묶습니다.';

  @override
  String get settingGroupTablesKeywords => '접두사,그룹,폴더,트리,테이블';

  @override
  String get settingGroupTabsTitle => '데이터 소스별로 탭 묶기';

  @override
  String get settingGroupTabsDescription => '열에서 각 데이터 소스의 탭 위에 이름을 표시합니다.';

  @override
  String get settingGroupTabsKeywords => '그룹,데이터 소스,연결,탭,열,제목';

  @override
  String get settingGroupTabsOnlyInColumn =>
      '오른쪽 열의 탭에서만 사용할 수 있습니다. 탭 위치를 오른쪽으로 설정하세요.';

  @override
  String get settingWindowButtonsTitle => '창 버튼';

  @override
  String get settingWindowButtonsDescription =>
      '제목 표시줄의 버튼입니다. 타일링 창 관리자에서는 창을 최소화하거나 최대화하는 일이 드물어 닫기만 있어도 됩니다.';

  @override
  String get settingWindowButtonsKeywords =>
      '제목 표시줄, 최소화, 최대화, 닫기, 숨기기, 타일링, 창 관리자, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar => '이 창의 제목 표시줄과 버튼은 데스크톱이 그립니다.';
}
