import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/app/split_view.dart';

void main() {
  const firstKey = Key('first');
  const secondKey = Key('second');

  Future<void> pump(
    WidgetTester tester, {
    bool fixedSecond = false,
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 1000 / scale,
              height: 600 / scale,
              child: SplitView(
                axis: Axis.horizontal,
                fixedSecond: fixedSecond,
                initialSize: 200,
                minSize: 100,
                minRestSize: 100,
                first: const SizedBox.expand(key: firstKey),
                second: const SizedBox.expand(key: secondKey),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final handle = find.byWidgetPredicate(
    (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
  );

  double width(WidgetTester tester, Key key) =>
      tester.getSize(find.byKey(key)).width;

  testWidgets('the divider follows every move of one frame', (tester) async {
    await pump(tester);
    final drag = await tester.startGesture(tester.getCenter(handle));
    for (var i = 0; i < 3; i++) {
      await drag.moveBy(const Offset(10, 0));
    }
    await tester.pump();
    expect(width(tester, firstKey), 230);
    await drag.up();
  });

  testWidgets('a size held at its minimum keeps the divider under the pointer '
      'on the way back', (tester) async {
    await pump(tester);
    final start = tester.getCenter(handle);
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(-150, 0));
    await tester.pump();
    expect(width(tester, firstKey), 100);
    await drag.moveBy(const Offset(170, 0));
    await tester.pump();
    expect(width(tester, firstKey), 220);
    expect(tester.getCenter(handle).dx, start.dx + 20);
    await drag.up();
  });

  testWidgets('under a scaled interface the divider stays under the pointer', (
    tester,
  ) async {
    await pump(tester, scale: 2);
    final start = tester.getCenter(handle);
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(width(tester, firstKey), 220, reason: 'logical pixels');
    expect(tester.getCenter(handle).dx, start.dx + 40);
    await drag.up();
  });

  testWidgets('a fixed second pane grows as the divider moves left', (
    tester,
  ) async {
    await pump(tester, fixedSecond: true);
    expect(width(tester, secondKey), 200);
    final drag = await tester.startGesture(tester.getCenter(handle));
    await drag.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(width(tester, secondKey), 230);
    await drag.up();
  });
}
