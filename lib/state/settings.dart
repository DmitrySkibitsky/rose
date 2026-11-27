import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'profiles.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.fontSize = defaultFontSize,
    this.rowHeight = defaultRowHeight,
  });

  static const defaultFontSize = 13.0;
  static const defaultRowHeight = 28.0;

  final ThemeMode themeMode;

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize;
  final double rowHeight;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? fontSize,
    double? rowHeight,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    fontSize: fontSize ?? this.fontSize,
    rowHeight: rowHeight ?? this.rowHeight,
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
    );
  }

  void update(AppSettings settings) {
    ref.read(appDatabaseProvider)
      ..setSetting('theme', settings.themeMode.name)
      ..setSetting('font_size', '${settings.fontSize}')
      ..setSetting('row_height', '${settings.rowHeight}');
    state = settings;
  }
}
