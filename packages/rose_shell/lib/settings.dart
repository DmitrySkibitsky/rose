import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/color_themes.dart';
import 'package:rose_ui/ui_scale.dart';

import 'app_spec.dart';
import 'keymap.dart';
import 'shell_database.dart';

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

/// The settings every app of the family has
/// (`docs/architecture/006-app-family.md#commands-settings-and-storage-across-packages`).
class ShellSettings {
  const ShellSettings({
    required this.keymap,
    this.language = AppLanguage.system,
    this.themeMode = ThemeMode.system,
    this.lightColorTheme = ColorTheme.everforestLight,
    this.darkColorTheme = ColorTheme.everforestDark,
    this.highContrast = true,
    this.interfaceFont,
    this.uiFontSize = defaultUiFontSize,
    this.uiScale = 1,
    this.tabPlacement = TabPlacement.right,
  });

  /// The size of the interface's body text; other text keeps its
  /// proportion to it.
  static const defaultUiFontSize = 14.0;

  /// The font sizes the settings accept, in logical pixels.
  static const minFontSize = 8;
  static const maxFontSize = 32;

  final AppLanguage language;
  final ThemeMode themeMode;

  /// The colour schemes of the light and the dark theme; each is one for
  /// its theme's brightness.
  final ColorTheme lightColorTheme;
  final ColorTheme darkColorTheme;

  /// Whether both schemes are shown with [Palette.contrasted].
  final bool highContrast;

  /// The interface's font family; null is the desktop's.
  final String? interfaceFont;

  /// Body text size of the interface.
  final double uiFontSize;

  /// Zoom of the whole interface, 1 = 100%.
  final double uiScale;

  final TabPlacement tabPlacement;

  final Keymap keymap;

  ShellSettings copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    ColorTheme? lightColorTheme,
    ColorTheme? darkColorTheme,
    bool? highContrast,
    String? Function()? interfaceFont,
    double? uiFontSize,
    double? uiScale,
    TabPlacement? tabPlacement,
    Keymap? keymap,
  }) => ShellSettings(
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    lightColorTheme: lightColorTheme ?? this.lightColorTheme,
    darkColorTheme: darkColorTheme ?? this.darkColorTheme,
    highContrast: highContrast ?? this.highContrast,
    interfaceFont: interfaceFont == null ? this.interfaceFont : interfaceFont(),
    uiFontSize: uiFontSize ?? this.uiFontSize,
    uiScale: uiScale ?? this.uiScale,
    tabPlacement: tabPlacement ?? this.tabPlacement,
    keymap: keymap ?? this.keymap,
  );

  /// A stored font size, moved into the range the settings accept.
  static double parseFontSize(String? stored, double fallback) =>
      (double.tryParse(stored ?? '') ?? fallback).clamp(
        minFontSize.toDouble(),
        maxFontSize.toDouble(),
      );

  /// A stored font family; the system's is stored as an empty string.
  static String? parseFamily(String? stored) =>
      stored == null || stored.isEmpty ? null : stored;
}

/// The shell's settings, saved in the app's database as they change.
final shellSettingsProvider =
    NotifierProvider<ShellSettingsNotifier, ShellSettings>(
      ShellSettingsNotifier.new,
    );

/// The shortcuts of the app's commands.
final keymapProvider = Provider<Keymap>(
  (ref) => ref.watch(shellSettingsProvider.select((s) => s.keymap)),
);

class ShellSettingsNotifier extends Notifier<ShellSettings> {
  @override
  ShellSettings build() {
    final db = ref.watch(shellDatabaseProvider);
    final commands = ref.watch(appSpecProvider).commands;
    return ShellSettings(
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
      interfaceFont: ShellSettings.parseFamily(db.setting('interface_font')),
      uiFontSize: ShellSettings.parseFontSize(
        db.setting('ui_font_size'),
        ShellSettings.defaultUiFontSize,
      ),
      uiScale: double.tryParse(db.setting('ui_scale') ?? '') ?? 1,
      tabPlacement:
          TabPlacement.values.asNameMap()[db.setting('tab_placement')] ??
          TabPlacement.right,
      keymap: Keymap.parse(commands, db.setting('keymap')),
    );
  }

  void update(ShellSettings settings) {
    ref.read(shellDatabaseProvider)
      ..setSetting('language', settings.language.name)
      ..setSetting('theme', settings.themeMode.name)
      ..setSetting('light_color_theme', settings.lightColorTheme.name)
      ..setSetting('dark_color_theme', settings.darkColorTheme.name)
      ..setSetting('high_contrast', '${settings.highContrast}')
      ..setSetting('interface_font', settings.interfaceFont ?? '')
      ..setSetting('ui_font_size', '${settings.uiFontSize}')
      ..setSetting('ui_scale', '${settings.uiScale}')
      ..setSetting('tab_placement', settings.tabPlacement.name)
      ..setSetting('keymap', settings.keymap.encode());
    state = settings;
  }

  /// Makes the whole interface larger (`+1`), smaller (`-1`) or resets it
  /// (`0`), a step of [UiScale.steps] at a time.
  void zoom(int direction) => update(
    state.copyWith(
      uiScale: direction == 0 ? 1 : UiScale.step(state.uiScale, direction),
    ),
  );
}
