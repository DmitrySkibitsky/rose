import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/features/editor/hint_index.dart';

/// [index] as values to compare.
List<Object> _shape(HintIndex index) => [
  index.lineCount,
  for (final i in index.inserts)
    [
      i.firstLine,
      i.lastLine,
      i.table,
      i.columns,
      i.rowLines.toList(),
      i.rowColumns.toList(),
    ],
];

Future<HintIndex> _piecewise(String text, DriverKind driver) {
  final controller = CodeLineEditingController.fromText(text);
  addTearDown(controller.dispose);
  final done = Completer<HintIndex>();
  final indexer = HintIndexer(
    driver,
    lines: () => controller.codeLines,
    onIndex: done.complete,
  );
  addTearDown(indexer.dispose);
  indexer.changed();
  return done.future;
}

void main() {
  test('indexes the rows of long INSERTs, not short ones or others', () {
    final rows = [for (var i = 0; i < 2000; i++) "($i, 'r$i')"];
    final text =
        'insert into short (a) values (1);\n'
        'insert into t (id, name) values\n${rows.join(',\n')};\n'
        'insert into u values ${rows.join(', ')} on conflict do nothing;\n'
        "select '${'x' * 20000}';";
    final index = buildHintIndex(text, .postgres);
    expect(index.lineCount, 2004);
    expect(index.inserts, hasLength(2));
    final t = index.inserts.first;
    expect((t.firstLine, t.lastLine, t.table), (1, 2001, 't'));
    expect(t.columns, ['id', 'name']);
    expect((t.rowLines.first, t.rowColumns.first), (2, 0));
    expect(t.rowLines.length, greaterThan(2));
    final u = index.inserts.last;
    expect(
      (u.firstLine, u.lastLine, u.table, u.columns),
      (2002, 2002, 'u', null),
    );
    expect(index.at(1500), same(t));
    expect(index.at(2003), isNull);
  });

  test('read piece by piece, the index is the one of the whole text', () async {
    // Strings, comments and statements across the pieces' edges.
    final rows = [
      for (var i = 0; i < 6000; i++)
        "($i, 'a; (\n$i', /* ) ; */ E'\\' ;', -- ;\n 'end')",
    ];
    final text = [
      for (final table in ['a', 'b', 'c'])
        'insert into $table (id, s, t, u) values ${rows.join(',\n')};',
    ].join('\n-- next\n');
    expect(text.length, greaterThan(4 * (1 << 16)));
    final whole = buildHintIndex(text, .postgres);
    expect(whole.inserts, hasLength(3));
    expect(_shape(await _piecewise(text, .postgres)), _shape(whole));
  });
}
