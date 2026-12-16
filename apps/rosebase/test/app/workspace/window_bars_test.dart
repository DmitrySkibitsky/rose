import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/global_search.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  Finder inStatusBar(Finder finder) =>
      find.descendant(of: find.byType(StatusBar), matching: finder);

  group('title bar', () {
    testDesktop('its field opens the global search', (tester) async {
      await pumpApp(tester);
      expect(
        find.descendant(
          of: find.byType(CommandField),
          matching: find.text('Ctrl+K'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(CommandField));
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsOneWidget);
    });

    testDesktop('Ctrl+K opens the global search', (tester) async {
      await pumpApp(tester);
      await pressCtrl(tester, LogicalKeyboardKey.keyK);
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsOneWidget);
    });

    testDesktop('Ctrl+K opens the global search from the tree too', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await pressCtrl(tester, LogicalKeyboardKey.keyK);
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsOneWidget);
    });

    testDesktop('its menus run commands, each with its icon and keys', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final before = container.read(workspaceProvider).tabs.length;
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      final item = find.ancestor(
        of: find.text('New console'),
        matching: find.byType(ChoiceRow),
      );
      expect(
        find.descendant(of: item, matching: find.text('Ctrl+T')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: item, matching: find.byIcon(Icons.terminal)),
        findsOneWidget,
      );
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs.length, before + 1);
    });

    testDesktop('a menu offers only what can run where the keyboard is', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      container.read(workspaceProvider.notifier).openSettings();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      ChoiceRow row(String label) => tester.widget<ChoiceRow>(
        find.ancestor(of: find.text(label), matching: find.byType(ChoiceRow)),
      );
      // No grid in the settings.
      expect(row('Add row').enabled, isFalse);
      expect(row('Copy cells').enabled, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      expect(row('New console').enabled, isTrue);
    });

    testDesktop('has no window buttons where the desktop draws them', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.byType(WindowButtons), findsNothing);
    });
  });

  group('status bar', () {
    testDesktop('names the active tab\'s data source and what its last '
        'query returned', (tester) async {
      await pumpApp(tester);
      expect(inStatusBar(find.text('shop.sqlite')), findsOneWidget);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])));
      fake.finish(rows: 2);
      await tester.pumpAndSettle();
      expect(inStatusBar(find.text('2 rows · 5 ms')), findsOneWidget);
    });

    testDesktop('says when the data source is read-only', (tester) async {
      final container = await pumpApp(tester);
      expect(inStatusBar(find.text('Read-only')), findsNothing);
      final profile = container.read(profilesProvider).single;
      container
          .read(profilesProvider.notifier)
          .setReadOnly(profile.id, readOnly: true);
      await tester.pumpAndSettle();
      expect(inStatusBar(find.text('Read-only')), findsOneWidget);
    });

    testDesktop('shows the keys of the global search', (tester) async {
      await pumpApp(tester);
      expect(inStatusBar(find.text('Ctrl+K')), findsOneWidget);
      expect(inStatusBar(find.text('Commands')), findsOneWidget);
    });
  });
}
