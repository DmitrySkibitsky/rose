import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/panel.dart';
import 'package:rose_ui/split_layout.dart';

void main() {
  Widget pane(String name) => Panel(
    headerPadding: const EdgeInsets.symmetric(horizontal: 4),
    header: Builder(
      builder: (context) => SelectBox<String>(
        height: Panel.fieldHeight(context),
        value: name,
        choices: [Choice(name, name)],
        onChanged: (_) {},
      ),
    ),
    body: const SizedBox.expand(),
  );

  Rect field(WidgetTester tester, String name) => tester.getRect(
    find.ancestor(of: find.text(name), matching: find.byType(Material)).first,
  );

  Rect band(WidgetTester tester, String name) => tester.getRect(
    find.ancestor(of: find.text(name), matching: find.byType(PanelHeader)),
  );

  testWidgets('a field in a band at the window\'s top is midway between the '
      'edge and the line; lower bands add nothing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WindowFrame(
            child: SplitLayout(
              axis: Axis.horizontal,
              initialSize: 200,
              first: pane('left'),
              second: SplitLayout(
                axis: Axis.vertical,
                initialSize: 200,
                first: pane('upper'),
                second: pane('lower'),
              ),
            ),
          ),
        ),
      ),
    );
    const gap = WindowFrame.inset + PanelHeader.fieldMargin;
    for (final name in ['left', 'upper']) {
      expect(field(tester, name).top, gap, reason: name);
      expect(
        band(tester, name).bottom - field(tester, name).bottom,
        gap,
        reason: name,
      );
    }
    expect(
      band(tester, 'lower').bottom - field(tester, 'lower').bottom,
      PanelHeader.fieldMargin,
    );
    expect(field(tester, 'lower').height, field(tester, 'upper').height);
  });
}
