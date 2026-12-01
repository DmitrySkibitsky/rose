import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/features/settings/settings_catalog.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/state/keymap.dart';

void main() {
  final english = settingEntries(englishStrings);
  final russian = lookupAppLocalizations(const Locale('ru'));
  SettingEntry entry(String title) =>
      english.singleWhere((e) => e.title == title);
  List<String> found(String query, [AppLocalizations? l]) => [
    for (final e in findSettings(query, l ?? englishStrings)) e.title,
  ];
  // The commands of the keymap share many words with the settings.
  List<String> foundSettings(String query, [AppLocalizations? l]) => [
    for (final e in findSettings(query, l ?? englishStrings))
      if (e.category != SettingsCategory.keymap) e.title,
  ];

  test('a search finds a setting by its title, ignoring case', () {
    expect(found('row HEIGHT'), ['Row height']);
  });

  test('a search finds a setting by its description', () {
    expect(found('pauses'), ['Page size']);
  });

  test('a search finds a setting by a value it offers', () {
    expect(found('dark'), ['Theme', 'Dark colour scheme']);
    expect(found('dracula'), ['Dark colour scheme']);
    expect(found('latte'), ['Light colour scheme']);
    expect(found('interface font size'), ['Interface font size']);
    expect(found('150%'), ['Interface scale']);
    expect(found('українська'), ['Language']);
  });

  test('a search finds a setting by a keyword it does not show', () {
    expect(entry('Interface scale').keywords, contains('zoom'));
    expect(found('zoom'), [
      'Interface scale',
      'Zoom in',
      'Zoom out',
      'Reset zoom',
    ]);
  });

  test('a search finds the settings of a category by its name', () {
    expect(found('data views'), [
      'Font',
      'Font size',
      'Row height',
      'Page size',
    ]);
  });

  test('a search for the console finds the SQL editor font', () {
    final console = findSettings(
      'console',
      englishStrings,
    ).where((e) => e.category != SettingsCategory.keymap);
    expect(console.map((e) => (e.category, e.title)), [
      (SettingsCategory.editor, 'Font'),
    ]);
  });

  test('every word of a search must match', () {
    expect(found('grid text'), ['Font', 'Font size']);
    expect(found('grid zoom'), isEmpty);
  });

  test('an empty search matches every setting', () {
    expect(found('  '), hasLength(english.length));
  });

  test('every category has settings', () {
    for (final category in SettingsCategory.values) {
      expect(english.where((e) => e.category == category), isNotEmpty);
    }
  });

  test('settings are listed in the interface language and found by its '
      'words and keywords', () {
    final shown = settingEntries(russian);
    expect(shown.map((e) => e.title), contains(russian.settingRowHeightTitle));
    expect(found(russian.settingRowHeightTitle.toUpperCase(), russian), [
      russian.settingRowHeightTitle,
    ]);
    final keyword = russian.settingInterfaceScaleKeywords.split(',').first;
    expect(foundSettings(keyword.trim(), russian), [
      russian.settingInterfaceScaleTitle,
    ]);
  });

  test('English words find settings in any interface language', () {
    expect(foundSettings('zoom', russian), [
      russian.settingInterfaceScaleTitle,
    ]);
    expect(found('row height', russian), [russian.settingRowHeightTitle]);
  });

  test('every language has the same settings in the same order', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final shown = settingEntries(lookupAppLocalizations(locale));
      expect(
        shown.map((e) => e.category),
        english.map((e) => e.category),
        reason: '$locale',
      );
      for (final e in shown) {
        expect(e.title, isNotEmpty, reason: '$locale');
        expect(e.keywords, isNotEmpty, reason: '$locale ${e.title}');
      }
    }
  });

  group('keymap', () {
    test('a command is found by its title, description and shortcut', () {
      expect(found('close tab'), ['Close tab', 'Reopen closed tab']);
      expect(found('pending changes'), ['Run', 'Revert changes']);
      expect(found('ctrl+alt+s'), ['Settings']);
      expect(found('hotkey zoom'), ['Zoom in', 'Zoom out', 'Reset zoom']);
    });

    test('a command is found by the shortcut the user gave it', () {
      final keymap = defaultKeymap.add(
        DbCommand.openHistory,
        const KeyCombo(ShortcutKey.k, control: true, shift: true),
      );
      expect(
        findSettings(
          'ctrl+shift+k',
          englishStrings,
          keymap,
        ).map((e) => e.title),
        ['Query history'],
      );
      expect(found('ctrl+shift+k'), isEmpty);
    });

    test('a shortcut finds the command bound to it', () {
      const ctrlW = KeyCombo(ShortcutKey.w, control: true);
      expect(
        findShortcut(ctrlW, englishStrings, defaultKeymap).map((e) => e.title),
        ['Close tab'],
      );
      final moved = defaultKeymap.add(DbCommand.newConsole, ctrlW);
      expect(findShortcut(ctrlW, englishStrings, moved).map((e) => e.title), [
        'New console',
      ]);
      expect(
        findShortcut(
          const KeyCombo(ShortcutKey.q, control: true),
          englishStrings,
          moved,
        ),
        isEmpty,
      );
    });

    test('every command has an entry', () {
      expect(english.map((e) => e.command).nonNulls, rosebaseCommands);
    });

    test('the interface scale names the zoom shortcuts the keymap has', () {
      String scale(Keymap keymap) => settingEntries(
        englishStrings,
        keymap,
      ).singleWhere((e) => e.title == 'Interface scale').description;
      expect(scale(defaultKeymap), contains('Ctrl+= and Ctrl+- zoom'));
      final zoomIn = defaultKeymap.bind(CommonCommand.zoomIn, const [
        KeyCombo(ShortcutKey.arrowUp, control: true),
      ]);
      expect(scale(zoomIn), contains('Ctrl+Up and Ctrl+- zoom'));
      expect(
        scale(defaultKeymap.bind(CommonCommand.zoomReset, const [])),
        'The size of the whole interface.',
      );
    });
  });
}
