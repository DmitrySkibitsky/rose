import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import 'app_spec.dart';
import 'keymap.dart';
import 'settings_transfer.dart';
import 'shell_database.dart';

/// Where the workspace's tabs are.
enum TabPlacement() {
  /// A row of tabs over the open tab.
  top,

  /// A resizable column of tabs right of the open tab.
  right,
}

/// The language of the interface: the system's, or one the app is
/// translated into.
enum AppLanguage(
  /// Null follows the system's locale.
  final Locale? locale,

  /// The language's name in itself, the same in every interface language;
  /// null for [system].
  final String? nativeName,
) {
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
  korean(Locale('ko'), '한국어'),
}

/// The settings every app of the family has
/// (`docs/architecture/006-app-family.md#commands-settings-and-storage-across-packages`).
final class const ShellSettings({
  required final Keymap keymap,
  final AppLanguage language = .system,
  final ThemeMode themeMode = .system,

  /// The colour schemes of the light and the dark theme; each is one for
  /// its theme's brightness.
  final ColorTheme lightColorTheme = .everforestLight,
  final ColorTheme darkColorTheme = .everforestDark,

  /// Whether both schemes are shown with [Palette.contrasted].
  final bool highContrast = true,

  /// The interface's font family; null is the desktop's.
  final String? interfaceFont,

  /// Body text size of the interface.
  final double uiFontSize = defaultUiFontSize,

  /// Zoom of the whole interface, 1 = 100%.
  final double uiScale = 1,
  final TabPlacement tabPlacement = .right,

  /// Whether the app asks for new releases (`updatesProvider`).
  final bool checkForUpdates = true,

  /// The buttons the app's own title bar shows: under tiling window
  /// managers the window is neither minimized nor maximized.
  final Set<WindowButton> windowButtons = const {.minimize, .maximize, .close},
}) {
  /// The size of the interface's body text; other text keeps its
  /// proportion to it.
  static const defaultUiFontSize = 14.0;

  /// The font sizes the settings accept, in logical pixels.
  static const minFontSize = 8;
  static const maxFontSize = 32;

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
    bool? checkForUpdates,
    Set<WindowButton>? windowButtons,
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
    checkForUpdates: checkForUpdates ?? this.checkForUpdates,
    windowButtons: windowButtons ?? this.windowButtons,
    keymap: keymap ?? this.keymap,
  );

  /// The settings [stored] gives by [ShellSetting.storageKey]; one it
  /// lacks, or holds as nothing it can be, has its default.
  factory read(
    String? Function(String key) stored,
    List<CommandSpec> commands,
  ) {
    String? of(ShellSetting setting) => stored(setting.storageKey);
    return ShellSettings(
      language: AppLanguage.values.asNameMap()[of(.language)] ?? .system,
      themeMode: ThemeMode.values.asNameMap()[of(.theme)] ?? .system,
      lightColorTheme: ColorTheme.parse(of(.lightColorTheme), .light),
      darkColorTheme: ColorTheme.parse(of(.darkColorTheme), .dark),
      highContrast: of(.highContrast) != 'false',
      interfaceFont: parseFamily(of(.interfaceFont)),
      uiFontSize: parseFontSize(of(.uiFontSize), defaultUiFontSize),
      uiScale: double.tryParse(of(.uiScale) ?? '') ?? 1,
      tabPlacement:
          TabPlacement.values.asNameMap()[of(.tabPlacement)] ?? .right,
      checkForUpdates: of(.checkForUpdates) != 'false',
      windowButtons: parseWindowButtons(of(.windowButtons)),
      keymap: Keymap.parse(commands, of(.keymap)),
    );
  }

  /// Every setting as it is stored, which [ShellSettings.read] reads back.
  Map<ShellSetting, String> toStored() => {
    for (final setting in ShellSetting.values)
      setting: switch (setting) {
        .language => language.name,
        .theme => themeMode.name,
        .lightColorTheme => lightColorTheme.name,
        .darkColorTheme => darkColorTheme.name,
        .highContrast => '$highContrast',
        .interfaceFont => interfaceFont ?? '',
        .uiFontSize => '$uiFontSize',
        .uiScale => '$uiScale',
        .tabPlacement => tabPlacement.name,
        .checkForUpdates => '$checkForUpdates',
        .windowButtons => [
          for (final b in WindowButton.values)
            if (windowButtons.contains(b)) b.name,
        ].join(','),
        .keymap => keymap.encode(),
      },
  };

  /// A stored font size, moved into the range the settings accept.
  static double parseFontSize(String? stored, double fallback) =>
      (double.tryParse(stored ?? '') ?? fallback).clamp(
        minFontSize.toDouble(),
        maxFontSize.toDouble(),
      );

  /// Stored window buttons, the names of the shown ones separated by
  /// commas; nothing stored shows them all.
  static Set<WindowButton> parseWindowButtons(String? stored) {
    if (stored == null) return WindowButton.values.toSet();
    final byName = WindowButton.values.asNameMap();
    return {for (final name in stored.split(',')) ?byName[name.trim()]};
  }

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

class ShellSettingsNotifier() extends Notifier<ShellSettings> {
  @override
  ShellSettings build() {
    final db = ref.watch(shellDatabaseProvider);
    ref.watch(settingsImportsProvider);
    return ShellSettings.read(db.setting, ref.watch(appSpecProvider).commands);
  }

  void update(ShellSettings settings) {
    final db = ref.read(shellDatabaseProvider);
    for (final MapEntry(:key, :value) in settings.toStored().entries) {
      db.setSetting(key.storageKey, value);
    }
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
