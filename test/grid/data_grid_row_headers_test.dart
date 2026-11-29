import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/transposed_table.dart';
import 'package:rosebase/grid/data_grid.dart';

import 'data_grid_test.dart' show renderOf;

void main() {
  final base = buildSyntheticTable(rows: 5, columns: 4);

  Future<void> pumpGrid(WidgetTester tester, List<ColumnSpec> headers) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(data: TransposedTable(base), rowHeaders: headers),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the gutter fits the row headers, up to its widest', (
    tester,
  ) async {
    List<ColumnSpec> named(String last) => [
      for (final name in ['a', 'b', 'c', last])
        ColumnSpec(name: name, kind: ColumnKind.text),
    ];
    await pumpGrid(tester, named('d'));
    final short = renderOf(tester).gutterWidth;
    await pumpGrid(tester, named('a_longer_column_name'));
    final long = renderOf(tester).gutterWidth;
    expect(long, greaterThan(short + 50));
    await pumpGrid(tester, named('a_longer_column_name' * 10));
    expect(renderOf(tester).gutterWidth, 300);
  });

  testWidgets('column headers show their names without a type', (tester) async {
    await pumpGrid(tester, base.columns);
    final render = renderOf(tester);
    expect(render.headerNameEnd(0), isNotNull);
    expect(render.headerTypeEnd(0), render.headerNameEnd(0));
  });

  testWidgets('a click on a row header selects the row', (tester) async {
    GridSelection? selection;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: TransposedTable(base),
            rowHeaders: base.columns,
            onSelectionChanged: (s) => selection = s,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final render = renderOf(tester);
    await tester.tapAt(
      render.localToGlobal(
        Offset(
          render.gutterWidth / 2,
          render.style.headerHeight + 2.5 * render.style.rowHeight,
        ),
      ),
    );
    await tester.pump();
    expect(selection?.rowRange(base.columns.length), (first: 2, last: 2));
  });

  group('row sort icons', () {
    final calls = <(int, bool)>[];

    Future<void> pumpSorted(
      WidgetTester tester,
      List<ColumnSort?>? sorts,
    ) async {
      calls.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DataGrid(
              data: TransposedTable(base),
              rowHeaders: base.columns,
              rowSorts: sorts,
              onRowSort: (row, {required add}) => calls.add((row, add)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Offset icon(WidgetTester tester, int row) {
      final render = renderOf(tester);
      return render.localToGlobal(
        Offset(
          render.rowSortIconLeft(row) + 2,
          render.style.headerHeight + (row + 0.5) * render.style.rowHeight,
        ),
      );
    }

    testWidgets('make room in the gutter', (tester) async {
      List<ColumnSpec> short() => [
        for (final name in ['a', 'b', 'c', 'd'])
          ColumnSpec(name: name, kind: ColumnKind.text),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DataGrid(data: TransposedTable(base), rowHeaders: short()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final without = renderOf(tester).gutterWidth;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DataGrid(
              data: TransposedTable(base),
              rowHeaders: short(),
              rowSorts: const [null, null, null, null],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(renderOf(tester).gutterWidth, greaterThan(without + 10));
    });

    testWidgets('a click sorts on the row, with Shift as well', (tester) async {
      await pumpSorted(tester, [
        null,
        (direction: SortDirection.ascending, order: null),
        null,
        null,
      ]);
      await tester.tapAt(icon(tester, 2));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(icon(tester, 1));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(calls, [(2, false), (1, true)]);
    });

    testWidgets('a click beside the icon selects the row', (tester) async {
      await pumpSorted(tester, const [null, null, null, null]);
      final render = renderOf(tester);
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.style.cellPadding + 2,
            render.style.headerHeight + 1.5 * render.style.rowHeight,
          ),
        ),
      );
      expect(calls, isEmpty);
    });
  });

  testWidgets('dragging the gutter edge resizes it, a double click fits it', (
    tester,
  ) async {
    await pumpGrid(tester, base.columns);
    final render = renderOf(tester);
    final fitted = render.gutterWidth;
    Offset edge() => render.localToGlobal(
      Offset(render.gutterWidth - 1, render.style.headerHeight + 10),
    );
    final gesture = await tester.startGesture(
      edge(),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(80, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(render.gutterWidth, fitted + 80);

    await tester.tapAt(edge(), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(edge(), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(render.gutterWidth, fitted);
  });
}
