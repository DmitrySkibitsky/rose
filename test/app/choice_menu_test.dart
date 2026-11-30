import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/choice_menu.dart';
import 'package:rosebase/app/ui_scale.dart';

void main() {
  late List<String> picked;

  const fruits = ['Apple', 'Banana', 'Cherry', 'Date', 'Elderberry'];

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    Alignment at = Alignment.topLeft,
    String? selected,
    Set<String> disabled = const {},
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
              choices: () => [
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
              behavior: HitTestBehavior.opaque,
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
