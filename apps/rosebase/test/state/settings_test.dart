import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  /// A fresh scope over [db], as at the app's start.
  ProviderContainer start() {
    final c = ProviderContainer(overrides: [...appOverrides(db)]);
    addTearDown(c.dispose);
    return c;
  }

  test('settings start at their defaults and survive a restart', () {
    final first = start().read(dbSettingsProvider);
    expect(
      (first.fontSize, first.rowHeight, first.pageSize),
      (13.0, 28.0, 1000),
    );
    expect((first.gridFont, first.editorFont), (null, null));
    start()
        .read(dbSettingsProvider.notifier)
        .update(
          const DbSettings(
            fontSize: 15,
            rowHeight: 32,
            pageSize: 500,
            gridFont: 'Iosevka',
            editorFont: 'Fira Code',
          ),
        );

    final second = start().read(dbSettingsProvider);
    expect(
      (
        second.fontSize,
        second.rowHeight,
        second.pageSize,
        second.gridFont,
        second.editorFont,
      ),
      (15.0, 32.0, 500, 'Iosevka', 'Fira Code'),
    );
    expect(
      second.copyWith(gridFont: () => null).gridFont,
      isNull,
      reason: 'a copy can go back to the system font',
    );
  });

  test("rosebase's settings and the shell's share the database", () {
    start()
        .read(shellSettingsProvider.notifier)
        .update(start().read(shellSettingsProvider).copyWith(uiFontSize: 18));
    start()
        .read(dbSettingsProvider.notifier)
        .update(const DbSettings(fontSize: 15));
    expect(start().read(shellSettingsProvider).uiFontSize, 18);
    expect(start().read(dbSettingsProvider).fontSize, 15);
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

  test('a stored font size outside the range is moved into it', () {
    db.setSetting('font_size', '50');
    expect(
      start().read(dbSettingsProvider).fontSize,
      ShellSettings.maxFontSize,
    );
  });

  test('a page size of every row survives a restart', () {
    start()
        .read(dbSettingsProvider.notifier)
        .update(const DbSettings(pageSize: null));
    expect(start().read(dbSettingsProvider).pageSize, isNull);
  });
}
