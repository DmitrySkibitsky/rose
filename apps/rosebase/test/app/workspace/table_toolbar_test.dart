import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/transposed_table.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/editor/completion_field.dart';
import 'package:rosebase/features/editor/completion_list.dart';
import 'package:rosebase/features/editor/sql_highlight.dart';
import 'package:rosebase/features/query/pending_changes_bar.dart';
import 'package:rosebase/features/query/rows_toolbar.dart';
import 'package:rosebase/features/query/table_data_view.dart';
import 'package:rosebase/features/query/table_panel.dart';
import 'package:rosebase/features/results/result_side_panel.dart';
import 'package:rosebase/grid/cell_editor.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';
import '../../support/grid.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('table toolbar', () {
    /// Opens the people table in a tab and shows two of its rows.
    Future<ProviderContainer> openPeople(
      WidgetTester tester, {
      List<Override> overrides = const [],
      double scale = 1,
    }) async {
      final container = await pumpApp(
        tester,
        overrides: overrides,
        scale: scale,
      );
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> chooseFromMenu(
      WidgetTester tester,
      Finder button,
      String item,
    ) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text(item).last);
      await tester.pumpAndSettle();
    }

    testDesktop('a band over the rows counts the changes waiting, and '
        'reverts them', (tester) async {
      final container = await openPeople(tester);
      expect(find.byType(PendingChangesBar), findsOneWidget);
      expect(find.text('Revert'), findsNothing);
      final tab = container.read(workspaceProvider).active! as TableTab;
      final editor = tableEditorProvider(tableEditorKeyOf(tab));
      container.read(editor.notifier).setValue(0, 1, 'Ann B');
      await tester.pumpAndSettle();
      Finder count() => find.textContaining(
        '1 unsaved change  ·  1 cell',
        findRichText: true,
      );
      expect(count(), findsOneWidget);
      await tester.tap(find.text('Revert'));
      await tester.pumpAndSettle();
      expect(container.read(editor).hasChanges, isFalse);
      expect(count(), findsNothing);
    });

    testDesktop('the side panel shows the table\'s structure, the '
        'tables it refers to and those that refer to it', (tester) async {
      fake.structures = const {
        'people': TableStructure(
          name: 'people',
          columns: [
            ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
            ColumnDef(name: 'team_id', type: 'INTEGER'),
          ],
          keys: [
            KeyDef(name: 'pk', columns: ['id'], primary: true),
          ],
          foreignKeys: [
            ForeignKeyDef(
              name: 'fk_team',
              columns: ['team_id'],
              targetTable: 'teams',
              targetColumns: ['id'],
              onDelete: .cascade,
            ),
          ],
        ),
        'pets': TableStructure(
          name: 'pets',
          foreignKeys: [
            ForeignKeyDef(
              name: 'fk_owner',
              columns: ['owner_id'],
              targetTable: 'people',
              targetColumns: ['id'],
              onDelete: .setNull,
            ),
          ],
        ),
      };
      await openPeople(tester);
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      final panel = find.byType(ResultSidePanel);
      await tester.tap(
        find.descendant(of: panel, matching: find.text('Structure')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: panel, matching: find.text('2 columns')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('team_id')),
        findsOneWidget,
      );
      expect(find.byTooltip('Primary key'), findsOneWidget);
      expect(find.byTooltip('Foreign key'), findsOneWidget);

      await tester.tap(
        find.descendant(of: panel, matching: find.text('Relations')),
      );
      await tester.pumpAndSettle();
      expect(find.text('REFERENCES'), findsOneWidget);
      expect(find.text('team_id → teams(id)'), findsOneWidget);
      expect(
        find.text('ON DELETE CASCADE · ON UPDATE NO ACTION'),
        findsOneWidget,
      );
      expect(find.text('REFERENCED BY'), findsOneWidget);
      expect(find.text('pets(owner_id) → id'), findsOneWidget);
      expect(
        find.text('ON DELETE SET NULL · ON UPDATE NO ACTION'),
        findsOneWidget,
      );
    });

    testDesktop('the Relations tab of a table without keys either way says '
        'so', (tester) async {
      fake.structures = const {'people': TableStructure(name: 'people')};
      await openPeople(tester);
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ResultSidePanel),
          matching: find.text('Relations'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No table refers to this one, and it refers to none.'),
        findsOneWidget,
      );
    });

    testDesktop('with the setting on, submitting first shows the '
        'statements and writes them once confirmed', (tester) async {
      db.setSetting('confirm_submit', 'true');
      final container = await openPeople(tester);
      final tab = container.read(workspaceProvider).active! as TableTab;
      final editor = tableEditorProvider(tableEditorKeyOf(tab));
      container.read(editor.notifier).setValue(0, 1, 'Ann B');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Run 1 statement?'), findsOneWidget);
      expect(find.textContaining("'Ann B'"), findsOneWidget);
      expect(container.read(editor).hasChanges, isTrue, reason: 'not yet');

      await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
      await tester.pumpAndSettle();
      expect(find.text('Run 1 statement?'), findsNothing);
      // The write begins: its transaction first.
      expect(fake.lastSql, 'BEGIN');
    });

    testDesktop('the table\'s heading shows its row count once counted', (
      tester,
    ) async {
      await openPeople(tester);
      expect(
        find.descendant(
          of: find.byType(TableDataView),
          matching: find.text('2 rows'),
        ),
        findsOneWidget,
      );
    });

    testDesktop('WHERE and ORDER BY go into the query on Enter', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.enterText(
        find.widgetWithText(TextField, 'ORDER BY'),
        'name DESC',
      );
      await tester.testTextInput.receiveAction(.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 ORDER BY name DESC\nLIMIT 1001',
      );
    });

    Finder whereField() => find.byType(CompletionField).first;
    Finder orderByField() => find.byType(CompletionField).last;

    TextEditingController fieldText(WidgetTester tester, Finder field) => tester
        .widget<TextField>(
          find.descendant(of: field, matching: find.byType(TextField)),
        )
        .controller!;

    testDesktop('a sort icon writes ORDER BY and applies it', (tester) async {
      await openPeople(tester);
      Future<void> clickSort(int column, {bool shift = false}) async {
        final render = tester.allRenderObjects
            .whereType<RenderDataGrid>()
            .single;
        if (shift) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth + render.sortIconLeft(column) + 2,
              render.style.headerHeight / 2,
            ),
          ),
        );
        if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
          ..finish(rows: 2);
        await tester.pumpAndSettle();
      }

      String orderBy() => fieldText(tester, orderByField()).text;

      await clickSort(1);
      expect(orderBy(), 'name ASC');
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name ASC\nLIMIT 1001',
      );
      await clickSort(0, shift: true);
      expect(orderBy(), 'name ASC, id ASC');
      await clickSort(1);
      expect(orderBy(), 'name DESC', reason: 'without Shift it sorts alone');
      await clickSort(1);
      expect(orderBy(), '');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 1001');
    });

    testDesktop('the view menu transposes the rows, and edits reach them', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final tab = container.read(workspaceProvider).active!;
      final editor = tableEditorProvider((
        tabId: tab.id,
        profileId: db.profiles().single.id,
        schema: null,
        table: 'people',
      ));
      DataGrid grid() => tester.widget<DataGrid>(find.byType(DataGrid));

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      expect(grid().data, isA<TransposedTable>());
      expect([for (final c in grid().data.columns) c.name], ['1', '2']);
      expect([for (final c in grid().rowHeaders!) c.name], ['id', 'name']);
      expect(grid().data.format(1, 1), 'Bo');
      expect(grid().onRowHeaderMenu, isNotNull);
      expect(grid().columnSorts, isNull);

      grid().onEditCell!((row: 1, column: 1), 'Bea');
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(1, 1), 'Bea');
      expect(grid().data.format(1, 1), 'Bea');

      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      await tester.tapAt(cellCenter(tester, 0, 1));
      await tester.pumpAndSettle();
      final side = tester.widget<ResultSidePanel>(find.byType(ResultSidePanel));
      expect(side.cell, (row: 1, column: 0));

      // A field of the record goes to that column of the result, a row
      // of the turned grid.
      await tester.tap(find.text('Bea'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ResultSidePanel>(find.byType(ResultSidePanel)).cell,
        (row: 1, column: 1),
      );

      // The selected column is the second row of the result.
      await tester.tap(find.byTooltip(RegExp('^Delete or restore')));
      await tester.pumpAndSettle();
      final edited = container.read(editor).table!;
      expect(edited.changeAt(1, 0), CellChange.deleted);
      expect(edited.changeAt(0, 0), CellChange.none);

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      expect(grid().data, isNot(isA<TransposedTable>()));
      expect(grid().rowHeaders, isNull);
    });

    testDesktop('a field of the record edits the result as its cell in the '
        'grid does, turned or not', (tester) async {
      final container = await openPeople(tester);
      final tab = container.read(workspaceProvider).active!;
      final editor = tableEditorProvider((
        tabId: tab.id,
        profileId: db.profiles().single.id,
        schema: null,
        table: 'people',
      ));
      await tester.tapAt(cellCenter(tester, 1, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(CellEditor),
          matching: find.byType(TextField),
        ),
        'Bea',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(1, 1), 'Bea');
      expect(container.read(editor).table!.changeAt(1, 1), CellChange.modified);

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      await tester.tapAt(cellCenter(tester, 0, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ann'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(CellEditor),
          matching: find.byType(TextField),
        ),
        'Ada',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(0, 1), 'Ada');
    });

    testDesktop('the side panel takes a width dragged from its edge and keeps '
        'it, and the grid its selection', (tester) async {
      await openPeople(tester);
      await tester.tapAt(cellCenter(tester, 1, 1));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      final panel = find.byType(ResultSidePanel);
      expect(tester.widget<ResultSidePanel>(panel).cell, (row: 1, column: 1));

      final width = tester.getSize(panel).width;
      final edge = tester.getRect(panel).centerLeft - const Offset(3, 0);
      final drag = await tester.startGesture(edge);
      await drag.moveBy(const Offset(-60, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, closeTo(width + 60, 1));

      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, closeTo(width + 60, 1));
    });

    testDesktop('a sort icon waits while changes are pending', (tester) async {
      await openPeople(tester);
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
      await tester.testTextInput.receiveAction(.done);
      await tester.pumpAndSettle();
      final before = fake.executed.length;

      final render = tester.allRenderObjects.whereType<RenderDataGrid>().single;
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.gutterWidth + render.sortIconLeft(1) + 2,
            render.style.headerHeight / 2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, hasLength(before));
      expect(fieldText(tester, orderByField()).text, isEmpty);
      expect(
        find.text('Submit or revert the changes to sort the rows'),
        findsOneWidget,
      );
    });

    Finder suggestion(String word) => find.descendant(
      of: find.byType(CompletionList),
      matching: find.text(word),
    );

    testDesktop('WHERE lists the columns and Enter inserts one', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(whereField(), 'id > 1 AND na');
      await tester.pump();
      expect(suggestion('name'), findsOneWidget);
      expect(suggestion('TEXT'), findsOneWidget);
      fake.executed.clear();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(fieldText(tester, whereField()).text, 'id > 1 AND name');
      expect(find.byType(CompletionList), findsNothing);
      expect(fake.executed, isEmpty);

      await tester.testTextInput.receiveAction(.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 AND name\nLIMIT 1001',
      );
    });

    testDesktop('ORDER BY completes on Tab and Escape closes the list', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(orderByField(), 'na');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(fieldText(tester, orderByField()).text, 'name');

      await tester.enterText(orderByField(), 'name DESC, i');
      await tester.pump();
      expect(suggestion('id'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byType(CompletionList), findsNothing);
      await tester.testTextInput.receiveAction(.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name DESC, i\nLIMIT 1001',
      );
    });

    RenderDataGrid tableGrid(WidgetTester tester) =>
        tester.allRenderObjects.whereType<RenderDataGrid>().single;

    List<String> gridColumns(WidgetTester tester) => [
      for (final c in tableGrid(tester).data.columns) c.name,
    ];

    /// Opens [column]'s header menu with a secondary click and picks
    /// [item], or leaves the menu open without one.
    Future<void> headerMenu(
      WidgetTester tester,
      int column, [
      String? item,
    ]) async {
      final render = tableGrid(tester);
      final layout = render.columnLayout;
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.gutterWidth + layout.startOf(column) + 8,
            render.style.headerHeight / 2,
          ),
        ),
        buttons: kSecondaryButton,
        kind: .mouse,
      );
      await tester.pumpAndSettle();
      if (item == null) return;
      await tester.tap(find.text(item).last);
      await tester.pumpAndSettle();
    }

    testDesktop('a transposed grid opens a column\'s menu from its row', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      List<String> rowNames() => [
        for (final c
            in tester.widget<DataGrid>(find.byType(DataGrid)).rowHeaders!)
          c.name,
      ];
      Future<void> rowMenu(int row) async {
        final render = tableGrid(tester);
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth / 2,
              render.style.headerHeight + (row + 0.5) * render.style.rowHeight,
            ),
          ),
          buttons: kSecondaryButton,
          kind: .mouse,
        );
        await tester.pumpAndSettle();
      }

      await rowMenu(0);
      expect(find.text('Hide Column'), findsOneWidget);
      expect(find.text('Pin Column'), findsNothing);
      await tester.tap(find.text('Hide Column'));
      await tester.pumpAndSettle();
      expect(rowNames(), ['name']);
      expect(tableGrid(tester).data.format(0, 1), 'Bo');

      await rowMenu(0);
      await tester.tap(find.text('Show All Columns'));
      await tester.pumpAndSettle();
      expect(rowNames(), ['id', 'name']);

      await headerMenu(tester, 1);
      expect(find.text('Fit Columns to Window'), findsOneWidget);
      expect(find.text('Hide Column'), findsNothing);
    });

    testDesktop('a transposed grid sorts from its rows\' icons', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      DataGrid grid() => tester.widget<DataGrid>(find.byType(DataGrid));
      expect(grid().rowSorts, [null, null]);

      final render = tableGrid(tester);
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.rowSortIconLeft(1) + 2,
            render.style.headerHeight + 1.5 * render.style.rowHeight,
          ),
        ),
      );
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      expect(fieldText(tester, orderByField()).text, 'name ASC');
      expect(grid().rowSorts, [
        null,
        (direction: SortDirection.ascending, order: null),
      ]);
      expect(grid().data, isA<TransposedTable>());
    });

    testDesktop("a header's menu hides and shows columns", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 0, 'Hide Column');
      expect(gridColumns(tester), ['name']);
      expect(tableGrid(tester).data.format(1, 0), 'Bo');

      await headerMenu(tester, 0);
      expect(
        find.text('Hide Column'),
        findsOneWidget,
        reason: 'the last column cannot be hidden, but the item shows',
      );
      await tester.tap(find.text('Show All Columns'));
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['id', 'name']);

      await headerMenu(tester, 1, 'Hide Other Columns');
      expect(gridColumns(tester), ['name']);
    });

    testDesktop("a header's menu pins a column at the left", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 1, 'Pin Column');
      expect(gridColumns(tester), ['name', 'id']);
      expect(tableGrid(tester).pinnedColumns, 1);

      await headerMenu(tester, 0, 'Unpin Column');
      expect(gridColumns(tester), ['id', 'name']);
      expect(tableGrid(tester).pinnedColumns, 0);

      await headerMenu(tester, 0);
      expect(
        find.text('Unpin All Columns'),
        findsNothing,
        reason: 'shown only with pinned columns',
      );
      await tester.tap(find.text('Pin Columns Up to Here'));
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['id', 'name']);
      expect(tableGrid(tester).pinnedColumns, 1);

      await headerMenu(tester, 1, 'Pin Column');
      await headerMenu(tester, 0, 'Unpin All Columns');
      expect(tableGrid(tester).pinnedColumns, 0);
    });

    testDesktop('a pinned or unpinned column flashes where it went', (
      tester,
    ) async {
      await openPeople(tester);
      Set<int>? flashing() => tableGrid(tester).columnFlash?.value?.columns;
      Future<void> pick(int column, String item) async {
        await headerMenu(tester, column);
        await tester.tap(find.text(item).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      await pick(1, 'Pin Column');
      expect(gridColumns(tester), ['name', 'id']);
      expect(flashing(), {0});
      await tester.pumpAndSettle();
      expect(flashing(), isNull);

      await pick(0, 'Unpin Column');
      expect(gridColumns(tester), ['id', 'name']);
      expect(flashing(), {1});
      await tester.pumpAndSettle();
    });

    testDesktop("a header's menu shows icons and separates its groups", (
      tester,
    ) async {
      await openPeople(tester);
      await headerMenu(tester, 0);
      final menu = find.byType(ChoicePanel);
      expect(
        find.descendant(
          of: menu,
          matching: find.byIcon(Icons.push_pin_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: menu, matching: find.byIcon(Icons.arrow_downward)),
        findsOneWidget,
      );
      // Name | pinning | hiding | widths | sorting | structure.
      expect(
        find.descendant(of: menu, matching: find.byType(Divider)),
        findsNWidgets(5),
      );

      await tester.enterText(
        find.descendant(of: menu, matching: find.byType(TextField)),
        'col',
      );
      await tester.pump();
      expect(
        find.descendant(of: menu, matching: find.byType(Divider)),
        findsNothing,
        reason: 'a search mixes the groups',
      );
    });

    testDesktop('the column arrangement stays for the next page of rows', (
      tester,
    ) async {
      await openPeople(tester);
      await headerMenu(tester, 0, 'Hide Column');
      await tester.tap(find.byTooltip(RegExp('^Reload')));
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(3, 'Cy')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['name']);
      expect(tableGrid(tester).data.format(0, 0), 'Cy');
    });

    testDesktop('an edit in a moved column changes that column', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await headerMenu(tester, 1, 'Pin Column');
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 0));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await tester.testTextInput.receiveAction(.done);
      await tester.pumpAndSettle();
      final tab = container.read(workspaceProvider).active!;
      final edited = container
          .read(
            tableEditorProvider((
              tabId: tab.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )),
          )
          .table!;
      expect(edited.format(0, 1), 'Anna');
      expect(edited.format(0, 0), '1');
      expect(tableGrid(tester).data.format(0, 0), 'Anna');
    });

    testDesktop("a header's menu sorts on its column", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 1, 'ORDER BY Descending');
      expect(fieldText(tester, orderByField()).text, 'name DESC');
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name DESC\nLIMIT 1001',
      );
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(2, 'Bo'), (1, 'Ann')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      await headerMenu(tester, 1, 'ORDER BY Ascending');
      expect(fieldText(tester, orderByField()).text, 'name ASC');
    });

    testDesktop("a header's menu copies the column name", (tester) async {
      String? clipboard;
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
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openPeople(tester);
      await headerMenu(tester, 1, 'Copy Column Name');
      expect(clipboard, 'name');
    });

    testDesktop("a header's menu opens the table's one structure tab at its "
        'column', (tester) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      await headerMenu(tester, 1, 'Modify Column…');
      final structure = container.read(workspaceProvider).active;
      expect(
        structure,
        isA<StructureTab>().having((t) => t.table, 'table', 'people').having(
          (t) => t.target,
          'target',
          (kind: StructureKind.column, name: 'name'),
        ),
      );

      container.read(workspaceProvider.notifier).activate(table.id);
      await tester.pumpAndSettle();
      await headerMenu(tester, 0, 'Modify Column…');
      expect(
        container.read(workspaceProvider).active,
        isA<StructureTab>().having((t) => t.id, 'id', structure!.id).having(
          (t) => t.target,
          'target',
          (kind: StructureKind.column, name: 'id'),
        ),
      );
      expect(
        container.read(workspaceProvider).tabs.whereType<StructureTab>(),
        hasLength(1),
      );
    });

    testDesktop("a view's header menu has no item to modify the column", (
      tester,
    ) async {
      fake.details = {...fake.details, 'top_people': fake.details['people']!};
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'top_people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      await headerMenu(tester, 1);
      expect(find.text('Copy Column Name'), findsOneWidget);
      expect(find.text('Modify Column…'), findsNothing);
    });

    testDesktop("a header's menu opens at the pointer at any scale", (
      tester,
    ) async {
      await openPeople(tester, scale: 1.5);
      final render = tableGrid(tester);
      final at = render.localToGlobal(
        Offset(
          render.gutterWidth + render.columnLayout.startOf(1) + 8,
          render.style.headerHeight / 2,
        ),
      );
      await headerMenu(tester, 1);
      final menu = tester.getRect(find.byType(ChoicePanel));
      expect(menu.top - at.dy, inInclusiveRange(0, 8));
      expect(menu.left - at.dx, inInclusiveRange(-1, 8));
    });

    testDesktop('the column list opens under its field at any scale', (
      tester,
    ) async {
      await openPeople(tester, scale: 1.5);
      await tester.enterText(whereField(), 'n');
      await tester.pump();
      final field = tester.getRect(whereField());
      final list = tester.getRect(find.byType(CompletionList));
      expect(list.top, closeTo(field.bottom, 1));
      expect(list.left, closeTo(field.left, 1));

      await tester.tap(suggestion('name'));
      await tester.pump();
      expect(fieldText(tester, whereField()).text, 'name');
    });

    testDesktop('WHERE and ORDER BY highlight SQL', (tester) async {
      await openPeople(tester);
      expect(fieldText(tester, whereField()), isA<SqlHighlightController>());
      expect(fieldText(tester, orderByField()), isA<SqlHighlightController>());
    });

    testDesktop('a table without rows shows its columns and says so', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name'], kinds: [.integer, .text]))
        ..finish();
      await tester.pumpAndSettle();
      final grid = find.descendant(
        of: find.byType(TableDataView),
        matching: find.byType(DataGrid),
      );
      expect(tester.widget<DataGrid>(grid).data.columns.map((c) => c.kind), [
        ColumnKind.integer,
        ColumnKind.text,
      ]);
      expect(find.text('No rows'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id < 0');
      await tester.testTextInput.receiveAction(.done);
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..finish();
      await tester.pumpAndSettle();
      expect(find.text('No rows match the filter'), findsOneWidget);
    });

    testDesktop('pages go forward and back, and the last one is counted', (
      tester,
    ) async {
      db.setSetting('page_size', '100');
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      Future<void> page(int from, int rows) async {
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(
            QueryRows(
              people([for (var i = from; i < from + rows; i++) (i, 'p$i')]),
            ),
          )
          ..finish(rows: rows);
        await tester.pumpAndSettle();
      }

      Future<void> press(String tooltip) async {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }

      bool enabled(String tooltip) =>
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byTooltip(tooltip),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed !=
          null;

      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101');
      await page(1, 101);
      expect(find.text('1-100'), findsOneWidget);
      expect(find.text('of 101+'), findsOneWidget);
      expect(enabled('Previous page'), isFalse);

      await press('Next page');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101 OFFSET 100');
      expect(find.text('Running…'), findsNothing);
      expect(
        find.byType(DataGrid),
        findsOneWidget,
        reason: 'the shown page stays while the next one loads',
      );
      expect(find.text('1-100…'), findsOneWidget);
      await page(101, 30);
      expect(find.text('101-130'), findsOneWidget);
      expect(find.text('of 130'), findsOneWidget);
      expect(
        (enabled('Next page'), enabled('Last page')),
        (false, false),
        reason: 'this is the last page',
      );

      await press('First page');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101');
      await page(1, 101);
      expect(
        find.text('of 130'),
        findsOneWidget,
        reason: 'the row count is known',
      );

      // A new filter forgets the count; the last page needs one.
      await tester.enterText(whereField(), 'id > 0');
      await tester.testTextInput.receiveAction(.done);
      await tester.pumpAndSettle();
      await page(1, 101);
      expect(find.text('of 101+'), findsOneWidget);
      await tester.tap(find.byTooltip('Last page'));
      await tester.pump();
      expect(fake.lastSql, 'SELECT COUNT(*) FROM "people" WHERE id > 0');
      final count = ResultChunkBuilder(['count']);
      count.columns[0].addInt(250);
      fake
        ..emit(const QueryColumns(['count']))
        ..emit(QueryRows(count.build()))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 0\nLIMIT 101 OFFSET 200',
      );
      await page(201, 50);
      expect(find.text('201-250'), findsOneWidget);
      expect(find.text('of 250'), findsOneWidget);
    });

    testDesktop('the range opens the page size, for this tab only', (
      tester,
    ) async {
      await openPeople(tester);
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2'), findsOneWidget);
      await chooseFromMenu(tester, find.text('1-2'), '500');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 501');
      expect(db.setting('page_size'), isNull);
    });

    testDesktop('auto-refresh reloads on schedule until turned off', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('Auto-refresh'), 'Every 5 s');
      fake.executed.clear();
      await tester.pump(const Duration(seconds: 5));
      expect(fake.executed, ['SELECT * FROM "people"\nLIMIT 1001']);
      fake.finish();
      await tester.pumpAndSettle();

      await chooseFromMenu(
        tester,
        find.byTooltip('Auto-refresh every 5 s'),
        'Off',
      );
      await tester.pump(const Duration(seconds: 10));
      expect(fake.executed, hasLength(1));
    });

    Finder panel() => find.byType(TableToolPanel);

    /// The editor of the console shown in the table tab's panel.
    CodeLineEditingController panelCode(WidgetTester tester) => tester
        .widget<CodeEditor>(
          find.descendant(of: panel(), matching: find.byType(CodeEditor)),
        )
        .controller!;

    testDesktop('DDL opens over the grid with the statements, in no new tab', (
      tester,
    ) async {
      fake.ddl = 'CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT);';
      final container = await openPeople(tester);
      final tabs = container.read(workspaceProvider).tabs;
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      expect(panel(), findsOneWidget);
      expect(panelCode(tester).text, fake.ddl);
      expect(container.read(workspaceProvider).tabs, tabs);
      // Over the grid, as wide as it: the grid keeps its height.
      expect(
        tester.getRect(panel()).overlaps(tester.getRect(find.byType(DataGrid))),
        isTrue,
      );
      expect(
        tester.getSize(panel()).width,
        tester.getSize(find.byType(DataGrid)).width,
      );

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(panel(), findsNothing);
    });

    testDesktop('a width change lays the table tab out without building it', (
      tester,
    ) async {
      await openPeople(tester);
      var toolbarBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is RowsToolbar) toolbarBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      for (var width = 1500.0; width > 1400; width -= 20) {
        tester.view.physicalSize = Size(width, 1000);
        await tester.pump();
      }
      expect(toolbarBuilds, 0);
    });

    testDesktop('the panel grows only once the pointer is back at its edge', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      final top = tester.getRect(panel()).top;
      final drag = await tester.startGesture(Offset(400, top + 2));
      // Far below the smallest height: the panel stops there.
      await drag.moveBy(const Offset(0, 300));
      await tester.pump();
      await drag.moveBy(const Offset(0, 300));
      await tester.pump();
      final lowest = tester.getRect(panel()).top;
      // Back up, but still below the edge: the panel stays.
      await drag.moveBy(const Offset(0, -100));
      await tester.pump();
      expect(tester.getRect(panel()).top, lowest);
      // Above the edge it follows the pointer.
      await drag.moveTo(Offset(400, lowest - 50 + 2));
      await tester.pump();
      expect(tester.getRect(panel()).top, closeTo(lowest - 50, 1));
      await drag.up();
      await tester.pumpAndSettle();
    });

    testDesktop('the history opens over the grid, also with Ctrl+H', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final tabs = container.read(workspaceProvider).tabs;
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: panel(),
          matching: find.text('SELECT * FROM "people" LIMIT 1001'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DataGrid));
      await tester.pumpAndSettle();
      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(panel(), findsOneWidget);
      expect(container.read(workspaceProvider).tabs, tabs);
    });

    testDesktop('a tooltip goes when its button switches the tab', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      const tooltip = "Adds the query at the end of the table's console";
      final mouse = await tester.createGesture(kind: .mouse);
      addTearDown(mouse.removePointer);
      final button = find.text('To console');
      await mouse.addPointer(location: tester.getCenter(button));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(tooltip), findsOneWidget);

      await mouse.down(tester.getCenter(button));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(find.text('people console'), findsOneWidget);
      // The tooltip is in the overlay, under the hidden tab in the tree: a
      // finder that skips hidden widgets would miss it while it shows.
      expect(find.text(tooltip, skipOffstage: false), findsNothing);
    });

    testDesktop('a query from the table\'s history goes to its console', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('To console'));
      await tester.pumpAndSettle();
      expect(find.text('people console'), findsOneWidget);
      expect(code(tester).text, 'SELECT * FROM "people"\nLIMIT 1001;');

      // Typed text without a semicolon is closed with one; the query goes
      // on a new line after it.
      await typeSql(tester, 'SELECT 1');
      await tester.tap(find.text('people'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('To console'));
      await tester.pumpAndSettle();
      expect(
        code(tester).text,
        'SELECT 1;\nSELECT * FROM "people"\nLIMIT 1001;',
      );
      expect(
        container
            .read(workspaceProvider)
            .tabs
            .whereType<ConsoleTab>()
            .where((t) => t.target?.kind == .queries),
        hasLength(1),
      );
    });

    testDesktop('the changes panel follows the pending changes', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      final editor = container.read(
        tableEditorProvider((
          tabId: table.id,
          profileId: db.profiles().single.id,
          schema: null,
          table: 'people',
        )).notifier,
      );
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      editor.toggleDeleted([0]);
      await tester.pumpAndSettle();
      // Shown from the panel's own strip, without Preview.
      await tester.tap(
        find.descendant(of: panel(), matching: find.text('Changes')),
      );
      await tester.pumpAndSettle();
      const deleteAnn = 'DELETE FROM "people" WHERE "id" = \'1\';';
      expect(panelCode(tester).text, deleteAnn);

      editor.toggleDeleted([1]);
      await tester.pumpAndSettle();
      expect(
        panelCode(tester).text,
        '$deleteAnn\nDELETE FROM "people" WHERE "id" = \'2\';',
      );
      editor.revert();
      await tester.pumpAndSettle();
      expect(panelCode(tester).text, isEmpty);
    });

    testDesktop('changes that fail to run stay, with the rows', (tester) async {
      // A low panel, which a long error does not fit.
      db.setSetting('pane_size.tablePanel', '280');
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      container
          .read(
            tableEditorProvider((
              tabId: table.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )).notifier,
          )
          .toggleDeleted([0]);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      const delete = 'DELETE FROM "people" WHERE "id" = \'1\';';
      expect(panelCode(tester).text, delete);

      fake.executed.clear();
      await tester.tap(
        find.descendant(of: panel(), matching: find.byIcon(Icons.fast_forward)),
      );
      await tester.pump();
      final message = [
        'a foreign key constraint fails',
        for (var i = 0; i < 20; i++) 'detail $i',
      ].join('\n');
      fake.fail(
        SqlException(message, statementStart: 0, statementEnd: delete.length),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, [delete], reason: 'the rows are not read again');
      expect(panelCode(tester).text, delete);
      expect(find.text(message), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The error's start is in view: the editor gave way, not the result.
      expect(
        tester.getRect(find.text(message)).top,
        lessThan(tester.getRect(panel()).bottom - 40),
      );
    });

    testDesktop('the changes open over the grid, and running them reloads', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      void rename(String name) => container
          .read(
            tableEditorProvider((
              tabId: table.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )).notifier,
          )
          .setValue(0, 1, name);
      rename('Anna');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      const update =
          'UPDATE "people" SET "name" = \'Anna\' WHERE "id" = \'1\';';
      expect(panelCode(tester).text, update);

      fake.executed.clear();
      await tester.tap(
        find.descendant(of: panel(), matching: find.byIcon(Icons.fast_forward)),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, [update]);
      fake.finish(affected: 1);
      await tester.pumpAndSettle();
      expect(fake.executed, [update, 'SELECT * FROM "people"\nLIMIT 1001']);
      // Recorded in the table tab's history.
      expect(
        db.history(db.profiles().single.id, tabId: table.id).first.sql,
        update,
      );

      // A new preview replaces the console's text.
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Anna'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      rename('Ann');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      expect(panelCode(tester).text, contains("'Ann'"));
      expect(panelCode(tester).text, isNot(contains("'Anna'")));
    });

    testDesktop('export writes the rows to the chosen file', (tester) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_export_');
      addTearDown(() => dir.deleteSync(recursive: true));
      String? suggested;
      await openPeople(
        tester,
        overrides: [
          saveFileChooserProvider.overrideWithValue(({
            required suggestedName,
            required label,
            required extension,
          }) async {
            suggested = suggestedName;
            return '${dir.path}/$suggestedName';
          }),
        ],
      );
      await tester.tap(find.byTooltip('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV'));
      // The file is written with real I/O.
      await realIo(tester);
      await tester.pump();
      expect(suggested, 'people.csv');
      expect(
        File('${dir.path}/people.csv').readAsStringSync(),
        'id,name\n1,Ann\n2,Bo\n',
      );
    });

    for (final (answer, replaced) in [('Replace', true), ('Cancel', false)]) {
      testDesktop('export to an existing file asks first: $answer', (
        tester,
      ) async {
        final dir = Directory.systemTemp.createTempSync('rosebase_export_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/people.csv')..writeAsStringSync('old');
        await openPeople(
          tester,
          overrides: [
            saveFileChooserProvider.overrideWithValue(
              ({
                required suggestedName,
                required label,
                required extension,
              }) async => file.path,
            ),
          ],
        );
        await tester.tap(find.byTooltip('Export'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('CSV'));
        await tester.pumpAndSettle();
        expect(find.text('Replace people.csv?'), findsOneWidget);
        expect(file.readAsStringSync(), 'old');
        await tester.tap(find.text(answer));
        await realIo(tester);
        await tester.pumpAndSettle();
        expect(
          file.readAsStringSync(),
          replaced ? 'id,name\n1,Ann\n2,Bo\n' : 'old',
        );
      });
    }

    testDesktop('import adds the rows of a CSV file as new rows', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_import_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/more.csv')
        ..writeAsStringSync('NAME,id\nCy,3\n,4\n');
      await openPeople(
        tester,
        overrides: [
          openFileChooserProvider.overrideWithValue(
            ({
              required label,
              required extensions,
              required allFilesLabel,
            }) async => file.path,
          ),
        ],
      );
      await tester.tap(find.byTooltip('Import rows from a CSV or TSV file'));
      await realIo(tester);
      await tester.pumpAndSettle();
      final grid = tester.widget<DataGrid>(
        find.descendant(
          of: find.byType(TableDataView),
          matching: find.byType(DataGrid),
        ),
      );
      final data = grid.data;
      expect(data.rowCount, 4);
      expect([data.format(2, 0), data.format(2, 1)], ['3', 'Cy']);
      expect(data.isNull(3, 1), isTrue, reason: 'an empty field is NULL');
      expect(find.text('2'), findsOneWidget, reason: 'the submit badge');
    });
  });
}
