import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/editor/sql_editor.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('the next session', () {
    /// Closes the app and starts it again on the same app database.
    Future<ProviderContainer> restart(
      WidgetTester tester, {
      String? database,
    }) async {
      await tester.pumpWidget(const SizedBox());
      return pumpApp(tester, database: database);
    }

    // The tree's list, not the search field's own scrollable.
    Finder tree() => find
        .descendant(
          of: find.descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byType(ListView),
          ),
          matching: find.byType(Scrollable),
        )
        .first;

    ScrollPosition treeScroll(WidgetTester tester) =>
        tester.state<ScrollableState>(tree()).position;

    testDesktop("a console keeps its text and selection", (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;');
      code(tester).selectRange(17, 18);
      // Closed before the text rested: it is saved on the way out.
      final container = await restart(tester, database: '/data/shop.sqlite');
      expect(
        container.read(workspaceProvider).tabs,
        hasLength(1),
        reason: 'the start-up argument shows the console left open on it',
      );
      expect(code(tester).text, 'SELECT 1;\nSELECT 2;');
      expect(code(tester).selectedRange, (start: 17, end: 18));
    });

    testDesktop('an emptied console stays empty', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, '');
      await tester.pump(const Duration(seconds: 1));
      await restart(tester);
      expect(code(tester).text, isEmpty);
    });

    testDesktop('a tab connects when it is first shown', (tester) async {
      var container = await pumpApp(tester);
      final hidden = container.read(workspaceProvider).active!;
      container
          .read(workspaceProvider.notifier)
          .openTable(container.read(profilesProvider).single, 'people');
      await tester.pumpAndSettle();

      container = await restart(tester);
      expect(container.read(queryTabProvider(hidden.id)).connected, isFalse);
      container.read(workspaceProvider.notifier).activate(hidden.id);
      await tester.pumpAndSettle();
      expect(container.read(queryTabProvider(hidden.id)).connected, isTrue);
    });

    testDesktop('a table tab keeps the WHERE and ORDER BY it applied', (
      tester,
    ) async {
      var container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(container.read(profilesProvider).single, 'people');
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.enterText(
        find.widgetWithText(TextField, 'ORDER BY'),
        'name DESC',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      // Typed and never applied: not kept.
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id >');
      await tester.pumpAndSettle();

      container = await restart(tester);
      expect(find.widgetWithText(TextField, 'id > 1'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'name DESC'), findsOneWidget);
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 ORDER BY name DESC\nLIMIT 1001',
      );
    });

    group('the tree', () {
      Future<void> openTables(WidgetTester tester) async {
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }

      setUp(() {
        fake.objects = [
          for (var i = 0; i < 80; i++)
            SchemaObject('t${'$i'.padLeft(2, '0')}', SchemaObjectKind.table),
        ];
      });

      testDesktop('keeps its open nodes and scroll', (tester) async {
        await pumpApp(tester);
        await openTables(tester);
        treeScroll(tester).jumpTo(600);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(find.text('t30')).dy;

        await restart(tester);
        expect(treeScroll(tester).pixels, 600);
        expect(tester.getTopLeft(find.text('t30')).dy, top);
      });

      testDesktop('scrolls to the same node when rows were added above', (
        tester,
      ) async {
        await pumpApp(tester);
        await openTables(tester);
        treeScroll(tester).jumpTo(600);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(find.text('t30')).dy;

        fake.objects = [
          const SchemaObject('a_new', SchemaObjectKind.table),
          ...fake.objects,
        ];
        await restart(tester);
        expect(tester.getTopLeft(find.text('t30')).dy, top);
      });

      testDesktop('forgets the nodes of a removed data source', (tester) async {
        final container = await pumpApp(tester);
        await openTables(tester);
        container
            .read(profilesProvider.notifier)
            .remove(container.read(profilesProvider).single.id);
        await tester.pumpAndSettle();
        await restart(tester, database: '/data/shop.sqlite');
        expect(find.text('t00'), findsNothing);
      });
    });
  });
}
