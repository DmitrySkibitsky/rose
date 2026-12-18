import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/features/editor/sql_completion.dart';
import 'package:rosebase/features/editor/sql_editor.dart';

class FakeSchema() implements CompletionSource {
  @override
  List<String> get tables => const ['orders', 'customers'];

  @override
  List<String> get schemas => const [];

  @override
  List<String>? tablesIn(String schema) => null;

  @override
  List<({String name, String type})>? columnsOf(String table) =>
      switch (table) {
        'orders' => const [
          (name: 'id', type: 'integer'),
          (name: 'total', type: 'real'),
        ],
        _ => const [],
      };
}

void main() {
  late BuildContext context;

  Future<List<String>?> prompts(
    WidgetTester tester,
    String text,
    CodeLineSelection selection,
  ) async {
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );
    final controller = CodeLineEditingController.fromText(text)
      ..selection = selection;
    final value = SqlPromptsBuilder(
      controller,
      .sqlite,
      FakeSchema(),
    ).build(context, controller.codeLines[selection.extentIndex], selection);
    return value?.prompts.map((p) => p.word).toList();
  }

  testWidgets('columns of an alias from the statement at the caret', (
    tester,
  ) async {
    const text = 'SELECT 1;\nSELECT o.t FROM orders o;';
    expect(
      await prompts(
        tester,
        text,
        const CodeLineSelection.collapsed(index: 1, offset: 10),
      ),
      ['total'],
    );
  });

  testWidgets('no prompts for a selection or an empty word', (tester) async {
    const text = 'SELECT  FROM orders';
    expect(
      await prompts(
        tester,
        text,
        const CodeLineSelection.collapsed(index: 0, offset: 7),
      ),
      isNull,
    );
    expect(
      await prompts(
        tester,
        text,
        const CodeLineSelection(
          baseIndex: 0,
          baseOffset: 0,
          extentIndex: 0,
          extentOffset: 6,
        ),
      ),
      isNull,
    );
  });

  testWidgets('a statement being typed after the last one', (tester) async {
    const text = 'SELECT 1;\nSELECT * FROM cu';
    expect(
      await prompts(
        tester,
        text,
        const CodeLineSelection.collapsed(index: 1, offset: 16),
      ),
      ['customers'],
    );
  });

  group('in a script of 200,000 lines', () {
    // About 10 MB of SQL, a statement on every three lines.
    final script = List.generate(
      200000,
      (i) => switch (i % 3) {
        0 => 'SELECT id, total, note FROM customers c',
        1 => "  WHERE c.status = 'paid' AND c.total > $i",
        _ => '  ORDER BY c.id;',
      },
    ).join('\n');
    // A statement in the middle, its alias's columns asked for.
    const line = 100002;
    final controller = CodeLineEditingController.fromText(script);
    controller.selection = const CodeLineSelection.collapsed(
      index: line,
      offset: 0,
    );
    controller.replaceSelection('SELECT o.t FROM orders o;');
    final selection = const CodeLineSelection.collapsed(
      index: line,
      offset: 10,
    );

    test('completes from the statement at the caret', () {
      final (:sql, :caret) = statementAtCaret(
        controller.codeLines,
        selection,
        .sqlite,
      );
      expect(sql.trim(), startsWith('SELECT o.t FROM orders o;'));
      expect(sql.substring(caret - 3, caret), 'o.t');
    });

    testWidgets('builds its prompts within a frame of a keystroke', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      );
      final builder = SqlPromptsBuilder(controller, .sqlite, FakeSchema());
      List<String>? build() => builder
          .build(context, controller.codeLines[line], selection)
          ?.prompts
          .map((p) => p.word)
          .toList();
      expect(build(), ['total']);
      final times = <int>[];
      for (var i = 0; i < 20; i++) {
        final watch = Stopwatch()..start();
        build();
        times.add(watch.elapsedMicroseconds);
      }
      times.sort();
      // Reading the whole script took about 100 ms here; the median is far
      // below a frame, and the bound leaves room for a slow test machine.
      expect(times[times.length ~/ 2], lessThan(8000));
    });
  });
}
