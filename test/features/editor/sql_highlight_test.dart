import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/features/editor/sql_highlight.dart';

void main() {
  testWidgets('a field controller colors keywords, strings and numbers', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    const base = TextStyle(color: Color(0xFF000000), fontSize: 13);
    final controller = SqlHighlightController(DriverKind.postgres)
      ..text = "title = 'Ann' AND id > 1";
    final span = controller.buildTextSpan(
      context: tester.element(find.byType(SizedBox)),
      style: base,
      withComposing: false,
    );
    expect(span.toPlainText(), controller.text);

    final colors = <String, Color?>{};
    span.visitChildren((s) {
      if (s is TextSpan && s.text != null) {
        colors[s.text!] = s.style?.color ?? span.style?.color;
      }
      return true;
    });
    expect(colors['title = '], base.color);
    expect(colors["'Ann'"], isNot(base.color));
    expect(colors['AND'], isNot(base.color));
    expect(colors['1'], isNot(base.color));
  });

  testWidgets('text being composed is not highlighted', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final controller = SqlHighlightController(DriverKind.sqlite)
      ..value = const TextEditingValue(
        text: 'id AND',
        composing: TextRange(start: 3, end: 6),
      );
    final span = controller.buildTextSpan(
      context: tester.element(find.byType(SizedBox)),
      withComposing: true,
    );
    expect(span.toPlainText(), 'id AND');
    expect(
      (span.children![1] as TextSpan).style?.decoration,
      TextDecoration.underline,
    );
  });
}
