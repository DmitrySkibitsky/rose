import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  late List<String> picked;

  const fruits = ['Apple', 'Banana', 'Cherry', 'Date', 'Elderberry'];

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    Alignment at = Alignment.topLeft,
    String? selected,
    Set<String> disabled = const {},
    List<Choice<String>>? choices,
  }) async {
    picked = [];
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => UiScale(scale: scale, child: child!),
        home: Scaffold(
          body: Align(
            alignment: at,
            child: MenuButton<String>(
              tooltip: 'Fruit',
              selected: selected,
              icon: const Icon(Icons.expand_more),
              onSelected: picked.add,
              choices: () =>
                  choices ??
                  [
                    for (final f in fruits)
                      Choice(f, f, enabled: !disabled.contains(f)),
                  ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Fruit'));
    await tester.pumpAndSettle();
  }

  Finder search() =>
      find.ancestor(of: find.text('Search'), matching: find.byType(TextField));

  Rect menu(WidgetTester tester) => tester.getRect(
    find.ancestor(of: search(), matching: find.byType(Material)).first,
  );

  testWidgets('the list opens under its button, or over it near the bottom, '
      'at any interface scale', (tester) async {
    for (final (scale, at) in [
      (1.0, Alignment.topLeft),
      (1.5, Alignment.topLeft),
      (1.5, Alignment.bottomLeft),
    ]) {
      await pump(tester, scale: scale, at: at);
      await open(tester);
      final button = tester.getRect(find.byType(MenuButton<String>));
      final list = menu(tester);
      expect(list.left, closeTo(button.left, 1), reason: 'scale $scale');
      if (at == Alignment.topLeft) {
        expect(list.top, closeTo(button.bottom + 4 * scale, 1));
      } else {
        expect(list.bottom, closeTo(button.top - 4 * scale, 1));
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(search(), findsNothing);
      expect(picked, isEmpty);
    }
  });

  testWidgets('a list near the right edge moves left to stay on screen', (
    tester,
  ) async {
    await pump(tester, at: Alignment.topRight);
    await open(tester);
    expect(menu(tester).right, lessThanOrEqualTo(1000));
  });

  testWidgets('a context menu opens at the pointer at any scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => UiScale(scale: 1.5, child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => GestureDetector(
              behavior: .opaque,
              onSecondaryTapUp: (d) => showChoiceMenu(
                context,
                position: d.globalPosition,
                choices: const [Choice(1, 'One'), Choice(2, 'Two')],
              ),
            ),
          ),
        ),
      ),
    );
    const click = Offset(300, 200);
    await tester.tapAt(click, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    final at = menu(tester).topLeft;
    expect(at.dx, click.dx);
    expect(at.dy - click.dy, inInclusiveRange(0, 4 * 1.5));
  });

  testWidgets('items are compact and the chosen one is ticked', (tester) async {
    await pump(tester, selected: 'Cherry');
    await open(tester);
    final row = find.ancestor(
      of: find.text('Cherry'),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(row.first).height, 28);
    expect(
      find.descendant(of: row.first, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('a detail wider than the list loses its start, not the label', (
    tester,
  ) async {
    final path = '${'/very/long/path' * 10}/t.sqlite';
    await pump(
      tester,
      choices: [
        Choice('a', 't.sqlite', detail: path),
        Choice('b', 'other', detail: path),
      ],
    );
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(menu(tester).width, lessThanOrEqualTo(ChoiceMetrics.maxWidth));
    expect(find.text('t.sqlite'), findsOneWidget);
    final details = find.textContaining('/t.sqlite');
    expect(details, findsNWidgets(2));
    for (final detail in tester.widgetList<Text>(details)) {
      expect(detail.data, startsWith('…'));
    }
  });

  testWidgets('typing searches, Up and Down move over disabled items, '
      'Enter picks', (tester) async {
    await pump(tester, disabled: {'Banana'});
    await open(tester);
    final field = tester.widget<EditableText>(
      find.descendant(of: search(), matching: find.byType(EditableText)),
    );
    expect(field.focusNode.hasFocus, isTrue, reason: 'typing searches');
    await tester.enterText(search(), 'e');
    await tester.pumpAndSettle();
    expect(find.text('Banana'), findsNothing);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Cherry'), findsOneWidget);

    await tester.enterText(search(), 'a');
    await tester.pumpAndSettle();
    // Apple, Banana (disabled), Date.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, ['Date']);
    expect(search(), findsNothing);
  });

  group('a submenu', () {
    Future<void> openMenu(
      WidgetTester tester, {
      double scale = 1,
      Alignment at = Alignment.topLeft,
    }) async {
      await pump(
        tester,
        scale: scale,
        at: at,
        choices: const [
          Choice.submenu(
            'New',
            children: [
              Choice('column', 'Column'),
              Choice('key', 'Key', enabled: false),
              Choice('index', 'Index'),
            ],
          ),
          Choice('open', 'Open'),
          Choice('rename', 'Rename'),
        ],
      );
      await open(tester);
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    testWidgets('opens beside its item, on the side with room, at any '
        'interface scale', (tester) async {
      for (final scale in [1.0, 1.5]) {
        for (final at in [Alignment.topLeft, Alignment.topRight]) {
          await openMenu(tester, scale: scale, at: at);
          await tester.tap(find.text('New'));
          await tester.pumpAndSettle();
          final list = menu(tester);
          final submenu = tester.getRect(
            find
                .ancestor(
                  of: find.text('Column'),
                  matching: find.byType(ChoicePanel),
                )
                .first,
          );
          final reason = 'scale $scale, $at';
          if (at == Alignment.topLeft) {
            expect(submenu.left, closeTo(list.right, 2), reason: reason);
          } else {
            expect(submenu.right, closeTo(list.left, 2), reason: reason);
          }
          expect(
            tester.getCenter(find.text('Column')).dy,
            closeTo(tester.getCenter(find.text('New')).dy, 1),
            reason: reason,
          );
          await tester.tap(find.text('Index'));
          await tester.pumpAndSettle();
          expect(picked, ['index']);
          expect(search(), findsNothing);
        }
      }
    });

    testWidgets('is walked with the keyboard, also after a click opened it', (
      tester,
    ) async {
      await openMenu(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(find.text('Column'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.text('Column'), findsNothing);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Column'), findsOneWidget);
      expect(picked, isEmpty);
      await press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Column'), findsNothing);
      expect(search(), findsOneWidget);

      await tester.tap(find.text('New'), kind: .mouse);
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(picked, ['index']);
    }, variant: TargetPlatformVariant.only(.linux));

    testWidgets('opens under the pointer, stays while it crosses to the '
        'submenu, closes on another item', (tester) async {
      await openMenu(tester);
      final mouse = await tester.createGesture(kind: .mouse);
      await mouse.addPointer(location: const Offset(900, 600));
      Future<void> rest(String label, int milliseconds) async {
        await mouse.moveTo(tester.getCenter(find.text(label)));
        await tester.pump();
        await tester.pump(Duration(milliseconds: milliseconds));
        await tester.pump();
      }

      await rest('New', 200);
      expect(find.text('Column'), findsOneWidget);
      await rest('Open', 100);
      await rest('Index', 500);
      expect(find.text('Column'), findsOneWidget);
      await rest('Rename', 400);
      expect(find.text('Column'), findsNothing);
    });

    testWidgets('has its items found by the search, by its name too', (
      tester,
    ) async {
      await openMenu(tester);
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.enterText(search(), 'new');
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceRow), findsNWidgets(3));
      expect(find.text('New'), findsNWidgets(3), reason: 'after each item');
      await tester.enterText(search(), 'new ind');
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceRow), findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      expect(picked, ['index']);
    });
  });

  testWidgets('a search without matches says so', (tester) async {
    await pump(tester);
    await open(tester);
    await tester.enterText(search(), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
  });

  testWidgets('a click outside closes the list without a choice', (
    tester,
  ) async {
    await pump(tester);
    await open(tester);
    await tester.tapAt(const Offset(900, 600));
    await tester.pumpAndSettle();
    expect(search(), findsNothing);
    expect(picked, isEmpty);
  });
}
