import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/gliding_scroll.dart';

void main() {
  Future<ScrollPosition> pumpList(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: GlidingScroll(
          builder: (context, scroll) => ListView(
            controller: scroll,
            children: [
              for (var i = 0; i < 100; i++)
                SizedBox(height: 50, child: Text('row $i')),
            ],
          ),
        ),
      ),
    );
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  void tick(WidgetTester tester, double dy) =>
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: tester.getCenter(find.byType(ListView)),
          scrollDelta: Offset(0, dy),
        ),
      );

  testWidgets('a wheel tick glides instead of jumping', (tester) async {
    final position = await pumpList(tester);
    tick(tester, 100);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, lessThan(100));
    await tester.pumpAndSettle();
    expect(position.pixels, 100);
  });

  testWidgets('ticks during a glide add up, within the extent', (tester) async {
    final position = await pumpList(tester);
    tick(tester, 100);
    await tester.pump(const Duration(milliseconds: 30));
    tick(tester, 100);
    await tester.pumpAndSettle();
    expect(position.pixels, 200);

    tick(tester, -1000);
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
  });

  testWidgets('a jump during a glide takes over, and the next tick starts '
      'from it', (tester) async {
    final position = await pumpList(tester);
    tick(tester, 300);
    await tester.pump(const Duration(milliseconds: 30));
    position.jumpTo(1000);
    await tester.pumpAndSettle();
    expect(position.pixels, 1000);
    tick(tester, 100);
    await tester.pumpAndSettle();
    expect(position.pixels, 1100);
  });
}
