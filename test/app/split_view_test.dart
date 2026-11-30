import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/split_view.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  const firstKey = Key('first');
  const secondKey = Key('second');

  late AppDatabase db;
  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  Widget split({bool fixedSecond = false}) => SplitView(
    pane: Pane.explorer,
    axis: Axis.horizontal,
    fixedSecond: fixedSecond,
    initialSize: 200,
    minSize: 100,
    minRestSize: 100,
    first: const SizedBox.expand(key: firstKey),
    second: const SizedBox.expand(key: secondKey),
  );

  /// A fresh scope over [db], as at the app's start.
  Future<void> pump(
    WidgetTester tester, {
    bool fixedSecond = false,
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 1000 / scale,
                height: 600 / scale,
                child: split(fixedSecond: fixedSecond),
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

  testWidgets('a dragged size is saved on release and kept by the next '
      'session', (tester) async {
    await pump(tester);
    final drag = await tester.startGesture(tester.getCenter(handle));
    await drag.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(db.setting('pane_size.explorer'), isNull, reason: 'still dragging');
    await drag.up();
    await tester.pump();
    expect(db.setting('pane_size.explorer'), '250.0');

    await pump(tester);
    expect(width(tester, firstKey), 250);
  });

  testWidgets('the saved size is the one shown, after the minimum', (
    tester,
  ) async {
    await pump(tester);
    final drag = await tester.startGesture(tester.getCenter(handle));
    await drag.moveBy(const Offset(-150, 0));
    await drag.up();
    await tester.pump();
    expect(db.setting('pane_size.explorer'), '100.0');
  });

  testWidgets('split views of one pane take the size dragged in either', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Column(
            children: [
              SizedBox(width: 1000, height: 200, child: split()),
              SizedBox(
                width: 1000,
                height: 200,
                child: SplitView(
                  pane: Pane.explorer,
                  axis: Axis.horizontal,
                  initialSize: 200,
                  first: const SizedBox.expand(key: Key('other')),
                  second: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final drag = await tester.startGesture(tester.getCenter(handle.first));
    await drag.moveBy(const Offset(30, 0));
    await drag.up();
    await tester.pump();
    expect(width(tester, const Key('other')), 230);
  });
}
