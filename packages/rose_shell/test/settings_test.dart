import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/app_spec.dart';
import 'package:rose_shell/commands.dart';
import 'package:rose_shell/keymap.dart';
import 'package:rose_shell/settings.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:rose_ui/color_themes.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const spec = AppSpec(name: 'Test', commands: CommonCommand.values);
  const keymap = Keymap(CommonCommand.values);

  late ShellDatabase db;
  setUp(() => db = ShellDatabase(sqlite3.openInMemory()));
  tearDown(() => db.close());

  /// A fresh scope over [db], as at the app's start.
  ShellSettings start() {
    final c = ProviderContainer(
      overrides: [
        shellDatabaseProvider.overrideWithValue(db),
        appSpecProvider.overrideWithValue(spec),
      ],
    );
    addTearDown(c.dispose);
    return c.read(shellSettingsProvider);
  }

  void save(ShellSettings settings) {
    final c = ProviderContainer(
      overrides: [
        shellDatabaseProvider.overrideWithValue(db),
        appSpecProvider.overrideWithValue(spec),
      ],
    );
    addTearDown(c.dispose);
    c.read(shellSettingsProvider.notifier).update(settings);
  }

  test('settings start at their defaults and survive a restart', () {
    final first = start();
    expect(first.uiFontSize, 14);
    expect(first.themeMode, ThemeMode.system);
    expect(first.tabPlacement, TabPlacement.right);
    expect(first.language, AppLanguage.system);
    expect(first.highContrast, isTrue);
    expect(first.interfaceFont, isNull);
    save(
      const ShellSettings(
        keymap: keymap,
        language: AppLanguage.japanese,
        themeMode: ThemeMode.dark,
        lightColorTheme: ColorTheme.solarizedLight,
        darkColorTheme: ColorTheme.dracula,
        highContrast: false,
        interfaceFont: 'Inter',
        uiFontSize: 18,
        uiScale: 1.25,
        tabPlacement: TabPlacement.top,
      ),
    );
    final second = start();
    expect(
      (
        second.language,
        second.themeMode,
        second.lightColorTheme,
        second.darkColorTheme,
        second.highContrast,
        second.interfaceFont,
        second.uiFontSize,
        second.uiScale,
        second.tabPlacement,
      ),
      (
        AppLanguage.japanese,
        ThemeMode.dark,
        ColorTheme.solarizedLight,
        ColorTheme.dracula,
        false,
        'Inter',
        18.0,
        1.25,
        TabPlacement.top,
      ),
    );
  });

  test('an unknown stored language follows the system', () {
    db.setSetting('language', 'klingon');
    expect(start().language, AppLanguage.system);
  });

  test("the app's commands make the keymap, saved with the settings", () {
    const ctrlShiftK = KeyCombo(ShortcutKey.k, control: true, shift: true);
    final first = start();
    expect(first.keymap.commands, CommonCommand.values);
    save(
      first.copyWith(
        keymap: first.keymap.add(CommonCommand.openSettings, ctrlShiftK),
      ),
    );
    expect(start().keymap.commandOf(ctrlShiftK), CommonCommand.openSettings);
  });

  test('a stored font size outside the range is moved into it', () {
    db.setSetting('ui_font_size', '2');
    expect(start().uiFontSize, ShellSettings.minFontSize);
  });
}
