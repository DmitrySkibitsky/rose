import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/app/ui_scale.dart';

void main() {
  testWidgets('the interface is laid out smaller and drawn larger', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late MediaQueryData inside;
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => UiScale(scale: 1.5, child: child!),
        home: Builder(
          builder: (context) {
            inside = MediaQuery.of(context);
            return Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 100,
                height: 40,
                child: TextButton(
                  onPressed: () => taps++,
                  child: const Text('Go'),
                ),
              ),
            );
          },
        ),
      ),
    );
    expect(inside.size, const Size(800, 800 / 1.5));
    expect(inside.devicePixelRatio, 1.5);
    // Its own size stays 100 x 40; on screen it takes 150 x 60.
    expect(tester.getSize(find.byType(TextButton)), const Size(100, 40));
    expect(tester.getRect(find.byType(TextButton)).size, const Size(150, 60));
    // A tap inside the magnified button reaches it.
    await tester.tapAt(const Offset(140, 55));
    expect(taps, 1);
  });

  testWidgets('changing the scale keeps the keyboard focus', (tester) async {
    final scale = ValueNotifier(1.0);
    addTearDown(scale.dispose);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: scale,
          builder: (_, value, _) => UiScale(scale: value, child: child!),
        ),
        home: Scaffold(body: TextField(focusNode: focus, autofocus: true)),
      ),
    );
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    scale.value = 1.25;
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  test('steps move through the list and stop at its ends', () {
    expect(UiScale.step(1, 1), 1.1);
    expect(UiScale.step(1, -1), 0.9);
    expect(UiScale.step(2, 1), 2);
    expect(UiScale.step(0.8, -1), 0.8);
    // A value between steps moves to a neighbouring step.
    expect(UiScale.step(1.2, 1), 1.5);
  });
}
