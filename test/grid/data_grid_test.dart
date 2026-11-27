import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/chunked_table.dart';
import 'package:wingbase/core/synthetic_table.dart';
import 'package:wingbase/grid/data_grid.dart';
import 'package:wingbase/grid/grid_paint_stats.dart';
import 'package:wingbase/grid/grid_style.dart';

void main() {
  final table = buildSyntheticTable(rows: 10000, columns: 300);

  Future<
    ({
      ScrollController vertical,
      ScrollController horizontal,
      GridPaintStats stats,
      List<CellPosition?> selections,
    })
  >
  pumpGrid(
    WidgetTester tester, {
    GridTextMode textMode = GridTextMode.atlas,
  }) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final vertical = ScrollController();
    final horizontal = ScrollController();
    final stats = GridPaintStats();
    final selections = <CellPosition?>[];
    addTearDown(vertical.dispose);
    addTearDown(horizontal.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: table,
            textMode: textMode,
            verticalController: vertical,
            horizontalController: horizontal,
            stats: stats,
            onSelectionChanged: selections.add,
          ),
        ),
      ),
    );
    // Text over the per-frame budget is painted in the following frames.
    await tester.pumpAndSettle();
    return (
      vertical: vertical,
      horizontal: horizontal,
      stats: stats,
      selections: selections,
    );
  }

  for (final mode in GridTextMode.values) {
    testWidgets('paints only the visible part of a wide table (${mode.name})', (
      tester,
    ) async {
      final grid = await pumpGrid(tester, textMode: mode);
      // ~27 visible rows x ~7 visible columns, nowhere near 3M cells.
      expect(grid.stats.cacheSize, lessThan(400));
      expect(grid.stats.cacheSize, greaterThan(50));
      expect(grid.stats.lastDeferredCells, 0);
    });
  }

  testWidgets('atlas mode draws cell text as glyph sprites', (tester) async {
    final grid = await pumpGrid(tester);
    expect(grid.stats.lastSprites, greaterThan(500));
    expect(grid.stats.atlasGlyphs, greaterThan(20));
  });

  testWidgets('cells over the text budget are filled in later frames', (
    tester,
  ) async {
    final grid = await pumpGrid(tester);
    // Jump far enough that no cached cell is visible.
    grid.vertical.jumpTo(100000);
    grid.horizontal.jumpTo(20000);
    await tester.pump();
    final paintsAfterJump = grid.stats.paintCount;
    await tester.pumpAndSettle();
    expect(grid.stats.lastDeferredCells, 0);
    expect(grid.stats.paintCount, greaterThanOrEqualTo(paintsAfterJump));
  });

  testWidgets('scroll extents match the content size', (tester) async {
    final grid = await pumpGrid(tester);
    const style = 28.0; // default row height
    final v = grid.vertical.position;
    expect(v.maxScrollExtent, closeTo(10000 * style - v.viewportDimension, 1));
    expect(grid.horizontal.position.maxScrollExtent, greaterThan(30000));

    grid.vertical.jumpTo(v.maxScrollExtent);
    grid.horizontal.jumpTo(grid.horizontal.position.maxScrollExtent);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap selects a cell, arrows move the selection', (tester) async {
    final grid = await pumpGrid(tester);
    final style = GridStyle.fromTheme(ThemeData());
    final origin = tester.getTopLeft(find.byType(DataGrid));

    // Row 2, column 1 (id column is 80 px wide). Gutter is narrower than 80.
    await tester.tapAt(
      origin + Offset(80 + 80 + 10, style.headerHeight + 2 * 28 + 5),
    );
    await tester.pump();
    expect(grid.selections.last, (row: 2, column: 1));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(grid.selections.last, (row: 3, column: 2));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(grid.selections.last, (row: 9999, column: 2));
    // Selection was scrolled into view.
    expect(
      grid.vertical.offset,
      closeTo(grid.vertical.position.maxScrollExtent, 1),
    );
  });

  testWidgets('a growing table extends the scroll range in place', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final first = buildSyntheticTable(rows: 9000, columns: 20);
    final table = ChunkedTable(first.columns)..append(first);
    final vertical = ScrollController();
    addTearDown(vertical.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(data: table, verticalController: vertical),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = vertical.position.maxScrollExtent;
    vertical.jumpTo(before);
    await tester.pump();

    // 9000 -> 12000 rows also widens the row-number gutter (4 -> 5 digits).
    table.append(
      buildSyntheticTable(rows: 3000, columns: 20, firstRowId: 9001),
    );
    await tester.pumpAndSettle();

    expect(vertical.position.maxScrollExtent, closeTo(before + 3000 * 28, 1));
    expect(vertical.offset, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap on the header does not select a cell', (tester) async {
    final grid = await pumpGrid(tester);
    final origin = tester.getTopLeft(find.byType(DataGrid));
    await tester.tapAt(origin + const Offset(300, 10));
    await tester.pump();
    expect(grid.selections, isEmpty);
  });
}
