import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/drivers/database_connection.dart';
import 'package:wingbase/features/query/query_page.dart';
import 'package:wingbase/grid/data_grid.dart';
import 'package:wingbase/state/connection_providers.dart';

import 'fake_connection.dart';

void main() {
  late FakeConnection fake;

  setUp(() => fake = FakeConnection());

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionOpenerProvider.overrideWithValue((_) async => fake),
        ],
        child: const MaterialApp(
          home: QueryPage(tabId: 't', initialDatabase: '/data/fake.sqlite'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  testWidgets('opens the database given on start', (tester) async {
    await pumpPage(tester);
    expect(find.text('fake.sqlite'), findsOneWidget);
    expect(find.textContaining('sqlite_master'), findsOneWidget);
  });

  testWidgets('Ctrl+Enter runs the editor text and shows the rows', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'SELECT * FROM people');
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
    await pumpPage(tester);
    const sql = 'SELECT 1; SELECT 2;';
    await tester.enterText(find.byType(TextField), sql);
    final field = tester.widget<TextField>(find.byType(TextField));
    field.controller!.selection = const TextSelection(
      baseOffset: 10,
      extentOffset: 19,
    );
    await pressCtrl(tester, LogicalKeyboardKey.enter);
    expect(fake.lastSql, 'SELECT 2;');
  });

  testWidgets('an error shows its position and selects the token', (
    tester,
  ) async {
    await pumpPage(tester);
    const sql = 'SELECT 1;\nSELEC 2;';
    await tester.enterText(find.byType(TextField), sql);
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
    expect(find.text('near "SELEC": syntax error'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(
      field.controller!.selection,
      const TextSelection(baseOffset: 10, extentOffset: 15),
    );
  });

  testWidgets('a paused result offers to fetch more', (tester) async {
    await pumpPage(tester);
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
    await pumpPage(tester);
    await pressCtrl(tester, LogicalKeyboardKey.enter);
    await pressCtrl(tester, LogicalKeyboardKey.f2);
    expect(fake.cancels, 1);
  });
}
