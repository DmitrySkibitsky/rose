import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/pane_toggle.dart';
import 'package:rosebase/app/split_view.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  const secondKey = Key('second');
  final firstKey = GlobalKey<_KeepsStateState>();

  late AppDatabase db;
  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  /// A fresh scope over [db], as at the app's start.
  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: SplitView(
            pane: Pane.explorer,
            axis: Axis.horizontal,
            initialSize: 200,
            minSize: 100,
            minRestSize: 100,
            hiddenSize: PaneToggle.hiddenWidth,
            first: Stack(
              children: [
                _KeepsState(key: firstKey),
                const Align(
                  alignment: Alignment.topRight,
                  child: PaneToggle.explorer(),
                ),
              ],
            ),
            second: const SizedBox.expand(key: secondKey),
          ),
        ),
      ),
    );
  }

  final handle = find.byWidgetPredicate(
    (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
  );
  double secondWidth(WidgetTester tester) =>
      tester.getSize(find.byKey(secondKey)).width;

  testWidgets('a hidden pane leaves its inner edge in sight, which works', (
    tester,
  ) async {
    await pump(tester);
    expect(secondWidth(tester), 1000 - 200 - 6);
    final state = firstKey.currentState;

    await tester.tap(find.byType(PaneToggle));
    await tester.pump();
    expect(handle, findsNothing);
    expect(secondWidth(tester), 1000 - PaneToggle.hiddenWidth);
    expect(tester.getSize(find.byKey(firstKey)).width, 200);
    expect(tester.getTopRight(find.byKey(firstKey)).dx, PaneToggle.hiddenWidth);
    expect(
      tester.getRect(find.byType(PaneToggle)).left,
      greaterThanOrEqualTo(0),
      reason: 'the toggle stays in sight',
    );

    // The toggle in the strip is the pane's own.
    await tester.tap(find.byType(PaneToggle));
    await tester.pump();
    expect(handle, findsOneWidget);
    expect(secondWidth(tester), 1000 - 200 - 6);
    expect(firstKey.currentState, same(state), reason: 'kept while hidden');
  });

  testWidgets('a hidden pane stays hidden in the next session', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(PaneToggle));
    await tester.pump();

    await pump(tester);
    expect(handle, findsNothing);
    expect(secondWidth(tester), 1000 - PaneToggle.hiddenWidth);
  });
}

class _KeepsState extends StatefulWidget {
  const _KeepsState({super.key});

  @override
  State<_KeepsState> createState() => _KeepsStateState();
}

class _KeepsStateState extends State<_KeepsState> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
