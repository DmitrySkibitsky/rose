import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/app/workspace_page.dart';
import 'package:wingbase/drivers/database_connection.dart';
import 'package:wingbase/drivers/schema.dart';
import 'package:wingbase/grid/data_grid.dart';
import 'package:wingbase/state/connection_providers.dart';
import 'package:wingbase/state/profiles.dart';
import 'package:wingbase/state/workspace.dart';
import 'package:wingbase/storage/app_database.dart';

import '../features/query/fake_connection.dart';

void main() {
  late FakeConnection fake;
  late AppDatabase db;

  setUp(() {
    fake = FakeConnection()
      ..objects = const [
        SchemaObject('people', SchemaObjectKind.table),
        SchemaObject('top_people', SchemaObjectKind.view),
      ]
      ..details = const {
        'people': TableDetails(
          name: 'people',
          columns: [
            ColumnInfo(
              name: 'id',
              declaredType: 'INTEGER',
              notNull: true,
              primaryKeyPosition: 1,
            ),
            ColumnInfo(
              name: 'name',
              declaredType: 'TEXT',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [
            IndexInfo(name: 'people_name', unique: true, columns: ['name']),
          ],
        ),
      };
    db = AppDatabase.inMemory();
  });

  tearDown(() => db.close());

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    String? database = '/data/shop.sqlite',
  }) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          connectionOpenerProvider.overrideWithValue((_) async => fake),
        ],
        child: MaterialApp(home: WorkspacePage(initialDatabase: database)),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(WorkspacePage)),
    );
  }

  Finder editor() => find.byType(TextField);

  Future<void> pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  Future<void> doubleClick(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  group('console', () {
    testWidgets('a file given on start is saved and opened in a console', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      expect(db.profiles().single.path, '/data/shop.sqlite');
      expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      expect(find.textContaining('sqlite_master'), findsOneWidget);
      expect(find.text('Run a query with Ctrl+Enter'), findsOneWidget);
    });

    testWidgets('Ctrl+Enter runs the editor text and shows the rows', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.enterText(editor(), 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT * FROM people');

      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])));
      fake.finish(rows: 2);
      await tester.pumpAndSettle();
      expect(find.byType(DataGrid), findsOneWidget);
      expect(find.textContaining('2 rows'), findsOneWidget);
    });

    testWidgets('only the selection runs when there is one', (tester) async {
      await pumpApp(tester);
      await tester.enterText(editor(), 'SELECT 1; SELECT 2;');
      tester.widget<TextField>(editor()).controller!.selection =
          const TextSelection(baseOffset: 10, extentOffset: 19);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT 2;');
    });

    testWidgets('an error shows its position and selects the token', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.enterText(editor(), 'SELECT 1;\nSELEC 2;');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake.fail(
        const SqlError(
          'near "SELEC": syntax error',
          offset: 10,
          statementStart: 10,
          statementEnd: 18,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Error at line 2, column 1'), findsOneWidget);
      expect(
        tester.widget<TextField>(editor()).controller!.selection,
        const TextSelection(baseOffset: 10, extentOffset: 15),
      );
    });

    testWidgets('a paused result offers to fetch more', (tester) async {
      await pumpApp(tester);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..emit(const QueryPaused(1));
      await tester.pumpAndSettle();
      expect(find.textContaining('more available'), findsOneWidget);
      await tester.tap(find.text('Fetch all'));
      expect(fake.fetches, [null]);
    });

    testWidgets('Ctrl+F2 stops a running query', (tester) async {
      await pumpApp(tester);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await pressCtrl(tester, LogicalKeyboardKey.f2);
      expect(fake.cancels, 1);
    });
  });

  group('explorer and tabs', () {
    testWidgets('expanding a data source lists its tables, columns, indexes', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pumpAndSettle();
      expect(find.text('people'), findsOneWidget);
      expect(find.text('top_people'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pumpAndSettle();
      expect(find.text('id'), findsOneWidget);
      expect(find.text('INTEGER not null'), findsOneWidget);
      expect(find.byIcon(Icons.key), findsOneWidget);
      expect(find.text('indexes'), findsOneWidget);
    });

    testWidgets('double-clicking a table opens its data in a tab', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      // Let the console tab finish its default query first.
      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));

      final active = container.read(workspaceProvider).active;
      expect(active, isA<TableTab>());
      expect(fake.lastSql, 'SELECT * FROM "people"');
      expect(find.text('people'), findsWidgets);
    });

    testWidgets('closing a tab closes its connection', (tester) async {
      final container = await pumpApp(tester);
      await tester.tap(find.byTooltip('Close (Ctrl+F4)'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
      expect(fake.closed, isTrue);
    });

    testWidgets('middle-clicking a tab closes it', (tester) async {
      final container = await pumpApp(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.terminal)),
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
    });
  });
}
