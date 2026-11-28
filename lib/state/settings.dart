import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'color_themes.dart';
import 'profiles.dart';

/// Where the workspace's tabs are.
enum TabPlacement {
  /// A row of tabs over the open tab.
  top('Top'),

  /// A resizable column of tabs right of the open tab.
  right('Right');

  const TabPlacement(this.label);

  final String label;
}

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.lightColorTheme = ColorTheme.wingbaseLight,
    this.darkColorTheme = ColorTheme.wingbaseDark,
    this.fontSize = defaultFontSize,
    this.rowHeight = defaultRowHeight,
    this.uiScale = 1,
    this.tabPlacement = TabPlacement.top,
    this.pageSize = defaultPageSize,
  });

  static const defaultFontSize = 13.0;
  static const defaultRowHeight = 28.0;
  static const defaultPageSize = 1000;

  /// The page sizes the settings and a table's toolbar offer; null fetches
  /// every row.
  static const pageSizes = <int?>[100, 500, 1000, 10000, 100000, null];

  final ThemeMode themeMode;

  /// The colour schemes of the light and the dark theme; each is one for
  /// its theme's brightness.
  final ColorTheme lightColorTheme;
  final ColorTheme darkColorTheme;

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize;
  final double rowHeight;

  /// Zoom of the whole interface, 1 = 100%.
  final double uiScale;

  final TabPlacement tabPlacement;

  /// Rows a query fetches before it pauses, and per **Fetch more**; null
  /// fetches every row. A table tab can pick its own.
  final int? pageSize;

  AppSettings copyWith({
    ThemeMode? themeMode,
    ColorTheme? lightColorTheme,
    ColorTheme? darkColorTheme,
    double? fontSize,
    double? rowHeight,
    double? uiScale,
    TabPlacement? tabPlacement,
    int? Function()? pageSize,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    lightColorTheme: lightColorTheme ?? this.lightColorTheme,
    darkColorTheme: darkColorTheme ?? this.darkColorTheme,
    fontSize: fontSize ?? this.fontSize,
    rowHeight: rowHeight ?? this.rowHeight,
    uiScale: uiScale ?? this.uiScale,
    tabPlacement: tabPlacement ?? this.tabPlacement,
    pageSize: pageSize == null ? this.pageSize : pageSize(),
  );
}

/// User settings, saved in the app database as they change.
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final db = ref.watch(appDatabaseProvider);
    return AppSettings(
      themeMode:
          ThemeMode.values.asNameMap()[db.setting('theme')] ?? ThemeMode.system,
      lightColorTheme: ColorTheme.parse(
        db.setting('light_color_theme'),
        Brightness.light,
      ),
      darkColorTheme: ColorTheme.parse(
        db.setting('dark_color_theme'),
        Brightness.dark,
      ),
      fontSize:
          double.tryParse(db.setting('font_size') ?? '') ??
          AppSettings.defaultFontSize,
      rowHeight:
          double.tryParse(db.setting('row_height') ?? '') ??
          AppSettings.defaultRowHeight,
      uiScale: double.tryParse(db.setting('ui_scale') ?? '') ?? 1,
      tabPlacement:
          TabPlacement.values.asNameMap()[db.setting('tab_placement')] ??
          TabPlacement.top,
      pageSize: switch (db.setting('page_size')) {
        _everyRow => null,
        final rows => int.tryParse(rows ?? '') ?? AppSettings.defaultPageSize,
      },
    );
  }

  /// How the setting stores a page size of every row.
  static const _everyRow = 'all';

  void update(AppSettings settings) {
    ref.read(appDatabaseProvider)
      ..setSetting('theme', settings.themeMode.name)
      ..setSetting('light_color_theme', settings.lightColorTheme.name)
      ..setSetting('dark_color_theme', settings.darkColorTheme.name)
      ..setSetting('font_size', '${settings.fontSize}')
      ..setSetting('row_height', '${settings.rowHeight}')
      ..setSetting('ui_scale', '${settings.uiScale}')
      ..setSetting('tab_placement', settings.tabPlacement.name)
      ..setSetting('page_size', '${settings.pageSize ?? _everyRow}');
    state = settings;
  }
}
