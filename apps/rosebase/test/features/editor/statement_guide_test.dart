import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/features/editor/statement_guide.dart';

void main() {
  CodeLines lines(String text) => CodeLines.fromText(text);

  test('the statements near the lines in view, by their lines', () {
    const sql = 'select 1;\n\nselect a,\n  b\nfrom t;\n-- note\nselect 3;';
    expect(statementLinesNear(lines(sql), 0, 6, .sqlite), [
      (first: 0, last: 0),
      (first: 2, last: 4),
      (first: 6, last: 6),
    ]);
    expect(statementLinesNear(lines(sql), 3, 3, .sqlite), [
      (first: 2, last: 4),
    ]);
  });

  test('a large script is read only around the lines asked for', () {
    final sql = [for (var i = 0; i < 100000; i++) 'select $i;'].join('\n');
    final near = statementLinesNear(lines(sql), 50000, 50030, .sqlite);
    expect(near.first, (first: 50000, last: 50000));
    expect(near, hasLength(31));

    // A statement that begins far above the window is not marked: where it
    // begins is not read.
    final long = [
      'select',
      for (var i = 0; i < 5000; i++) '  a$i,',
      '  b',
      'from t;',
    ];
    expect(
      statementLinesNear(lines(long.join('\n')), 4000, 4010, .sqlite),
      isEmpty,
    );
  });

  test('where the caret is in the script, and what kind of statement', () {
    const sql = 'use d;\nselect 1;\ncreate table t (a int);';
    expect(scriptPosition(sql, sql.indexOf('1'), .mariadb), (
      index: 2,
      count: 3,
      kind: 'SELECT',
    ));
    expect(scriptPosition(sql, sql.length, .mariadb), (
      index: 3,
      count: 3,
      kind: 'CREATE TABLE',
    ));
  });
}
