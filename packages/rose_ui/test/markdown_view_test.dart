import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

String _describe(MarkdownBlock block) => switch (block) {
  MarkdownHeading(:final level, :final text) => 'h$level $text',
  MarkdownParagraph(:final text) => 'p $text',
  MarkdownBullet(:final text) => '- $text',
};

void main() {
  test('Windows line endings read the same', () {
    final blocks = parseMarkdown('# Title\r\n\r\nText\r\n- item\r\n');
    expect(blocks.map(_describe), ['h1 Title', 'p Text', '- item']);
  });

  test('headings, paragraphs and bullets, lines joined', () {
    final blocks = parseMarkdown('''
# Title

A paragraph
over two lines.

## Section

- one item
  that goes on
- another
A paragraph right after a list.
''');
    expect(blocks.map(_describe), [
      'h1 Title',
      'p A paragraph over two lines.',
      'h2 Section',
      '- one item that goes on',
      '- another',
      'p A paragraph right after a list.',
    ]);
  });

  test('markup it cannot show is refused, not shown', () {
    for (final source in [
      '1. numbered',
      '* starred',
      '> quoted',
      '| a | b |',
      '```\ncode\n```',
      '#### deep heading',
      '    indented code',
    ]) {
      expect(
        () => parseMarkdown(source),
        throwsFormatException,
        reason: source,
      );
    }
  });

  test('inline markup becomes styled spans, links their text', () {
    const code = TextStyle(fontFamily: 'monospace');
    final spans = markdownSpans(
      'A **bold** `file`, <https://example.org> and [docs](https://d.org).',
      code: code,
    ).cast<TextSpan>();
    expect(
      spans.map((s) => s.text).join(),
      'A bold file, https://example.org and docs (https://d.org).',
    );
    expect(
      spans.firstWhere((s) => s.text == 'bold').style?.fontWeight,
      FontWeight.w600,
    );
    expect(spans.firstWhere((s) => s.text == 'file').style, code);
  });

  testWidgets('the view shows each block and marks headings', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownView(blocks: parseMarkdown('# Title\n\n- **item**\n')),
        ),
      ),
    );
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('item', findRichText: true), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Title')),
      matchesSemantics(label: 'Title', isHeader: true),
    );
  });

  testWidgets('a link is its text, and a tap gives its address', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownView(
            blocks: parseMarkdown('See [the issues](https://example.org/i).'),
            onLink: opened.add,
          ),
        ),
      ),
    );
    expect(find.text('See the issues.', findRichText: true), findsOneWidget);
    await tester.tapOnText(find.textRange.ofSubstring('the issues'));
    expect(opened, [Uri.parse('https://example.org/i')]);
  });
}
