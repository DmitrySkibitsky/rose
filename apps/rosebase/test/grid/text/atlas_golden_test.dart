// Goldens of the grid's text as the glyph atlas draws it. Widget tests draw
// every font with the test font, so they hold on any Linux machine; other
// platforms smooth the glyphs' edges differently. A change meant to alter
// the text is checked in the grid lab with real fonts
// (docs/development.md#grid-lab-and-benchmark), then the goldens updated
// with --update-goldens.
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/grid/data_grid.dart';

import '../../support/grid.dart';

void main() {
  final table = buildSyntheticTable(rows: 40, columns: 8);
  const frame = Key('grid');

  Future<void> pumpGrid(
    WidgetTester tester, {
    required GridTextMode mode,
    double devicePixelRatio = 1,
  }) async {
    tester.view.physicalSize = const Size(900, 500) * devicePixelRatio;
    tester.view.devicePixelRatio = devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: frame,
          child: DataGrid(data: table, textMode: mode),
        ),
      ),
    );
    // Text over the per-frame budget is painted in the following frames.
    await tester.pumpAndSettle();
  }

  testWidgets('the atlas draws the cells as in its golden', (tester) async {
    await pumpGrid(tester, mode: .atlas);
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('goldens/atlas_text.png'),
    );
  });

  testWidgets('the atlas draws a selection and a fractional scroll as in its '
      'golden', (tester) async {
    await pumpGrid(tester, mode: .atlas, devicePixelRatio: 1.5);
    await tester.tapAt(cellCenter(tester, 2, 1));
    await tester.pumpAndSettle();
    renderOf(tester)
      ..verticalOffset.jumpTo(37.3)
      ..horizontalOffset.jumpTo(21.6);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(frame),
      matchesGoldenFile('goldens/atlas_text_scrolled.png'),
    );
  });
}
