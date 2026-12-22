import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester, {
    double width = 1000,
    Widget leading = const SizedBox(width: 100, child: Text('mark')),
    VoidCallback? onMove,
    VoidCallback? onDoubleTap,
    VoidCallback? onButton,
    Widget? windowButtons,
  }) async {
    tester.view.physicalSize = Size(width, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: .topCenter,
            child: TitleBar(
              leading: leading,
              center: const SizedBox(width: 360, child: Text('field')),
              trailing: [
                TextButton(
                  onPressed: onButton ?? () {},
                  child: const Text('b'),
                ),
              ],
              windowButtons: windowButtons,
              onMove: onMove,
              onDoubleTap: onDoubleTap,
            ),
          ),
        ),
      ),
    );
  }

  Rect field(WidgetTester tester) => tester.getRect(
    find
        .ancestor(of: find.text('field'), matching: find.byType(SizedBox))
        .first,
  );

  group('title bar', () {
    testWidgets('keeps its field in the middle of the window', (tester) async {
      await pumpBar(tester);
      expect(field(tester).center.dx, 500);
    });

    testWidgets('keeps its field in place with or without window buttons', (
      tester,
    ) async {
      await pumpBar(tester);
      final without = field(tester);
      await pumpBar(
        tester,
        windowButtons: WindowButtons(
          maximized: false,
          onMinimize: () {},
          onToggleMaximize: () {},
          onClose: () {},
          shown: const {.close},
        ),
      );
      expect(field(tester), without);
    });

    testWidgets('moves its field aside when the start has no room', (
      tester,
    ) async {
      await pumpBar(
        tester,
        leading: const SizedBox(width: 400, child: Text('mark')),
      );
      // The bar's padding, the mark and the gap.
      expect(field(tester).left, 10 + 400 + 10);
    });

    testWidgets('a drag on its free space moves the window, a click on a '
        'button does not', (tester) async {
      var moves = 0;
      var pressed = 0;
      await pumpBar(tester, onMove: () => moves++, onButton: () => pressed++);
      await tester.dragFrom(const Offset(250, 15), const Offset(40, 20));
      expect(moves, 1);
      await tester.tap(find.text('b'));
      await tester.pump();
      expect((moves, pressed), (1, 1));
    });

    testWidgets('a double click on its free space', (tester) async {
      var doubles = 0;
      await pumpBar(tester, onDoubleTap: () => doubles++);
      await tester.tapAt(const Offset(250, 15));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(250, 15));
      await tester.pumpAndSettle();
      expect(doubles, 1);
    });

    testWidgets('a window button shows the pointer as a hand', (tester) async {
      await pumpBar(
        tester,
        windowButtons: WindowButtons(
          maximized: false,
          onMinimize: () {},
          onToggleMaximize: () {},
          onClose: () {},
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(
        location: tester.getCenter(find.byTooltip('Close')),
      );
      addTearDown(mouse.removePointer);
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
      );
    });

    testWidgets('the window buttons come last and act', (tester) async {
      final calls = <String>[];
      await pumpBar(
        tester,
        windowButtons: WindowButtons(
          maximized: true,
          onMinimize: () => calls.add('minimize'),
          onToggleMaximize: () => calls.add('maximize'),
          onClose: () => calls.add('close'),
        ),
      );
      final close = find.byTooltip('Close');
      expect(tester.getRect(close).right, 1000);
      expect(find.byTooltip('Maximize'), findsNothing);
      for (final name in ['Minimize', 'Restore', 'Close']) {
        await tester.tap(find.byTooltip(name));
      }
      expect(calls, ['minimize', 'maximize', 'close']);
    });
  });

  testWidgets('a status bar puts its end at the end, however little is at '
      'its start', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: .bottomCenter,
            child: StatusBar(
              start: [Flexible(child: Text('source'))],
              end: [Text('keys')],
            ),
          ),
        ),
      ),
    );
    // The bar's padding.
    expect(tester.getRect(find.text('keys')).right, 800 - 12);
    expect(tester.getRect(find.text('source')).left, 12);
  });
}
