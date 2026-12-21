import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/editor/completion_list.dart';
import 'package:rosebase/features/editor/sql_editor.dart';
import 'package:rosebase/features/editor/statement_guide.dart';
import 'package:rosebase/features/query/console_output.dart';
import 'package:rosebase/features/query/shown_sql.dart';
import 'package:rosebase/features/editor/statement_marks.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';

import '../../support/workspace.dart';

/// A few frames, while a script runs on: its progress bar never settles.
Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

/// An item of the open menu, apart from text elsewhere such as a toolbar's.
Finder menuItem(String label) =>
    find.descendant(of: find.byType(ChoiceRow), matching: find.text(label));

void main() {
  setUpWorkspace();

  group('console', () {
    testDesktop('a database name completes to the tables in it', (
      tester,
    ) async {
      fake
        ..schemas = const ['crm', 'shop']
        ..objects = const [
          SchemaObject('leads', .table, schema: 'crm'),
          SchemaObject('orders', .table, schema: 'shop'),
        ];
      await pumpApp(tester);
      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SELECT * FROM cr');
      await tester.pumpAndSettle();
      final list = find.byType(CompletionList);
      expect(find.descendant(of: list, matching: find.text('crm')), findsOne);

      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SELECT * FROM crm.');
      await tester.pumpAndSettle();
      expect(find.descendant(of: list, matching: find.text('leads')), findsOne);
      expect(
        find.descendant(of: list, matching: find.text('orders')),
        findsNothing,
      );
    });

    testDesktop('an INSERT without columns names its values by the table, '
        'unless turned off', (tester) async {
      fake.details = const {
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
          indexes: [],
        ),
      };
      final container = await pumpApp(tester);
      code(tester).text = "insert into people values (1, 'a');";
      await frames(tester);
      final hints = tester.widget<SqlEditor>(find.byType(SqlEditor));
      expect(hints.inlineHints!.at(0), [
        (column: 27, label: 'id'),
        (column: 30, label: 'name'),
      ]);
      final settings = container.read(dbSettingsProvider.notifier);
      settings.update(
        container.read(dbSettingsProvider).copyWith(inlineHints: false),
      );
      await frames(tester);
      expect(hints.inlineHints!.at(0), isEmpty, reason: 'turned off');
    });

    testDesktop('completions show in a list as large as they need', (
      tester,
    ) async {
      await pumpApp(tester);
      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SEL');
      await tester.pumpAndSettle();
      final list = find.byType(CompletionList);
      expect(list, findsOneWidget);
      expect(
        find.descendant(of: list, matching: find.text('SELECT')),
        findsOneWidget,
      );
      final size = tester.getSize(list);
      expect(size.width, lessThan(450));
      expect(size.height, lessThan(100));
    });

    testDesktop('a file given on start is saved and opened in a console', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      expect(db.profiles().single.path, '/data/shop.sqlite');
      expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      expect(code(tester).text, contains('sqlite_master'));
      expect(find.text('run the statement at the caret'), findsOneWidget);
    });

    testDesktop('the first console takes the keyboard on start', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);
    });

    testDesktop('a saved data source can be named on start', (tester) async {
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
      final container = await pumpApp(tester, database: 'prod');
      expect(container.read(workspaceProvider).activeProfile!.id, 'pg:1');
      expect(db.profiles(), hasLength(1));
    });

    testDesktop('Ctrl+Enter runs the editor text and shows the rows', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT * FROM people');

      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])));
      fake.finish(rows: 2);
      await tester.pumpAndSettle();
      expect(find.byType(DataGrid), findsOneWidget);
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2'), findsOneWidget);
    });

    testDesktop('each statement run shows its outcome and time', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'DELETE FROM a;\nDELETE FROM b;');
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      // One statement at a time, each from its own start.
      for (final ms in [37, 8]) {
        fake
          ..emit(
            QueryStatementFinished(
              start: 0,
              end: 14,
              elapsed: Duration(milliseconds: ms),
            ),
          )
          ..finish(affected: 1);
        await frames(tester);
      }
      await tester.pumpAndSettle();
      expect(fake.executed.reversed.take(2), [
        'DELETE FROM b;',
        'DELETE FROM a;',
      ]);

      Finder painted<T>() =>
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is T);
      // One check per statement, in the gutter; a time after each.
      expect(
        painted<StatementGutterPainter>(),
        paints
          ..paragraph()
          ..paragraph(),
      );
      expect(
        painted<StatementTimePainter>(),
        paints
          ..paragraph()
          ..paragraph(),
      );

      // An edited statement loses its marks.
      code(tester).text = 'DELETE FROM a;\nDELETE FROM c;';
      await tester.pump();
      expect(painted<StatementTimePainter>(), paints..paragraph());
      expect(
        painted<StatementTimePainter>(),
        isNot(
          paints
            ..paragraph()
            ..paragraph(),
        ),
      );
    });

    testDesktop('only the selection runs when there is one', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1; SELECT 2; SELECT 3;');
      code(tester).selectRange(10, 19);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT 2;');
    });

    testDesktop('without a selection the statement at the caret runs', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;\nSELECT 3;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 3,
      );
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT 2;');
    });

    testDesktop('Ctrl+Shift+Enter runs the whole script', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      // One statement at a time: the next once the first has ended.
      expect(fake.lastSql, 'SELECT 1;');
      fake.finish();
      await frames(tester);
      expect(fake.lastSql, 'SELECT 2;');
      fake.finish();
      await tester.pumpAndSettle();
    });

    testDesktop('an error shows its position and selects the token', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELEC 2;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 0,
      );
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELEC 2;');
      // Offsets are in the executed statement, which starts at 10.
      fake.fail(
        const SqlException(
          'near "SELEC": syntax error',
          offset: 0,
          statementStart: 0,
          statementEnd: 8,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Statement 1, line 2.'), findsOneWidget);
      expect(find.text('Go to line 2'), findsOneWidget);
      final alert = tester.widget<Alert>(find.byType(Alert));
      expect(alert.kind, AlertKind.error);
      expect(alert.message, 'near "SELEC": syntax error');
      expect(
        code(tester).selection,
        const CodeLineSelection(
          baseIndex: 1,
          baseOffset: 0,
          extentIndex: 1,
          extentOffset: 5,
        ),
      );
    });

    testDesktop('Ctrl+H finds a past query and inserts it', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people WHERE id = 7');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake.finish();
      await tester.pumpAndSettle();
      await typeSql(tester, '');

      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      final search = find.byWidgetPredicate(
        (w) => w is TextField && w.focusNode?.debugLabel == 'history search',
      );
      expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
      await tester.enterText(search, 'id = 7');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(code(tester).text, 'SELECT * FROM people WHERE id = 7');
    });

    testDesktop('the editor\'s context menu edits, formats and runs', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'select a, b from people');
      await tester.tapAt(tester.getCenter(editor()), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      for (final item in [
        'Run',
        'Run all',
        'Cut',
        'Copy',
        'Paste',
        'Select all',
        'Format SQL',
        'Compact SQL',
        'Undo',
        'Redo',
      ]) {
        expect(menuItem(item), findsOneWidget, reason: item);
      }
      await tester.tap(menuItem('Format SQL'));
      await tester.pumpAndSettle();
      expect(code(tester).text, 'select\n  a,\n  b\nfrom people');
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);

      // From the keyboard, at the caret.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      await tester.tap(menuItem('Undo'));
      await tester.pumpAndSettle();
      expect(code(tester).text, 'select a, b from people');
    });

    testDesktop('a selection is formatted with the statements it is in', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(
        tester,
        'select 1;\ncreate table t (a int , b int , c int);',
      );
      final controller = code(tester);
      // `b int , c` alone.
      controller.selection = const CodeLineSelection(
        baseIndex: 1,
        baseOffset: 24,
        extentIndex: 1,
        extentOffset: 34,
      );
      await tester.tap(find.byTooltip('Format SQL (Ctrl+Alt+L)'));
      await tester.pumpAndSettle();
      expect(
        controller.text,
        'select 1;\ncreate table t (\n  a int,\n  b int,\n  c int\n);',
      );
    });

    testDesktop('a large text is formatted in an isolate', (tester) async {
      await pumpApp(tester);
      // Over the 100,000 characters formatted in place.
      final sql = [for (var i = 0; i < 5000; i++) 'select a$i, b from people;']
          .join('\n');
      await typeSql(tester, sql);
      await tester.tap(find.byTooltip('Format SQL (Ctrl+Alt+L)'));
      // The isolate works outside the test's time.
      for (var i = 0; i < 200 && code(tester).text == sql; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(code(tester).text, startsWith('select\n  a0,\n  b\nfrom people;'));
    });

    testDesktop('formatting keeps the code at the caret in view', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(
        tester,
        [for (var i = 0; i < 300; i++) 'select a$i, b from people;'].join('\n'),
      );
      final controller = code(tester);
      controller.selection = const CodeLineSelection.collapsed(
        index: 150,
        offset: 7,
      );
      controller.makeCursorVisible();
      await tester.pumpAndSettle();
      final scroller = tester
          .widget<CodeEditor>(editor())
          .scrollController!
          .verticalScroller;
      expect(scroller.offset, greaterThan(0));

      await tester.tap(find.byTooltip('Format SQL (Ctrl+Alt+L)'));
      await tester.pumpAndSettle();
      final caret = controller.selection;
      final line = controller.codeLines[caret.extentIndex].text;
      expect(line.substring(caret.extentOffset), startsWith('a150,'));
      // The caret's line is in view: one line high each, as nothing wraps.
      // The content is every line and the editor's padding of 8 + 8.
      final position = scroller.position;
      final lineHeight =
          (position.maxScrollExtent + position.viewportDimension - 16) /
          controller.codeLines.length;
      final top = scroller.offset / lineHeight;
      final rows = scroller.position.viewportDimension / lineHeight;
      expect(caret.extentIndex, inInclusiveRange(top, top + rows));
    });

    testDesktop('the SQL is formatted and compacted, one edit to undo each', (
      tester,
    ) async {
      await pumpApp(tester);
      const sql = 'select a, b from people where id = 1 and name = 2;';
      await typeSql(tester, sql);
      await tester.tap(find.byTooltip('Format SQL (Ctrl+Alt+L)'));
      await tester.pumpAndSettle();
      expect(
        code(tester).text,
        'select\n  a,\n  b\nfrom people\nwhere id = 1\n  and name = 2;',
      );

      await pressCtrl(tester, LogicalKeyboardKey.keyZ);
      await tester.pumpAndSettle();
      expect(code(tester).text, sql);

      await tester.tap(find.byTooltip('Format SQL (Ctrl+Alt+L)'));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(code(tester).text, sql);
    });

    testDesktop('Alt+Z turns the wrapping of long lines off and on', (
      tester,
    ) async {
      await pumpApp(tester);
      bool wraps() => tester.widget<CodeEditor>(editor()).wordWrap ?? true;
      expect(wraps(), isTrue);
      Future<void> altZ() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.pumpAndSettle();
      }

      await altZ();
      expect(wraps(), isFalse);
      expect(db.setting('soft_wrap'), 'false');
      await altZ();
      expect(wraps(), isTrue);
    });

    testDesktop('each statement of a script leaves a tab of its own', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(
        tester,
        'select 1;\nupdate people set name = 1;\nselect 2;',
      );
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await frames(tester);
      fake.finish(affected: 2);
      await frames(tester);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(2, 'Bo'), (3, 'Cy')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();

      Finder inOutput(String text) => find.descendant(
        of: find.byType(ConsoleOutput),
        matching: find.text(text),
      );
      expect(inOutput('SELECT'), findsNWidgets(2));
      expect(inOutput('UPDATE'), findsOneWidget);
      expect(find.text('3 statements · 15 ms'), findsOneWidget);
      // The last result shows.
      expect(find.text('of 2'), findsOneWidget);

      await tester.tap(inOutput('UPDATE'));
      await tester.pumpAndSettle();
      expect(find.text('2 rows changed · 5 ms'), findsOneWidget);
      await tester.tap(inOutput('SELECT').first);
      await tester.pumpAndSettle();
      expect(find.text('of 1'), findsOneWidget);

      await tester.tap(inOutput('Messages'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('update people set name = 1;'));
      await tester.pumpAndSettle();
      expect(code(tester).selection.extentIndex, 1);
    });

    testDesktop('a failure in a script says the statements before it ran', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'select 1;\nselec 2;\nselect 3;');
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake.finish();
      await frames(tester);
      fake.fail(
        const SqlException('syntax error', statementStart: 0, statementEnd: 8),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Statement 2, line 2. The statements before it ran.'),
        findsOneWidget,
      );
      expect(fake.executed.last, 'selec 2;');
    });

    testDesktop('a query from the history runs again as it is', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people WHERE id = 7');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake.finish();
      await tester.pumpAndSettle();
      await typeSql(tester, 'select 2;');

      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Run again').first);
      // The row takes double clicks too: a click is one once the time for a
      // second has passed.
      await tester.pump(kDoubleTapTimeout);
      expect(fake.lastSql, 'SELECT * FROM people WHERE id = 7');
      expect(code(tester).text, 'select 2;');
      fake.finish();
      await tester.pumpAndSettle();
      expect(find.text('1 statement · 5 ms'), findsOneWidget);
    });

    testDesktop('the place pill moves the console to another data source', (
      tester,
    ) async {
      db.saveProfile(ConnectionProfile.file('/data/crm.sqlite'));
      final container = await pumpApp(tester);
      await tester.tap(find.byTooltip('Where the queries run'));
      await tester.pumpAndSettle();
      await tester.tap(menuItem('crm.sqlite'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).active?.title, 'crm.sqlite');
    });

    testDesktop('the output can take the editor\'s place', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Maximize the output'));
      await tester.pumpAndSettle();
      expect(editor().hitTestable(), findsNothing);
      await tester.tap(find.byTooltip('Restore the output'));
      await tester.pumpAndSettle();
      expect(editor().hitTestable(), findsOneWidget);
    });

    testDesktop('the output folds to a line, and running unfolds it', (
      tester,
    ) async {
      await pumpApp(tester);
      final hint = find.text('run the statement at the caret');
      final editorHeight = tester.getSize(editor()).height;
      await tester.tap(find.byTooltip('Hide the results (Ctrl+J)'));
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      expect(find.text('Output'), findsOneWidget);
      expect(tester.getSize(editor()).height, greaterThan(editorHeight + 100));
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);

      await tester.tap(find.text('Output'));
      await tester.pumpAndSettle();
      expect(hint, findsOneWidget);
      expect(tester.getSize(editor()).height, editorHeight);

      await pressCtrl(tester, LogicalKeyboardKey.keyJ);
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await typeSql(tester, 'SELECT 1');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake.finish();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide the results (Ctrl+J)'), findsOneWidget);
    });

    testDesktop('a statement runs from its mark beside the line numbers', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'select 1;\n  select 2;');
      await tester.pumpAndSettle();
      final column = find.bySemanticsLabel('Run this statement');
      // The editor's text is a point over the grid's 13, 1.45 high; its
      // padding over the first line is 8.
      const lineHeight = (13 + 1) * 1.45;
      final mark =
          tester.getTopLeft(column) + const Offset(6, 8 + lineHeight * 1.5);
      // Over a mark, and only there, it says what a click does.
      expect(find.byTooltip('Run this statement'), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(mark);
      await tester.pump();
      expect(find.byTooltip('Run this statement'), findsOneWidget);
      await mouse.removePointer();
      await tester.tapAt(mark);
      fake.finish();
      await tester.pumpAndSettle();
      expect(fake.executed.last, 'select 2;');
      expect(code(tester).selection.extentOffset, 2);
    });

    testDesktop('the status line says where the caret is in the script', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'select 1;\nselect 2;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 3,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Ln 2, Col 4'), findsOneWidget);
      expect(find.text('Statement 2 of 2 · SELECT'), findsOneWidget);
    });

    testDesktop('Ctrl+E runs the plan of the statement at the caret', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'select 1;\nselect * from people;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 3,
      );
      await pressCtrl(tester, LogicalKeyboardKey.keyE);
      fake.finish();
      await tester.pumpAndSettle();
      expect(fake.executed.last, 'EXPLAIN QUERY PLAN select * from people');
      // The EXPLAIN is not the editor's text: it marks no statement there.
      expect(tester.takeException(), isNull);
      expect(code(tester).text, 'select 1;\nselect * from people;');
    });

    testDesktop('Ctrl+H hides the history it showed', (tester) async {
      await pumpApp(tester);
      final search = find.byWidgetPredicate(
        (w) => w is TextField && w.focusNode?.debugLabel == 'history search',
      );
      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(search.hitTestable(), findsOneWidget);
      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(search.hitTestable(), findsNothing);
      expect(find.text('run the statement at the caret'), findsOneWidget);
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);
    });

    testDesktop('the history shows a chosen query whole, highlighted', (
      tester,
    ) async {
      await pumpApp(tester);
      const long =
          'SELECT id, name FROM people\nWHERE name LIKE \'A%\'\nORDER BY id';
      await typeSql(tester, long);
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      final whole = find.byWidgetPredicate(
        (w) => w is SelectableText && w.textSpan?.toPlainText() == long,
      );
      expect(whole, findsOneWidget);
      // Keywords are coloured: the text is more than one span.
      expect(
        tester.widget<SelectableText>(whole).textSpan!.children,
        isNotEmpty,
      );
      expect(
        find.text(
          "SELECT id, name FROM people WHERE name LIKE 'A%' ORDER BY id",
        ),
        findsOneWidget,
      );
    });

    testDesktop('the output and the history show the start of a long script', (
      tester,
    ) async {
      await pumpApp(tester);
      final script = [
        for (var i = 0; i < 400; i++)
          "INSERT INTO people(id, name) VALUES ($i, '${'x' * 60}');",
      ].join('\n');
      expect(script.length, greaterThan(shownSqlLimit));
      await typeSql(tester, script);
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake.finish(affected: 400);
      await tester.pumpAndSettle();

      bool shortened(String text) =>
          text.length <= shownSqlLimit + 1 &&
          text.endsWith('…') &&
          text.startsWith('INSERT INTO people(id, name) VALUES (0,');
      final alert = tester.widget<Alert>(find.byType(Alert));
      expect(shortened(alert.message), isTrue);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      final details = find.byWidgetPredicate(
        (w) => w is SelectableText && shortened(w.textSpan!.toPlainText()),
      );
      expect(details, findsOneWidget);
      final row = find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().startsWith('INSERT INTO people') &&
            w.text.toPlainText().length <= shownSqlLineLimit + 1,
      );
      expect(row, findsOneWidget);
    });

    testDesktop('a console pages through the rows it read, and filters', (
      tester,
    ) async {
      db.setSetting('page_size', '2');
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people;');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..emit(const QueryPaused(2));
      await tester.pumpAndSettle();
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2+'), findsOneWidget);

      await tester.tap(find.byTooltip('Next page'));
      await tester.pump();
      expect(fake.fetches, [2]);
      fake
        ..emit(QueryRows(people([(3, 'Cy'), (4, 'Di')])))
        ..emit(const QueryPaused(4));
      await tester.pumpAndSettle();
      expect(find.text('3-4'), findsOneWidget);
      final shown = tester.widget<DataGrid>(find.byType(DataGrid)).data;
      expect((shown.rowCount, shown.format(0, 1)), (2, 'Cy'));
      expect(fake.executed, ['SELECT * FROM people;']);

      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.testTextInput.receiveAction(.done);
      await tester.pump();
      // The paused result is closed first, as a driver does on cancel.
      expect(fake.cancels, 1);
      fake.finish(cancelled: true);
      await tester.pumpAndSettle();
      expect(
        fake.lastSql,
        'SELECT * FROM (\nSELECT * FROM people\n) q WHERE id > 1',
      );
    });

    testDesktop('a console\'s sort icons show the ORDER BY it applied', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      Future<void> answer() async {
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
          ..finish(rows: 2);
        await tester.pumpAndSettle();
      }

      await answer();
      List<ColumnSort?>? sorts() =>
          tester.widget<DataGrid>(find.byType(DataGrid)).columnSorts;
      expect(sorts(), [null, null]);

      Future<void> clickSort(int column) async {
        final render = tester.allRenderObjects
            .whereType<RenderDataGrid>()
            .single;
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth + render.sortIconLeft(column) + 2,
              render.style.headerHeight / 2,
            ),
          ),
        );
        await tester.pump();
        await answer();
      }

      await clickSort(1);
      expect(sorts(), [
        null,
        (direction: SortDirection.ascending, order: null),
      ]);
      await clickSort(1);
      expect(sorts(), [
        null,
        (direction: SortDirection.descending, order: null),
      ]);
    });

    testDesktop('a result that cannot be read again has no filter', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'INSERT INTO t VALUES (1) RETURNING *');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['a']))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'WHERE'), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Reload'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testDesktop('Ctrl+F2 stops a running query', (tester) async {
      await pumpApp(tester);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await pressCtrl(tester, LogicalKeyboardKey.f2);
      expect(fake.cancels, 1);
    });
  });
}
