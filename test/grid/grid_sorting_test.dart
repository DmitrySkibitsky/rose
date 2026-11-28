import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/core/chunked_table.dart';
import 'package:wingbase/core/table_data.dart';
import 'package:wingbase/grid/column_fitting.dart';
import 'package:wingbase/grid/data_grid.dart';
import 'package:wingbase/grid/render_data_grid.dart';

RenderDataGrid renderOf(WidgetTester tester) =>
    tester.allRenderObjects.whereType<RenderDataGrid>().single;

void main() {
  final long = 'a_column_with_a_rather_long_name' * 2;
  final table = ChunkedTable([
    const ColumnSpec(name: 'id', kind: ColumnKind.integer),
    ColumnSpec(name: long, kind: ColumnKind.text),
    const ColumnSpec(name: 'name', kind: ColumnKind.text, nullable: true),
  ])..complete();

  late List<({int column, bool add})> sorted;
  late List<GridSelection?> selections;

  Future<RenderDataGrid> pumpGrid(
    WidgetTester tester, {
    List<ColumnSort?>? sorts = const [null, null, null],
  }) async {
    tester.view.physicalSize = const Size(1600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    sorted = [];
    selections = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: table,
            columnSorts: sorts,
            onSort: (column, {required add}) =>
                sorted.add((column: column, add: add)),
            onSelectionChanged: selections.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return renderOf(tester);
  }

  Offset header(RenderDataGrid render, double x) => render.localToGlobal(
    Offset(render.gutterWidth + x, render.style.headerHeight / 2),
  );

  Offset icon(RenderDataGrid render, int column) => header(
    render,
    render.sortIconLeft(column) + sortIconWidth(render.style) / 2,
  );

  testWidgets('a header shows a sort icon only when sorting is offered', (
    tester,
  ) async {
    await pumpGrid(tester, sorts: null);
    expect(renderOf(tester), isNot(paints..path()));
    await pumpGrid(tester);
    expect(renderOf(tester), paintsExactlyCountTimes(#drawPath, 3));
  });

  testWidgets('a click on the icon sorts on the column, Shift adds it', (
    tester,
  ) async {
    final render = await pumpGrid(tester);
    await tester.tapAt(icon(render, 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(icon(render, 0));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(sorted, [(column: 2, add: false), (column: 0, add: true)]);
    expect(selections, isEmpty, reason: 'the icon does not select');
  });

  testWidgets('the rest of the header still selects the column', (
    tester,
  ) async {
    final render = await pumpGrid(tester);
    await tester.tapAt(header(render, render.columnLayout.startOf(2) + 10));
    await tester.pump();
    expect(sorted, isEmpty);
    expect(selections.single!.kind, SelectionKind.columns);
  });

  testWidgets('a name stops before the icon, in a fitted column too', (
    tester,
  ) async {
    final render = await pumpGrid(
      tester,
      sorts: const [
        (direction: SortDirection.ascending, order: 1),
        (direction: SortDirection.descending, order: 2),
        null,
      ],
    );
    expect(
      render.columnLayout.widthOf(1),
      ColumnFitter.maxWidth,
      reason: 'the long name is cut',
    );
    for (var c = 0; c < 3; c++) {
      expect(
        render.headerNameEnd(c),
        lessThanOrEqualTo(render.sortIconLeft(c) - sortIconGap),
        reason: 'column $c',
      );
    }
  });

  testWidgets('a sorted column shows its order when several are sorted', (
    tester,
  ) async {
    await pumpGrid(
      tester,
      sorts: const [
        (direction: SortDirection.ascending, order: null),
        null,
        null,
      ],
    );
    final single = renderOf(tester).sortIconLeft(0);
    await pumpGrid(
      tester,
      sorts: const [
        (direction: SortDirection.ascending, order: 1),
        null,
        (direction: SortDirection.descending, order: 2),
      ],
    );
    expect(
      renderOf(tester).sortIconLeft(0),
      lessThan(single),
      reason: 'the order sits right of the arrow',
    );
  });
}
