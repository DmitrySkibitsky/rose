import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/global_search.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  Future<void> shiftTwice(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(GlobalSearch),
        matching: find.byType(TextField),
      ),
      query,
    );
    await tester.pumpAndSettle();
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  Finder found(String label) => find.descendant(
    of: find.byType(GlobalSearch),
    matching: find.ancestor(
      of: find.text(label),
      matching: find.byType(ChoiceRow),
    ),
  );

  group('global search', () {
    testDesktop('Shift pressed twice opens it, Escape closes it', (
      tester,
    ) async {
      await pumpApp(tester);
      await shiftTwice(tester);
      expect(find.byType(GlobalSearch), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'global search');
      await key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(GlobalSearch), findsNothing);
    });

    testDesktop('a capital typed in the editor does not open it', (
      tester,
    ) async {
      await pumpApp(tester);
      for (final letter in [LogicalKeyboardKey.keyA, LogicalKeyboardKey.keyB]) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(letter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      }
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsNothing);
    });

    testDesktop('finds the tables read and opens one', (tester) async {
      final container = await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'peop');
      expect(found('people'), findsOneWidget);
      expect(found('top_people'), findsOneWidget);
      // The best match is highlighted first.
      await key(tester, LogicalKeyboardKey.enter);
      expect(find.byType(GlobalSearch), findsNothing);
      final active = container.read(workspaceProvider).active;
      expect(active, isA<TableTab>());
      expect((active! as TableTab).table, 'people');
    });

    testDesktop('Up and Down go round the list', (tester) async {
      await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'peop');
      String highlighted() => tester
          .widgetList<ChoiceRow>(find.byType(ChoiceRow))
          .singleWhere((r) => r.highlighted)
          .label;
      expect(highlighted(), 'people');
      await key(tester, LogicalKeyboardKey.arrowUp);
      expect(highlighted(), 'top_people');
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(highlighted(), 'people');
      await key(tester, LogicalKeyboardKey.arrowUp);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(highlighted(), 'people', reason: 'from the last to the first');
    });

    testDesktop('the list scrolls to the row Up goes round to', (tester) async {
      fake.objects = [
        for (var i = 0; i < 80; i++)
          SchemaObject('people_${'$i'.padLeft(2, '0')}', .table),
      ];
      await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'people');
      // The tables alone, all of them.
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.tab);
      final rows = find.descendant(
        of: find.byType(GlobalSearch),
        matching: find.byType(ChoiceRow),
      );
      Finder highlighted() =>
          find.byWidgetPredicate((w) => w is ChoiceRow && w.highlighted);
      final first = tester.widget<ChoiceRow>(highlighted()).label;
      expect(tester.widget<ChoiceRow>(rows.first).label, first);

      await key(tester, LogicalKeyboardKey.arrowUp);
      final list = tester.getRect(
        find.descendant(
          of: find.byType(GlobalSearch),
          matching: find.byType(ListView),
        ),
      );
      final row = tester.getRect(highlighted());
      expect(tester.widget<ChoiceRow>(highlighted()).label, isNot(first));
      expect(list.top, lessThanOrEqualTo(row.top));
      expect(list.bottom, greaterThanOrEqualTo(row.bottom));
      // The last row: nothing under it.
      expect(
        tester.widget<ChoiceRow>(rows.last).label,
        tester.widget<ChoiceRow>(highlighted()).label,
      );
    });

    testDesktop('a form found opens as a form, with its own icon', (
      tester,
    ) async {
      fake.objects = const [
        SchemaObject('people', .table),
        SchemaObject('People form', .form),
      ];
      final container = await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'people form');
      expect(
        find.descendant(
          of: found('People form'),
          matching: find.byIcon(Icons.dynamic_form_outlined),
        ),
        findsOneWidget,
      );
      await tester.tap(found('People form'));
      await tester.pumpAndSettle();
      final active = container.read(workspaceProvider).active;
      expect(active, isA<FormTab>());
      expect((active! as FormTab).form, 'People form');
    });

    testDesktop('a column found opens its table and goes to it', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      // The table's columns are read once its tab shows them.
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      container
          .read(workspaceProvider.notifier)
          .activate(container.read(workspaceProvider).tabs.first.id);
      await tester.pumpAndSettle();

      await shiftTwice(tester);
      await search(tester, 'name');
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.tab);
      expect(found('name'), findsOneWidget, reason: 'the Columns category');
      await key(tester, LogicalKeyboardKey.enter);
      expect(container.read(workspaceProvider).active, isA<TableTab>());
      final grid = tester.allRenderObjects.whereType<RenderDataGrid>().single;
      expect(grid.selection.value?.focus.column, 1);
    });

    testDesktop('finds open tabs and settings', (tester) async {
      final container = await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'Theme');
      expect(
        find.descendant(
          of: find.byType(GlobalSearch),
          matching: find.text('Theme'),
        ),
        findsWidgets,
      );
      await tester.tap(found('Theme').first);
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());
      expect(
        find.descendant(
          of: find.byType(SearchField),
          matching: find.text('Theme'),
        ),
        findsOneWidget,
      );

      await shiftTwice(tester);
      await search(tester, 'shop');
      await tester.tap(found('shop.sqlite').last);
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
    });

    testDesktop('says which data sources were not searched', (tester) async {
      db.saveProfile(
        const ConnectionProfile(
          id: ProfileId('pg:1'),
          name: 'prod',
          driver: .postgres,
          host: 'h',
          port: 5432,
          database: 'd',
          user: 'u',
        ),
      );
      await pumpApp(tester);
      await shiftTwice(tester);
      await search(tester, 'peop');
      expect(found('people'), findsOneWidget);
      final alert = tester.widget<Alert>(
        find.descendant(
          of: find.byType(GlobalSearch),
          matching: find.byType(Alert),
        ),
      );
      expect(alert.message, contains('prod'));
      expect(alert.message, isNot(contains('shop.sqlite')));
    });
  });
}
