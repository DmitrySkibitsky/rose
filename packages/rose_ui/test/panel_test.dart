import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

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

  testWidgets('a field in a band stands midway between the band\'s edges, '
      'in every pane', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WindowFrame(
            titleBar: const SizedBox(height: 30),
            child: SplitLayout(
              axis: .horizontal,
              initialSize: 200,
              first: pane('left'),
              second: SplitLayout(
                axis: .vertical,
                initialSize: 200,
                first: pane('upper'),
                second: pane('lower'),
              ),
            ),
          ),
        ),
      ),
    );
    for (final name in ['left', 'upper', 'lower']) {
      expect(
        field(tester, name).top - band(tester, name).top,
        PanelHeader.fieldMargin,
        reason: name,
      );
      expect(
        band(tester, name).bottom - field(tester, name).bottom,
        PanelHeader.fieldMargin,
        reason: name,
      );
    }
    expect(band(tester, 'left').top, 30);
    expect(field(tester, 'lower').height, field(tester, 'upper').height);
  });
}
