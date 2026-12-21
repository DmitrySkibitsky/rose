import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  late Set<String> checked;

  Future<void> open(
    WidgetTester tester, {
    Set<String> initial = const {},
  }) async {
    checked = {...initial};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: UiLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCheckMenu<String>(
                context,
                groups: [
                  const CheckGroup([
                    Choice('apple', 'apple'),
                  ], heading: 'Shown'),
                  const CheckGroup([
                    Choice('apple', 'apple'),
                    Choice('pear', 'pear', enabled: false),
                    Choice('plum', 'plum'),
                  ], heading: 'All'),
                ],
                checked: checked,
                onChanged: (now) => checked = now,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  List<bool?> ticks(WidgetTester tester) => [
    for (final box in tester.widgetList<Checkbox>(find.byType(Checkbox)))
      box.value,
  ];

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('Up, Down and Enter tick from the keyboard, over headings and '
      'disabled items', (tester) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.enter);
    expect(checked, {'apple'});
    expect(ticks(tester), [true, true, false, false], reason: 'both boxes');

    // Down: the second apple, then past the pear to the plum.
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.arrowDown);
    await press(tester, LogicalKeyboardKey.enter);
    expect(checked, {'apple', 'plum'});

    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.enter);
    expect(checked, {'plum'});
    expect(find.byType(CheckMenu<String>), findsOneWidget, reason: 'open');

    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byType(CheckMenu<String>), findsNothing);
  });

  testWidgets('typing narrows the list, and Enter ticks the first found', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'um');
    await tester.pumpAndSettle();
    expect(find.text('Shown'), findsNothing, reason: 'nothing of it found');
    await press(tester, LogicalKeyboardKey.enter);
    expect(checked, {'plum'});
  });

  testWidgets('the buttons tick and untick what is found, not what is '
      'disabled', (tester) async {
    await open(tester, initial: {'pear'});
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(checked, {'apple', 'pear', 'plum'});
    await tester.tap(find.text('Deselect all'));
    await tester.pumpAndSettle();
    expect(checked, {'pear'});
  });
}
