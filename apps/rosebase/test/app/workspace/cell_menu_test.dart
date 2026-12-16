import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/results/result_side_panel.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';
import '../../support/grid.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  /// Opens the people table in a tab and shows two of its rows.
  Future<ProviderContainer> openPeople(WidgetTester tester) async {
    final container = await pumpApp(tester);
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

  Future<void> rightClick(WidgetTester tester, Offset at) async {
    await tester.tapAt(at, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String item) async {
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  /// The item of the open menu with [label].
  Finder menuItem(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(ChoiceRow));

  bool enabled(WidgetTester tester, String label) =>
      tester.widget<ChoiceRow>(menuItem(label).first).enabled;

  EditedTable edited(ProviderContainer container) {
    final tab = container.read(workspaceProvider).tabs.last as TableTab;
    return container
        .read(
          tableEditorProvider((
            tabId: tab.id,
            profileId: tab.profile.id,
            schema: tab.schema,
            table: tab.table,
          )),
        )
        .table!;
  }

  group('cell menu', () {
    testDesktop('a right click on a cell offers what can be done to it', (
      tester,
    ) async {
      await openPeople(tester);
      await rightClick(tester, cellCenter(tester, 0, 1));
      for (final label in [
        'Copy',
        'Copy as',
        'Edit cell',
        'Set NULL',
        'Filter by value',
        'Show value',
        'Add row',
        'Duplicate row',
        'Delete row',
      ]) {
        expect(menuItem(label), findsOneWidget, reason: label);
      }
      expect(enabled(tester, 'Edit cell'), isTrue);
      expect(
        enabled(tester, 'Revert values'),
        isFalse,
        reason: 'nothing is changed yet',
      );
    });

    testDesktop('a file is attached through an attachment column\'s menu', (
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
              name: 'name',
              declaredType: 'ATTACHMENT',
              notNull: false,
              primaryKeyPosition: 0,
              attachments: true,
            ),
          ],
          indexes: [],
        ),
      };
      final container = await pumpApp(
        tester,
        overrides: [
          openFileChooserProvider.overrideWithValue(
            ({
              required label,
              required extensions,
              required allFilesLabel,
            }) async => '/home/u/notes.txt',
          ),
        ],
      );
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'a.pdf'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();

      await rightClick(tester, cellCenter(tester, 0, 0));
      expect(menuItem('Attach a file…'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Attach a file…');
      expect(edited(container).format(0, 1), 'a.pdf, /home/u/notes.txt');
    });

    testDesktop("an attachment column's files are saved into a folder", (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_saved_');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/a.txt').writeAsStringSync('kept');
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
              declaredType: 'ATTACHMENT',
              notNull: false,
              primaryKeyPosition: 0,
              attachments: true,
            ),
          ],
          indexes: [],
        ),
      };
      final container = await pumpApp(
        tester,
        overrides: [
          folderChooserProvider.overrideWithValue(() async => dir.path),
        ],
      );
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'a.txt')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();

      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Save attachments…');
      expect(fake.lastSql, contains('acc_attachments'));
      expect(fake.lastSql, contains('WHERE "id" = \'1\''));
      final files = ResultChunkBuilder(['files']);
      files.columns[0].addText(
        jsonEncode([
          {'name': 'a.txt', 'data': base64.encode(utf8.encode('saved'))},
        ]),
      );
      fake
        ..emit(const QueryColumns(['files']))
        ..emit(QueryRows(files.build()))
        ..finish(rows: 1);
      await realIo(tester);
      await tester.pumpAndSettle();
      // The file there stays; the one saved gets a number.
      expect(File('${dir.path}/a.txt').readAsStringSync(), 'kept');
      expect(File('${dir.path}/a (1).txt').readAsStringSync(), 'saved');
    });

    testDesktop('the menu sets NULL, reverts it and deletes the row', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await rightClick(tester, cellCenter(tester, 1, 1));
      await pick(tester, 'Set NULL');
      expect(edited(container).changeAt(1, 1), CellChange.modified);
      expect(edited(container).isNull(1, 1), isTrue);

      await rightClick(tester, cellCenter(tester, 1, 1));
      expect(enabled(tester, 'Revert values'), isTrue);
      await pick(tester, 'Revert values');
      expect(edited(container).changeAt(1, 1), CellChange.none);

      await rightClick(tester, cellCenter(tester, 1, 0));
      await pick(tester, 'Delete row');
      expect(edited(container).changeAt(1, 0), CellChange.deleted);
      await rightClick(tester, cellCenter(tester, 1, 0));
      expect(enabled(tester, 'Edit cell'), isFalse);
      await pick(tester, 'Restore row');
      expect(edited(container).changeAt(1, 0), CellChange.none);
    });

    testDesktop('Duplicate row adds a copy of the row at the end', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Duplicate row');
      final table = edited(container);
      expect(table.rowCount, 3);
      expect(table.changeAt(2, 0), CellChange.inserted);
      expect([table.format(2, 0), table.format(2, 1)], ['1', 'Ann']);
    });

    testDesktop('a filter by the value is added to WHERE and applied', (
      tester,
    ) async {
      await openPeople(tester);
      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Filter by value');
      expect(find.text("name <> 'Ann'"), findsOneWidget);
      expect(find.text("name LIKE '%Ann%'"), findsOneWidget);
      await pick(tester, "name = 'Ann'");
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE name = \'Ann\'\nLIMIT 1001',
      );
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();

      await rightClick(tester, cellCenter(tester, 0, 0));
      await pick(tester, 'Filter by value');
      await pick(tester, "id <> '1'");
      expect(fake.lastSql, contains("WHERE name = 'Ann' AND id <> '1'"));
    });

    testDesktop('the cells copy as CSV or INSERT statements', (tester) async {
      await openPeople(tester);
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
      // Both rows of the name column.
      await tester.tapAt(cellCenter(tester, 0, 1));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(cellCenter(tester, 1, 1));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      await rightClick(tester, cellCenter(tester, 1, 1));
      await pick(tester, 'Copy as');
      await pick(tester, 'CSV');
      expect(clipboard, 'name\nAnn\nBo\n');

      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Copy as');
      await pick(tester, 'SQL INSERT statements');
      expect(
        clipboard,
        'INSERT INTO "people" ("name") VALUES (\'Ann\');\n'
        'INSERT INTO "people" ("name") VALUES (\'Bo\');\n',
      );
    });

    testDesktop('Show value opens the value panel', (tester) async {
      await openPeople(tester);
      await rightClick(tester, cellCenter(tester, 0, 1));
      await pick(tester, 'Show value');
      expect(find.byType(ResultSidePanel), findsOneWidget);
    });

    testDesktop('a console result can be copied, not edited or filtered '
        'without a query to read again', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      await rightClick(tester, cellCenter(tester, 0, 1));
      expect(enabled(tester, 'Copy'), isTrue);
      expect(enabled(tester, 'Edit cell'), isFalse);
      expect(enabled(tester, 'Set NULL'), isFalse);
      expect(menuItem('Add row'), findsNothing);
    });

    testDesktop('the menu key opens the menu of the current cell', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.tapAt(cellCenter(tester, 1, 1));
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(menuItem('Filter by value'), findsOneWidget);
      final menu = tester.getTopLeft(find.byType(ChoiceRow).first);
      final cell = cellRect(tester, 1, 1);
      expect(menu.dy, greaterThanOrEqualTo(cell.bottom - 1));
      expect(
        tester.widget<DataGrid>(find.byType(DataGrid)).onCellMenu,
        isNotNull,
      );
    });
  });
}
