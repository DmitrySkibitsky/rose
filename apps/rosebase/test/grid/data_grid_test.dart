import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/chunked_table.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/grid_paint_stats.dart';
import 'package:rosebase/grid/grid_style.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/state/keymap.dart';

import '../support/grid.dart';

void main() {
  final table = buildSyntheticTable(rows: 10000, columns: 300);

  Future<
    ({
      ScrollController vertical,
      ScrollController horizontal,
      GridPaintStats stats,
      List<GridSelection?> selections,
    })
  >
  pumpGrid(WidgetTester tester, {GridTextMode textMode = .atlas}) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final vertical = ScrollController();
    final horizontal = ScrollController();
    final stats = GridPaintStats();
    final selections = <GridSelection?>[];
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

  testWidgets('a font family reaches the render object', (tester) async {
    Future<void> show(String? family) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DataGrid(data: table, fontFamily: family),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(null);
    final before = renderOf(tester).style;
    expect(before.fontFamily, isNull);
    await show('Iosevka');
    expect(renderOf(tester).style.fontFamily, 'Iosevka');
    expect(renderOf(tester).style, isNot(before), reason: 'repaints its text');
  });

  testWidgets('a result without rows says so under its header', (tester) async {
    Future<void> show(TableData data) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(data: data, emptyMessage: 'Nothing here'),
        ),
      ),
    );
    const columns = [ColumnSpec(name: 'id', kind: .integer)];

    final loading = ChunkedTable(columns);
    await show(loading);
    expect(find.text('Nothing here'), findsNothing, reason: 'rows may come');

    loading.complete();
    await show(ChunkedTable(columns)..complete());
    expect(find.text('Nothing here'), findsOneWidget);
    // The header still names the column: the only text the grid draws.
    expect(renderOf(tester), paints..paragraph());
    final header =
        renderOf(tester).localToGlobal(Offset.zero).dy +
        renderOf(tester).style.headerHeight;
    expect(
      tester.getTopLeft(find.text('Nothing here')).dy,
      greaterThan(header),
    );

    await show(table);
    expect(find.text('Nothing here'), findsNothing);
  });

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

  testWidgets('a scrollbar thumb at the end of its range reaches the end '
      'of the grid', (tester) async {
    final grid = await pumpGrid(tester);
    final size = tester.getSize(find.byType(DataGrid));
    final painters = [
      for (final paint in tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(DataGrid),
          matching: find.byType(CustomPaint),
        ),
      ))
        if (paint.foregroundPainter case final ScrollbarPainter painter)
          painter,
    ];
    expect(painters, hasLength(2));
    // The far corner of the grid, where each thumb ends at the end of its
    // range; the other thumb stays at its start, out of the way. Desktop:
    // elsewhere a scrollbar takes no pointer, so hit tests find nothing.
    final corner = Offset(size.width - 3, size.height - 3);
    bool thumbAtCorner() =>
        painters.any((p) => p.hitTestOnlyThumbInteractive(corner, .mouse));

    await tester.pumpAndSettle();
    expect(thumbAtCorner(), isFalse);
    grid.vertical.jumpTo(grid.vertical.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(thumbAtCorner(), isTrue, reason: 'the vertical thumb');

    grid.vertical.jumpTo(0);
    grid.horizontal.jumpTo(grid.horizontal.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(thumbAtCorner(), isTrue, reason: 'the horizontal thumb');
  }, variant: TargetPlatformVariant.only(.linux));

  testWidgets('scroll extents match the content size', (tester) async {
    final grid = await pumpGrid(tester);
    const style = 28.0; // default row height
    final v = grid.vertical.position;
    final body =
        tester.getSize(find.byType(DataGrid)).height -
        GridStyle.fromTheme(ThemeData()).headerHeight;
    expect(v.maxScrollExtent, closeTo(10000 * style - body, 1));
    expect(grid.horizontal.position.maxScrollExtent, greaterThan(30000));

    grid.vertical.jumpTo(v.maxScrollExtent);
    grid.horizontal.jumpTo(grid.horizontal.position.maxScrollExtent);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap selects a cell, arrows move the selection', (tester) async {
    final grid = await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 2, 1));
    await tester.pump();
    expect(grid.selections.last, GridSelection.cell((row: 2, column: 1)));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(grid.selections.last, GridSelection.cell((row: 3, column: 2)));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(grid.selections.last, GridSelection.cell((row: 9999, column: 2)));
    // Selection was scrolled into view.
    expect(
      grid.vertical.offset,
      closeTo(grid.vertical.position.maxScrollExtent, 1),
    );
  });

  testWidgets('on macOS Command+arrow goes to the edge', (tester) async {
    final grid = await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 2, 1));
    await tester.pump();

    Future<void> withCommand(LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pump();
    }

    await withCommand(LogicalKeyboardKey.arrowDown);
    expect(grid.selections.last, GridSelection.cell((row: 9999, column: 1)));
    await withCommand(LogicalKeyboardKey.arrowLeft);
    expect(grid.selections.last, GridSelection.cell((row: 9999, column: 0)));
    await withCommand(LogicalKeyboardKey.arrowUp);
    expect(grid.selections.last, GridSelection.cell((row: 0, column: 0)));
  }, variant: TargetPlatformVariant.only(.macOS));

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

  testWidgets('row numbers can start past 1, and the gutter fits them', (
    tester,
  ) async {
    final rows = buildSyntheticTable(rows: 5, columns: 3);
    Future<RenderDataGrid> show(int first) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DataGrid(data: rows, firstRowNumber: first),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return renderOf(tester);
    }

    final fromOne = (await show(1)).gutterWidth;
    final render = await show(99996);
    expect(render.firstRowNumber, 99996);
    // 1..5 has one digit, 99996..100000 six.
    expect(render.gutterWidth, fromOne + 5 * 8);
  });

  testWidgets('columns start sized to their content', (tester) async {
    await pumpGrid(tester);
    final layout = renderOf(tester).columnLayout;
    // id (short numbers) is narrower than a text column with sentences.
    expect(layout.widthOf(0), lessThan(layout.widthOf(2)));
    for (var c = 0; c < layout.length; c++) {
      expect(layout.widthOf(c), inInclusiveRange(48, 400));
    }
  });

  testWidgets('a header cut by its name draws no type past the column', (
    tester,
  ) async {
    final table = ChunkedTable([
      ColumnSpec(name: 'a_rather_long_column_name' * 20, kind: .text),
    ])..complete();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DataGrid(data: table)),
      ),
    );
    await tester.pumpAndSettle();
    final render = renderOf(tester);
    expect(
      render.headerTypeEnd(0),
      lessThanOrEqualTo(
        render.columnLayout.endOf(0) - render.style.cellPadding,
      ),
    );
  });

  testWidgets('dragging a header edge resizes only that column', (
    tester,
  ) async {
    await pumpGrid(tester);
    final before = renderOf(tester).columnLayout;
    final gesture = await tester.startGesture(
      headerEdge(tester, 1),
      kind: .mouse,
    );
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    final after = renderOf(tester).columnLayout;
    expect(after.widthOf(1), before.widthOf(1) + 60);
    expect(after.widthOf(0), before.widthOf(0));
    expect(after.widthOf(2), before.widthOf(2));
  });

  testWidgets('a resized edge follows the pointer in a scaled grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Transform.scale(
          scale: 1.5,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 800,
            height: 500,
            child: DataGrid(data: buildSyntheticTable(rows: 20, columns: 5)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final start = headerEdge(tester, 1);
    final gesture = await tester.startGesture(start, kind: .mouse);
    for (final dx in [60.0, -90.0]) {
      await gesture.moveBy(Offset(dx, 0));
      await tester.pump();
      final pointer = start.dx + (dx > 0 ? 60 : -30);
      expect(headerEdge(tester, 1).dx, closeTo(pointer, 1.5));
    }
    await gesture.up();
  });

  testWidgets('rows of the same columns keep the widths', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> show(TableData data) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DataGrid(data: data)),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(buildSyntheticTable(rows: 20, columns: 5));
    final fitted = renderOf(tester).columnLayout.widthOf(1);
    final gesture = await tester.startGesture(
      headerEdge(tester, 1),
      kind: .mouse,
    );
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    await show(buildSyntheticTable(rows: 20, columns: 5, seed: 7));
    expect(renderOf(tester).columnLayout.widthOf(1), fitted + 60);
    await show(buildSyntheticTable(rows: 20, columns: 6));
    expect(
      renderOf(tester).columnLayout.widthOf(1),
      isNot(fitted + 60),
      reason: 'other columns are fitted again',
    );
  });

  testWidgets('new data drops the selection and tells the owner after the '
      'frame', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TableData data = buildSyntheticTable(rows: 20, columns: 5);
    GridSelection? selection;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Column(
              children: [
                Expanded(
                  child: DataGrid(
                    data: data,
                    onSelectionChanged: (s) => setState(() => selection = s),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(cellCenter(tester, 2, 1));
    await tester.pump();
    expect(selection, isNotNull);

    rebuild(() => data = buildSyntheticTable(rows: 20, columns: 5, seed: 7));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(selection, isNull);
  });

  testWidgets('a resized column cannot get narrower than the minimum', (
    tester,
  ) async {
    await pumpGrid(tester);
    final gesture = await tester.startGesture(
      headerEdge(tester, 1),
      kind: .mouse,
    );
    await gesture.moveBy(const Offset(-500, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(renderOf(tester).columnLayout.widthOf(1), 48);
  });

  testWidgets('double-clicking a header edge fits the column again', (
    tester,
  ) async {
    await pumpGrid(tester);
    final fitted = renderOf(tester).columnLayout.widthOf(1);
    final gesture = await tester.startGesture(
      headerEdge(tester, 1),
      kind: .mouse,
    );
    await gesture.moveBy(const Offset(120, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(renderOf(tester).columnLayout.widthOf(1), fitted + 120);

    final edge = headerEdge(tester, 1);
    await tester.tapAt(edge, kind: .mouse);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(edge, kind: .mouse);
    await tester.pumpAndSettle();
    expect(renderOf(tester).columnLayout.widthOf(1), fitted);
  });

  testWidgets('clicking a column header selects the whole column', (
    tester,
  ) async {
    final grid = await pumpGrid(tester);
    final render = renderOf(tester);
    final header = render.localToGlobal(
      Offset(
        render.gutterWidth + render.columnLayout.startOf(2) + 10,
        render.style.headerHeight / 2,
      ),
    );
    await tester.tapAt(header);
    await tester.pump();
    final selection = grid.selections.last!;
    expect(selection.kind, SelectionKind.columns);
    expect(selection.columnRange(300), (first: 2, last: 2));
    expect(selection.rowRange(10000), (first: 0, last: 9999));
  });

  testWidgets('clicking row numbers selects rows; Shift extends them', (
    tester,
  ) async {
    final grid = await pumpGrid(tester);
    final render = renderOf(tester);
    Offset rowNumber(int row) => render.localToGlobal(
      Offset(
        render.gutterWidth / 2,
        render.style.headerHeight + (row + 0.5) * render.style.rowHeight,
      ),
    );
    await tester.tapAt(rowNumber(3));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(rowNumber(6));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    final selection = grid.selections.last!;
    expect(selection.kind, SelectionKind.rows);
    expect(selection.rowRange(10000), (first: 3, last: 6));
    expect(selection.columnRange(300), (first: 0, last: 299));
  });

  testWidgets('Shift+click and Shift+arrows extend a cell range', (
    tester,
  ) async {
    final grid = await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 1, 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(cellCenter(tester, 4, 3));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(
      grid.selections.last,
      const GridSelection(
        anchor: (row: 1, column: 1),
        focus: (row: 5, column: 3),
      ),
    );

    // A plain arrow collapses the range to the moved focus.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(grid.selections.last, GridSelection.cell((row: 5, column: 4)));
  });

  testWidgets('dragging over cells selects a rectangle', (tester) async {
    final grid = await pumpGrid(tester);
    final gesture = await tester.startGesture(
      cellCenter(tester, 2, 1),
      kind: .mouse,
    );
    await gesture.moveTo(cellCenter(tester, 5, 2));
    await gesture.up();
    await tester.pump();
    expect(
      grid.selections.last,
      const GridSelection(
        anchor: (row: 2, column: 1),
        focus: (row: 5, column: 2),
      ),
    );
  });

  testWidgets('Ctrl+C puts the selection on the clipboard as TSV', (
    tester,
  ) async {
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

    await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 0, 0));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(cellCenter(tester, 1, 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    String cell(int r, int c) => table.isNull(r, c) ? '' : table.format(r, c);
    expect(
      clipboard,
      '${cell(0, 0)}\t${cell(0, 1)}\n${cell(1, 0)}\t${cell(1, 1)}\n',
    );
  });

  testWidgets('Shift+Enter asks to open the value', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: table,
            shortcuts: defaultKeymap.shortcutsOf(DbScope.grid),
            onOpenValue: () => opened++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(cellCenter(tester, 0, 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(opened, 1);
  });

  testWidgets("the menu key opens the focused column's menu under its header", (
    tester,
  ) async {
    final menus = <(int, Offset)>[];
    await tester.pumpWidget(
      MaterialApp(
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          ...defaultKeymap.shortcutsOf(ShellScope.workspace),
        },
        home: Scaffold(
          body: DataGrid(
            data: table,
            onColumnMenu: (column, at) => menus.add((column, at)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(cellCenter(tester, 1, 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    expect(menus, hasLength(1));
    final (column, at) = menus.single;
    expect(column, 2);
    final cell = cellRect(tester, 1, 2);
    expect(at.dx, closeTo(cell.left, 1));
    expect(at.dy, lessThan(cell.top + 1));
  });

  testWidgets('a screen reader hears the size and the focused cell', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 1, 1));
    await tester.pump();
    final grid = find.bySemanticsLabel(
      'Rows: ${table.rowCount}, columns: ${table.columns.length}',
    );
    expect(
      tester.getSemantics(grid).value,
      'Row 2, ${table.columns[1].name}: ${table.format(1, 1)}',
    );
    semantics.dispose();
  });

  testWidgets('a controller selects a cell and gives the grid the keyboard', (
    tester,
  ) async {
    final controller = DataGridController();
    GridSelection? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: table,
            controller: controller,
            onSelectionChanged: (s) => selected = s,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    controller.select((row: 3, column: 4));
    await tester.pumpAndSettle();
    expect(selected?.focus, (row: 3, column: 4));
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'DataGrid');
  });

  testWidgets('Ctrl+A and the corner select everything', (tester) async {
    final grid = await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 2, 2));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(grid.selections.last!.kind, SelectionKind.all);
    // The current cell stays where it was.
    expect(grid.selections.last!.focus, (row: 2, column: 2));

    await tester.tapAt(cellCenter(tester, 0, 0));
    final render = renderOf(tester);
    await tester.tapAt(render.localToGlobal(const Offset(5, 5)));
    await tester.pump();
    expect(grid.selections.last!.kind, SelectionKind.all);
  });
}
