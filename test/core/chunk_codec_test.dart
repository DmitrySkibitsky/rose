import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/chunk_builder.dart';
import 'package:wingbase/core/chunk_codec.dart';
import 'package:wingbase/core/columnar_table.dart';
import 'package:wingbase/core/synthetic_table.dart';

void expectSameCells(ColumnarTable a, ColumnarTable b) {
  expect(b.rowCount, a.rowCount);
  expect(b.columns.map((c) => (c.name, c.kind, c.nullable)).toList(), [
    for (final c in a.columns) (c.name, c.kind, c.nullable),
  ]);
  for (var r = 0; r < a.rowCount; r++) {
    for (var c = 0; c < a.columns.length; c++) {
      expect(b.isNull(r, c), a.isNull(r, c), reason: 'row $r column $c');
      if (!a.isNull(r, c)) expect(b.format(r, c), a.format(r, c));
    }
  }
}

void main() {
  test('every synthetic column type survives encoding', () {
    final table = buildSyntheticTable(rows: 300, columns: 20);
    expectSameCells(table, decodeChunk(encodeChunk(table)));
  });

  test('query result columns survive encoding', () {
    final builder = ResultChunkBuilder(['i', 'r', 't', 'b']);
    for (var i = 0; i < 100; i++) {
      builder.columns[0].addInt(i);
      builder.columns[1].addDouble(i / 3);
      i.isEven
          ? builder.columns[2].addText('текст $i')
          : builder.columns[2].addNull();
      builder.columns[3].addBlob(Uint8List.fromList([i, i]));
    }
    final table = builder.build();
    expectSameCells(table, decodeChunk(encodeChunk(table)));
  });

  test('a chunk crosses an isolate boundary', () async {
    final decoded = decodeChunk(
      await Isolate.run(
        () => encodeChunk(buildSyntheticTable(rows: 50, columns: 9)),
      ),
    );
    expectSameCells(buildSyntheticTable(rows: 50, columns: 9), decoded);
  });
}
