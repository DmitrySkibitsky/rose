import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  late List<int> changes;

  Future<void> pumpBox(WidgetTester tester, {int value = 13}) async {
    changes = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              // Passes each change back, as the settings do.
              StatefulBuilder(
                builder: (context, setState) => NumberBox(
                  value: value,
                  min: 8,
                  max: 32,
                  onChanged: (v) => setState(() {
                    changes.add(v);
                    value = v;
                  }),
                ),
              ),
              const TextField(key: Key('other')),
            ],
          ),
        ),
      ),
    );
  }

  String shown(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).first).controller!.text;

  testWidgets('a typed number applies on Enter, moved into the range', (
    tester,
  ) async {
    await pumpBox(tester);
    await tester.enterText(find.byType(TextField).first, '40');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump();
    expect(changes, [32]);
    expect(shown(tester), '32');

    await tester.enterText(find.byType(TextField).first, '5');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump();
    expect(changes, [32, 8]);
  });

  testWidgets('a typed number applies when the field loses the keyboard', (
    tester,
  ) async {
    await pumpBox(tester);
    await tester.enterText(find.byType(TextField).first, '20');
    expect(changes, isEmpty, reason: 'nothing applies while typing');
    await tester.tap(find.byKey(const Key('other')));
    await tester.pump();
    expect(changes, [20]);
  });

  testWidgets('an emptied field goes back to the value', (tester) async {
    await pumpBox(tester);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    expect(find.text('13'), findsOneWidget, reason: 'the placeholder');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump();
    expect(changes, isEmpty);
    expect(shown(tester), '13');
  });

  testWidgets('the buttons and Up and Down step within the range', (
    tester,
  ) async {
    await pumpBox(tester, value: 31);
    await tester.tap(find.byTooltip('Larger'));
    await tester.pump();
    expect(changes, [32]);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add))
          .onPressed,
      isNull,
      reason: 'nothing is larger than the maximum',
    );

    await tester.tap(find.byType(TextField).first);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(changes, [32, 31, 30]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(changes.last, 31);
  });

  testWidgets('a drop-down is as wide whichever item is chosen', (
    tester,
  ) async {
    Future<double> width(String value) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SelectBox<String>(
                value: value,
                choices: const [
                  Choice('a', 'A'),
                  Choice('b', 'A much longer item'),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(SelectBox<String>)).width;
    }

    expect(await width('a'), await width('b'));
    expect(find.text('A much longer item'), findsOneWidget);
    expect(find.text('A').hitTestable(), findsNothing);
  });
}
