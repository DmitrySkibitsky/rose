import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/state/profiles.dart';
import 'package:wingbase/state/settings.dart';
import 'package:wingbase/storage/app_database.dart';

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
    expect(first.read(settingsProvider).themeMode, ThemeMode.system);
    first
        .read(settingsProvider.notifier)
        .update(
          const AppSettings(
            themeMode: ThemeMode.dark,
            fontSize: 15,
            rowHeight: 32,
          ),
        );

    final second = start().read(settingsProvider);
    expect(
      (second.themeMode, second.fontSize, second.rowHeight),
      (ThemeMode.dark, 15.0, 32.0),
    );
  });
}
