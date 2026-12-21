import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/features/query/console_output.dart';
import 'package:rosebase/features/query/console_view.dart';
import 'package:rosebase/features/query/table_data_view.dart';
import 'package:rosebase/features/structure/structure_view.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/temporal_picker.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/structure_editor.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('explorer and tabs', () {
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

    Finder inTree(String label) => find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text(label),
    );

    testDesktop('the title counts the data sources and those connected', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      expect(inTree('DATA SOURCES'), findsOneWidget);
      // The console opened on start connected shop.sqlite.
      expect(inTree('1 active'), findsOneWidget);
      container.read(profilesProvider.notifier).addFile('/data/crm.sqlite');
      await tester.pumpAndSettle();
      expect(inTree('2'), findsOneWidget);
      expect(inTree('1 active'), findsOneWidget);
    });

    testDesktop('the title is not cut short while it has room', (tester) async {
      // Room for the title and the count of those connected, not for
      // twice the title.
      db.setSetting('pane_size.explorer', '340');
      final container = await pumpApp(tester);
      final profiles = container.read(profilesProvider.notifier);
      profiles.addFile('/data/crm.sqlite');
      profiles.addFile('/data/hr.sqlite');
      await tester.pumpAndSettle();
      final title = tester.renderObject<RenderParagraph>(
        inTree('DATA SOURCES'),
      );
      expect(title.didExceedMaxLines, isFalse);
    });

    testDesktop('a table pinned from its menu shows over the folders, '
        'starred, and is kept', (tester) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star), findsNothing);
      Future<void> menu(String table, String item) async {
        await tester.tapAt(
          tester.getCenter(inTree(table).first),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
      }

      // Into the tables' folder, from the keyboard: in tests every click
      // has the same time stamp, so a second one would be a double click.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await menu('people', 'Pin to the top');
      final star = find.descendant(
        of: find.byType(ExplorerPanel),
        matching: find.byIcon(Icons.star),
      );
      expect(star, findsOneWidget);
      expect(
        tester.getCenter(star).dy,
        lessThan(tester.getCenter(inTree('tables')).dy),
      );
      expect(db.setting('pinned_tables'), contains('people'));

      await menu('people', 'Unpin');
      expect(star, findsNothing);
    });

    for (final grouped in [true, false]) {
      testDesktop('a large folder groups tables by prefix '
          '${grouped ? 'by default' : 'unless the settings say not to'}', (
        tester,
      ) async {
        if (!grouped) db.setSetting('group_tables', 'false');
        fake.objects = [
          for (var i = 0; i < 20; i++) SchemaObject('a_x_$i', .table),
          for (var i = 0; i < 15; i++) SchemaObject('b_y_$i', .table),
        ];
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(inTree('a_x_…'), grouped ? findsOneWidget : findsNothing);
        expect(inTree('a_x_0'), grouped ? findsNothing : findsOneWidget);
      });
    }

    testDesktop('a read-only data source is tagged', (tester) async {
      final container = await pumpApp(tester);
      expect(inTree('RO'), findsNothing);
      final profile = container.read(profilesProvider).single;
      container
          .read(profilesProvider.notifier)
          .setReadOnly(profile.id, readOnly: true);
      await tester.pumpAndSettle();
      expect(inTree('RO'), findsOneWidget);
    });

    group('rows that stick over the tree', () {
      /// Opens shop.sqlite and its tables, and scrolls far into them.
      Future<void> scrollIntoTables(WidgetTester tester) async {
        fake.objects = [
          for (var i = 0; i < 80; i++)
            SchemaObject('t${'$i'.padLeft(2, '0')}', .table),
        ];
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        // From the keyboard: in tests every click has the same time stamp,
        // so a later click on "tables" would make a double click.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        tester.state<ScrollableState>(tree()).position.jumpTo(600);
        await tester.pumpAndSettle();
      }

      testDesktop('the data source and the open folder stay on top', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final top = tester.getTopLeft(tree()).dy;
        // The copies are drawn over the list, after its rows.
        expect(tester.getCenter(inTree('shop.sqlite').last).dy - top, 12);
        expect(tester.getCenter(inTree('tables').last).dy - top, 36);
      });

      testDesktop('a click on a stuck row scrolls to the row itself', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final at = tester.getCenter(inTree('tables').last);
        await tester.tap(inTree('tables').last);
        await tester.pumpAndSettle();
        expect(inTree('tables'), findsOneWidget);
        expect(tester.getCenter(inTree('tables')), at);
        expect(inTree('t00'), findsOneWidget);
      });

      testDesktop('the wheel over the stuck rows scrolls the tree', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final position = tester.state<ScrollableState>(tree()).position;
        final before = position.pixels;
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: tester.getCenter(inTree('tables').last),
            scrollDelta: const Offset(0, 50),
          ),
        );
        await tester.pumpAndSettle();
        expect(position.pixels, before + 50);
      });

      testDesktop('the scrollbar is over the stuck rows', (tester) async {
        await scrollIntoTables(tester);
        final list = find.descendant(
          of: find.byType(ExplorerPanel),
          matching: find.byType(ListView),
        );
        bool isBar(Widget w) => w is RawScrollbar;
        final bar = find.ancestor(
          of: list,
          matching: find.byWidgetPredicate(isBar),
        );
        expect(bar, findsOneWidget, reason: 'the list draws none of its own');
        // The stack of the list and the stuck rows over it is under the bar.
        expect(
          find.descendant(
            of: bar,
            matching: find.ancestor(of: list, matching: find.byType(Stack)),
          ),
          findsWidgets,
        );
      });

      testDesktop('up arrow shows the row above under the stuck rows', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final top = tester.getTopLeft(tree()).dy;
        // The first table shown whole under the two stuck rows.
        final first = [for (var i = 0; i < 80; i++) 't${'$i'.padLeft(2, '0')}']
            .firstWhere((t) {
              final found = inTree(t);
              return found.evaluate().isNotEmpty &&
                  tester.getTopLeft(found).dy >= top + 48;
            });
        await tester.tap(inTree(first));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        final above =
            't${'${int.parse(first.substring(1)) - 1}'.padLeft(2, '0')}';
        expect(
          tester.getTopLeft(inTree(above)).dy,
          greaterThanOrEqualTo(top + 48),
        );
      });
    });

    testDesktop('expanding a data source lists its tables, columns, indexes', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('tables'), findsOneWidget);
      expect(find.text('views'), findsOneWidget);
      expect(find.text('routines'), findsNothing, reason: 'there are none');
      expect(find.text('people'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('people'), findsOneWidget);
      expect(find.text('top_people'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('id'), findsOneWidget);
      expect(find.text('INTEGER not null'), findsOneWidget);
      expect(find.byIcon(Icons.key), findsOneWidget);
      expect(find.text('indexes'), findsOneWidget);
    });

    testDesktop('a search shows only the matching rows and the nodes they '
        'are in', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
      }
      expect(inTree('id'), findsOneWidget);
      expect(inTree('views'), findsOneWidget);

      final field = find.widgetWithText(TextField, 'Search database');
      await tester.enterText(field, 'name');
      await tester.pumpAndSettle();
      for (final shown in ['shop.sqlite', 'tables', 'people']) {
        expect(inTree(shown), findsOneWidget, reason: shown);
      }
      // The column, and the search in the field.
      expect(inTree('name'), findsNWidgets(2));
      for (final hidden in ['views', 'id', 'indexes']) {
        expect(inTree(hidden), findsNothing, reason: hidden);
      }

      await tester.enterText(field, '');
      await tester.pumpAndSettle();
      expect(inTree('id'), findsOneWidget);
      expect(inTree('views'), findsOneWidget);
    });

    testDesktop('a table tab closed while it connects is left alone', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      connecting = Completer();
      workspace.openTable(db.profiles().single, 'people');
      await tester.pump();
      await tester.pump();
      final tab = container.read(workspaceProvider).active!;
      expect(tab, isA<TableTab>());
      workspace.close(tab.id);
      await tester.pump();

      connecting!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testDesktop('double-clicking a table opens its data in a tab', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      // Let the console tab finish its default query first.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));

      final active = container.read(workspaceProvider).active;
      expect(active, isA<TableTab>());
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 1001');
      expect(find.text('people'), findsWidgets);
    });

    testDesktop('the count of changes leaves the submit icon visible', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final submit = tester.getRect(find.byIcon(Icons.arrow_upward));
      final count = tester.getRect(
        find.descendant(of: find.byType(Badge), matching: find.text('1')),
      );
      expect(count.left, greaterThan(submit.center.dx));
      expect(count.bottom, lessThan(submit.center.dy));
    });

    testDesktop('an edited cell is written with Ctrl+Enter, then reloaded', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2)
        ..changesOneRow = (sql) => !sql.startsWith('SELECT');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Submit (Ctrl+Enter)'), findsOneWidget);

      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      // Ctrl+Enter in the open editor keeps the value and submits it.
      fake.executed.clear();
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(fake.executed, [
        'BEGIN',
        'UPDATE "people" SET "name" = \'Anna\' WHERE "id" = \'1\'',
        'COMMIT',
        'SELECT * FROM "people"\nLIMIT 1001',
      ]);
    });

    testDesktop('a commit lost with its connection says the changes may be '
        'written, and keeps them', (tester) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2)
        ..changesOneRow = ((sql) => !sql.startsWith('SELECT'))
        ..losesAt = (sql) => sql == 'COMMIT';
      await tester.pumpAndSettle();
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Badge), matching: find.text('1')),
        findsOneWidget,
        reason: 'the change is still pending',
      );
      await tester.tap(find.byIcon(Icons.error_outline));
      await tester.pumpAndSettle();
      expect(find.text('Changes may be written'), findsOneWidget);
      expect(
        find.textContaining('they may or may not be written'),
        findsOneWidget,
      );
    });

    testDesktop('a date column is edited with a calendar under the cell', (
      tester,
    ) async {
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
              name: 'born',
              declaredType: 'DATE',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [],
        ),
      };
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      final rows = ResultChunkBuilder(['id', 'born']);
      rows.columns[0].addInt(1);
      rows.columns[1].addText('1990-05-17');
      fake
        ..emit(const QueryColumns(['id', 'born']))
        ..emit(QueryRows(rows.build()))
        ..finish(rows: 1);
      await tester.pumpAndSettle();

      final grid = tester.state<DataGridState>(
        find.descendant(
          of: find.byType(TableDataView),
          matching: find.byType(DataGrid),
        ),
      );
      grid.edit((row: 0, column: 0));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Next month'), findsNothing);
      grid.edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TemporalPicker),
          matching: find.text('20'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        '1990-05-20',
      );
    });

    testDesktop('a refused change shows its error behind an icon', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1)
        ..changesOneRow = (sql) => !sql.startsWith('UPDATE');
      await tester.pumpAndSettle();
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      fake.fail(const SqlException('CHECK constraint failed: name'));
      await tester.pumpAndSettle();

      expect(find.textContaining('CHECK constraint'), findsNothing);
      await tester.tap(find.byTooltip(RegExp('CHECK constraint')));
      await tester.pumpAndSettle();
      expect(find.text('CHECK constraint failed: name'), findsOneWidget);
    });

    testDesktop('a table without a primary key says how its rows are found', (
      tester,
    ) async {
      fake.details = {
        'people': const TableDetails(
          name: 'people',
          columns: [
            ColumnInfo(
              name: 'id',
              declaredType: 'INTEGER',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [],
        ),
      };
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.byTooltip(RegExp('found by all its values')), findsOneWidget);
      expect(
        find.textContaining('no primary key'),
        findsNothing,
        reason: 'a sentence does not fit the toolbar',
      );
      final add = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Add row (Alt+Insert)',
        ),
      );
      expect(add.onPressed, isNotNull);
    });

    testDesktop('databases with schemas show them as a level of the tree', (
      tester,
    ) async {
      fake
        ..schemas = const ['analytics', 'public']
        ..objects = const [
          SchemaObject('daily_sales', .table, schema: 'analytics'),
          SchemaObject('orders', .table, schema: 'public'),
        ];
      final container = await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('analytics'), findsOneWidget);
      expect(find.text('orders'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('daily_sales'));
      final tab = container.read(workspaceProvider).active! as TableTab;
      expect(tab.title, 'analytics.daily_sales');
      expect(
        fake.lastSql,
        'SELECT * FROM "analytics"."daily_sales"\nLIMIT 1001',
      );
    });

    testDesktop('routines are listed in a folder of their own', (tester) async {
      fake.objects = const [
        SchemaObject('people', .table),
        SchemaObject('touch', .routine, detail: 'procedure'),
        SchemaObject('touch', .routine, detail: 'function'),
      ];
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('views'), findsNothing);
      await tester.tap(treeExpanders().last);
      await tester.pumpAndSettle();
      expect(find.text('touch'), findsNWidgets(2));
      expect(find.text('procedure'), findsOneWidget);
      expect(find.byIcon(Icons.functions), findsNWidgets(2));
    });

    group('keyboard in the tree', () {
      Finder inTree(String label) => find.descendant(
        of: find.byType(ExplorerPanel),
        matching: find.text(label),
      );

      bool isSelected(String label) => find
          .ancestor(
            of: inTree(label),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  (w.decoration as BoxDecoration?)?.color != null,
            ),
          )
          .evaluate()
          .isNotEmpty;

      Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      testDesktop('a click in the tree takes the keyboard from the editor', (
        tester,
      ) async {
        await pumpApp(tester);
        expect(FocusManager.instance.primaryFocus?.debugLabel, isNot('tree'));
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('a click beside a name selects its row', (tester) async {
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tapAt(
          tester.getTopRight(inTree('people')) +
              Offset(24, tester.getSize(inTree('people')).height / 2),
        );
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('a secondary click selects the row its menu is for', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(inTree('people'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);
        expect(isSelected('shop.sqlite'), isFalse);
      });

      testDesktop('every item of the tree\'s menus has an icon', (
        tester,
      ) async {
        await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        for (final (row, item) in [
          ('shop.sqlite', 'Refresh'),
          ('people', 'Open data'),
          ('name', 'Modify Column…'),
        ]) {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          expect(find.text(item), findsOneWidget, reason: row);
          final choices = tester.widgetList<ChoiceRow>(find.byType(ChoiceRow));
          expect(choices, isNotEmpty);
          for (final choice in choices) {
            expect(
              choice.leading,
              isA<Icon>(),
              reason: '$row: ${choice.label}',
            );
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      });

      testDesktop('a column\'s menu opens its table\'s structure at the '
          'column, whose rename shows as a statement', (tester) async {
        fake.structures = const {
          'people': TableStructure(
            name: 'people',
            columns: [
              ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
              ColumnDef(name: 'name', type: 'TEXT'),
            ],
            keys: [
              KeyDef(name: '', primary: true, columns: ['id']),
            ],
          ),
        };
        final container = await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        await tester.tap(inTree('name'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();

        final tab = container.read(workspaceProvider).active;
        expect(
          tab,
          isA<StructureTab>().having((t) => t.target, 'target', (
            kind: StructureKind.column,
            name: 'name',
          )),
        );
        expect(find.text('Modify people'), findsOneWidget);
        final view = find.byType(StructureView);
        expect(
          find.descendant(of: view, matching: find.text('No changes')),
          findsOneWidget,
        );
        expect(
          tester
              .getTopLeft(
                find.descendant(
                  of: view,
                  matching: find.byIcon(Icons.table_chart_outlined),
                ),
              )
              .dx,
          tester
              .getTopLeft(
                find.descendant(of: view, matching: find.byIcon(Icons.add)),
              )
              .dx,
          reason: 'the tree starts under the toolbar\'s first button',
        );
        final card = tester.getRect(
          find.descendant(
            of: view,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).borderRadius != null &&
                  (w.decoration as BoxDecoration).border != null,
            ),
          ),
        );
        for (final scroll in tester.widgetList<Scrollable>(
          find.descendant(of: view, matching: find.byType(Scrollable)),
        )) {
          final rect = tester.getRect(find.byWidget(scroll));
          // The toolbar over the card and the preview under it.
          if (rect.bottom <= card.top || rect.top > card.bottom) continue;
          expect(
            card.deflate(1).expandToInclude(rect),
            card.deflate(1),
            reason: 'rows scroll inside the card\'s frame',
          );
        }

        await tester.enterText(
          find.descendant(
            of: view,
            matching: find.widgetWithText(TextField, 'name'),
          ),
          'full_name',
        );
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is SelectableText &&
                w.textSpan!.toPlainText() ==
                    'ALTER TABLE "people" RENAME COLUMN "name" TO "full_name";',
          ),
          findsOneWidget,
        );

        // Another column's menu shows the same tab at that column, with
        // the rename kept.
        await tester.tap(inTree('id'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).tabs, hasLength(2));
        final editor = container.read(structureEditorProvider(tab!.id));
        expect(editor.selected, (kind: StructureKind.column, index: 0));
        expect(editor.statements, hasLength(1));

        // The renamed column is chosen by the name it was read with.
        await tester.tap(inTree('name'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();
        expect(container.read(structureEditorProvider(tab.id)).selected, (
          kind: StructureKind.column,
          index: 1,
        ));
      });

      testDesktop('a table\'s and a column\'s menus add items in the '
          'structure tab', (tester) async {
        fake.structures = const {
          'people': TableStructure(
            name: 'people',
            columns: [
              ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
              ColumnDef(name: 'name', type: 'TEXT'),
            ],
          ),
        };
        final container = await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        Future<void> pick(String row, String item) async {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          await tester.tap(find.text('New'));
          await tester.pumpAndSettle();
          final choice = find.widgetWithText(ChoiceRow, item);
          expect(tester.widget<ChoiceRow>(choice).leading, isA<Icon>());
          await tester.tap(choice);
          await tester.pumpAndSettle();
        }

        await pick('people', 'Column');
        final tab = container.read(workspaceProvider).active!;
        expect(tab, isA<StructureTab>());
        StructureEditorState editor() =>
            container.read(structureEditorProvider(tab.id));
        expect(editor().edited!.columns.map((c) => c.name), [
          'id',
          'name',
          'column',
        ]);
        expect(
          find.descendant(
            of: find.byType(StructureView),
            matching: find.widgetWithText(TextField, 'column'),
          ),
          findsOneWidget,
          reason: 'the new column\'s properties are shown',
        );

        await pick('name', 'Index');
        expect(container.read(workspaceProvider).active!.id, tab.id);
        expect(editor().edited!.indexes.single.columns, ['name']);
        expect(editor().edited!.columns, hasLength(3));
      });

      group('menu actions', () {
        late String? clipboard;

        Future<ProviderContainer> pumpTree(WidgetTester tester) async {
          clipboard = null;
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async {
              if (call.method == 'Clipboard.setData') {
                clipboard = (call.arguments as Map)['text'] as String;
              }
              return null;
            },
          );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockMethodCallHandler(SystemChannels.platform, null),
          );
          fake.structures = const {
            'people': TableStructure(
              name: 'people',
              columns: [
                ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
                ColumnDef(name: 'name', type: 'TEXT'),
              ],
            ),
          };
          final container = await pumpApp(tester);
          for (var i = 0; i < 3; i++) {
            await tester.tap(treeExpanders().first);
            await tester.pumpAndSettle();
          }
          return container;
        }

        Future<void> pick(
          WidgetTester tester,
          String row,
          String search,
        ) async {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          tester.testTextInput.enterText(search);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
        }

        testDesktop('copy names and the DDL', (tester) async {
          fake.ddl = 'CREATE TABLE people (id INTEGER);';
          await pumpTree(tester);
          for (final (row, search, text) in [
            ('people', 'copy name', 'people'),
            ('people', 'qualified', '"people"'),
            ('people', 'ddl', fake.ddl),
            ('name', 'copy name', 'name'),
            ('name', 'qualified', '"people"."name"'),
          ]) {
            await pick(tester, row, search);
            expect(clipboard, text, reason: '$row: $search');
          }
        });

        testDesktop('rename puts the keyboard into the name', (tester) async {
          final container = await pumpTree(tester);
          for (final (row, name) in [
            ('people', 'people'),
            ('name', 'name'),
            // Already selected in the open tab.
            ('name', 'name'),
          ]) {
            await pick(tester, row, 'rename');
            expect(
              container.read(workspaceProvider).active,
              isA<StructureTab>(),
            );
            final field = tester.widget<EditableText>(
              find.descendant(
                of: find.byType(StructureView),
                matching: find.byWidgetPredicate(
                  (w) => w is EditableText && w.focusNode.hasFocus,
                ),
              ),
            );
            expect(field.controller.text, name);
            expect(
              field.controller.selection.textInside(field.controller.text),
              name,
            );
          }
        });

        testDesktop('drop removes the column in the structure tab only', (
          tester,
        ) async {
          final container = await pumpTree(tester);
          await pick(tester, 'name', 'drop');
          final tab = container.read(workspaceProvider).active!;
          final editor = container.read(structureEditorProvider(tab.id));
          expect(editor.edited!.columns.single.name, 'id');
          expect(editor.hasChanges, isTrue);
          expect(fake.executed, isEmpty);
        });

        testDesktop('drop of a table asks first, with the statement', (
          tester,
        ) async {
          fake.changesOneRow = (_) => true;
          await pumpTree(tester);
          await pick(tester, 'people', 'drop');
          expect(find.text('Drop table people?'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is SelectableText &&
                  w.textSpan?.toPlainText() == 'DROP TABLE "people";',
            ),
            findsOneWidget,
          );
          expect(find.byType(CheckboxListTile), findsNothing);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(find.text('Drop table people?'), findsNothing);
          expect(fake.executed, isEmpty, reason: 'Enter is on Cancel');

          await pick(tester, 'people', 'drop');
          fake.objects = const [];
          await tester.tap(find.widgetWithText(FilledButton, 'Drop'));
          await tester.pumpAndSettle();
          expect(fake.executed, ['DROP TABLE "people"']);
          expect(find.text('Drop table people?'), findsNothing);
          expect(inTree('people'), findsNothing);
        });

        testDesktop('removing a data source asks first', (tester) async {
          final container = await pumpTree(tester);
          await pick(tester, 'shop.sqlite', 'remove');
          expect(find.text('Remove shop.sqlite?'), findsOneWidget);
          expect(container.read(profilesProvider), hasLength(1));
          await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
          await tester.pumpAndSettle();
          expect(container.read(profilesProvider), isEmpty);
          expect(find.text('Remove shop.sqlite?'), findsNothing);
        });

        testDesktop('a view has no Truncate', (tester) async {
          await pumpTree(tester);
          for (
            var i = 0;
            i < 3 && inTree('top_people').evaluate().isEmpty;
            i++
          ) {
            await tester.tap(treeExpanders().last);
            await tester.pumpAndSettle();
          }
          await tester.tap(inTree('top_people'), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          expect(find.text('Drop…'), findsOneWidget);
          expect(find.text('Truncate…'), findsNothing);
        });

        testDesktop('refresh reads the table again', (tester) async {
          await pumpTree(tester);
          fake.details = {
            ...fake.details,
            'people': const TableDetails(
              name: 'people',
              columns: [
                ColumnInfo(
                  name: 'nickname',
                  declaredType: 'TEXT',
                  notNull: false,
                  primaryKeyPosition: 0,
                ),
              ],
              indexes: [],
            ),
          };
          await pick(tester, 'people', 'refresh');
          expect(inTree('nickname'), findsOneWidget);
          expect(inTree('name'), findsNothing);
        });

        testDesktop('refresh of a folder reads the tables again', (
          tester,
        ) async {
          await pumpTree(tester);
          fake.objects = [...fake.objects, const SchemaObject('pets', .table)];
          await pick(tester, 'tables', 'refresh');
          expect(inTree('pets'), findsOneWidget);
          expect(inTree('name'), findsOneWidget, reason: 'nodes stay open');
        });

        testDesktop('a table created in a console appears in the tree', (
          tester,
        ) async {
          final container = await pumpTree(tester);
          final tab = container.read(workspaceProvider).active!;
          final query = container.read(queryTabProvider(tab.id).notifier);
          Future<void> run(String sql) async {
            unawaited(query.run(sql));
            await tester.pump();
            fake
              ..emit(
                QueryStatementFinished(
                  start: 0,
                  end: sql.length,
                  elapsed: Duration.zero,
                ),
              )
              ..finish();
            await tester.pumpAndSettle();
          }

          fake.objects = [...fake.objects, const SchemaObject('pets', .table)];
          final reads = fake.schemaReads;
          await run('UPDATE people SET id = 1');
          expect(fake.schemaReads, reads);
          await run('CREATE TABLE pets (id INTEGER)');
          expect(inTree('pets'), findsOneWidget);

          // In a transaction the tree's connection sees it at the commit.
          fake.objects = [...fake.objects, const SchemaObject('toys', .table)];
          await run('COMMIT');
          expect(inTree('toys'), findsOneWidget);
        });

        testDesktop('refresh of a schema reads its objects again', (
          tester,
        ) async {
          fake
            ..schemas = const ['shop']
            ..objects = const [SchemaObject('orders', .table, schema: 'shop')];
          await pumpTree(tester);
          expect(inTree('orders'), findsOneWidget);
          fake.objects = const [
            SchemaObject('invoices', .table, schema: 'shop'),
          ];
          await pick(tester, 'shop', 'refresh');
          expect(inTree('invoices'), findsOneWidget);
          expect(inTree('orders'), findsNothing);
        });
      });

      testDesktop('a structure tab\'s tree keeps the table and the folder on '
          'top, and searches its items', (tester) async {
        fake.structures = {
          'people': TableStructure(
            name: 'people',
            columns: [
              for (var i = 0; i < 40; i++)
                ColumnDef(name: 'col_${'$i'.padLeft(2, '0')}', type: 'TEXT'),
            ],
          ),
        };
        final container = await pumpApp(tester);
        container
            .read(workspaceProvider.notifier)
            .openStructure(container.read(profilesProvider).first, 'people');
        await tester.pumpAndSettle();
        final view = find.descendant(
          of: find.byType(StructureView),
          matching: find.byType(TreeView),
        );
        Finder inStructure(String label) =>
            find.descendant(of: view, matching: find.text(label));
        // The first is the search field's.
        final list = find.descendant(
          of: view,
          matching: find.byType(Scrollable),
        );
        tester.state<ScrollableState>(list.at(1)).position.jumpTo(400);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(list.at(1)).dy;
        // The copies are drawn over the list, after its rows.
        expect(tester.getCenter(inStructure('people').last).dy - top, 12);
        expect(tester.getCenter(inStructure('columns').last).dy - top, 36);

        await tester.enterText(
          find.descendant(of: view, matching: find.byType(TextField)).first,
          'c17',
        );
        await tester.pumpAndSettle();
        expect(inStructure('col_17'), findsOneWidget);
        expect(inStructure('col_18'), findsNothing);
        expect(
          container
              .read(
                structureEditorProvider(
                  container.read(workspaceProvider).active!.id,
                ),
              )
              .selected,
          (kind: StructureKind.column, index: 17),
          reason: 'the match is selected',
        );
      });

      testDesktop('arrows walk the tree, opening and closing nodes', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();

        // Right opens a closed node and stays on it, or goes into an open
        // one.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('shop.sqlite'), isTrue);
        expect(inTree('tables'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('tables'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('tables'), isTrue);
        expect(inTree('people'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('id'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('indexes'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('indexes'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people_name'), isTrue);

        // Left closes an open node and stays on it, or else goes to the
        // parent.
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('indexes'), isTrue);
        expect(inTree('people_name'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('indexes'), isTrue);
        expect(inTree('people_name'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        expect(inTree('id'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        expect(inTree('id'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('tables'), isTrue);

        // On a leaf, right goes on to the next row.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('views'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowUp);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('tables'), isTrue);

        // Enter does what a double click does.
        await key(tester, LogicalKeyboardKey.enter);
        expect(inTree('people'), findsNothing);
      });

      testDesktop('the list scrolls to the selected row', (tester) async {
        fake.objects = [
          for (var i = 0; i < 80; i++) SchemaObject('table_$i', .table),
        ];
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source and its tables, going into each.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        for (var i = 0; i < 79; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(isSelected('table_79'), isTrue);
        final list = tester.getRect(
          find.descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byType(ListView),
          ),
        );
        final row = tester.getRect(inTree('table_79'));
        expect(list.top <= row.top && row.bottom <= list.bottom, isTrue);

        for (var i = 0; i < 79; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(isSelected('table_0'), isTrue);
        final first = tester.getRect(inTree('table_0'));
        expect(list.top <= first.top, isTrue);
      });

      testDesktop('closing a node closes everything open inside it', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source, its tables and the people table.
        for (var i = 0; i < 5; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        expect(inTree('id'), findsOneWidget);

        // Back up to the data source and close it from the keyboard...
        for (var i = 0; i < 2; i++) {
          await key(tester, LogicalKeyboardKey.arrowUp);
        }
        expect(isSelected('shop.sqlite'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(inTree('tables'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('tables'), findsOneWidget);
        expect(inTree('people'), findsNothing, reason: 'tables stays closed');

        // ...and with the mouse.
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('people'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.expand_more).first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(inTree('tables'), findsOneWidget);
        expect(inTree('people'), findsNothing);
      });

      testDesktop('menus open where they are asked for at any scale', (
        tester,
      ) async {
        await pumpApp(tester, scale: 1.5);
        final click = tester.getCenter(inTree('shop.sqlite'));
        await tester.tapAt(click, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        final menu = tester.getTopLeft(
          find.ancestor(
            of: find.text('Search'),
            matching: find.byType(TextField),
          ),
        );
        expect((menu - click).distance, lessThan(30));
        expect(find.text('Open console'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        final add = tester.getRect(find.byTooltip('Add a data source'));
        await tester.tap(find.byTooltip('Add a data source'));
        await tester.pumpAndSettle();
        final list = tester.getTopLeft(
          find.ancestor(
            of: find.text('Search'),
            matching: find.byType(TextField),
          ),
        );
        expect(list.dx, closeTo(add.left + 6 * 1.5, 2), reason: 'under it');
        expect(list.dy, greaterThan(add.bottom));
        expect(list.dy - add.bottom, lessThan(30));
        expect(find.text('PostgreSQL…'), findsOneWidget);
      });

      testDesktop('typing searches the shown rows loosely', (tester) async {
        fake.objects = const [
          SchemaObject('order_items', .table),
          SchemaObject('orders', .table),
          SchemaObject('people', .table),
        ];
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source and its tables, going into each.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        expect(isSelected('order_items'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
        await tester.pumpAndSettle();
        expect(inTree('oi'), findsOneWidget, reason: 'the search shows');
        expect(isSelected('order_items'), isTrue);

        await key(tester, LogicalKeyboardKey.backspace);
        expect(isSelected('order_items'), isTrue);
        // Up and down go from match to match: "orders", then "people".
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('orders'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('orders'), isTrue);

        await key(tester, LogicalKeyboardKey.escape);
        expect(inTree('o'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('order_items'), isTrue, reason: 'every row again');
      });

      testDesktop('the search field over the tree searches it from the '
          'keyboard', (tester) async {
        fake.objects = const [
          SchemaObject('order_items', .table),
          SchemaObject('orders', .table),
          SchemaObject('people', .table),
        ];
        await pumpApp(tester);
        final field = find.widgetWithText(TextField, 'Search database');
        expect(field, findsOneWidget, reason: 'always shown');
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source and its tables, going into each.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);

        await tester.tap(field);
        await tester.enterText(field, 'ord');
        await tester.pumpAndSettle();
        expect(isSelected('orders'), isTrue, reason: 'the nearest match');
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree search');
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('order_items'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('orders'), isTrue);

        await key(tester, LogicalKeyboardKey.escape);
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);

        // Typing into the tree shows in the field; a click on a row keeps
        // the search.
        await tester.tap(inTree('people'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.keyO);
        expect(tester.widget<TextField>(field).controller!.text, 'o');
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(inTree('people'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.text, 'o');
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('Left and Right in the search field close and open the '
          'selected node, which shows all its rows', (tester) async {
        await pumpApp(tester);
        final field = find.widgetWithText(TextField, 'Search database');
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source and its tables, going into each.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        await tester.tap(field);
        await tester.enterText(field, 'peo');
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);

        // As in the tree: Right opens the node, a second one goes to its
        // first row.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('id'), findsOneWidget, reason: 'no match, yet shown');
        expect(inTree('name'), findsOneWidget);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('id'), isTrue);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree search');
        expect(tester.widget<TextField>(field).controller!.text, 'peo');

        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(inTree('id'), findsNothing, reason: 'closed again');
        expect(isSelected('people'), isTrue, reason: 'stays on the node');

        // Nodes closed during the search stay, though the match is hidden.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowLeft);
        }
        expect(inTree('people'), findsNothing);
        expect(inTree('shop.sqlite'), findsOneWidget);
        expect(isSelected('shop.sqlite'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('tables'), findsOneWidget, reason: 'opened again');
      });

      testDesktop('Alt with an arrow still switches tabs from the tree', (
        tester,
      ) async {
        final container = await pumpApp(tester);
        container
            .read(workspaceProvider.notifier)
            .openTable(db.profiles().single, 'people');
        await tester.pumpAndSettle();
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      });
    });

    group('shown schemas', () {
      const mariadb = ConnectionProfile(
        id: ProfileId('mariadb:1'),
        name: 'shop server',
        driver: .mariadb,
        host: 'db.local',
        port: 3306,
        database: 'shop',
        user: 'reader',
      );

      setUp(() {
        fake
          ..schemas = const ['analytics', 'shop', 'staging']
          ..objects = const [SchemaObject('orders', .table, schema: 'shop')];
      });

      Finder schemaRow(String name) => find.descendant(
        of: find.byType(ExplorerPanel),
        matching: find.text(name),
      );

      testDesktop('a console runs in the database picked in its toolbar', (
        tester,
      ) async {
        fake
          ..dialect = const MariaDbDialect()
          ..changesOneRow = (_) => true;
        db.saveProfile(mariadb);
        final container = await pumpApp(tester, database: null);
        final workspace = container.read(workspaceProvider.notifier);
        Finder select() => find.descendant(
          of: find.byType(ConsoleView),
          matching: find.byTooltip('Where the queries run'),
        );
        // The pill reads `source / schema`.
        String shown() => tester
            .widgetList<Text>(
              find.descendant(of: select(), matching: find.byType(Text)),
            )
            .last
            .data!;

        final tab = workspace.openConsole(mariadb);
        await tester.pumpAndSettle();
        expect(shown(), 'shop');
        await tester.tap(select());
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceRow, 'staging'));
        await tester.pumpAndSettle();
        expect(shown(), 'staging');
        code(tester).text = 'SELECT 1';
        await tester.pump();
        await tester.tap(find.byIcon(Icons.fast_forward));
        await tester.pumpAndSettle();
        // The fake is the schema reader's connection too, which reads the
        // routines' parameters for the editor's hints.
        expect(fake.executed.where((s) => !s.contains('information_schema')), [
          'USE `staging`',
          'SELECT 1',
        ]);
        expect(db.consoleSchema(tab.id), 'staging');

        await tester.tap(
          find.descendant(
            of: find.byType(ConsoleOutput),
            matching: find.text('History'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('${mariadb.name} · staging'),
          findsNWidgets(2),
          reason: 'in the list and over the chosen query',
        );

        workspace
          ..close(tab.id)
          ..openTableConsole(mariadb, 'daily', schema: 'analytics');
        await tester.pumpAndSettle();
        expect(shown(), 'analytics');
      });

      testDesktop('a database is dropped from its menu after asking, the '
          'default one with a word about it', (tester) async {
        fake.changesOneRow = (_) => true;
        db.saveProfile(
          mariadb.copyWith(shownSchemas: () => const ['analytics']),
        );
        final container = await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();

        Future<void> openDialog(String name) async {
          await tester.tap(schemaRow(name), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Drop…'));
          await tester.pumpAndSettle();
          expect(find.text('Drop database $name?'), findsOneWidget);
        }

        const isDefault = 'default database';
        await openDialog('analytics');
        expect(find.textContaining(isDefault), findsNothing);
        expect(find.byType(CheckboxListTile), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(fake.executed, isEmpty, reason: 'Enter is on Cancel');

        await openDialog('shop');
        expect(find.textContaining(isDefault), findsOneWidget);
        fake.schemas = const ['analytics', 'staging'];
        await tester.tap(find.widgetWithText(FilledButton, 'Drop'));
        await tester.pumpAndSettle();
        expect(fake.executed, ['DROP DATABASE `shop`']);
        expect(schemaRow('shop'), findsNothing);
        expect(schemaRow('analytics'), findsOneWidget);
        expect(container.read(profilesProvider).single.database, isNull);

        container
            .read(profilesProvider.notifier)
            .setReadOnly(mariadb.id, readOnly: true);
        await tester.pumpAndSettle();
        await tester.tap(schemaRow('analytics'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        final drop = tester.widget<ChoiceRow>(
          find.widgetWithText(ChoiceRow, 'Drop…'),
        );
        expect((drop.enabled, drop.detail), (false, 'read-only'));
      });

      testDesktop('a default database is the only one shown at first', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(schemaRow('shop'), findsOneWidget);
        expect(schemaRow('analytics'), findsNothing);
        expect(find.text('1 of 3'), findsOneWidget);
      });

      Finder picker() => find.byWidgetPredicate((w) => w is CheckMenu);
      Finder boxes() =>
          find.descendant(of: picker(), matching: find.byType(Checkbox));
      List<bool?> ticks(WidgetTester tester) => [
        for (final box in tester.widgetList<Checkbox>(boxes())) box.value,
      ];

      testDesktop('the count opens a searchable list that adds databases', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 of 3'));
        await tester.pumpAndSettle();

        // The shown database first, then all of them.
        expect(find.text('Shown databases'), findsOneWidget);
        expect(ticks(tester), [true, false, true, false]);
        final shop = tester.widget<Checkbox>(boxes().first);
        expect(shop.onChanged, isNull, reason: 'the default stays');

        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          'STA',
        );
        await tester.pumpAndSettle();
        expect(boxes(), findsOneWidget);
        await tester.tap(boxes());
        await tester.pumpAndSettle();
        expect(db.profiles().single.shownSchemas, ['staging']);

        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          '',
        );
        await tester.pumpAndSettle();
        expect(ticks(tester), [
          true,
          false,
          true,
          true,
        ], reason: 'a ticked database keeps its place');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(picker(), findsNothing);
        expect(schemaRow('staging'), findsOneWidget);
        expect(schemaRow('analytics'), findsNothing);
        expect(find.text('2 of 3'), findsOneWidget);
        expect(
          tester.getTopLeft(schemaRow('shop')).dy,
          lessThan(tester.getTopLeft(schemaRow('staging')).dy),
        );
        expect(schemaRow('default'), findsOneWidget);
      });

      testDesktop('all databases found are ticked or unticked at once, the '
          'default kept', (tester) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 of 3'));
        await tester.pumpAndSettle();
        Finder button(String label) => find.descendant(
          of: picker(),
          matching: find.widgetWithText(TextButton, label),
        );

        await tester.tap(button('Select all'));
        await tester.pumpAndSettle();
        expect(db.profiles().single.shownSchemas, ['analytics', 'staging']);
        expect(
          tester.widget<TextButton>(button('Select all')).onPressed,
          isNull,
        );

        // Only the ones the search finds.
        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          'STA',
        );
        await tester.pumpAndSettle();
        await tester.tap(button('Deselect all'));
        await tester.pumpAndSettle();
        expect(db.profiles().single.shownSchemas, ['analytics']);

        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          '',
        );
        await tester.pumpAndSettle();
        await tester.tap(button('Deselect all'));
        await tester.pumpAndSettle();
        expect(db.profiles().single.shownSchemas, isEmpty);
        expect(
          ticks(tester).where((t) => t ?? false),
          hasLength(2),
          reason: 'the default, in both lists',
        );
      });

      testDesktop('the list opens under the count at any interface scale', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null, scale: 1.5);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        final count = tester.getRect(find.text('1 of 3'));
        await tester.tap(find.text('1 of 3'));
        await tester.pumpAndSettle();
        final list = tester.getRect(picker());
        expect(list.top, closeTo(count.bottom, 12));
        expect(list.left, closeTo(count.left, 12));
      });

      testDesktop('a tab names the database only when several are shown', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        final container = await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        container
            .read(workspaceProvider.notifier)
            .openTable(db.profiles().single, 'orders', schema: 'shop');
        await tester.pumpAndSettle();
        // In the list of tabs, not the table's heading.
        Finder tabText(String text) => find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is FocusBlock && w.kind == WorkspaceBlock.tabs,
          ),
          matching: find.text(text),
        );
        expect(tabText('orders'), findsOneWidget);
        expect(tabText('shop.orders'), findsNothing);

        container.read(profilesProvider.notifier).showSchemas(mariadb.id, [
          'staging',
        ]);
        await tester.pumpAndSettle();
        expect(tabText('shop.orders'), findsOneWidget);
      });

      testDesktop('without a default database every one is shown', (
        tester,
      ) async {
        db.saveProfile(
          const ConnectionProfile(
            id: ProfileId('mariadb:2'),
            name: 'any',
            driver: .mariadb,
            host: 'db.local',
            port: 3306,
            user: 'reader',
          ),
        );
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(schemaRow('analytics'), findsOneWidget);
        expect(find.text('3 of 3'), findsOneWidget);
      });
    });

    testDesktop('closing a tab closes its connection', (tester) async {
      final container = await pumpApp(tester);
      await tester.tap(find.byTooltip('Close (Ctrl+F4)'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
      expect(fake.closed, isTrue);
    });

    testDesktop('a tab\'s menu closes, pins and reopens tabs', (tester) async {
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      final console = container.read(workspaceProvider).tabs.single;
      workspace.openSettings();
      await tester.pumpAndSettle();
      // Stops short of settling: the flash of a moved tab is still on.
      Future<void> pick(String item) async {
        await tester.tapAt(
          tester.getCenter(find.byIcon(Icons.terminal)),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      Color tileColor() => tester
          .widget<Material>(
            find
                .ancestor(
                  of: find.byIcon(Icons.terminal),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;

      expect(tileColor().a, 0);
      await pick('Pin Tab');
      expect(container.read(workspaceProvider).isPinned(console.id), isTrue);
      expect(tileColor().a, greaterThan(0), reason: 'the moved tab flashes');
      await tester.pumpAndSettle();
      expect(tileColor().a, 0);
      expect(find.byTooltip('Unpin'), findsOneWidget);

      await pick('Close All Tabs');
      expect(container.read(workspaceProvider).tabs, [console]);

      await pick('Reopen Closed Tab');
      expect(container.read(workspaceProvider).tabs, hasLength(2));
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());

      await tester.tap(find.byTooltip('Unpin'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).pinned, isEmpty);
      expect(find.byTooltip('Unpin'), findsNothing);

      await pick('Pin Tab');
      await tester.pumpAndSettle();
      await tester.tapAt(
        // The settings tab's icon, not the settings button's.
        tester.getCenter(
          find.byWidgetPredicate(
            (w) =>
                w is Icon && w.icon == Icons.settings_outlined && w.size == 15,
          ),
        ),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Pin Tab'), findsOneWidget);
      expect(
        find.text('Unpin All Tabs'),
        findsNothing,
        reason: 'offered on pinned tabs only',
      );
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      await pick('Unpin All Tabs');
      expect(container.read(workspaceProvider).pinned, isEmpty);
      expect(tileColor().a, greaterThan(0), reason: 'unpinned tabs flash');
      await tester.pumpAndSettle();
    });

    testDesktop('middle-clicking a tab closes it', (tester) async {
      final container = await pumpApp(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.terminal)),
        kind: .mouse,
        buttons: kMiddleMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
    });
  });
}
