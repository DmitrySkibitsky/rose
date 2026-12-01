import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/color_themes.dart';

import 'keymap.dart';
import 'profiles.dart';

/// Where the workspace's tabs are.
enum TabPlacement {
  /// A row of tabs over the open tab.
  top,

  /// A resizable column of tabs right of the open tab.
  right,
}

/// The language of the interface: the system's, or one the app is
/// translated into.
enum AppLanguage {
  system(null, null),
  english(Locale('en'), 'English'),
  german(Locale('de'), 'Deutsch'),
  spanish(Locale('es'), 'Español'),
  french(Locale('fr'), 'Français'),
  italian(Locale('it'), 'Italiano'),
  portuguese(Locale('pt'), 'Português'),
  polish(Locale('pl'), 'Polski'),
  turkish(Locale('tr'), 'Türkçe'),
  russian(Locale('ru'), 'Русский'),
  ukrainian(Locale('uk'), 'Українська'),
  chinese(Locale('zh'), '简体中文'),
  japanese(Locale('ja'), '日本語'),
  korean(Locale('ko'), '한국어');

  const AppLanguage(this.locale, this.nativeName);

  /// Null follows the system's locale.
  final Locale? locale;

  /// The language's name in itself, the same in every interface language;
  /// null for [system].
  final String? nativeName;
}

class AppSettings {
  const AppSettings({
    this.language = AppLanguage.system,
    this.themeMode = ThemeMode.system,
    this.lightColorTheme = ColorTheme.everforestLight,
    this.darkColorTheme = ColorTheme.everforestDark,
    this.highContrast = true,
    this.interfaceFont,
    this.gridFont,
    this.editorFont,
    this.fontSize = defaultFontSize,
    this.uiFontSize = defaultUiFontSize,
    this.rowHeight = defaultRowHeight,
    this.uiScale = 1,
    this.tabPlacement = TabPlacement.right,
    this.pageSize = defaultPageSize,
    this.keymap = defaultKeymap,
  });

  static const defaultFontSize = 13.0;

  /// The size of the interface's body text; other text keeps its
  /// proportion to it.
  static const defaultUiFontSize = 14.0;

  /// The font sizes the settings accept, in logical pixels.
  static const minFontSize = 8;
  static const maxFontSize = 32;
  static const defaultRowHeight = 28.0;
  static const defaultPageSize = 1000;

  /// The page sizes the settings and a table's toolbar offer; null fetches
  /// every row.
  static const pageSizes = <int?>[100, 500, 1000, 10000, 100000, null];

  final AppLanguage language;
  final ThemeMode themeMode;

  /// The colour schemes of the light and the dark theme; each is one for
  /// its theme's brightness.
  final ColorTheme lightColorTheme;
  final ColorTheme darkColorTheme;

  /// Whether both schemes are shown with [Palette.contrasted].
  final bool highContrast;

  /// Font families of the interface, the data grid and the SQL editor;
  /// null is the system's (the desktop's interface font for the first two,
  /// its monospace font for the editor).
  final String? interfaceFont;
  final String? gridFont;
  final String? editorFont;

  /// Grid text size; the SQL editor uses one point more.
  final double fontSize;

  /// Body text size of the rest of the interface.
  final double uiFontSize;
  final double rowHeight;

  /// Zoom of the whole interface, 1 = 100%.
  final double uiScale;

  final TabPlacement tabPlacement;

  /// Rows a query fetches before it pauses, and per **Fetch more**; null
  /// fetches every row. A table tab can pick its own.
  final int? pageSize;

  final Keymap keymap;

  AppSettings copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    ColorTheme? lightColorTheme,
    ColorTheme? darkColorTheme,
    bool? highContrast,
    String? Function()? interfaceFont,
    String? Function()? gridFont,
    String? Function()? editorFont,
    double? fontSize,
    double? uiFontSize,
    double? rowHeight,
    double? uiScale,
    TabPlacement? tabPlacement,
    int? Function()? pageSize,
    Keymap? keymap,
  }) => AppSettings(
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    lightColorTheme: lightColorTheme ?? this.lightColorTheme,
    darkColorTheme: darkColorTheme ?? this.darkColorTheme,
    highContrast: highContrast ?? this.highContrast,
    interfaceFont: interfaceFont == null ? this.interfaceFont : interfaceFont(),
    gridFont: gridFont == null ? this.gridFont : gridFont(),
    editorFont: editorFont == null ? this.editorFont : editorFont(),
    fontSize: fontSize ?? this.fontSize,
    uiFontSize: uiFontSize ?? this.uiFontSize,
    rowHeight: rowHeight ?? this.rowHeight,
    uiScale: uiScale ?? this.uiScale,
    tabPlacement: tabPlacement ?? this.tabPlacement,
    pageSize: pageSize == null ? this.pageSize : pageSize(),
    keymap: keymap ?? this.keymap,
  );
}

/// User settings, saved in the app database as they change.
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// The shortcuts of the commands.
final keymapProvider = Provider<Keymap>(
  (ref) => ref.watch(settingsProvider.select((s) => s.keymap)),
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final db = ref.watch(appDatabaseProvider);
    return AppSettings(
      language:
          AppLanguage.values.asNameMap()[db.setting('language')] ??
          AppLanguage.system,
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
      highContrast: db.setting('high_contrast') != 'false',
      interfaceFont: _family(db.setting('interface_font')),
      gridFont: _family(db.setting('grid_font')),
      editorFont: _family(db.setting('editor_font')),
      fontSize: _fontSize(db.setting('font_size'), AppSettings.defaultFontSize),
      uiFontSize: _fontSize(
        db.setting('ui_font_size'),
        AppSettings.defaultUiFontSize,
      ),
      rowHeight:
          double.tryParse(db.setting('row_height') ?? '') ??
          AppSettings.defaultRowHeight,
      uiScale: double.tryParse(db.setting('ui_scale') ?? '') ?? 1,
      tabPlacement:
          TabPlacement.values.asNameMap()[db.setting('tab_placement')] ??
          const AppSettings().tabPlacement,
      pageSize: switch (db.setting('page_size')) {
        _everyRow => null,
        final rows => int.tryParse(rows ?? '') ?? AppSettings.defaultPageSize,
      },
      keymap: Keymap.parse(rosebaseCommands, db.setting('keymap')),
    );
  }

  /// A stored font size, moved into the range the settings accept.
  static double _fontSize(String? stored, double fallback) =>
      (double.tryParse(stored ?? '') ?? fallback).clamp(
        AppSettings.minFontSize.toDouble(),
        AppSettings.maxFontSize.toDouble(),
      );

  /// A stored font family; the system's is stored as an empty string.
  static String? _family(String? stored) =>
      stored == null || stored.isEmpty ? null : stored;

  /// How the setting stores a page size of every row.
  static const _everyRow = 'all';

  void update(AppSettings settings) {
    ref.read(appDatabaseProvider)
      ..setSetting('language', settings.language.name)
      ..setSetting('theme', settings.themeMode.name)
      ..setSetting('light_color_theme', settings.lightColorTheme.name)
      ..setSetting('dark_color_theme', settings.darkColorTheme.name)
      ..setSetting('high_contrast', '${settings.highContrast}')
      ..setSetting('interface_font', settings.interfaceFont ?? '')
      ..setSetting('grid_font', settings.gridFont ?? '')
      ..setSetting('editor_font', settings.editorFont ?? '')
      ..setSetting('font_size', '${settings.fontSize}')
      ..setSetting('ui_font_size', '${settings.uiFontSize}')
      ..setSetting('row_height', '${settings.rowHeight}')
      ..setSetting('ui_scale', '${settings.uiScale}')
      ..setSetting('tab_placement', settings.tabPlacement.name)
      ..setSetting('page_size', '${settings.pageSize ?? _everyRow}')
      ..setSetting('keymap', settings.keymap.encode());
    state = settings;
  }
}
