import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/drivers/connection_profile.dart';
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
      DriverKind.sqlite,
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
}
