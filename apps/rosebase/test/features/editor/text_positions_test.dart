import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/features/editor/text_positions.dart';

void main() {
  const text = 'ab\ncde\n\nf';

  test('offsets and line/column positions convert both ways', () {
    for (var offset = 0; offset <= text.length; offset++) {
      final p = positionAt(text, offset);
      expect(
        offsetAt(text, p.line, p.column),
        offset,
        reason: 'offset $offset',
      );
    }
    expect(positionAt(text, 4), (line: 1, column: 1));
    expect(offsetAt(text, 1, 99), 6); // clamped to the end of the line
    expect(offsetAt(text, 9, 0), text.length);
  });

  test('line starts give the line positionAt gives, for every offset', () {
    for (final text in [text, '', '\n', 'a\n', '\n\nb\n']) {
      final lines = LineStarts(text);
      for (var offset = -1; offset <= text.length + 1; offset++) {
        expect(
          lines.lineAt(offset),
          positionAt(text, offset).line,
          reason: '${text.length} characters, offset $offset',
        );
      }
    }
  });

  test('the statement at the caret', () {
    const sql = 'SELECT 1;\nSELECT 2;\n\n  SELECT 3';
    final statements = splitStatements(.sqlite, sql);
    String at(int offset) {
      final r = statementAt(statements, offset)!;
      return sql.substring(r.start, r.end);
    }

    expect(at(0), 'SELECT 1;');
    expect(at(9), 'SELECT 1;'); // right after the semicolon
    expect(at(14), 'SELECT 2;');
    expect(at(20), 'SELECT 2;'); // blank line after it
    expect(at(sql.length), 'SELECT 3');
    expect(statementAt(const [], 0), isNull);
  });
}
