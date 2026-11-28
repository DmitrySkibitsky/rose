import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'profiles.dart';

/// Where the workspace's tabs are.
enum TabPlacement {
  /// A row of tabs over the open tab.
  top,

  /// A resizable column of tabs right of the open tab.
  right,
}

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.fontSize = defaultFontSize,
    this.rowHeight = defaultRowHeight,
    this.uiScale = 1,
    this.tabPlacement = TabPlacement.top,
  });

  static const defaultFontSize = 13.0;
  static const defaultRowHeight = 28.0;

  final ThemeMode themeMode;

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize;
  final double rowHeight;

  /// Zoom of the whole interface, 1 = 100%.
  final double uiScale;

  final TabPlacement tabPlacement;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? fontSize,
    double? rowHeight,
    double? uiScale,
    TabPlacement? tabPlacement,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    fontSize: fontSize ?? this.fontSize,
    rowHeight: rowHeight ?? this.rowHeight,
    uiScale: uiScale ?? this.uiScale,
    tabPlacement: tabPlacement ?? this.tabPlacement,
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
    );
  }

  void update(AppSettings settings) {
    ref.read(appDatabaseProvider)
      ..setSetting('theme', settings.themeMode.name)
      ..setSetting('font_size', '${settings.fontSize}')
      ..setSetting('row_height', '${settings.rowHeight}')
      ..setSetting('ui_scale', '${settings.uiScale}')
      ..setSetting('tab_placement', settings.tabPlacement.name);
    state = settings;
  }
}
