import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/chunk_builder.dart';
import 'package:wingbase/core/column_vector.dart';
import 'package:wingbase/core/table_data.dart';

/// Builds one column from [values]: int, double, String, Uint8List or null.
(ColumnKind, ColumnVector) column(List<Object?> values) {
  final builder = DynamicColumnBuilder();
  for (final v in values) {
    switch (v) {
      case null:
        builder.addNull();
      case int():
        builder.addInt(v);
      case double():
        builder.addDouble(v);
      case String():
        builder.addText(v);
      case Uint8List():
        builder.addBlob(v);
    }
  }
  return builder.build();
}

List<String?> shown(ColumnVector v) => [
  for (var i = 0; i < v.length; i++) v.isNull(i) ? null : v.format(i),
];

void main() {
  test('integers stay integers', () {
    final (kind, vector) = column([1, null, -3]);
    expect(kind, ColumnKind.integer);
    expect(vector, isA<IntVector>());
    expect(shown(vector), ['1', null, '-3']);
  });

  test('integers mixed with floats become reals', () {
    final (kind, vector) = column([1, 2.5, null]);
    expect(kind, ColumnKind.real);
    expect(shown(vector), ['1.0', '2.5', null]);
  });

  test('text is stored as UTF-8 and decoded when shown', () {
    final (kind, vector) = column(['a', 'привет', null, '']);
    expect(kind, ColumnKind.text);
    expect(vector, isA<Utf8TextVector>());
    expect(shown(vector), ['a', 'привет', null, '']);
  });

  test('blobs are shown as a hex preview', () {
    final (kind, vector) = column([
      Uint8List.fromList([0, 15, 255]),
      Uint8List(40),
    ]);
    expect(kind, ColumnKind.blob);
    expect(vector.format(0), '000FFF');
    expect(vector.format(1), '${'00' * 32}…');
  });

  test('other mixes fall back to text', () {
    final (kind, vector) = column([
      1,
      'two',
      3.5,
      Uint8List.fromList([10]),
      null,
    ]);
    expect(kind, ColumnKind.text);
    expect(shown(vector), ['1', 'two', '3.5', '0A', null]);
  });

  test('a column of only NULLs is text with every value null', () {
    final (kind, vector) = column([null, null]);
    expect(kind, ColumnKind.text);
    expect(shown(vector), [null, null]);
  });

  test('bytes can be written straight into the buffer', () {
    final builder = DynamicColumnBuilder();
    final start = builder.reserveBytes(3);
    builder.bytesBuffer.setAll(start, 'abc'.codeUnits);
    builder.commitText(3);
    builder.addText('d');
    final (_, vector) = builder.build();
    expect(shown(vector), ['abc', 'd']);
  });

  test('many rows grow every buffer', () {
    final (_, vector) = column([for (var i = 0; i < 5000; i++) 'v$i']);
    expect(vector.length, 5000);
    expect(vector.format(4999), 'v4999');
  });

  test('ResultChunkBuilder names columns and marks nullable ones', () {
    final builder = ResultChunkBuilder(['id', 'name']);
    builder.columns[0]
      ..addInt(1)
      ..addInt(2);
    builder.columns[1]
      ..addText('x')
      ..addNull();
    final table = builder.build();
    expect(table.rowCount, 2);
    expect(table.columns.map((c) => (c.name, c.kind, c.nullable)), [
      ('id', ColumnKind.integer, false),
      ('name', ColumnKind.text, true),
    ]);
  });
}
