import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/state/color_themes.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  test('settings start at their defaults and survive a restart', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = start();
    expect(first.read(settingsProvider).fontSize, 13);
    expect(first.read(settingsProvider).uiFontSize, 14);
    expect(first.read(settingsProvider).themeMode, ThemeMode.system);
    expect(first.read(settingsProvider).pageSize, 1000);
    expect(first.read(settingsProvider).tabPlacement, TabPlacement.right);
    first
        .read(settingsProvider.notifier)
        .update(
          const AppSettings(
            themeMode: ThemeMode.dark,
            fontSize: 15,
            uiFontSize: 18,
            rowHeight: 32,
            pageSize: 500,
          ),
        );

    final second = start().read(settingsProvider);
    expect(
      (second.themeMode, second.fontSize, second.rowHeight, second.pageSize),
      (ThemeMode.dark, 15.0, 32.0, 500),
    );
    expect(second.uiFontSize, 18);
  });

  test('the colour schemes of both themes survive a restart', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = start().read(settingsProvider);
    expect(
      (first.lightColorTheme, first.darkColorTheme),
      (ColorTheme.everforestLight, ColorTheme.everforestDark),
    );
    start()
        .read(settingsProvider.notifier)
        .update(
          const AppSettings(
            lightColorTheme: ColorTheme.solarizedLight,
            darkColorTheme: ColorTheme.dracula,
          ),
        );
    final second = start().read(settingsProvider);
    expect(
      (second.lightColorTheme, second.darkColorTheme),
      (ColorTheme.solarizedLight, ColorTheme.dracula),
    );
  });

  test('the language follows the system by default and survives a '
      'restart', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    expect(start().read(settingsProvider).language, AppLanguage.system);
    start()
        .read(settingsProvider.notifier)
        .update(const AppSettings(language: AppLanguage.japanese));
    expect(start().read(settingsProvider).language, AppLanguage.japanese);
    db.setSetting('language', 'klingon');
    expect(start().read(settingsProvider).language, AppLanguage.system);
  });

  test('every language but the system\'s has a translation', () {
    final supported = AppLocalizations.supportedLocales;
    for (final language in AppLanguage.values) {
      if (language.locale case final locale?) {
        expect(supported, contains(locale), reason: language.name);
      }
    }
    expect(
      supported.length,
      AppLanguage.values.length - 1,
      reason: 'every translation is offered',
    );
  });

  test('the high-contrast mode is off by default and survives a '
      'restart', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    expect(start().read(settingsProvider).highContrast, isFalse);
    start()
        .read(settingsProvider.notifier)
        .update(const AppSettings(highContrast: true));
    expect(start().read(settingsProvider).highContrast, isTrue);
  });

  test('the font families survive a restart; the system\'s is null', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = start().read(settingsProvider);
    expect(
      (first.interfaceFont, first.gridFont, first.editorFont),
      (null, null, null),
    );
    start()
        .read(settingsProvider.notifier)
        .update(
          const AppSettings(gridFont: 'Iosevka', editorFont: 'Fira Code'),
        );
    final second = start().read(settingsProvider);
    expect(
      (second.interfaceFont, second.gridFont, second.editorFont),
      (null, 'Iosevka', 'Fira Code'),
    );
    expect(
      second.copyWith(gridFont: () => null).gridFont,
      isNull,
      reason: 'a copy can go back to the system font',
    );
  });

  test('a stored font size outside the range is moved into it', () {
    final db = AppDatabase.inMemory()
      ..setSetting('font_size', '50')
      ..setSetting('ui_font_size', '2');
    addTearDown(db.close);
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(c.dispose);
    expect(c.read(settingsProvider).fontSize, AppSettings.maxFontSize);
    expect(c.read(settingsProvider).uiFontSize, AppSettings.minFontSize);
  });

  test('a page size of every row survives a restart', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    start()
        .read(settingsProvider.notifier)
        .update(const AppSettings(pageSize: null));
    expect(start().read(settingsProvider).pageSize, isNull);
  });
}
