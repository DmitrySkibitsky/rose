import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

/// Several nodes of the database tree selected with Ctrl+click, and what
/// their context menu does to all of them.
void main() {
  setUpWorkspace();

  const server = ConnectionProfile(
    id: ProfileId('mariadb:1'),
    name: 'server',
    driver: .mariadb,
    host: 'db.local',
    port: 3306,
    user: 'reader',
  );

  Finder inTree(String label) => find.descendant(
    of: find.byType(ExplorerPanel),
    matching: find.text(label),
  );

  Future<void> ctrlClick(WidgetTester tester, String label) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(inTree(label));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  /// A click, then Ctrl+clicks.
  Future<void> select(WidgetTester tester, List<String> labels) async {
    await tester.tap(inTree(labels.first));
    await tester.pumpAndSettle();
    for (final label in labels.skip(1)) {
      await ctrlClick(tester, label);
    }
  }

  /// Opens the menu on [label]; returns its items.
  Future<List<String>> menu(WidgetTester tester, String label) async {
    await tester.tap(inTree(label), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    return [
      for (final row in tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)))
        row.label,
    ];
  }

  Future<void> pick(WidgetTester tester, String item) async {
    await tester.tap(find.widgetWithText(ChoiceRow, item));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(FilledButton, label));
    await tester.pumpAndSettle();
  }

  /// The server's databases and the tables of `crm`.
  Future<ProviderContainer> pumpServer(WidgetTester tester) async {
    fake
      ..changesOneRow = ((_) => true)
      ..schemas = const ['crm', 'logs', 'shop']
      ..objects = const [
        SchemaObject('orders', .table, schema: 'crm'),
        SchemaObject('people', .table, schema: 'crm'),
        SchemaObject('recent', .view, schema: 'crm'),
      ];
    db.saveProfile(server);
    final container = await pumpApp(tester, database: null);
    await tester.tap(treeExpanders().first);
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> openCrm(WidgetTester tester) async {
    // The database, then its tables and its views.
    await tester.tap(treeExpanders().first);
    await tester.pumpAndSettle();
    await tester.tap(treeExpanders().at(1));
    await tester.pumpAndSettle();
    await tester.tap(treeExpanders().first);
    await tester.pumpAndSettle();
  }

  testDesktop('several databases are dropped after one question', (
    tester,
  ) async {
    await pumpServer(tester);
    await select(tester, ['crm', 'logs', 'shop']);
    await ctrlClick(tester, 'logs');
    expect(await menu(tester, 'crm'), ['Refresh', 'Copy Name', 'Drop…']);
    await pick(tester, 'Drop…');
    expect(find.text('Drop the selected databases (2)?'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SelectableText &&
            w.textSpan?.toPlainText() ==
                'DROP DATABASE `crm`;\nDROP DATABASE `shop`;',
      ),
      findsOneWidget,
    );
    fake.schemas = const ['logs'];
    await confirm(tester, 'Drop');
    expect(fake.executed, ['DROP DATABASE `crm`', 'DROP DATABASE `shop`']);
    expect(inTree('crm'), findsNothing);
    expect(inTree('logs'), findsOneWidget);
    expect(find.byType(ConfirmDialog), findsNothing);
  });

  testDesktop('what failed stays in the dialog to try again', (tester) async {
    await pumpServer(tester);
    fake.failsAt = (sql) => sql.contains('logs');
    await select(tester, ['crm', 'logs']);
    await menu(tester, 'logs');
    await pick(tester, 'Drop…');
    await confirm(tester, 'Drop');
    expect(find.text('Drop database logs?'), findsOneWidget);
    expect(find.textContaining('Done: 1 of 2'), findsOneWidget);
    expect(find.text('failed: DROP DATABASE `logs`'), findsOneWidget);

    fake
      ..failsAt = null
      ..executed.clear();
    await confirm(tester, 'Drop');
    expect(fake.executed, ['DROP DATABASE `logs`']);
    expect(find.byType(ConfirmDialog), findsNothing);
  });

  testDesktop('tables and views share the actions that fit them all', (
    tester,
  ) async {
    final container = await pumpServer(tester);
    await openCrm(tester);
    await select(tester, ['orders', 'people']);
    expect(await menu(tester, 'orders'), [
      'Open data',
      'Copy',
      'Refresh',
      'Truncate…',
      'Drop…',
    ]);
    await pick(tester, 'Truncate…');
    expect(
      find.text('Delete all rows of the selected tables (2)?'),
      findsOneWidget,
    );
    await confirm(tester, 'Truncate');
    expect(fake.executed, [
      'TRUNCATE TABLE `crm`.`orders`',
      'TRUNCATE TABLE `crm`.`people`',
    ]);

    await ctrlClick(tester, 'recent');
    expect(await menu(tester, 'recent'), isNot(contains('Truncate…')));
    await pick(tester, 'Drop…');
    expect(
      find.text('Drop the selected tables and views (3)?'),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(fake.executed, hasLength(2), reason: 'Enter is on Cancel');

    await menu(tester, 'recent');
    await pick(tester, 'Open data');
    expect(
      [
        for (final tab
            in container.read(workspaceProvider).tabs.whereType<TableTab>())
          tab.table,
      ],
      ['orders', 'people', 'recent'],
    );
  });

  testDesktop('a node of another sort, and a click, start a new selection', (
    tester,
  ) async {
    await pumpServer(tester);
    await openCrm(tester);
    await select(tester, ['orders', 'people']);
    await ctrlClick(tester, 'logs');
    await menu(tester, 'logs');
    await pick(tester, 'Drop…');
    expect(find.text('Drop database logs?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await select(tester, ['orders', 'people']);
    // Not among the selected ones.
    await menu(tester, 'recent');
    await pick(tester, 'Drop…');
    expect(find.text('Drop view recent?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await menu(tester, 'orders');
    await pick(tester, 'Drop…');
    expect(find.text('Drop table orders?'), findsOneWidget);
  });

  testDesktop('tables out of sight in a closed folder are not acted on', (
    tester,
  ) async {
    await pumpServer(tester);
    await openCrm(tester);
    await select(tester, ['orders', 'people', 'recent']);
    // The tables folder.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(
      find
          .descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byIcon(Icons.expand_more),
          )
          .at(2),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(inTree('orders'), findsNothing);
    await menu(tester, 'recent');
    await pick(tester, 'Drop…');
    expect(find.text('Drop view recent?'), findsOneWidget);
  });

  testDesktop('several data sources are marked, locked and removed', (
    tester,
  ) async {
    for (final name in ['a', 'b', 'c']) {
      db.saveProfile(ConnectionProfile.sqliteFile('/data/$name.sqlite'));
    }
    final container = await pumpApp(tester, database: null);
    final a = db.profiles().first.id;
    container.read(profilesProvider.notifier).setReadOnly(a, readOnly: true);
    await tester.pumpAndSettle();
    await select(tester, ['a.sqlite', 'c.sqlite']);

    expect(await menu(tester, 'a.sqlite'), [
      'Refresh',
      'Colour',
      'Make read-only',
      'Allow changes',
      'Remove',
    ]);
    await pick(tester, 'Make read-only');
    expect([for (final p in db.profiles()) p.readOnly], [true, false, true]);

    expect(await menu(tester, 'c.sqlite'), isNot(contains('Make read-only')));
    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    await pick(tester, 'Teal');
    expect(
      [for (final p in db.profiles()) p.color],
      [SourceColor.teal, null, SourceColor.teal],
    );

    await menu(tester, 'c.sqlite');
    await pick(tester, 'Remove');
    expect(find.text('Remove the selected data sources (2)?'), findsOneWidget);
    expect(find.text('a.sqlite\nc.sqlite'), findsOneWidget);
    await confirm(tester, 'Remove');
    expect([for (final p in db.profiles()) p.name], ['b.sqlite']);
  });
}
