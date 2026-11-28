import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/features/settings/settings_catalog.dart';

void main() {
  SettingEntry entry(String title) =>
      settingEntries.singleWhere((e) => e.title == title);
  List<String> found(String query) => [
    for (final e in settingEntries)
      if (e.matches(query)) e.title,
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
  });

  test('a search finds a setting by a keyword it does not show', () {
    expect(entry('Interface scale').keywords, contains('zoom'));
    expect(found('zoom'), ['Interface scale']);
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
    final console = [
      for (final e in settingEntries)
        if (e.matches('console')) e,
    ];
    expect(console.map((e) => (e.category, e.title)), [
      (SettingsCategory.editor, 'Font'),
    ]);
  });

  test('every word of a search must match', () {
    expect(found('grid text'), ['Font', 'Font size']);
    expect(found('grid zoom'), isEmpty);
  });

  test('an empty search matches every setting', () {
    expect(found('  '), hasLength(settingEntries.length));
  });

  test('every category has settings', () {
    for (final category in SettingsCategory.values) {
      expect(settingEntries.where((e) => e.category == category), isNotEmpty);
    }
  });
}
