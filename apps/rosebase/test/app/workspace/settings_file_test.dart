import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('rosebase_settings_'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// The settings page, searched for the settings file; files the app
  /// saves go into [dir], and it opens [open].
  Future<ProviderContainer> openSettingsFile(
    WidgetTester tester, {
    String? open,
  }) async {
    final container = await pumpApp(
      tester,
      overrides: [
        saveFileChooserProvider.overrideWithValue(
          ({
            required suggestedName,
            required label,
            required extension,
          }) async => '${dir.path}/$suggestedName',
        ),
        openFileChooserProvider.overrideWithValue(
          ({
            required label,
            required extensions,
            required allFilesLabel,
          }) async => open,
        ),
      ],
    );
    container.read(workspaceProvider.notifier).openSettings();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.ancestor(
        of: find.text('Search settings'),
        matching: find.byType(TextField),
      ),
      'settings file',
    );
    await tester.pumpAndSettle();
    return container;
  }

  testDesktop('export writes the settings, and nothing of the data sources', (
    tester,
  ) async {
    final container = await openSettingsFile(tester);
    container
        .read(shellSettingsProvider.notifier)
        .update(
          container.read(shellSettingsProvider).copyWith(themeMode: .dark),
        );
    container
        .read(dbSettingsProvider.notifier)
        .update(container.read(dbSettingsProvider).copyWith(rowHeight: 32));

    await tester.tap(find.text('Export…'));
    await realIo(tester);
    await tester.pumpAndSettle();

    final text = File('${dir.path}/rosebase-settings.json').readAsStringSync();
    final json = jsonDecode(text) as Map<String, Object?>;
    expect(json['app'], 'Rosebase');
    expect(json['format'], 1);
    expect(json['settings'], containsPair('theme', 'dark'));
    expect(json['settings'], containsPair('row_height', '32.0'));
    expect(
      json['settings'],
      containsPair('keymap', isA<Map<String, Object?>>()),
    );
    // The data source pumpApp opens, and the open tab.
    expect(text, isNot(contains('shop')));
    expect(find.textContaining('Settings saved to'), findsOneWidget);
  });

  testDesktop('import lists what changes, takes it, and can be undone', (
    tester,
  ) async {
    final file = File('${dir.path}/other.json');
    final container = await openSettingsFile(tester, open: file.path);
    // The settings of another computer: these two differ.
    final exported = container.read(settingsTransferProvider.notifier).export();
    file.writeAsStringSync(
      SettingsFile(
        app: exported.app,
        appVersion: '0.5.0-alpha.1',
        values: {...exported.values, 'theme': 'dark', 'row_height': '36.0'},
      ).encode(),
    );

    await tester.tap(find.text('Import…'));
    await realIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Import settings?'), findsOneWidget);
    expect(find.text('•  Theme'), findsOneWidget);
    expect(find.text('•  Row height'), findsOneWidget);
    expect(find.textContaining('•  '), findsNWidgets(2));

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).themeMode, ThemeMode.dark);
    expect(container.read(dbSettingsProvider).rowHeight, 36);
    expect(find.text('Settings imported.'), findsOneWidget);

    await tester.tap(find.text('Undo the import'));
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).themeMode, ThemeMode.system);
    expect(
      container.read(dbSettingsProvider).rowHeight,
      DbSettings.defaultRowHeight,
    );
    expect(find.text('Undo the import'), findsNothing);
  });

  testDesktop('a file of another app or a newer version is refused', (
    tester,
  ) async {
    final file = File('${dir.path}/settings.json');
    await openSettingsFile(tester, open: file.path);
    Future<void> import(Map<String, Object?> json) async {
      file.writeAsStringSync(jsonEncode(json));
      await tester.tap(find.text('Import…'));
      await realIo(tester);
      await tester.pumpAndSettle();
    }

    await import({
      'format': 1,
      'app': 'Rosegit',
      'appVersion': '0.1.0',
      'settings': <String, Object?>{},
    });
    expect(
      find.text('Cannot read ${file.path}: it holds the settings of Rosegit'),
      findsOneWidget,
    );
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .clearSnackBars();
    await import({
      'format': 2,
      'app': 'Rosebase',
      'appVersion': '0.9.0',
      'settings': <String, Object?>{},
    });
    expect(
      find.textContaining('saved by Rosebase 0.9.0, which is newer'),
      findsOneWidget,
    );
    expect(find.text('Import settings?'), findsNothing);
  });
}
