import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/render_data_grid.dart';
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

  Future<void> openList(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Go to column'));
    await tester.pumpAndSettle();
  }

  /// The detail an item of the open list shows after [label].
  String? detailOf(WidgetTester tester, String label) => tester
      .widget<ChoiceRow>(
        find.ancestor(of: find.text(label), matching: find.byType(ChoiceRow)),
      )
      .detail;

  RenderDataGrid grid(WidgetTester tester) =>
      tester.allRenderObjects.whereType<RenderDataGrid>().single;

  group('column list', () {
    testDesktop('lists the columns with their types and keys', (tester) async {
      fake.structures = const {
        'people': TableStructure(
          name: 'people',
          columns: [
            ColumnDef(name: 'id', type: 'INTEGER'),
            ColumnDef(name: 'name', type: 'TEXT'),
          ],
          keys: [
            KeyDef(name: '', primary: true, columns: ['id']),
          ],
          foreignKeys: [
            ForeignKeyDef(
              name: 'fk_name',
              columns: ['name'],
              targetTable: 'names',
              targetColumns: ['value'],
            ),
          ],
        ),
      };
      await openPeople(tester);
      await openList(tester);
      expect(detailOf(tester, 'id'), 'INTEGER · primary key');
      expect(detailOf(tester, 'name'), 'TEXT · unique · → names.value');
    });

    testDesktop('choosing a column takes the grid to it', (tester) async {
      await openPeople(tester);
      await tester.tapAt(cellCenter(tester, 1, 0));
      await tester.pump();
      await openList(tester);
      await tester.enterText(find.byType(TextField).last, 'nam');
      await tester.pumpAndSettle();
      expect(find.text('id'), findsNothing, reason: 'the search narrows');
      await tester.tap(find.byType(ChoiceRow).first);
      await tester.pumpAndSettle();
      expect(grid(tester).selection.value?.focus, (row: 1, column: 1));
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'DataGrid');
    });

    testDesktop('a hidden column shows again to be gone to', (tester) async {
      await openPeople(tester);
      await tester.tapAt(
        cellCenter(tester, 0, 1) - Offset(0, renderOf(tester).style.rowHeight),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide Column').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DataGrid>(find.byType(DataGrid)).data.columns,
        hasLength(1),
      );

      await openList(tester);
      await tester.tap(find.text('name').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DataGrid>(find.byType(DataGrid)).data.columns,
        hasLength(2),
      );
      expect(grid(tester).selection.value?.focus.column, 1);
    });
  });
}
