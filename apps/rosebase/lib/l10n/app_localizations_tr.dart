// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get settingsCategoryAppearance => 'Görünüm';

  @override
  String get settingsCategoryTabs => 'Sekmeler';

  @override
  String get settingsCategoryDataViews => 'Veri görünümleri';

  @override
  String get settingsCategoryEditor => 'SQL düzenleyici';

  @override
  String get systemDefault => 'Sistem varsayılanı';

  @override
  String get settingLanguageTitle => 'Dil';

  @override
  String get settingLanguageDescription =>
      'Arayüzün dili. Sistem varsayılanı masaüstünün dilini izler.';

  @override
  String get settingLanguageKeywords =>
      'dil, çeviri, yerelleştirme, arayüz dili, Türkçe';

  @override
  String get settingThemeTitle => 'Tema';

  @override
  String get settingThemeDescription =>
      'Açık veya koyu renkler ya da sistemin kullandığı.';

  @override
  String get settingThemeKeywords =>
      'renk, karanlık mod, koyu tema, gece, şema';

  @override
  String get themeModeSystem => 'Sistem';

  @override
  String get themeModeLight => 'Açık';

  @override
  String get themeModeDark => 'Koyu';

  @override
  String get settingLightSchemeTitle => 'Açık renk şeması';

  @override
  String get settingLightSchemeDescription =>
      'Açık temada arayüzün, veri ızgarasının ve SQL düzenleyicinin renkleri.';

  @override
  String get settingDarkSchemeTitle => 'Koyu renk şeması';

  @override
  String get settingDarkSchemeDescription =>
      'Koyu temada arayüzün, veri ızgarasının ve SQL düzenleyicinin renkleri.';

  @override
  String get settingSchemeKeywords =>
      'renk, palet, sözdizimi, vurgulama, renklendirme';

  @override
  String get settingHighContrastTitle => 'Yüksek kontrast';

  @override
  String get settingHighContrastDescription =>
      'Her iki renk şemasında metnin, çizgilerin ve sözdizimi renklerinin kontrastını artırır.';

  @override
  String get settingHighContrastKeywords =>
      'kontrast, erişilebilirlik, okunabilirlik, renk, görme';

  @override
  String get settingInterfaceFontTitle => 'Arayüz yazı tipi';

  @override
  String get settingInterfaceFontDescription =>
      'Paneller, sekmeler, menüler ve iletişim kutuları. Varsayılan, uygulamayla gelen Inter.';

  @override
  String get settingFontKeywords => 'yazı tipi, font, aile, metin, karakter';

  @override
  String get settingInterfaceFontSizeTitle => 'Arayüz yazı boyutu';

  @override
  String settingInterfaceFontSizeDescription(int min, int max) {
    return 'Paneller, sekmeler, menüler ve iletişim kutuları, $min ile $max arası; tabloların ve SQL düzenleyicinin kendi ayarı var.';
  }

  @override
  String get settingFontSizeKeywords =>
      'boyut, metin, yazı tipi, punto, büyük, küçük';

  @override
  String get settingInterfaceScaleTitle => 'Arayüz ölçeği';

  @override
  String get settingInterfaceScaleDescription => 'Tüm arayüzün boyutu.';

  @override
  String settingInterfaceScaleDescriptionWithKeys(
    String zoomIn,
    String zoomOut,
    String reset,
  ) {
    return 'Tüm arayüzün boyutu. $zoomIn ve $zoomOut yakınlaştırır ve uzaklaştırır, $reset sıfırlar.';
  }

  @override
  String get settingInterfaceScaleKeywords =>
      'yakınlaştırma, büyütme, ölçek, dpi, büyük, küçük';

  @override
  String get settingTabPlacementTitle => 'Sekme konumu';

  @override
  String get settingTabPlacementDescription =>
      'Açık sekmenin üstünde bir sekme satırı veya sağda boyutu değiştirilebilen bir sütun.';

  @override
  String get settingTabPlacementKeywords =>
      'konum, yerleşim, taraf, dikey, yatay';

  @override
  String get tabPlacementTop => 'Üstte';

  @override
  String get tabPlacementRight => 'Sağda';

  @override
  String get settingGridFontTitle => 'Yazı tipi';

  @override
  String get settingGridFontDescription =>
      'Veri tablosundaki metin. Varsayılan, uygulamayla gelen JetBrains Mono.';

  @override
  String get settingGridFontKeywords => 'ızgara, tablo, veri';

  @override
  String get settingGridFontSizeTitle => 'Yazı boyutu';

  @override
  String settingGridFontSizeDescription(int min, int max) {
    return 'Veri ızgarasındaki metin, $min ile $max arası; SQL düzenleyici bir punto büyüğünü kullanır.';
  }

  @override
  String get settingRowHeightTitle => 'Satır yüksekliği';

  @override
  String get settingRowHeightDescription =>
      'Veri ızgarasındaki bir satırın yüksekliği, mantıksal piksel olarak; yazı boyutunun gerektirdiğinden asla az değil.';

  @override
  String get settingRowHeightKeywords =>
      'satır, aralık, yoğunluk, sıkı, kompakt';

  @override
  String get settingPageSizeTitle => 'Sayfa boyutu';

  @override
  String get settingPageSizeDescription =>
      'Bir sorgunun duraklamadan önce aldığı satırlar; bir tablo sekmesi kendi değerini seçebilir.';

  @override
  String get settingPageSizeKeywords =>
      'sınır, limit, getirme, sayfalama, sonuçlar';

  @override
  String get pageSizeAll => 'Tümü';

  @override
  String get settingEditorFontTitle => 'Yazı tipi';

  @override
  String get settingEditorFontDescription =>
      'SQL düzenleyici ve başka yerlerdeki SQL: filtreler, DDL, değerler. Varsayılan, uygulamayla gelen JetBrains Mono.';

  @override
  String get settingEditorFontKeywords =>
      'konsol, kod, eş aralıklı, sabit genişlikli';

  @override
  String get settingSoftWrapTitle => 'Uzun satırları kaydır';

  @override
  String get settingSoftWrapDescription =>
      'SQL düzenleyicisine sığmayan satır alttan devam eder; kapalıyken düzenleyici yana kayar ve uzun betiklerde kaydırma çubuğu doğru kalır.';

  @override
  String get settingSoftWrapKeywords =>
      'kaydırma, satır kaydırma, uzun satırlar';

  @override
  String get settingInlineHintsTitle => 'İfadelerde adları göster';

  @override
  String get settingInlineHintsDescription =>
      'SQL düzenleyicisinde bir değerin önünde gittiği sütunu, bir sabitin önünde de geçirildiği parametreyi gösterir.';

  @override
  String get settingInlineHintsKeywords =>
      'ipuçları, satır içi ipuçları, parametre adları, sütun adları, insert';

  @override
  String settingsNoMatch(String query) {
    return '\"$query\" ile eşleşen ayar yok';
  }

  @override
  String get settingsSearchHint => 'Ayarlarda ara';

  @override
  String get clearSearchTooltip => 'Temizle (Esc)';

  @override
  String get fontSearchHint => 'Yazı tiplerinde ara';

  @override
  String get fontListFailed => 'Yüklü yazı tipleri listelenemedi.';

  @override
  String get fontNoMatch => 'Eşleşen yazı tipi yok.';

  @override
  String get tabSearchHint => 'Sekmelerde ara';

  @override
  String get noTabsHint =>
      'Konsol açmak için bir veri kaynağına, verilerini görmek için bir tabloya çift tıklayın';

  @override
  String get settingsButtonTooltip => 'Ayarlar';

  @override
  String get hideSettingsCategoriesTooltip => 'Kategorileri gizle';

  @override
  String get showSettingsCategoriesTooltip => 'Kategorileri göster';

  @override
  String get allTabsTooltip => 'Tüm sekmeler';

  @override
  String get noMatchingTabs => 'Eşleşen sekme yok';

  @override
  String get closeTabTooltip => 'Kapat';

  @override
  String get fileTypeAll => 'Tüm dosyalar';

  @override
  String get fileTypeSqlite => 'SQLite veritabanları';

  @override
  String get fileTypeAccess => 'Microsoft Access veritabanları';

  @override
  String get flatpakFolderNotAllowed =>
      'SQLite bu dosyanın klasörüne ihtiyaç duyuyor, ancak Flatpak Rosebase’in onu açmasına izin vermiyor. Klasöre terminalde izin verip Rosebase’i yeniden başlatın: flatpak override --user --filesystem=<klasör> dev.rosebase.rosebase';

  @override
  String get cancel => 'İptal';

  @override
  String get close => 'Kapat';

  @override
  String get copy => 'Kopyala';

  @override
  String get editorCut => 'Kes';

  @override
  String get editorPaste => 'Yapıştır';

  @override
  String get editorUndo => 'Geri al';

  @override
  String get editorRedo => 'Yinele';

  @override
  String get save => 'Kaydet';

  @override
  String get search => 'Ara';

  @override
  String get renameDataSourceTitle => 'Veri kaynağını yeniden adlandır';

  @override
  String get rename => 'Yeniden adlandır';

  @override
  String get addDataSourceTooltip => 'Veri kaynağı ekle';

  @override
  String addServerSource(String driver) {
    return '$driver…';
  }

  @override
  String addFileSource(String driver) {
    return '$driver dosyası…';
  }

  @override
  String get openSqliteFile => 'Veritabanı dosyası aç…';

  @override
  String get treeSearchHint => 'Veritabanında ara';

  @override
  String get treeNoTables => 'Tablo yok';

  @override
  String get treeTables => 'tablolar';

  @override
  String get treeViews => 'görünümler';

  @override
  String get treeRoutines => 'rutinler';

  @override
  String get treeIndexes => 'indeksler';

  @override
  String get treeNotNull => 'not null';

  @override
  String get treeUniqueIndex => 'benzersiz';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get chooseSchemasTooltip => 'Gösterilecek şemaları seçin';

  @override
  String get chooseDatabasesTooltip => 'Gösterilecek veritabanlarını seçin';

  @override
  String shownOfAll(int shown, int all) {
    return '$shown / $all';
  }

  @override
  String get actionOpenConsole => 'Konsol aç';

  @override
  String get actionRefresh => 'Yenile';

  @override
  String get actionEdit => 'Düzenle…';

  @override
  String get actionRename => 'Yeniden adlandır…';

  @override
  String get actionRemove => 'Kaldır';

  @override
  String get actionOpenData => 'Verileri aç';

  @override
  String get shownSchemas => 'Gösterilen şemalar';

  @override
  String get allSchemas => 'Tüm şemalar';

  @override
  String get shownDatabases => 'Gösterilen veritabanları';

  @override
  String get allDatabases => 'Tüm veritabanları';

  @override
  String fillIn(String fields) {
    return 'Doldurun: $fields';
  }

  @override
  String connectedTo(String driver, String version) {
    return 'Bağlandı · $driver $version';
  }

  @override
  String keyringSaveFailed(String error) {
    return 'Parola anahtarlığa kaydedilemedi: $error';
  }

  @override
  String editSourceTitle(String driver) {
    return '$driver kaynağını düzenle';
  }

  @override
  String newSourceTitle(String driver) {
    return 'Yeni $driver kaynağı';
  }

  @override
  String get fieldName => 'Ad';

  @override
  String get fieldHost => 'Sunucu';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldDatabase => 'Veritabanı';

  @override
  String get fieldUser => 'Kullanıcı';

  @override
  String get fieldPassword => 'Parola';

  @override
  String get fieldDefaultSchema => 'Varsayılan şema';

  @override
  String get fieldTls => 'TLS';

  @override
  String get noDatabaseHint =>
      'yok: tabloları veritabanlarıyla birlikte adlandırın';

  @override
  String get passwordUnchangedHint => 'değişmedi';

  @override
  String get passwordInKeyring => 'Parola masaüstü anahtarlığında saklanır.';

  @override
  String get testConnection => 'Bağlantıyı test et';

  @override
  String copiedTruncated(String size, int rows) {
    return '$rows satırın ilk $size hücresi kopyalandı: seçim kopyalama sınırından büyük';
  }

  @override
  String copiedCells(String size) {
    return '$size hücre kopyalandı';
  }

  @override
  String get connecting => 'Bağlanıyor…';

  @override
  String cannotOpen(String name, String error) {
    return '$name açılamıyor: $error';
  }

  @override
  String get running => 'Çalışıyor…';

  @override
  String get noResultSet => 'Sorgu bir sonuç kümesi döndürmedi';

  @override
  String runQueryHint(String shortcut) {
    return '$shortcut ile bir sorgu çalıştırın';
  }

  @override
  String get noRows => 'Satır yok';

  @override
  String get noRowsMatchFilter => 'Filtreyle eşleşen satır yok';

  @override
  String rowCount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'satır',
      one: 'satır',
    );
    return '$rows $_temp0';
  }

  @override
  String rowsAffected(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'satır',
      one: 'satır',
    );
    return '$rows $_temp0 etkilendi';
  }

  @override
  String milliseconds(int ms) {
    return '$ms ms';
  }

  @override
  String get valuePanelTooltip => 'Değer paneli (Shift+Enter)';

  @override
  String get viewOptionsTooltip => 'Görünüm seçenekleri';

  @override
  String get viewTranspose => 'Devrik';

  @override
  String errorPosition(int line, int column) {
    return 'satır $line, sütun $column';
  }

  @override
  String get error => 'Hata';

  @override
  String errorAt(String position) {
    return 'Hata: $position';
  }

  @override
  String cannotCount(String error) {
    return 'Sayılamıyor: $error';
  }

  @override
  String get fileTypeDelimited => 'CSV ve TSV dosyaları';

  @override
  String cannotRead(String path, String reason) {
    return '$path okunamıyor: $reason';
  }

  @override
  String get csvUnclosedQuote => 'tırnak içindeki bir alan kapatılmamış';

  @override
  String get csvQuoteInUnquotedField => 'tırnaksız bir alanın içinde tırnak';

  @override
  String get csvTextAfterQuotedField =>
      'tırnak içindeki bir alandan sonra metin';

  @override
  String fileIsEmpty(String path) {
    return '$path boş';
  }

  @override
  String noSuchColumns(String table, String columns) {
    return '$table içinde olmayan sütunlar: $columns';
  }

  @override
  String importFieldCountMismatch(int row, int fields, int header) {
    return '$row. satırda $fields alan var, başlıkta $header';
  }

  @override
  String importedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satır eklendi',
      one: '1 satır eklendi',
    );
    return '$_temp0: tabloya yazmak için uygulayın';
  }

  @override
  String get submitBeforeSorting =>
      'Satırları sıralamak için değişiklikleri uygulayın veya geri alın';

  @override
  String get zeroRows => '0 satır';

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
  String get changesNotWritten => 'Değişiklikler yazılmadı';

  @override
  String intervalMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String intervalSeconds(int seconds) {
    return '$seconds sn';
  }

  @override
  String get firstPage => 'İlk sayfa';

  @override
  String get previousPage => 'Önceki sayfa';

  @override
  String get nextPage => 'Sonraki sayfa';

  @override
  String get lastPage => 'Son sayfa';

  @override
  String get pageSize => 'Sayfa boyutu';

  @override
  String get countRows => 'Satırları say';

  @override
  String get reloadTooltip => 'Yeniden yükle';

  @override
  String get autoRefresh => 'Otomatik yenileme';

  @override
  String autoRefreshEvery(String interval) {
    return 'Otomatik yenileme: her $interval';
  }

  @override
  String get autoRefreshOff => 'Kapalı';

  @override
  String everyInterval(String interval) {
    return 'Her $interval';
  }

  @override
  String get stopTooltip => 'Durdur';

  @override
  String get addRowTooltip => 'Satır ekle';

  @override
  String get deleteRowsTooltip => 'Seçili satırları sil veya geri yükle';

  @override
  String get revertTooltip => 'Değişiklikleri geri al';

  @override
  String get previewChangesTooltip => 'Değişiklikleri önizle';

  @override
  String get tablePanelChanges => 'Değişiklikler';

  @override
  String queryConsoleTitle(String table) {
    return '$table konsolu';
  }

  @override
  String get toConsole => 'Konsola';

  @override
  String get toConsoleTooltip => 'Sorguyu tablonun konsolunun sonuna ekler';

  @override
  String get submitTooltip => 'Uygula';

  @override
  String get transactionAuto => 'Tx: Otomatik';

  @override
  String get transactionManual => 'Tx: Manuel';

  @override
  String get commit => 'Commit';

  @override
  String get rollback => 'Rollback';

  @override
  String get importTooltip => 'CSV veya TSV dosyasından satır içe aktar';

  @override
  String get blockedDefinitionLoading => 'Tablo tanımı okunuyor…';

  @override
  String blockedDefinitionUnreadable(String error) {
    return 'Tablo tanımı okunamıyor: $error';
  }

  @override
  String get blockedNoPrimaryKey =>
      'Tablonun birincil anahtarı ve bir satırı bulmaya yarayan sütunu yok, bu yüzden düzenleme kapalı.';

  @override
  String get rowsFoundByValues =>
      'Tablonun birincil anahtarı yok: bir satır tüm değerleriyle bulunur. Birden fazla aynı satıra denk gelen değişiklik reddedilir.';

  @override
  String blockedKeyColumnsMissing(String columns) {
    return 'Sonuçta anahtar sütun eksik: $columns.';
  }

  @override
  String rowCountMismatch(String statement, int changed) {
    return '$statement\nbir satır yerine $changed satırı değiştirdi, bu yüzden hiçbir şey yazılmadı. Satır okunduktan sonra değişmiş olabilir: yeniden yükleyip tekrar deneyin.';
  }

  @override
  String get refusedNotConnected => 'Bağlı değil';

  @override
  String get refusedQueryRunning => 'Bir sorgu çalışıyor';

  @override
  String get runStatementTooltip => 'İmleçteki ifadeyi çalıştır';

  @override
  String get runAllTooltip => 'Tüm ifadeleri çalıştır';

  @override
  String get historyTooltip => 'Sorgu geçmişi';

  @override
  String get historyEmpty => 'Bu veri kaynağında henüz sorgu çalıştırılmadı';

  @override
  String get historyEmptyTab => 'Bu sekmede henüz sorgu çalıştırılmadı';

  @override
  String get nothingMatches => 'Eşleşen bir şey yok';

  @override
  String get insert => 'Ekle';

  @override
  String get valueTitle => 'Değer';

  @override
  String get recordTitle => 'Kayıt';

  @override
  String get openInValueTab => 'Değer sekmesinde aç';

  @override
  String get selectCell => 'Bir hücre seçin';

  @override
  String valueSubtitle(String type, int row) {
    return '$type · satır $row';
  }

  @override
  String characterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count karakter',
      one: '1 karakter',
    );
    return '$_temp0';
  }

  @override
  String showingFirst(int count) {
    return 'ilk $count gösteriliyor';
  }

  @override
  String get formatJson => 'JSON\'u biçimlendir';

  @override
  String get rawValue => 'Ham';

  @override
  String cannotSave(String reason) {
    return 'Kaydedilemiyor: $reason';
  }

  @override
  String overwriteTitle(String name) {
    return '$name değiştirilsin mi?';
  }

  @override
  String get overwriteWarning => 'Dosya zaten var. İçeriği kaybolacak.';

  @override
  String get actionReplace => 'Değiştir';

  @override
  String savedRows(int count, String path) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satır',
      one: '1 satır',
    );
    return '$_temp0 kaydedildi: $path';
  }

  @override
  String get export => 'Dışa aktar';

  @override
  String get exportSqlInserts => 'SQL INSERT ifadeleri';

  @override
  String get pickerToggleTooltip => 'Seçiciyi göster veya gizle (Alt+Down)';

  @override
  String get pickerNow => 'Şimdi';

  @override
  String get pickerToday => 'Bugün';

  @override
  String get pickerCloseTooltip => 'Seçiciyi kapatıp değeri yazın (Esc)';

  @override
  String get previousMonth => 'Önceki ay';

  @override
  String get nextMonth => 'Sonraki ay';

  @override
  String get previousYear => 'Önceki yıl';

  @override
  String get nextYear => 'Sonraki yıl';

  @override
  String get earlierYears => 'Önceki yıllar';

  @override
  String get laterYears => 'Sonraki yıllar';

  @override
  String get chooseMonth => 'Bir ay seçin';

  @override
  String get chooseYear => 'Bir yıl seçin';

  @override
  String get settingsTabTitle => 'Ayarlar';

  @override
  String get keyringDismissed => 'anahtarlık istemi kapatıldı';

  @override
  String get defaultSchemaTag => 'varsayılan';

  @override
  String get monospaceTag => 'mono';

  @override
  String get settingsCategoryKeymap => 'Klavye kısayolları';

  @override
  String get keymapKeywords =>
      'kısayol, klavye kısayolu, kısayol tuşu, tuş birleşimi, klavye';

  @override
  String actionWithShortcut(String action, String shortcut) {
    return '$action ($shortcut)';
  }

  @override
  String get runQueryHintNoShortcut => '▶ düğmesiyle bir sorgu çalıştırın';

  @override
  String get noShortcut => 'Kısayol yok';

  @override
  String get addShortcutTooltip => 'Kısayol ekle';

  @override
  String removeShortcutTooltip(String shortcut) {
    return '$shortcut kısayolunu kaldır';
  }

  @override
  String get resetShortcutsTooltip => 'Varsayılan kısayolları geri yükle';

  @override
  String get pressShortcut => 'Bir kısayola basın…';

  @override
  String shortcutNeedsModifier(
    String shortcut,
    String control,
    String alt,
    String meta,
  ) {
    return '$shortcut için $control, $alt veya $meta gerekir';
  }

  @override
  String shortcutTaken(String shortcut, String command) {
    return '$shortcut zaten “$command” eylemine atanmış.';
  }

  @override
  String get reassignShortcut => 'Yeniden ata';

  @override
  String get findByShortcutTooltip => 'Kısayoluyla bir eylem bul';

  @override
  String shortcutNotBound(String shortcut) {
    return '$shortcut hiçbir eyleme atanmamış';
  }

  @override
  String get commandOpenFileTitle => 'Dosya aç';

  @override
  String get commandOpenFileDescription =>
      'Veri kaynağı olarak eklenecek bir veritabanı dosyası ya da konsolda düzenlenecek bir SQL dosyası ister.';

  @override
  String get commandGlobalSearchTitle => 'Her yerde ara';

  @override
  String get commandGlobalSearchDescription =>
      'Veri kaynaklarını, okunmuş tabloları ve sütunları, açık sekmeleri ve ayarları bulur.';

  @override
  String get commandNewConsoleTitle => 'Yeni konsol';

  @override
  String get commandNewConsoleDescription =>
      'Geçerli sekmenin veri kaynağında bir konsol açar.';

  @override
  String get commandSaveFileTitle => 'Kaydet';

  @override
  String get commandSaveFileDescription =>
      'Konsolun metnini SQL dosyasına kaydeder ya da nereye kaydedileceğini sorar.';

  @override
  String get commandSaveFileAsTitle => 'Farklı kaydet';

  @override
  String get commandSaveFileAsDescription =>
      'Konsolun metnini yeni bir SQL dosyasına kaydeder; konsol bundan sonra o dosyayı düzenler.';

  @override
  String get fileTypeSql => 'SQL dosyaları';

  @override
  String get unsavedChanges => 'Kaydedilmemiş değişiklikler';

  @override
  String get closeUnsavedTitle => 'Kaydetmeden kapatılsın mı?';

  @override
  String get closeUnsavedWarning =>
      'Bu dosyaların kaydedilmemiş değişiklikleri kaybolacak:';

  @override
  String get sqlFileNeedsSource =>
      'Önce bir veri kaynağı ekleyin: SQL dosyası onun üzerindeki bir konsolda açılır.';

  @override
  String get dropFilesHint =>
      'Açmak için bir SQL dosyası ya da veritabanı dosyası bırakın';

  @override
  String get commandCloseTabTitle => 'Sekmeyi kapat';

  @override
  String get commandCloseTabDescription => 'Geçerli sekmeyi kapatır.';

  @override
  String get commandNextTabTitle => 'Sonraki sekme';

  @override
  String get commandNextTabDescription => 'Sonraki sekmeye geçer.';

  @override
  String get commandPreviousTabTitle => 'Önceki sekme';

  @override
  String get commandPreviousTabDescription => 'Önceki sekmeye geçer.';

  @override
  String get commandRunQueryTitle => 'Çalıştır';

  @override
  String get commandRunQueryDescription =>
      'İmleçteki ifadeyi çalıştırır. Tablo sekmesinde bekleyen değişiklikleri uygular veya satırları yeniden yükler.';

  @override
  String get commandRunScriptTitle => 'Tümünü çalıştır';

  @override
  String get commandRunScriptDescription =>
      'Konsoldaki tüm ifadeleri çalıştırır.';

  @override
  String get commandStopQueryTitle => 'Durdur';

  @override
  String get commandStopQueryDescription => 'Çalışan sorguyu durdurur.';

  @override
  String get commandOpenHistoryTitle => 'Sorgu geçmişi';

  @override
  String get commandOpenHistoryDescription =>
      'Konsolda çalıştırılan sorguları gösterir.';

  @override
  String get commandRefreshSchemaTitle => 'Veritabanı ağacını yenile';

  @override
  String get commandRefreshSchemaDescription =>
      'Geçerli sekmenin veri kaynağının ağacını yeniden yükler.';

  @override
  String get commandToggleSoftWrapTitle => 'Satır kaydırmayı aç/kapat';

  @override
  String get commandToggleSoftWrapDescription =>
      'SQL düzenleyicisinin uzun satırlarını kaydırır ya da düzenleyiciyi yana kaydırır.';

  @override
  String get commandFormatSqlTitle => 'SQL\'i biçimlendir';

  @override
  String get commandFormatSqlDescription =>
      'Seçimi ya da konsolun tüm metnini okunacak biçimde dizer: yan tümceler kendi satırlarında, listeler satır başına bir öğe.';

  @override
  String get commandCompactSqlTitle => 'SQL\'i sıkıştır';

  @override
  String get commandCompactSqlDescription =>
      'Seçimin ya da konsolun tüm metninin her ifadesini tek satıra koyar.';

  @override
  String get commandExplainPlanTitle => 'Yürütme planı';

  @override
  String get commandExplainPlanDescription =>
      'Veritabanının seçimi ya da imleçteki ifadeyi nasıl çalıştıracağını gösterir.';

  @override
  String get consoleNoDatabaseWarning => 'Şemasız tablo adları bulunamaz';

  @override
  String get runThisStatement => 'Bu ifadeyi çalıştır';

  @override
  String editorLineColumn(int line, int column) {
    return 'Satır $line, Sütun $column';
  }

  @override
  String editorStatementOf(int index, int count, String kind) {
    return 'İfade $index/$count · $kind';
  }

  @override
  String get commandOpenSettingsTitle => 'Ayarlar';

  @override
  String get commandOpenSettingsDescription => 'Ayarları açar.';

  @override
  String get commandNextBlockTitle => 'Sonraki bölüm';

  @override
  String get commandNextBlockDescription =>
      'Klavyeyi pencerenin sonraki bölümüne verir: veritabanı ağacı, sekmeler, araç çubuğu, düzenleyici, tablo.';

  @override
  String get commandPreviousBlockTitle => 'Önceki bölüm';

  @override
  String get commandPreviousBlockDescription =>
      'Klavyeyi pencerenin önceki bölümüne verir.';

  @override
  String get commandGoToExplorerTitle => 'Veritabanı ağacına git';

  @override
  String get commandGoToExplorerDescription =>
      'Klavyeyi veritabanı ağacına verir; gizliyse gösterir.';

  @override
  String get commandGoToTabsTitle => 'Sekmelere git';

  @override
  String get commandGoToTabsDescription =>
      'Klavyeyi sekme listesine verir: oklar sekme değiştirir, yazmak arar, Enter sekmenin içine geçer.';

  @override
  String get commandGoToToolbarTitle => 'Araç çubuğuna git';

  @override
  String get commandGoToToolbarDescription =>
      'Klavyeyi sekme içeriğinin üstündeki ilk düğmeye verir; Tab sonraki düğmelere geçer.';

  @override
  String get commandGoToEditorTitle => 'Düzenleyiciye git';

  @override
  String get commandGoToEditorDescription =>
      'Klavyeyi konsolun SQL düzenleyicisine veya bir tablonun filtresine verir.';

  @override
  String get commandGoToGridTitle => 'Tabloya git';

  @override
  String get commandGoToGridDescription => 'Klavyeyi satır tablosuna verir.';

  @override
  String get commandZoomInTitle => 'Yakınlaştır';

  @override
  String get commandZoomInDescription => 'Tüm arayüzü büyütür.';

  @override
  String get commandZoomOutTitle => 'Uzaklaştır';

  @override
  String get commandZoomOutDescription => 'Tüm arayüzü küçültür.';

  @override
  String get commandZoomResetTitle => 'Yakınlaştırmayı sıfırla';

  @override
  String get commandZoomResetDescription => 'Arayüzü %100 ölçekte gösterir.';

  @override
  String get commandShowContextMenuTitle => 'Bağlam menüsünü aç';

  @override
  String get commandShowContextMenuDescription =>
      'Seçili öğenin menüsünü, üzerine sağ tıklamış gibi açar.';

  @override
  String get commandAddRowTitle => 'Satır ekle';

  @override
  String get commandAddRowDescription => 'Düzenlenen tabloya bir satır ekler.';

  @override
  String get commandDeleteRowsTitle => 'Satırları sil';

  @override
  String get commandDeleteRowsDescription =>
      'Seçili satırları silinmek üzere işaretler veya geri yükler.';

  @override
  String get commandSetNullTitle => 'NULL yap';

  @override
  String get commandSetNullDescription => 'Seçili hücreleri NULL yapar.';

  @override
  String get commandRevertChangesTitle => 'Değişiklikleri geri al';

  @override
  String get commandRevertChangesDescription =>
      'Tablonun bekleyen değişikliklerini atar.';

  @override
  String get commandSelectAllCellsTitle => 'Tüm hücreleri seç';

  @override
  String get commandSelectAllCellsDescription =>
      'Tablonun tüm satır ve sütunlarını seçer.';

  @override
  String get commandCopyCellsTitle => 'Hücreleri kopyala';

  @override
  String get commandCopyCellsDescription =>
      'Seçili hücreleri sekmeyle ayırarak kopyalar.';

  @override
  String get commandEditCellTitle => 'Hücreyi düzenle';

  @override
  String get commandEditCellDescription =>
      'Odaktaki hücrede düzenleyiciyi açar.';

  @override
  String get cellMenuCopyAs => 'Farklı kopyala';

  @override
  String get cellMenuFilter => 'Değere göre filtrele';

  @override
  String get cellMenuRevertValues => 'Değerleri geri al';

  @override
  String get cellMenuShowValue => 'Değeri göster';

  @override
  String cellMenuDuplicateRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satırı çoğalt',
      one: 'Satırı çoğalt',
    );
    return '$_temp0';
  }

  @override
  String cellMenuDeleteRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satırı sil',
      one: 'Satırı sil',
    );
    return '$_temp0';
  }

  @override
  String cellMenuRestoreRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count satırı geri yükle',
      one: 'Satırı geri yükle',
    );
    return '$_temp0';
  }

  @override
  String get columnListTooltip => 'Sütuna git';

  @override
  String get columnListSearchHint => 'Sütun ara';

  @override
  String get columnListPrimaryKey => 'birincil anahtar';

  @override
  String get globalSearchHint =>
      'Veri kaynakları, tablolar, sütunlar, sekmeler, ayarlar';

  @override
  String get globalSearchPrompt =>
      'Aramak için yazın. Tab kategoriyi değiştirir.';

  @override
  String get nothingFound => 'Hiçbir şey bulunamadı';

  @override
  String globalSearchNotSearched(String sources) {
    return 'Aranmadı: $sources. Tabloları ve sütunları, şemaları okunduğunda (örneğin veritabanı ağacında açıldığında) bulunur.';
  }

  @override
  String get searchCategoryAll => 'Tümü';

  @override
  String get searchCategoryDataSources => 'Veri kaynakları';

  @override
  String get searchCategoryTables => 'Tablolar';

  @override
  String get searchCategoryColumns => 'Sütunlar';

  @override
  String get searchCategoryTabs => 'Açık sekmeler';

  @override
  String get searchCategorySettings => 'Ayarlar';

  @override
  String get consoleOutputTab => 'Veritabanı çıktısı';

  @override
  String get consoleHistoryTab => 'Geçmiş';

  @override
  String get historyRunAgain => 'Yeniden çalıştır';

  @override
  String get consoleMessagesTab => 'İletiler';

  @override
  String get consoleOutputTitle => 'Çıktı';

  @override
  String get consoleMaximizeOutput => 'Çıktıyı büyüt';

  @override
  String get consoleRestoreOutput => 'Çıktıyı geri getir';

  @override
  String consoleSummary(int count, int ms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ifade',
      one: '1 ifade',
    );
    return '$_temp0 · $ms ms';
  }

  @override
  String consoleSummaryErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hata',
      one: '1 hata',
    );
    return '$_temp0';
  }

  @override
  String consoleRowsMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'satır',
      one: 'satır',
    );
    return '$rows $_temp0';
  }

  @override
  String consoleRowsCutMeta(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'satır',
      one: 'satır',
    );
    return 'ilk $rows $_temp0';
  }

  @override
  String get consoleErrorMeta => 'hata';

  @override
  String consoleRowsChanged(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'satır değişti',
      one: 'satır değişti',
    );
    return '$rows $_temp0';
  }

  @override
  String get consoleErrorTitle => 'Hata';

  @override
  String consoleErrorCodeTitle(String code) {
    return 'Hata $code';
  }

  @override
  String consoleErrorWhere(int index, int line) {
    return 'İfade $index, satır $line.';
  }

  @override
  String get consoleErrorBefore => 'Ondan önceki ifadeler çalıştı.';

  @override
  String consoleGoToLine(int line) {
    return '$line. satıra git';
  }

  @override
  String get consoleCopyError => 'Hatayı kopyala';

  @override
  String get consoleNoMessages => 'Henüz ileti yok';

  @override
  String get consoleHintRun => 'imleçteki ifadeyi çalıştır';

  @override
  String get consoleHintRunAll => 'tüm betiği çalıştır';

  @override
  String get consoleHintExplain => 'planını göster';

  @override
  String get consoleHintGutterRuns => 'kenar boşluğunda bir ifadeyi çalıştırır';

  @override
  String get commandToggleOutputTitle => 'Çıktıyı göster veya gizle';

  @override
  String get commandToggleOutputDescription =>
      'Konsol düzenleyicisinin altındaki çıktıyı gizler ya da yeniden gösterir.';

  @override
  String get consoleCutNote =>
      'Ondan sonra başka ifadeler çalıştı, bu yüzden yalnızca ilk satır sayfası alındı: geri kalanı için onu tek başına çalıştırın.';

  @override
  String get consoleHideResults => 'Sonuçları daralt';

  @override
  String get consoleShowResults => 'Sonuçları genişlet';

  @override
  String get historyScopeTab => 'Bu sekme';

  @override
  String get historyScopeDataSource => 'Tüm veri kaynağı';

  @override
  String get historyScopeTooltip => 'Hangi sorgular listelensin';

  @override
  String get columnMenuCopyName => 'Sütun adını kopyala';

  @override
  String get columnMenuPin => 'Sütunu sabitle';

  @override
  String get columnMenuUnpin => 'Sütun sabitlemesini kaldır';

  @override
  String get columnMenuPinUpTo => 'Buraya kadar sütunları sabitle';

  @override
  String get columnMenuUnpinAll => 'Tüm sütunların sabitlemesini kaldır';

  @override
  String get columnMenuHide => 'Sütunu gizle';

  @override
  String get columnMenuHideOthers => 'Diğer sütunları gizle';

  @override
  String get columnMenuShowAll => 'Tüm sütunları göster';

  @override
  String get columnMenuFitToWindow => 'Sütunları pencereye sığdır';

  @override
  String get columnMenuResetWidths => 'Sütun genişliklerini sıfırla';

  @override
  String get columnMenuSortAscending => 'ORDER BY artan';

  @override
  String get columnMenuSortDescending => 'ORDER BY azalan';

  @override
  String get tabMenuClose => 'Kapat';

  @override
  String get tabMenuCloseOthers => 'Diğer sekmeleri kapat';

  @override
  String get tabMenuCloseAll => 'Tüm sekmeleri kapat';

  @override
  String get tabMenuCloseBelow => 'Alttaki sekmeleri kapat';

  @override
  String get tabMenuCloseRight => 'Sağdaki sekmeleri kapat';

  @override
  String get tabMenuCopyReference => 'Başvuruyu kopyala';

  @override
  String get tabMenuPin => 'Sekmeyi sabitle';

  @override
  String get tabMenuUnpin => 'Sekmenin sabitlemesini kaldır';

  @override
  String get tabMenuReopenClosed => 'Kapatılan sekmeyi yeniden aç';

  @override
  String get tabMenuExport => 'Verileri dosyaya aktar';

  @override
  String get unpinTabTooltip => 'Sabitlemeyi kaldır';

  @override
  String get commandReopenClosedTabTitle => 'Kapatılan sekmeyi yeniden aç';

  @override
  String get commandReopenClosedTabDescription =>
      'Son kapatılan sekmeyi yeniden açar.';

  @override
  String get tabMenuUnpinAll => 'Tüm sekmelerin sabitlemesini kaldır';

  @override
  String get actionModifyTable => 'Tabloyu değiştir…';

  @override
  String get actionModifyColumn => 'Sütunu değiştir…';

  @override
  String get actionModifyIndex => 'İndeksi değiştir…';

  @override
  String get actionNew => 'Yeni';

  @override
  String get actionDrop => 'Sil…';

  @override
  String get actionCopyName => 'Adı kopyala';

  @override
  String get copyQualifiedName => 'Nitelikli ad';

  @override
  String get actionTruncate => 'Boşalt…';

  @override
  String dropTableTitle(String name) {
    return '$name tablosu silinsin mi?';
  }

  @override
  String dropViewTitle(String name) {
    return '$name görünümü silinsin mi?';
  }

  @override
  String truncateTitle(String name) {
    return '$name içindeki tüm satırlar silinsin mi?';
  }

  @override
  String get dropTableWarning =>
      'Tablo tüm satırlarıyla silinir ve sekmeleri kapatılır. Bu işlem geri alınamaz.';

  @override
  String get dropViewWarning =>
      'Görünüm silinir ve sekmeleri kapatılır. Bu işlem geri alınamaz.';

  @override
  String get truncateWarning =>
      'Tablo kalır, tüm satırları silinir. Bu işlem geri alınamaz.';

  @override
  String get dropCascade =>
      'CASCADE: görünümler ve yabancı anahtarlar gibi ona bağlı her şeyi de sil';

  @override
  String get truncateCascade =>
      'CASCADE: ona başvuran tabloların tüm satırlarını da sil';

  @override
  String get dropConfirm => 'Sil';

  @override
  String get truncateConfirm => 'Boşalt';

  @override
  String removeSourceTitle(String name) {
    return '$name kaldırılsın mı?';
  }

  @override
  String get removeSourceWarning =>
      'Veri kaynağı, bağlantı ayarları ve kayıtlı parolasıyla birlikte listeden kaldırılır. Veritabanının kendisi değişmez.';

  @override
  String get consoleSourceTooltip => 'Sorguların çalıştığı veri kaynağı';

  @override
  String get consoleWhereTooltip => 'Sorguların çalıştığı yer';

  @override
  String get consoleDatabaseTooltip =>
      'Sorguların çalıştığı veritabanı; sorgudaki USE bunu değiştirir';

  @override
  String get consoleSchemaTooltip =>
      'Sorguların çalıştığı şema; sorgudaki SET search_path bunu değiştirir';

  @override
  String get consoleNoDatabase => 'Veritabanı yok';

  @override
  String structureTabTitle(String name) {
    return 'Değiştir: $name';
  }

  @override
  String get structureFolderColumns => 'sütunlar';

  @override
  String get structureFolderKeys => 'anahtarlar';

  @override
  String get structureFolderForeignKeys => 'yabancı anahtarlar';

  @override
  String get structureFolderIndexes => 'indeksler';

  @override
  String get structureFolderChecks => 'check kısıtlamaları';

  @override
  String get structureFolderTriggers => 'tetikleyiciler';

  @override
  String get structureKindColumn => 'Sütun';

  @override
  String get structureKindKey => 'Anahtar';

  @override
  String get structureKindForeignKey => 'Yabancı anahtar';

  @override
  String get structureKindIndex => 'İndeks';

  @override
  String get structureKindCheck => 'Check';

  @override
  String get structureKindTrigger => 'Tetikleyici';

  @override
  String get structureAdd => 'Ekle';

  @override
  String get structureRemove => 'Kaldır';

  @override
  String get structureDuplicate => 'Çoğalt';

  @override
  String get structureMoveUp => 'Yukarı taşı';

  @override
  String get structureMoveDown => 'Aşağı taşı';

  @override
  String get structureUnnamed => 'adsız';

  @override
  String get structureAutoIncrementTag => 'otomatik artış';

  @override
  String get structureName => 'Ad';

  @override
  String get structureComment => 'Yorum';

  @override
  String get structureEngine => 'Motor';

  @override
  String get structureCollation => 'Harmanlama';

  @override
  String get structureNextAutoIncrement => 'Sonraki otomatik artış';

  @override
  String get structureOptions => 'Seçenekler';

  @override
  String get structureDataType => 'Veri türü';

  @override
  String get structureNotNull => 'Not null';

  @override
  String get structureAutoIncrement => 'Otomatik artış';

  @override
  String get structureColumnKind => 'Sütun türü';

  @override
  String get structureColumnKindNormal => 'Normal';

  @override
  String get structureColumnKindVirtual => 'Üretilmiş, sanal';

  @override
  String get structureColumnKindStored => 'Üretilmiş, saklanan';

  @override
  String get structureDefault => 'Varsayılan ifade';

  @override
  String get structureExpression => 'İfade';

  @override
  String get structureHidden => 'Gizli';

  @override
  String get structureOnUpdate => 'Güncellemede';

  @override
  String get structureColumns => 'Sütunlar';

  @override
  String get structurePrimaryKey => 'Birincil anahtar';

  @override
  String get structureUnique => 'Benzersiz';

  @override
  String get structureTargetTable => 'Hedef tablo';

  @override
  String get structureTargetColumns => 'Hedef sütunlar';

  @override
  String get structureOnDelete => 'Silmede';

  @override
  String get structureCondition => 'Koşul';

  @override
  String get structureTiming => 'Zamanlama';

  @override
  String get structureEvents => 'Olaylar';

  @override
  String get structureForEachRow => 'Her satır için';

  @override
  String get structureBody => 'Gövde';

  @override
  String get structureAddColumnTo => 'Sütun ekle';

  @override
  String structureRemoveColumnFrom(String column) {
    return '$column kaldır';
  }

  @override
  String get structurePreview => 'Önizleme';

  @override
  String get structureNoChanges => 'Değişiklik yok';

  @override
  String get structureExecute => 'Çalıştır';

  @override
  String get structureOpenInConsole => 'Konsolda aç';

  @override
  String get structureReset => 'Sıfırla';

  @override
  String structureConnectFailed(String error) {
    return 'Bağlanılamadı: $error';
  }

  @override
  String get hintRequired => 'zorunlu';

  @override
  String get hintNone => 'yok';

  @override
  String get hintDatabaseDefault => 'veritabanı varsayılanı';

  @override
  String get hintNamedByDatabase => 'adı veritabanı verir';

  @override
  String get hintNoDefault => 'varsayılan değer yok';

  @override
  String get hintNoPassword => 'parola yok';

  @override
  String get hintEmptyString => 'boş dize';

  @override
  String get structureSearchHint => 'Yapıda ara';

  @override
  String gridSemanticsLabel(int rows, int columns) {
    return 'Satır: $rows, sütun: $columns';
  }

  @override
  String gridCellSemantics(int row, String column, String value) {
    return 'Satır $row, $column: $value';
  }

  @override
  String get settingsCategoryPrivacy => 'Gizlilik';

  @override
  String get settingPrivacyPolicyTitle => 'Gizlilik politikası';

  @override
  String get settingPrivacyPolicyDescription =>
      'Rosebase\'in bu bilgisayarda sakladıkları ve ağ üzerinden gönderdikleri. Politika İngilizcedir.';

  @override
  String get settingPrivacyPolicyKeywords =>
      'gizlilik, politika, veri, kişisel veri, telemetri, izleme, istatistik, günlükler, parolalar, ağ, KVKK';

  @override
  String get readPrivacyPolicy => 'Oku';

  @override
  String get privacyPolicyUnreadable =>
      'Politika uygulamanın dosyalarından okunamadı.';

  @override
  String cannotOpenLink(String url) {
    return 'Masaüstü $url adresini açamadı.';
  }

  @override
  String get settingsCategoryAbout => 'Hakkında';

  @override
  String get settingVersionTitle => 'Sürüm';

  @override
  String get settingVersionDescription =>
      'Çalışan Rosebase sürümü. Bir sorun bildirmek için sistemin sürümüyle birlikte kopyalayın.';

  @override
  String get settingVersionKeywords => 'sürüm, derleme, yayın, hakkında';

  @override
  String updateButton(String version) {
    return '$version sürümüne güncelle';
  }

  @override
  String updateRunningVersion(String version) {
    return 'Sizdeki sürüm: $version.';
  }

  @override
  String get updateDownload => 'İndir';

  @override
  String get updateReleasePage => 'Sürüm sayfası';

  @override
  String get updateHowToAppImage =>
      'Yeni AppImage’ı indirin ve bunun yerine onu başlatın.';

  @override
  String updateHowToDeb(String file) {
    return 'Paketi indirin ve bunun üzerine kurun: `sudo apt install ./$file`';
  }

  @override
  String updateHowToFlatpak(String file) {
    return 'Paketi indirin ve bunun üzerine kurun: `flatpak install ./$file`';
  }

  @override
  String get updateHowToNix =>
      'Rosebase bir Nix flake’inden geliyor: girdisini güncelleyin (`nix flake update`) ve yeniden derleyin.';

  @override
  String get updateHowToArchive => 'Arşivi indirin ve bunun yerine açın.';

  @override
  String get updateHowToMac =>
      'Disk görüntüsünü indirin ve Rosebase’i Uygulamalar’a sürükleyerek bunu değiştirin.';

  @override
  String get updateHowToWindows =>
      'Yükleyiciyi indirip çalıştırın: bu sürümün yerini alır.';

  @override
  String get settingUpdatesTitle => 'Güncellemeler';

  @override
  String get settingUpdatesDescription =>
      'Rosebase başlarken ve günde bir kez GitHub’a yeni sürümleri sorar ve daha yeni bir sürümü başlığında gösterir. Alfa veya beta yalnızca bunları kullananlara önerilir.';

  @override
  String get settingUpdatesKeywords =>
      'güncelleme, yeni sürüm, sürüm, denetle, indir';

  @override
  String get updateUpToDate => 'Bu en son sürüm.';

  @override
  String get updateCheckFailed =>
      'Güncellemeleri denetlemek için GitHub’a ulaşılamadı.';

  @override
  String get updateChecking => 'Güncellemeler denetleniyor…';

  @override
  String get checkForUpdatesNow => 'Şimdi denetle';

  @override
  String get settingsCategoryBackup => 'Yedek';

  @override
  String get settingSettingsFileTitle => 'Ayar dosyası';

  @override
  String get settingSettingsFileDescription =>
      'Ayarları ve klavye kısayollarını bir dosyaya kaydeder ya da başka bir bilgisayarda kaydedilmiş gibi bir dosyadan alır. Veri kaynakları, parolalar, sorgu geçmişi ve açık sekmeler içinde yoktur.';

  @override
  String get settingSettingsFileKeywords =>
      'dışa aktar, içe aktar, aktar, taşı, kopyala, yedek, dosya, kısayollar';

  @override
  String get settingsExport => 'Dışa aktar…';

  @override
  String get settingsImport => 'İçe aktar…';

  @override
  String get settingsRestore => 'İçe aktarmayı geri al';

  @override
  String get settingsRestored => 'İçe aktarmadan önceki ayarlar geri geldi.';

  @override
  String get settingsFileType => 'Rosebase ayarları';

  @override
  String settingsExported(String path) {
    return 'Ayarlar $path konumuna kaydedildi';
  }

  @override
  String get settingsNotSettingsFile => 'bir Rosebase ayar dosyası değil';

  @override
  String settingsOtherApp(String app) {
    return '$app ayarlarını içeriyor';
  }

  @override
  String settingsNewer(String version) {
    return 'daha yeni olan Rosebase $version ile kaydedilmiş: içe aktarmak için Rosebase\'i güncelleyin';
  }

  @override
  String get settingsSame => 'Dosyadaki ayarlar şu anki ayarlarınızla aynı.';

  @override
  String get settingsImportTitle => 'Ayarlar içe aktarılsın mı?';

  @override
  String get settingsImportWarning =>
      'Şu anki ayarlarınız bir sonraki içe aktarmaya kadar saklanır: “İçe aktarmayı geri al” onları geri getirir.';

  @override
  String get settingsImportConfirm => 'İçe aktar';

  @override
  String get settingsImportChanges => 'Şu ayarlar değişecek:';

  @override
  String get settingsImported => 'Ayarlar içe aktarıldı.';

  @override
  String get settingGistTitle => 'GitHub Gist';

  @override
  String get settingGistDescription =>
      'Ayar dosyasını GitHub hesabınızın gizli bir gist\'ine kaydeder ve örneğin başka bir bilgisayarda oradan geri yükler. Gizli bir gist listelenmez ve aranamaz, ancak bağlantısına sahip herkes onu okuyabilir; içinde veri kaynağı ya da parola yoktur.';

  @override
  String get settingGistKeywords =>
      'github, gist, yedek, bulut, eşitle, geri yükle, oturum aç';

  @override
  String get gistSignIn => 'GitHub\'da oturum aç…';

  @override
  String gistSignedIn(String login) {
    return 'GitHub\'da $login olarak oturum açıldı';
  }

  @override
  String get gistSave => 'Gist\'e kaydet';

  @override
  String get gistRestore => 'Gist\'ten geri yükle…';

  @override
  String get gistSignOut => 'Oturumu kapat';

  @override
  String get gistSaved => 'Ayarlar gizli gist\'inize kaydedildi.';

  @override
  String get gistEmpty =>
      'Bu GitHub hesabında henüz ayar gist\'i yok: önce ona kaydedin.';

  @override
  String gistNotRead(String reason) {
    return 'Gist okunamıyor: $reason';
  }

  @override
  String get gistFailed => 'GitHub\'a ulaşılamadı. Daha sonra yeniden deneyin.';

  @override
  String get gistSignInAgain =>
      'GitHub bu oturumu artık kabul etmiyor: yeniden oturum açın.';

  @override
  String get gistSignedOut =>
      'GitHub oturumu kapatıldı. Gist hesabınızda kalır.';

  @override
  String get gitHubSignInTitle => 'GitHub\'da oturum aç';

  @override
  String get gitHubSignInSteps =>
      'GitHub\'ı açın ve bu kodu orada girin. Rosebase yalnızca gist\'lerinizi okuma ve yazma izni ister.';

  @override
  String get gitHubCopyCode => 'Kodu kopyala';

  @override
  String get gitHubOpen => 'GitHub\'ı aç';

  @override
  String get gitHubConnecting => 'GitHub\'dan kod isteniyor…';

  @override
  String get gitHubWaiting => 'Kodun GitHub\'da girilmesi bekleniyor…';

  @override
  String get gitHubDenied => 'Oturum açma GitHub\'da reddedildi.';

  @override
  String get gitHubExpired =>
      'Kod girilmeden süresi doldu: iptal edin ve yeniden oturum açın.';

  @override
  String get updateInstall => 'Yükle ve yeniden başlat';

  @override
  String get updateHowToSelf =>
      'Rosebase yeni sürümü indirir, sürümün kendi dosyası olduğunu denetler, bu sürümün yerine koyar ve yeniden başlar.';

  @override
  String get updateDownloading => 'Yeni sürüm indiriliyor…';

  @override
  String get updateRestarting => 'Yeniden başlatılıyor…';

  @override
  String get updateHowToDownloadSelf =>
      'Rosebase yeni sürümü İndirilenler klasörünüze indirir, sürümün kendi dosyası olduğunu denetler ve onu kuran komutu verir.';

  @override
  String get updateDownloaded =>
      'Yeni sürüm indirildi ve denetlendi. Bir terminalde bu komutla kurun, ardından Rosebase\'i yeniden başlatın:';

  @override
  String get updateCommandCopied => 'Kopyalandı';

  @override
  String get updateDownloadInBrowser => 'Tarayıcıda indir';

  @override
  String get updateFailedUnsaved =>
      'Rosebase yeni sürümü İndirilenler klasörünüze kaydedemiyor. Tarayıcıda indirin.';

  @override
  String get updateFailedNetwork =>
      'Yeni sürüm indirilemedi. Yeniden deneyin ya da kendiniz indirin.';

  @override
  String get updateFailedRejected =>
      'İndirilen dosya sürümün imzasıyla eşleşmiyor, bu yüzden yüklenmedi. Yeni sürümü sürüm sayfasından indirin.';

  @override
  String get updateFailedUnwritable =>
      'Rosebase yüklü olduğu klasöre yazamıyor. Yeni sürümü kendiniz indirin.';

  @override
  String get updateFailedInstall => 'Yeni sürüm yüklenemedi. Kendiniz indirin.';

  @override
  String get updateFailedRestart =>
      'Yeni sürüm yüklendi: çalıştırmak için Rosebase\'i yeniden başlatın.';

  @override
  String versionWithBuild(String version, String build) {
    return '$version, derleme $build';
  }

  @override
  String get copyVersionTooltip => 'Sürümü ve sistemi kopyala';

  @override
  String get versionCopied => 'Sürüm ve sistem kopyalandı';

  @override
  String get settingChangelogTitle => 'Değişiklik günlüğü';

  @override
  String get settingChangelogDescription =>
      'Her sürümde neyin değiştiği, GitHub\'da.';

  @override
  String get settingChangelogKeywords =>
      'değişiklik günlüğü, değişiklikler, sürüm notları, yenilikler, geçmiş';

  @override
  String get settingIssuesTitle => 'Sorunlar';

  @override
  String get settingIssuesDescription =>
      'GitHub\'da bir sorun bildirin veya özellik önerin.';

  @override
  String get settingIssuesKeywords =>
      'sorunlar, hata, bug, sorun, bildir, geri bildirim, özellik isteği, destek';

  @override
  String get settingLicencesTitle => 'Lisanslar';

  @override
  String get settingLicencesDescription =>
      'Rosebase MIT Lisansı altında açık kaynaklıdır ve her biri kendi lisansına sahip açık kaynak paketlerle yapılmıştır.';

  @override
  String get settingLicencesKeywords =>
      'lisans, açık kaynak, MIT, telif hakkı, yasal, üçüncü taraf';

  @override
  String get showLicences => 'Göster';

  @override
  String get openLinkButton => 'Aç';

  @override
  String get settingReportProblemTitle => 'Sorun bildir';

  @override
  String get settingReportProblemDescription =>
      'Sürümü ve sistemi doldurulmuş bir hata raporunu GitHub\'da açar. Günlük, ancak gördükten sonra eklerseniz rapora girer.';

  @override
  String get settingReportProblemKeywords =>
      'bildir, sorun, hata, bug, çökme, günlük, log, geri bildirim, issue';

  @override
  String get reportProblemButton => 'Bildir…';

  @override
  String get reportProblemIntro =>
      'GitHub\'daki hata raporu formunu aşağıdakilerle açar. Tarayıcı bunları sayfa açılırken GitHub\'a gönderir; rapor yalnızca orada gönderdiğinizde yayımlanır ve sorunlar herkese açıktır.';

  @override
  String get reportVersionLabel => 'Sürüm';

  @override
  String get reportSystemLabel => 'Sistem';

  @override
  String get reportAddLog => 'Günlüğü gösterildiği gibi ekle';

  @override
  String reportLogFits(int shown, int total) {
    return 'Günlüğün $total satırından son $shown satırı rapora sığar. Tamamını göndermek için günlük klasöründeki dosyaları ekleyin.';
  }

  @override
  String get openLogFolder => 'Günlük klasörünü aç';

  @override
  String get openOnGitHub => 'GitHub\'da aç';

  @override
  String get logUnreadable => 'Günlük okunamadı.';

  @override
  String get logEmpty => 'Günlük boş.';

  @override
  String get sshTunnel => 'SSH tüneli üzerinden bağlan';

  @override
  String get sshTunnelHint =>
      'Yukarıdaki ana makine ve bağlantı noktası, SSH sunucusunun gördüğü gibidir.';

  @override
  String get fieldSshHost => 'SSH ana makinesi';

  @override
  String get fieldSshPort => 'SSH bağlantı noktası';

  @override
  String get fieldSshUser => 'SSH kullanıcısı';

  @override
  String get fieldSshAuth => 'Oturum açma';

  @override
  String get sshAuthPassword => 'Parola';

  @override
  String get sshAuthKey => 'Anahtar dosyası';

  @override
  String get sshAuthAgent => 'SSH aracısı';

  @override
  String get fieldKeyFile => 'Anahtar dosyası';

  @override
  String get chooseKeyFile => 'Anahtar dosyası seç';

  @override
  String get fieldSshPassword => 'SSH parolası';

  @override
  String get fieldPassphrase => 'Anahtar parolası';

  @override
  String get hintNoPassphrase => 'parola yok';

  @override
  String get sshAgentNote =>
      'Çalışan SSH aracısının anahtarlarıyla oturum açar.';

  @override
  String get secretsInKeyring =>
      'Parolalar ve anahtar parolası masaüstü anahtarlığında saklanır.';

  @override
  String get sshVerifyFullUnsupported =>
      'verify-full, sertifikayı SSH tüneli üzerinden doğrulayamaz: require seçin.';

  @override
  String trustedHostKey(String key) {
    return 'Güvenilen ana makine anahtarı: $key';
  }

  @override
  String get forgetHostKey => 'Unut';

  @override
  String hostKeyTitle(String server) {
    return '$server SSH sunucusuna güvenilsin mi?';
  }

  @override
  String get hostKeyWarning =>
      'Ana makine anahtarı henüz bilinmiyor. Aşağıdaki parmak izini sunucu yöneticisinin verdiğiyle karşılaştırın: farklıysa, sizinle sunucu arasında biri olabilir.';

  @override
  String get hostKeyTrust => 'Güven ve bağlan';

  @override
  String connectionLostNotice(String reason) {
    return 'Bağlantı koptu ($reason). Sonraki sorgu yeniden bağlanır; oturumun tuttuğu şeyler, örneğin açık bir işlem veya geçilen şema, kayboldu.';
  }

  @override
  String lostBeforeCommit(String reason) {
    return 'Değişiklikler işlenmeden önce bağlantı koptu ($reason), bu yüzden sunucu onları geri aldı: hiçbir şey yazılmadı. Değişiklikler hâlâ burada; Uygula yeniden bağlanır.';
  }

  @override
  String lostDuringCommit(String reason) {
    return 'Değişiklikler işlenirken bağlantı koptu ($reason): yazılmış da olabilirler, yazılmamış da. Yeniden uygulamadan önce satırları yeniden yükleyip bakın; aksi halde iki kez yazılabilirler.';
  }

  @override
  String lostTransaction(String reason) {
    return 'Bağlantı koptu ($reason) ve sunucu açık işlemi geri aldı: içinde gönderilen değişiklikler veritabanında değil. Hâlâ görünen değişiklikler de yazılmadı; Uygula yeniden bağlanır ve yeni bir işlem başlatır.';
  }

  @override
  String get changesMayBeWritten => 'Değişiklikler yazılmış olabilir';

  @override
  String get transactionRolledBack => 'İşlem geri alındı';

  @override
  String structureLostUnchanged(String reason) {
    return 'Değişiklikler işlenmeden önce bağlantı koptu ($reason): tablo değişmedi. Çalıştır yeniden bağlanır.';
  }

  @override
  String structureLostCommit(String reason) {
    return 'Değişiklikler işlenirken bağlantı koptu ($reason): uygulanmış da olabilirler, uygulanmamış da. Tablo yeniden okundu; amaçladığınızla karşılaştırın.';
  }

  @override
  String structureLostPartly(int applied, String reason) {
    String _temp0 = intl.Intl.pluralLogic(
      applied,
      locale: localeName,
      other: '$applied deyim etkili olduktan sonra',
      zero: 'hiçbir deyim etkili olmadan önce',
    );
    return 'Bağlantı koptu ($reason), $_temp0; tablo yeniden okundu. Bu deyim uygulanmış da olabilir, uygulanmamış da:';
  }

  @override
  String get structureNotRun => 'Bunlar çalıştırılmadı:';

  @override
  String structureAppliedBefore(String driver) {
    return '$driver her deyimi ayrı işler: öncekiler etkili oldu ve tablo yeniden okundu.';
  }

  @override
  String get readOnlySource => 'Salt okunur';

  @override
  String get readOnlySourceHint =>
      'Hiçbir şey yanlışlıkla değişmesin diye veritabanı değişiklikleri reddeder. Bir konsol bunu SQL ile kapatabilir; bunu yalnızca kullanıcının yetkileri engeller.';

  @override
  String get readOnlySourceTooltip =>
      'Salt okunur: veritabanı değişiklikleri reddeder';

  @override
  String get readOnlyDetail => 'salt okunur';

  @override
  String get readOnlySourceBlocked =>
      'Veri kaynağı salt okunur: satırları burada değiştirilemez veya içe aktarılamaz.';

  @override
  String get readOnlyStructure =>
      'Veri kaynağı salt okunur: değişiklikler hazırlanıp bir konsolda açılabilir, ancak burada çalıştırılamaz.';

  @override
  String get actionMakeReadOnly => 'Salt okunur yap';

  @override
  String get actionAllowChanges => 'Değişikliklere izin ver';

  @override
  String get actionColour => 'Renk';

  @override
  String get colourNone => 'Yok';

  @override
  String get colourRed => 'Kırmızı';

  @override
  String get colourOrange => 'Turuncu';

  @override
  String get colourYellow => 'Sarı';

  @override
  String get colourGreen => 'Yeşil';

  @override
  String get colourTeal => 'Camgöbeği';

  @override
  String get colourBlue => 'Mavi';

  @override
  String get colourPurple => 'Mor';

  @override
  String get colourPink => 'Pembe';

  @override
  String get colourGrey => 'Gri';

  @override
  String dropSchemaTitle(String name) {
    return '$name şeması silinsin mi?';
  }

  @override
  String dropDatabaseTitle(String name) {
    return '$name veritabanı silinsin mi?';
  }

  @override
  String get dropSchemaWarning =>
      'Şema sunucudan silinir ve tablolarının sekmeleri kapatılır. Bu işlem geri alınamaz.';

  @override
  String get dropDatabaseWarning =>
      'Veritabanı, tüm tabloları ve satırlarıyla birlikte sunucudan silinir ve sekmeleri kapatılır. Bu işlem geri alınamaz.';

  @override
  String dropDefaultDatabaseWarning(String name) {
    return '$name, veri kaynağının varsayılan veritabanıdır: veri kaynağı varsayılansız kalır.';
  }

  @override
  String get dropSchemaCascade =>
      'CASCADE: içindeki her şeyi ve bunlara bağlı olanları da sil. Bu olmadan yalnızca boş bir şema silinebilir';

  @override
  String dropTablesTitle(int count) {
    return 'Seçili tablolar ($count) silinsin mi?';
  }

  @override
  String dropViewsTitle(int count) {
    return 'Seçili görünümler ($count) silinsin mi?';
  }

  @override
  String dropTablesAndViewsTitle(int count) {
    return 'Seçili tablolar ve görünümler ($count) silinsin mi?';
  }

  @override
  String dropSchemasTitle(int count) {
    return 'Seçili şemalar ($count) silinsin mi?';
  }

  @override
  String dropDatabasesTitle(int count) {
    return 'Seçili veritabanları ($count) silinsin mi?';
  }

  @override
  String truncateTablesTitle(int count) {
    return 'Seçili tablolardaki ($count) tüm satırlar silinsin mi?';
  }

  @override
  String removeSourcesTitle(int count) {
    return 'Seçili veri kaynakları ($count) kaldırılsın mı?';
  }

  @override
  String get dropSeveralWarning =>
      'Tüm içerikleriyle birlikte silinir ve sekmeleri kapatılır. Bu işlem geri alınamaz.';

  @override
  String get truncateSeveralWarning =>
      'Tablolar kalır, tüm satırları silinir. Bu işlem geri alınamaz.';

  @override
  String get removeSourcesWarning =>
      'Veri kaynakları, bağlantı ayarları ve kayıtlı parolalarıyla birlikte listeden kaldırılır. Veritabanlarının kendisi değişmez.';

  @override
  String changePartlyMade(int done, int total) {
    return 'Tamamlanan: $done / $total. Kalan ifadeler burada gösteriliyor.';
  }

  @override
  String tableNotWritable(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'calculatedColumns':
          'Bu tabloda burada yazılmayan hesaplanan sütunlar var.',
      'columnType': 'Bu tabloda burada yazılmayan türde bir sütun var.',
      'oldFormat': 'Access 97 dosyaları burada değiştirilmez.',
      'openInAccess':
          'Bu dosya Access\'te açık; burada değiştirmek için orada kapatın.',
      'linkedTable':
          'Bu tablo başka bir dosyadan bağlı; burada okunur ama değiştirilmez.',
      'other': 'Access 97 dosyaları burada değiştirilmez.',
    });
    return '$_temp0';
  }

  @override
  String structureNotAltered(String driver) {
    return '$driver dosyalarının tablo tanımları burada değiştirilmez: değişiklikler hazırlanıp bir konsolda açılabilir.';
  }

  @override
  String get treeForms => 'Formlar';

  @override
  String get formFirstRecord => 'İlk kayıt';

  @override
  String get formPreviousRecord => 'Önceki kayıt';

  @override
  String get formNextRecord => 'Sonraki kayıt';

  @override
  String get formLastRecord => 'Son kayıt';

  @override
  String formRecordOf(int current, int count) {
    return 'Kayıt $current / $count';
  }

  @override
  String formReadOnly(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'form': 'Formun kendisi düzenlemeye izin vermiyor.',
      'source': 'Formun kayıtları bu dosyanın tek bir tablosunun satırları değil, bu yüzden yalnızca gösterilir.',
      'noKey': 'Formun tablosunun birincil anahtarı alanları arasında yok, bu yüzden satırlar değiştirmek için bulunamaz.',
      'other': 'Formun tablosu burada değiştirilemez ya da veri kaynağı salt okunur.',
    });
    return '$_temp0';
  }

  @override
  String formVbaNotRun(String handler) {
    return 'Bu, burada çalıştırılmayan VBA kodunu ($handler) çalıştırır.';
  }

  @override
  String formActionNotRun(String action) {
    return '$action makro eylemi burada çalıştırılmaz.';
  }

  @override
  String formMacroFailed(String message) {
    return 'Makro çalıştırılamadı: $message';
  }

  @override
  String get formNewRecord => 'Yeni kayıt';

  @override
  String get formNewRecordShown => 'Yeni kayıt';

  @override
  String get formSaveRecord => 'Kaydı kaydet';

  @override
  String get formCancelRecord => 'Yeni kaydı at';

  @override
  String get formDeleteRecord => 'Kaydı sil';

  @override
  String formDeleteRecordTitle(String table) {
    return 'Bu kayıt $table tablosundan silinsin mi?';
  }

  @override
  String get formDeleteRecordWarning =>
      'Satır dosyadan hemen silinir ve geri getirilemez.';

  @override
  String get treeModules => 'Modüller';

  @override
  String get vbaShownNotRun => 'VBA kodu burada gösterilir, çalıştırılmaz.';

  @override
  String vbaModuleMissing(String module) {
    return 'Dosyada $module adlı VBA modülü yok.';
  }

  @override
  String vbaProcedureMissing(String procedure) {
    return 'Dosyanın VBA kodunda $procedure yordamı yok.';
  }

  @override
  String get vbaOpenModule => 'Modülü aç';

  @override
  String vbaCodeTitle(String procedure) {
    return 'VBA: $procedure';
  }

  @override
  String get treeReports => 'Raporlar';

  @override
  String get reportRefresh => 'Yeniden yerleştir';

  @override
  String get reportZoomOut => 'Uzaklaştır';

  @override
  String get reportZoomIn => 'Yakınlaştır';

  @override
  String get reportFitWidth => 'Genişliğe sığdır';

  @override
  String reportPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return '$_temp0';
  }

  @override
  String reportErrors(int count, String reasons) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ifade hesaplanamadı; denetimleri #Error gösterir:',
      one: 'Bir ifade hesaplanamadı; denetimleri #Error gösterir:',
    );
    return '$_temp0\n$reasons';
  }

  @override
  String reportPageLabel(int number) {
    return 'Sayfa $number';
  }

  @override
  String get macroChangeTitle =>
      'Satırları değiştiren bir deyim çalıştırılsın mı?';

  @override
  String get macroChangeWarning =>
      'Formun makrosu onu dosyada hemen çalıştırır; değişen satırlar geri getirilemez.';

  @override
  String get macroChangeRun => 'Çalıştır';

  @override
  String passwordTitle(String name) {
    return '$name parolası';
  }

  @override
  String get passwordWrong => 'Bu parola dosyayı açmıyor.';

  @override
  String get passwordRemember => 'Masaüstü anahtarlığında hatırla';

  @override
  String get passwordOpen => 'Aç';

  @override
  String get cellMenuAttachFile => 'Dosya ekle…';

  @override
  String get cellMenuSaveAttachments => 'Ekleri kaydet…';

  @override
  String attachmentsSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dosya $folder klasörüne kaydedildi',
    );
    return '$_temp0';
  }

  @override
  String get fontBuiltIn => 'yerleşik';

  @override
  String get fontDesktop => 'masaüstü yazı tipi';

  @override
  String get commandFieldHint => 'Tabloya, sekmeye veya ayara git…';

  @override
  String get statusCommands => 'Komutlar';

  @override
  String get statusTransactionOpen => 'İşlem açık';

  @override
  String get explorerTitle => 'Veri kaynakları';

  @override
  String get readOnlyTag => 'RO';

  @override
  String get sshTag => 'SSH';

  @override
  String get sshTagTooltip => 'SSH tüneli üzerinden bağlanır';

  @override
  String get sourceConnected => 'Bağlı';

  @override
  String get sourceNotConnected => 'Bağlı değil';

  @override
  String sourcesActive(int count) {
    return '$count etkin';
  }

  @override
  String pendingChanges(int count) {
    return '$count kaydedilmemiş değişiklik';
  }

  @override
  String pendingCells(int count) {
    return '$count hücre';
  }

  @override
  String pendingAddedRows(int count) {
    return '$count yeni satır';
  }

  @override
  String pendingDeletedRows(int count) {
    return '$count satır silindi';
  }

  @override
  String get showSqlButton => 'SQL\'i göster';

  @override
  String get revertButton => 'Geri al';

  @override
  String get pendingTabTooltip => 'Henüz gönderilmemiş değişiklikler';

  @override
  String get settingsAppearanceDescription =>
      'Tema, renkler, yazı tipleri ve arayüz boyutu. Değişiklikler hemen uygulanır.';

  @override
  String get settingsTabsDescription => 'Sekmelerin yeri.';

  @override
  String get settingsDataViewsDescription =>
      'Veri tablosunun satırları gösterişi.';

  @override
  String get settingsEditorDescription => 'SQL düzenleyicisinin yazı tipi.';

  @override
  String get settingsKeymapDescription =>
      'Her komutun tuşları. Bir komutun birden çok tuşu olabilir; aramada birine basarak komutunu bulun.';

  @override
  String get settingsBackupDescription =>
      'Ayarlarınız ayrı bir dosyada, saklamak ya da başka bir bilgisayara taşımak için.';

  @override
  String get settingsPrivacyDescription =>
      'Uygulamanın bilgisayarınızda sakladıkları ve gönderdikleri.';

  @override
  String get settingsAboutDescription =>
      'Sürüm, güncellemeleri ve sorun bildirme yeri.';

  @override
  String get settingChanged => 'değişti';

  @override
  String get settingResetTooltip => 'Varsayılana dön';

  @override
  String get settingsChangedNote =>
      'Değişen ayarlar işaretlidir; her işaret varsayılanı geri getirir.';

  @override
  String get settingsResetAll => 'Tümünü sıfırla';

  @override
  String settingsResetAllTitle(int count) {
    return '$count ayar varsayılana döndürülsün mü?';
  }

  @override
  String get settingsResetAllWarning => 'Seçtiğiniz değerler kaybolur.';

  @override
  String columnCount(int count) {
    return '$count sütun';
  }

  @override
  String get primaryKeyTooltip => 'Birincil anahtar';

  @override
  String get foreignKeyTooltip => 'Yabancı anahtar';

  @override
  String get noRelations =>
      'Hiçbir tablo bu tabloya başvurmuyor, bu tablo da hiçbirine başvurmuyor.';

  @override
  String get referencesTitle => 'Başvurduğu tablolar';

  @override
  String get referencedByTitle => 'Başvuran tablolar';

  @override
  String get structureTitle => 'Yapı';

  @override
  String get relationsTitle => 'İlişkiler';

  @override
  String get searchKeySelect => 'seç';

  @override
  String get searchKeyOpen => 'aç';

  @override
  String get searchKeyNextCategory => 'sonraki kategori';

  @override
  String get actionPinTable => 'Üste sabitle';

  @override
  String get actionUnpinTable => 'Sabitlemeyi kaldır';

  @override
  String get settingConfirmSubmitTitle => 'Göndermeden önce onayla';

  @override
  String get settingConfirmSubmitDescription =>
      'Bir tablonun değişikliklerini yazan ifadeleri çalışmadan önce gösterir.';

  @override
  String get settingConfirmSubmitKeywords =>
      'kaydet,commit,sql,önizleme,onayla';

  @override
  String confirmSubmitTitle(int count) {
    return '$count ifade çalıştırılsın mı?';
  }

  @override
  String get confirmSubmitWarning => 'Değişiklikleri veritabanına yazarlar.';

  @override
  String get menuFile => 'Dosya';

  @override
  String get menuEdit => 'Düzen';

  @override
  String get menuView => 'Görünüm';

  @override
  String get menuQuery => 'Sorgu';

  @override
  String get menuWindow => 'Pencere';

  @override
  String get settingsCategoryExplorer => 'Veritabanı ağacı';

  @override
  String get settingsExplorerDescription =>
      'Soldaki ağacın veri kaynaklarını ve içeriklerini gösterişi.';

  @override
  String get settingGroupTablesTitle => 'Tabloları önekle grupla';

  @override
  String get settingGroupTablesDescription =>
      '30 veya daha fazla tablo içeren bir klasör, adı aynı başlayan tabloları (members_… gibi) gruplar.';

  @override
  String get settingGroupTablesKeywords => 'önek,grup,klasör,ağaç,tablolar';

  @override
  String get settingGroupTabsTitle => 'Sekmeleri veri kaynağına göre grupla';

  @override
  String get settingGroupTabsDescription =>
      'Sütundaki her veri kaynağının sekmelerinin üstünde adı durur.';

  @override
  String get settingGroupTabsKeywords =>
      'grup,veri kaynağı,bağlantı,sekmeler,sütun,başlık';

  @override
  String get settingGroupTabsOnlyInColumn =>
      'Yalnızca sağdaki sütunda duran sekmeler için: sekme yerleşimini Sağ yapın.';

  @override
  String get settingWindowButtonsTitle => 'Pencere düğmeleri';

  @override
  String get settingWindowButtonsDescription =>
      'Başlık çubuğundaki düğmeler. Döşemeli bir pencere yöneticisinde pencereler nadiren simge durumuna küçültülür veya büyütülür; Kapat yeterli olabilir.';

  @override
  String get settingWindowButtonsKeywords =>
      'başlık çubuğu, simge durumuna küçült, büyüt, kapat, gizle, döşemeli, pencere yöneticisi, niri, sway, hyprland';

  @override
  String get settingWindowButtonsDesktopBar =>
      'Bu pencerenin başlık çubuğunu ve düğmelerini masaüstü çizer.';
}
