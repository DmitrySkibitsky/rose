import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

enum _Kind() {
  side,
  field,
}

void main() {
  late FocusBlocksController blocks;
  late List<FocusNode> nodes;

  setUp(() {
    blocks = FocusBlocksController();
    nodes = [for (var i = 0; i < 4; i++) FocusNode(debugLabel: '$i')];
  });
  tearDown(() {
    for (final node in nodes) {
      node.dispose();
    }
  });

  /// A side block with a button, then two field blocks one under the
  /// other; the fourth node is a hidden field.
  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Material(
        child: FocusBlocks(
          controller: blocks,
          rank: (kind) => (kind as _Kind).index,
          child: Row(
            children: [
              FocusBlock(
                kind: _Kind.side,
                child: TextButton(
                  focusNode: nodes[0],
                  onPressed: () {},
                  child: const Text('side'),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    for (final i in [1, 2])
                      FocusBlock(
                        kind: _Kind.field,
                        child: TextField(focusNode: nodes[i]),
                      ),
                    ExcludeFocus(
                      child: FocusBlock(
                        kind: _Kind.field,
                        child: TextField(focusNode: nodes[3]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  String? focused() => FocusManager.instance.primaryFocus?.debugLabel;

  testWidgets('next and previous go round the blocks by rank, then from the '
      'top', (tester) async {
    await pump(tester);
    expect(blocks.next(), isTrue);
    await tester.pump();
    expect(focused(), '0');
    expect(blocks.current, _Kind.side);
    final order = <String?>[];
    for (var i = 0; i < 3; i++) {
      blocks.next();
      await tester.pump();
      order.add(focused());
    }
    expect(order, ['1', '2', '0']);
    blocks.previous();
    await tester.pump();
    expect(focused(), '2');
  });

  testWidgets('a kind goes to the block of it entered last, and on to the '
      'next one of it from there', (tester) async {
    await pump(tester);
    nodes[2].requestFocus();
    await tester.pump();
    nodes[0].requestFocus();
    await tester.pump();

    blocks.goTo(_Kind.field);
    await tester.pump();
    expect(focused(), '2');
    blocks.goTo(_Kind.field);
    await tester.pump();
    expect(focused(), '1', reason: 'the hidden field is out of reach');
  });
}
