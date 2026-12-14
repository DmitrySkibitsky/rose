import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:sqlite3/sqlite3.dart';

enum _AppSetting(@override final String storageKey) implements PortableSetting {
  gridFont('grid_font');

  @override
  bool get isJson => false;
}

/// An app's settings, of which the system's font is stored as nothing.
final class const _AppSettings() implements PortableSettings {
  @override
  List<PortableSetting> get settings => _AppSetting.values;

  @override
  Map<PortableSetting, String> normalize(
    String? Function(String key) stored,
    AppSpec spec,
  ) => {_AppSetting.gridFont: stored('grid_font') ?? ''};
}

void main() {
  late ShellDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = ShellDatabase(sqlite3.openInMemory());
    c = ProviderContainer(
      overrides: [
        shellDatabaseProvider.overrideWithValue(db),
        appSpecProvider.overrideWithValue(
          const AppSpec(
            name: 'Test',
            commands: CommonCommand.values,
            settings: _AppSettings(),
          ),
        ),
        appVersionProvider.overrideWithValue(const AppVersion('0.6.0')),
      ],
    );
    addTearDown(c.dispose);
    addTearDown(db.close);
    c.listen(shellSettingsProvider, (_, _) {});
    c.listen(settingsTransferProvider, (_, _) {});
  });

  SettingsTransferNotifier transfer() =>
      c.read(settingsTransferProvider.notifier);

  void set(ShellSettings Function(ShellSettings s) change) => c
      .read(shellSettingsProvider.notifier)
      .update(change(c.read(shellSettingsProvider)));

  group('SettingsFile', () {
    const file = SettingsFile(
      app: 'Test',
      appVersion: '0.6.0',
      values: {
        'theme': 'dark',
        'keymap': {
          'save': ['control+keyS'],
        },
      },
    );

    test('reads what it writes', () {
      final read = SettingsFile.decode(file.encode(), app: 'Test');
      expect(read.appVersion, '0.6.0');
      expect(read.values, file.values);
      expect(jsonDecode(file.encode()), containsPair('format', 1));
    });

    test('refuses what is not a settings file of this app', () {
      for (final text in [
        'not json',
        '[]',
        '{"format": 1, "app": "Test"}',
        '{"format": "1", "app": "Test", "appVersion": "1", "settings": {}}',
      ]) {
        expect(
          () => SettingsFile.decode(text, app: 'Test'),
          throwsA(isA<NotSettingsFile>()),
          reason: text,
        );
      }
      expect(
        () => SettingsFile.decode(file.encode(), app: 'Other'),
        throwsA(isA<OtherAppsSettings>().having((e) => e.app, 'app', 'Test')),
      );
    });

    test('refuses a newer format, naming the version that wrote it', () {
      final newer = jsonEncode({
        'format': SettingsFile.format + 1,
        'app': 'Test',
        'appVersion': '2.0.0',
        'settings': <String, Object?>{},
      });
      expect(
        () => SettingsFile.decode(newer, app: 'Test'),
        throwsA(
          isA<NewerSettingsFile>().having(
            (e) => e.appVersion,
            'appVersion',
            '2.0.0',
          ),
        ),
      );
    });
  });

  test('a file carries the listed settings only, a JSON one as JSON', () {
    set(
      (s) => s.copyWith(
        themeMode: .dark,
        keymap: Keymap(CommonCommand.values, {
          CommonCommand.values.first: const [KeyCombo(.q, control: true)],
        }),
      ),
    );
    db
      ..setSetting('grid_font', 'Iosevka')
      ..setSetting('window_width', '1200')
      ..setSetting('pane.explorer', '300')
      ..setSetting('session', '{"tabs": []}');

    final values = transfer().export().values;
    expect(values['theme'], 'dark');
    expect(values['grid_font'], 'Iosevka');
    expect(values['keymap'], {
      CommonCommand.values.first.name: ['control+q'],
    });
    expect(values.keys, [
      for (final s in ShellSetting.values) s.storageKey,
      'grid_font',
    ]);
  });

  test(
    'an import tells what changes, takes the settings and can be undone',
    () {
      set((s) => s.copyWith(themeMode: .dark, uiScale: 1.25));
      db.setSetting('grid_font', 'Iosevka');
      final before = transfer().export();
      expect(c.read(settingsTransferProvider), isFalse);

      // Light theme, the scale left at its default, the grid font unchanged,
      // and a value of the wrong type.
      const file = SettingsFile(
        app: 'Test',
        appVersion: '0.5.0',
        values: {'theme': 'light', 'grid_font': 'Iosevka', 'language': 3},
      );
      expect(transfer().changesOf(file), [
        ShellSetting.theme,
        ShellSetting.uiScale,
      ]);

      transfer().import(file);
      expect(c.read(shellSettingsProvider).themeMode, ThemeMode.light);
      expect(c.read(shellSettingsProvider).uiScale, 1);
      // Stored as the app reads them: what is missing or wrong is the default.
      expect(db.setting('ui_scale'), '1.0');
      expect(db.setting('language'), 'system');
      expect(db.setting('grid_font'), 'Iosevka');
      expect(c.read(settingsTransferProvider), isTrue);
      expect(transfer().changesOf(file), isEmpty);

      transfer().restore();
      expect(c.read(shellSettingsProvider).themeMode, ThemeMode.dark);
      expect(c.read(shellSettingsProvider).uiScale, 1.25);
      expect(transfer().export().values, before.values);
      expect(c.read(settingsTransferProvider), isFalse);
    },
  );
}
