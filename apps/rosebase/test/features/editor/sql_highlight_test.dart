import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/features/editor/sql_highlight.dart';

void main() {
  testWidgets('a field controller colors keywords, strings and numbers', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    const base = TextStyle(color: Color(0xFF000000), fontSize: 13);
    final controller = SqlHighlightController(.postgres)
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
    final controller = SqlHighlightController(.sqlite)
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

  testWidgets('lines the editor left plain are colored one by one', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    const base = TextStyle(color: Color(0xFF000000), fontSize: 13);
    final highlighter = SqlLineHighlighter(.mariadb, repaint: () {});
    TextSpan build(String text, {TextSpan? engine}) => highlighter.build(
      context: context,
      index: 0,
      codeLine: CodeLine(text),
      textSpan: engine ?? TextSpan(text: text, style: base),
      style: base,
    );

    final plain = build('SELECT 1;');
    expect(plain.toPlainText(), 'SELECT 1;');
    final colors = <Color?>{};
    plain.visitChildren((s) {
      if (s is TextSpan && s.text != null) colors.add(s.style?.color);
      return true;
    });
    expect(colors.where((c) => c != null && c != base.color), isNotEmpty);
    expect(identical(build('SELECT 1;'), plain), isTrue);

    // A frame of its own: the first line may have spent the frame's budget
    // (frameBudget), compiling the grammar.
    await tester.pump();
    // Left in unstyled pieces by an engine that gave up on the script.
    final gaveUp = build(
      'SELECT 2;',
      engine: const TextSpan(children: [TextSpan(text: 'SELECT 2;')]),
    );
    expect(gaveUp.toPlainText(), 'SELECT 2;');
    expect(
      gaveUp.children!.whereType<TextSpan>().any((c) => c.style != null),
      isTrue,
    );

    // Colored by the editor's engine, or too long to color: kept.
    const engine = TextSpan(
      children: [
        TextSpan(
          text: 'SELECT',
          style: TextStyle(color: Color(0xFF0000FF)),
        ),
        TextSpan(text: ' 1;'),
      ],
    );
    await tester.pump();
    expect(identical(build('SELECT 1;', engine: engine), engine), isTrue);
    final long = 'x' * (SqlLineHighlighter.maxLineLength + 1);
    expect(build(long).children, isNull);
  });

  testWidgets('lines over a frame\'s budget are colored after it', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    const base = TextStyle(color: Color(0xFF000000), fontSize: 13);
    var repaints = 0;
    final highlighter = SqlLineHighlighter(.mariadb, repaint: () => repaints++);
    addTearDown(highlighter.dispose);
    final values = List.generate(80, (i) => "'value $i'").join(',');
    final lines = [
      for (var i = 0; i < 200; i++) 'INSERT INTO t VALUES ($values); -- $i',
    ];
    bool colored(TextSpan span) =>
        span.children?.any((c) => c is TextSpan && c.style != null) ?? false;
    List<TextSpan> layOut() => [
      for (final line in lines)
        highlighter.build(
          context: context,
          index: 0,
          codeLine: CodeLine(line),
          textSpan: TextSpan(text: line, style: base),
          style: base,
        ),
    ];

    final first = layOut();
    expect(first.where(colored), isNotEmpty);
    expect(first.where((s) => !colored(s)), isNotEmpty);
    expect(repaints, 0);

    // Between frames the rest is colored, and the editor lays it out again.
    // The coloring runs in timers of the test's time, a pass a pump.
    for (var i = 0; i < 2000 && repaints == 0; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(repaints, 1);
    expect(layOut().every(colored), isTrue);
  });

  testWidgets('a disposed highlighter leaves no timer for the lines waiting', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    const base = TextStyle(color: Color(0xFF000000), fontSize: 13);
    final highlighter = SqlLineHighlighter(.mariadb, repaint: () {});
    final values = List.generate(80, (i) => "'value $i'").join(',');
    final spans = [
      for (var i = 0; i < 200; i++)
        for (final line in ['INSERT INTO t VALUES ($values); -- $i'])
          highlighter.build(
            context: context,
            index: 0,
            codeLine: CodeLine(line),
            textSpan: TextSpan(text: line, style: base),
            style: base,
          ),
    ];
    // Some lines went over the frame's budget and wait for the timer.
    expect(spans.where((s) => s.children == null), isNotEmpty);

    // The test ends here: a timer still pending fails it.
    highlighter.dispose();
  });
}
