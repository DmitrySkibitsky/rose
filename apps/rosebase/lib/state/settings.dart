import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_shell/rose_shell.dart';

import 'profiles.dart';

export 'package:rose_shell/rose_shell.dart'
    show
        AppLanguage,
        ShellSettings,
        ShellSettingsNotifier,
        TabPlacement,
        keymapProvider,
        shellSettingsProvider;

/// Rosebase's settings besides the shell's [ShellSettings], saved in the
/// app database as they change.
class const DbSettings({
  /// Font families of the data grid and the SQL editor; null is the
  /// system's (the desktop's interface font for the grid, its monospace
  /// font for the editor).
  final String? gridFont,
  final String? editorFont,

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize = defaultFontSize,
  final double rowHeight = defaultRowHeight,

  /// Rows a query fetches before it pauses, and per **Fetch more**; null
  /// fetches every row. A table tab can pick its own.
  final int? pageSize = defaultPageSize,

  /// Whether submitting a table's changes first shows their statements to
  /// confirm.
  final bool confirmSubmit = false,

  /// Whether a large folder of the tree groups tables whose names start
  /// alike (`tablePrefixes`).
  final bool groupTables = true,

  /// Whether the tab column titles each data source's run of tabs.
  final bool groupTabs = true,

  /// Whether the SQL editor wraps a line too long for it; otherwise it
  /// scrolls sideways.
  final bool softWrap = true,

  /// Whether the SQL editor shows the names of the columns values go into
  /// and of the parameters literals are passed for.
  final bool inlineHints = true,
}) {
  static const defaultFontSize = 13.0;
  static const defaultRowHeight = 28.0;
  static const defaultPageSize = 1000;

  /// The page sizes the settings and a table's toolbar offer; null fetches
  /// every row.
  static const pageSizes = <int?>[100, 500, 1000, 10000, 100000, null];

  /// How [pageSize] stores every row.
  static const _everyRow = 'all';

  /// The settings [stored] gives by [DbSetting.storageKey]; one it lacks,
  /// or holds as nothing it can be, has its default.
  factory read(String? Function(String key) stored) {
    String? of(DbSetting setting) => stored(setting.storageKey);
    return DbSettings(
      gridFont: ShellSettings.parseFamily(of(.gridFont)),
      editorFont: ShellSettings.parseFamily(of(.editorFont)),
      fontSize: ShellSettings.parseFontSize(of(.fontSize), defaultFontSize),
      rowHeight: double.tryParse(of(.rowHeight) ?? '') ?? defaultRowHeight,
      pageSize: switch (of(.pageSize)) {
        _everyRow => null,
        final rows => int.tryParse(rows ?? '') ?? defaultPageSize,
      },
      confirmSubmit: of(.confirmSubmit) == 'true',
      groupTables: of(.groupTables) != 'false',
      groupTabs: of(.groupTabs) != 'false',
      softWrap: of(.softWrap) != 'false',
      inlineHints: of(.inlineHints) != 'false',
    );
  }

  /// Every setting as it is stored, which [DbSettings.read] reads back.
  Map<DbSetting, String> toStored() => {
    for (final setting in DbSetting.values)
      setting: switch (setting) {
        .gridFont => gridFont ?? '',
        .editorFont => editorFont ?? '',
        .fontSize => '$fontSize',
        .rowHeight => '$rowHeight',
        .pageSize => '${pageSize ?? _everyRow}',
        .confirmSubmit => '$confirmSubmit',
        .groupTables => '$groupTables',
        .groupTabs => '$groupTabs',
        .softWrap => '$softWrap',
        .inlineHints => '$inlineHints',
      },
  };

  DbSettings copyWith({
    String? Function()? gridFont,
    String? Function()? editorFont,
    double? fontSize,
    double? rowHeight,
    int? Function()? pageSize,
    bool? confirmSubmit,
    bool? groupTables,
    bool? groupTabs,
    bool? softWrap,
    bool? inlineHints,
  }) => DbSettings(
    gridFont: gridFont == null ? this.gridFont : gridFont(),
    editorFont: editorFont == null ? this.editorFont : editorFont(),
    fontSize: fontSize ?? this.fontSize,
    rowHeight: rowHeight ?? this.rowHeight,
    pageSize: pageSize == null ? this.pageSize : pageSize(),
    confirmSubmit: confirmSubmit ?? this.confirmSubmit,
    groupTables: groupTables ?? this.groupTables,
    groupTabs: groupTabs ?? this.groupTabs,
    softWrap: softWrap ?? this.softWrap,
    inlineHints: inlineHints ?? this.inlineHints,
  );
}

/// Rosebase's settings as [DbSettings] stores them, which a settings file
/// carries (`docs/architecture/003-state.md#settings-files`).
enum DbSetting(@override final String storageKey) implements PortableSetting {
  gridFont('grid_font'),
  editorFont('editor_font'),
  fontSize('font_size'),
  rowHeight('row_height'),
  pageSize('page_size'),
  confirmSubmit('confirm_submit'),
  groupTables('group_tables'),
  groupTabs('group_tabs'),
  softWrap('soft_wrap'),
  inlineHints('inline_hints');

  @override
  bool get isJson => false;
}

/// [DbSettings] for a settings file.
final class const DbPortableSettings() implements PortableSettings {
  @override
  List<PortableSetting> get settings => DbSetting.values;

  @override
  Map<PortableSetting, String> normalize(
    String? Function(String key) stored,
    AppSpec spec,
  ) => DbSettings.read(stored).toStored();
}

final dbSettingsProvider = NotifierProvider<DbSettingsNotifier, DbSettings>(
  DbSettingsNotifier.new,
);

class DbSettingsNotifier() extends Notifier<DbSettings> {
  @override
  DbSettings build() {
    final db = ref.watch(appDatabaseProvider);
    ref.watch(settingsImportsProvider);
    return DbSettings.read(db.setting);
  }

  void update(DbSettings settings) {
    final db = ref.read(appDatabaseProvider);
    for (final MapEntry(:key, :value) in settings.toStored().entries) {
      db.setSetting(key.storageKey, value);
    }
    state = settings;
  }
}
