import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/grid_style.dart';
import 'package:rosebase/grid/text/cap_height.dart';

import '../data_grid_editing_test.dart' show expectEditorLineOnCell;
import '../data_grid_test.dart' show cellCenter, renderOf;

void main() {
  test('the capitals are centred in the row above its grid line', () {
    final style = GridStyle.fromTheme(ThemeData(), rowHeight: 28, capHeight: 9);
    const baseline = 12.0;
    final capTop = style.lineTop(16, baseline) + baseline - 9;
    final capBottom = capTop + 9;
    expect(capTop, closeTo(style.rowHeight - 1 - capBottom, 1e-9));
  });

  testWidgets('a measured cap height is in whole physical pixels', (
    tester,
  ) async {
    final height = await tester.runAsync(
      () => CapHeights.measure(null, 13, 1.5),
    );
    expect(height, isNotNull);
    expect(height! * 1.5, closeTo((height * 1.5).roundToDouble(), 1e-9));
    expect(height, inInclusiveRange(13 * 0.5, 13.0));
    expect(CapHeights.of(null, 13, 1.5), height);
  });

  testWidgets('with the cap height known the editor still opens on the '
      'value', (tester) async {
    await tester.runAsync(() => CapHeights.measure(null, 13, 1));
    final b = ResultChunkBuilder(['name']);
    b.columns[0].addText('Ann');
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: EditedTable(b.build(), TableEdits()),
            onEditCell: (_, _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(renderOf(tester).style.capHeight, isNotNull);
    await tester.tapAt(cellCenter(tester, 0, 0));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expectEditorLineOnCell(tester, 0, 0);
  });
}
