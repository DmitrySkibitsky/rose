import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/features/settings/font_choice.dart';

void main() {
  late List<String?> picked;

  Future<void> pump(
    WidgetTester tester, {
    String? value,
    double scale = 1,
    Alignment at = Alignment.topCenter,
  }) async {
    picked = [];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fontFamiliesProvider.overrideWith(
            (ref) async => const [
              FontFamily('DejaVu Sans'),
              FontFamily('Fira Code', monospace: true),
              FontFamily('Inter'),
              FontFamily('ZedMono Nerd Font', monospace: true),
            ],
          ),
        ],
        child: MaterialApp(
          builder: (_, child) => UiScale(scale: scale, child: child!),
          home: Scaffold(
            body: Align(
              alignment: at,
              child: StatefulBuilder(
                builder: (context, setState) => FontChoice(
                  value: value,
                  builtIn: AppFonts.jetBrainsMono,
                  desktop: 'Inter',
                  onChanged: (f) => setState(() {
                    picked.add(f);
                    value = f;
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(FontChoice));
    await tester.pumpAndSettle();
  }

  Finder search() => find.ancestor(
    of: find.text('Search fonts'),
    matching: find.byType(TextField),
  );

  testWidgets('the button names the chosen family, or the built-in one', (
    tester,
  ) async {
    await pump(tester);
    final builtIn = tester.widget<Text>(find.text('JetBrains Mono'));
    expect(builtIn.style!.fontFamily, AppFonts.jetBrainsMono);
    await pump(tester, value: 'Fira Code');
    final label = tester.widget<Text>(find.text('Fira Code'));
    expect(label.style!.fontFamily, 'Fira Code', reason: 'shown in itself');
  });

  testWidgets('typing narrows the list and Enter picks the first match', (
    tester,
  ) async {
    await pump(tester);
    await open(tester);
    expect(find.text('Inter  '), findsNothing);
    expect(find.text('DejaVu Sans'), findsOneWidget);
    expect(find.text('mono'), findsNWidgets(2));
    await tester.enterText(search(), 'zed nerd');
    await tester.pumpAndSettle();
    expect(find.text('DejaVu Sans'), findsNothing);
    await tester.testTextInput.receiveAction(.done);
    await tester.pumpAndSettle();
    expect(picked, ['ZedMono Nerd Font']);
    expect(search(), findsNothing, reason: 'the list closed');
  });

  testWidgets('Up and Down move through the list from the chosen family', (
    tester,
  ) async {
    await pump(tester, value: 'DejaVu Sans');
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.testTextInput.receiveAction(.done);
    await tester.pumpAndSettle();
    expect(picked, ['Fira Code']);
  });

  testWidgets('the built-in family is picked as null, the desktop\'s by '
      'name', (tester) async {
    await pump(tester, value: 'Fira Code');
    await open(tester);
    expect(find.text('desktop font'), findsOneWidget);
    await tester.tap(
      find.textContaining('JetBrains Mono', findRichText: true).last,
    );
    await tester.pumpAndSettle();
    expect(picked, [null]);
    await open(tester);
    await tester.tap(find.textContaining('Inter', findRichText: true).last);
    await tester.pumpAndSettle();
    expect(picked, [null, 'Inter']);
  });

  testWidgets('Escape and a click outside close the list unchanged', (
    tester,
  ) async {
    await pump(tester);
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(search(), findsNothing);
    await open(tester);
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();
    expect(search(), findsNothing);
    expect(picked, isEmpty);
  });

  testWidgets('the list opens under the button at any interface scale, '
      'and over it near the bottom', (tester) async {
    for (final (scale, at) in [
      (1.0, Alignment.topCenter),
      (1.5, Alignment.topCenter),
      (1.5, Alignment.bottomCenter),
    ]) {
      await pump(tester, scale: scale, at: at);
      await open(tester);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: search(),
                matching: find.byType(EditableText),
              ),
            )
            .focusNode
            .hasFocus,
        isTrue,
        reason: 'typing searches each time the list opens',
      );
      final button = tester.getRect(find.byType(FontChoice));
      final list = tester.getRect(
        find.ancestor(of: search(), matching: find.byType(Material)).first,
      );
      if (at == Alignment.topCenter) {
        expect(list.top, closeTo(button.bottom + 4 * scale, 1));
      } else {
        expect(list.bottom, closeTo(button.top - 4 * scale, 1));
      }
      expect(list.left, closeTo(button.left, 1));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
  });
}
