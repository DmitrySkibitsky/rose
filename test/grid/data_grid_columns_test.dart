import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/column_view.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/grid_selection.dart';

import 'data_grid_test.dart' show headerEdge, renderOf;

void main() {
  final table = buildSyntheticTable(rows: 200, columns: 60);

  Future<ScrollController> pumpGrid(
    WidgetTester tester, {
    TableData? data,
    int pinned = 0,
    List<Object>? columnKeys,
    void Function(int column, Offset position)? onColumnMenu,
    ScrollController? horizontal,
  }) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = horizontal ?? ScrollController();
    if (horizontal == null) addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: data ?? table,
            horizontalController: controller,
            pinnedColumns: pinned,
            columnKeys: columnKeys,
            onColumnMenu: onColumnMenu,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  group('pinned columns', () {
    testWidgets('stay at the left while the others scroll', (tester) async {
      final horizontal = await pumpGrid(tester, pinned: 2);
      final render = renderOf(tester);
      final pinned = render.pinnedWidth;
      expect(pinned, render.columnLayout.startOf(2));
      horizontal.jumpTo(1500);
      await tester.pumpAndSettle();

      final top = render.style.headerHeight + 5;
      final gutter = render.gutterWidth;
      expect(
        render.hitAt(Offset(gutter + 5, top)),
        isA<CellHit>().having((h) => h.cell.column, 'column', 0),
      );
      final scrolled = render.columnLayout.columnAt(pinned + 1500 + 5);
      expect(scrolled, greaterThan(2));
      expect(
        render.hitAt(Offset(gutter + pinned + 5, top)),
        isA<CellHit>().having((h) => h.cell.column, 'column', scrolled),
      );
      expect(
        render.hitAt(Offset(gutter + 5, 10)),
        isA<ColumnHeaderHit>().having((h) => h.column, 'column', 0),
      );
      expect(
        render.columnEdgeAt(Offset(gutter + pinned - 1, 10)),
        1,
        reason: "the pinned columns' edge resizes the last of them",
      );
    });

    testWidgets('paint an edge between them and the others', (tester) async {
      await pumpGrid(tester, pinned: 1);
      final render = renderOf(tester);
      final edge =
          (render.gutterWidth + render.pinnedWidth).floorToDouble() - 1;
      bool isEdge(Symbol method, List<dynamic> arguments) =>
          method == #drawLine &&
          arguments[0] == Offset(edge, 0) &&
          arguments[1] == Offset(edge, render.size.height) &&
          (arguments[2] as Paint).strokeWidth == 2;
      expect(render, paints..something(isEdge));

      await pumpGrid(tester);
      expect(renderOf(tester), isNot(paints..something(isEdge)));
    });

    testWidgets('a flashed column is framed in the accent, then is not', (
      tester,
    ) async {
      await pumpGrid(tester, pinned: 1);
      final render = renderOf(tester);
      final accent = render.style.selectionBorder.toARGB32();
      final frame = Rect.fromLTWH(
        render.gutterWidth.floorToDouble() + 0.5,
        0.5,
        render.columnLayout.widthOf(0).roundToDouble() - 1,
        render.size.height - 1,
      );
      bool isFrame(Symbol method, List<dynamic> arguments) =>
          method == #drawRect &&
          arguments[0] == frame &&
          (arguments[1] as Paint).style == PaintingStyle.stroke &&
          (arguments[1] as Paint).color.toARGB32() == accent;

      tester.state<DataGridState>(find.byType(DataGrid)).flashColumns({0});
      await tester.pump(const Duration(milliseconds: 500));
      expect(render, paints..something(isFrame));
      await tester.pumpAndSettle();
      expect(render, isNot(paints..something(isFrame)));
    });

    testWidgets('that would leave no room for the others pin nothing', (
      tester,
    ) async {
      await pumpGrid(tester, pinned: 40);
      expect(renderOf(tester).pinnedCount, 0);
    });

    testWidgets('a cell selected after them scrolls in right of them', (
      tester,
    ) async {
      final horizontal = await pumpGrid(tester, pinned: 2);
      final grid = tester.state<DataGridState>(find.byType(DataGrid));
      grid.select((row: 0, column: 40));
      await tester.pump();
      expect(horizontal.offset, greaterThan(0));
      grid.select((row: 0, column: 2));
      await tester.pump();
      expect(horizontal.offset, 0);
    });
  });

  testWidgets("a secondary click on a header opens its menu and selects it", (
    tester,
  ) async {
    final menus = <(int, Offset)>[];
    await pumpGrid(tester, onColumnMenu: (c, at) => menus.add((c, at)));
    final render = renderOf(tester);
    final at = render.localToGlobal(
      Offset(render.gutterWidth + render.columnLayout.startOf(3) + 6, 10),
    );
    await tester.tapAt(
      at,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(menus, [(3, at)]);
    final selection = render.selection.value!;
    expect(selection.kind, SelectionKind.columns);
    expect(selection.columnRange(60), (first: 3, last: 3));

    final cell = render.localToGlobal(
      Offset(render.gutterWidth + 5, render.style.headerHeight + 5),
    );
    await tester.tapAt(
      cell,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(menus, hasLength(1), reason: 'a cell has no column menu');
  });

  testWidgets('a column with a known key keeps its width when shown again', (
    tester,
  ) async {
    final data = buildSyntheticTable(rows: 20, columns: 5);
    final all = [0, 1, 2, 3, 4];
    await pumpGrid(tester, data: data, columnKeys: all);
    final fitted = renderOf(tester).columnLayout.widthOf(1);
    final gesture = await tester.startGesture(
      headerEdge(tester, 1),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    final shown = [0, 2, 3, 4];
    await pumpGrid(tester, data: ColumnView(data, shown), columnKeys: shown);
    expect(renderOf(tester).columnLayout.length, 4);
    await pumpGrid(tester, data: data, columnKeys: all);
    expect(renderOf(tester).columnLayout.widthOf(1), fitted + 60);
  });

  testWidgets('fitting to the window fills its width; resetting refits', (
    tester,
  ) async {
    final data = buildSyntheticTable(rows: 20, columns: 4);
    await pumpGrid(tester, data: data);
    final render = renderOf(tester);
    final fitted = [for (var c = 0; c < 4; c++) render.columnLayout.widthOf(c)];
    final grid = tester.state<DataGridState>(find.byType(DataGrid));

    grid.fitToWidth();
    await tester.pump();
    expect(render.columnLayout.totalWidth, render.bodyWidth.floorToDouble());
    expect(
      render.columnLayout.widthOf(0) / render.columnLayout.widthOf(1),
      closeTo(fitted[0] / fitted[1], 0.05),
    );

    grid.resetWidths();
    await tester.pump();
    expect([
      for (var c = 0; c < 4; c++) render.columnLayout.widthOf(c),
    ], fitted);
  });
}
