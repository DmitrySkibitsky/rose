import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:postgres/postgres.dart';
import 'package:rosebase/core/chunk_codec.dart';
import 'package:rosebase/core/column_vector.dart';
import 'package:rosebase/core/columnar_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/postgres/pg_values.dart';

RawValue raw(String text) => RawValue(Uint8List.fromList(utf8.encode(text)));

/// A one-column chunk of type [oid] built from [values].
ColumnarTable column(int oid, List<Object?> values) {
  final builder = PgChunkBuilder(['c'], [oid]);
  for (final value in values) {
    builder.addRow([value]);
  }
  return builder.build();
}

List<String?> texts(ColumnarTable table, [int column = 0]) => [
  for (var r = 0; r < table.rowCount; r++)
    table.isNull(r, column) ? null : table.format(r, column),
];

void main() {
  group('kindOf', () {
    test('maps the built-in numeric, boolean, time and binary types', () {
      for (final oid in [20, 21, 23, 26]) {
        expect(kindOf(oid), ColumnKind.integer, reason: '$oid');
      }
      expect(kindOf(1700), ColumnKind.decimal);
      expect(kindOf(700), ColumnKind.real);
      expect(kindOf(701), ColumnKind.real);
      expect(kindOf(16), ColumnKind.boolean);
      for (final oid in [1082, 1083, 1114, 1184, 1266]) {
        expect(kindOf(oid), ColumnKind.timestamp, reason: '$oid');
      }
      expect(kindOf(17), ColumnKind.blob);
    });

    test('shows every other type as text', () {
      for (final oid in [25, 1043, 114, 3802, 2950, 1007, 50000]) {
        expect(kindOf(oid), ColumnKind.text, reason: '$oid');
      }
    });
  });

  group('PgChunkBuilder', () {
    test('keeps the server text of integers, decimals and reals', () {
      final builder = PgChunkBuilder(['i', 'n', 'f'], [20, 1700, 701]);
      builder
        ..addRow([raw('-9223372036854775808'), raw('12.3400'), raw('1e+100')])
        ..addRow([raw('42'), raw('0.000000000000000000001'), raw('NaN')]);
      final table = builder.build();

      expect(table.rowCount, 2);
      expect(builder.rowCount, 2);
      expect(
        [for (final c in table.columns) c.kind],
        [ColumnKind.integer, ColumnKind.decimal, ColumnKind.real],
      );
      expect(texts(table), ['-9223372036854775808', '42']);
      expect(texts(table, 1), ['12.3400', '0.000000000000000000001']);
      expect(texts(table, 2), ['1e+100', 'NaN']);
    });

    test('stores every column as UTF-8 text, whatever its kind', () {
      final table = PgChunkBuilder(['i', 'b', 'x'], [23, 16, 17]).build();
      expect(table.vectors, everyElement(isA<Utf8TextVector>()));
    });

    test('keeps text with any characters as sent', () {
      final table = column(25, [raw('héllo, 世界'), raw(''), raw('a\tb\nc')]);
      expect(table.columns.single.kind, ColumnKind.text);
      expect(texts(table), ['héllo, 世界', '', 'a\tb\nc']);
    });

    test('writes booleans sent as t and f as true and false', () {
      final table = column(16, [raw('t'), raw('f'), raw('')]);
      expect(table.columns.single.kind, ColumnKind.boolean);
      expect(texts(table), ['true', 'false', 'false']);
    });

    test('keeps dates and times with their time zone as written', () {
      final table =
          (PgChunkBuilder(['d', 'ts', 'tz', 'tm'], [1082, 1114, 1184, 1266])
                ..addRow([
                  raw('2024-02-29'),
                  raw('2024-02-29 23:59:59.123456'),
                  raw('2024-02-29 23:59:59+05:30'),
                  raw('12:00:00-03'),
                ]))
              .build();
      expect(
        [for (var c = 0; c < 4; c++) table.format(0, c)],
        [
          '2024-02-29',
          '2024-02-29 23:59:59.123456',
          '2024-02-29 23:59:59+05:30',
          '12:00:00-03',
        ],
      );
      expect(
        table.columns.map((c) => c.kind),
        everyElement(ColumnKind.timestamp),
      );
    });

    test('keeps bytea as the server\'s hex text', () {
      final table = column(17, [raw(r'\x0a1bff'), raw(r'\x')]);
      expect(table.columns.single.kind, ColumnKind.blob);
      expect(texts(table), [r'\x0a1bff', r'\x']);
    });

    test('marks nulls and the column nullable only when it has one', () {
      final builder = PgChunkBuilder(['a', 'b'], [23, 25])
        ..addRow([null, raw('x')])
        ..addRow([raw('1'), raw('y')])
        ..addRow([null, raw('z')]);
      final table = builder.build();

      expect(table.columns[0].nullable, isTrue);
      expect(table.columns[1].nullable, isFalse);
      expect(table.vectors[1].nulls, isNull);
      expect(texts(table), [null, '1', null]);
      expect(texts(table, 1), ['x', 'y', 'z']);
    });

    test('a null boolean is a null, not false', () {
      final table = column(16, [null, raw('t')]);
      expect(texts(table), [null, 'true']);
    });

    test('takes the bytes of a value the package left undecoded', () {
      final table = column(50000, [
        UndecodedBytes(
          typeOid: 50000,
          isBinary: false,
          bytes: Uint8List.fromList(utf8.encode('happy')),
          encoding: utf8,
        ),
      ]);
      expect(table.columns.single.kind, ColumnKind.text);
      expect(texts(table), ['happy']);
    });

    test('writes any other value as its string', () {
      final table = column(25, [
        7,
        1.5,
        true,
        const ['a', 'b'],
        DateTime.utc(2024, 1, 2),
      ]);
      expect(texts(table), [
        '7',
        '1.5',
        'true',
        '[a, b]',
        DateTime.utc(2024, 1, 2).toString(),
      ]);
    });

    test(
      'a chunk keeps its values, kinds and nulls through the chunk codec',
      () {
        final built =
            (PgChunkBuilder(['n', 'b'], [1700, 16])
                  ..addRow([raw('1.50'), raw('t')])
                  ..addRow([null, null]))
                .build();
        final table = decodeChunk(encodeChunk(built));
        expect(table.columns.map((c) => c.kind), [
          ColumnKind.decimal,
          ColumnKind.boolean,
        ]);
        expect(texts(table), ['1.50', null]);
        expect(texts(table, 1), ['true', null]);
      },
    );

    test('builds the names in order and an empty chunk without rows', () {
      final table = PgChunkBuilder(['x', 'y'], [25, 23]).build();
      expect(table.rowCount, 0);
      expect(table.columns.map((c) => c.name), ['x', 'y']);
      expect(table.vectors.map((v) => v.length), [0, 0]);
    });

    test('grows past the first buffer for long values and many rows', () {
      final long = 'x' * 5000;
      final builder = PgChunkBuilder(['c'], [25]);
      for (var i = 0; i < 1000; i++) {
        builder.addRow([raw(i == 500 ? long : '$i')]);
      }
      final table = builder.build();
      expect(table.rowCount, 1000);
      expect(table.format(0, 0), '0');
      expect(table.format(500, 0), long);
      expect(table.format(999, 0), '999');
    });
  });

  group('rawTypeRegistry', () {
    final context = CodecContext.withDefaults(typeRegistry: rawTypeRegistry);

    Object? decode(int oid, Uint8List? bytes) =>
        rawTypeRegistry.decode(EncodedValue.text(bytes, typeOid: oid), context);

    test('decodes every built-in type to the bytes the server sent', () {
      for (final oid in [16, 17, 20, 25, 114, 1184, 1700, 3802, 16383]) {
        final bytes = Uint8List.fromList(utf8.encode('v$oid'));
        final value = decode(oid, bytes);
        expect(value, isA<RawValue>(), reason: '$oid');
        expect((value! as RawValue).bytes, bytes, reason: '$oid');
      }
    });

    test('decodes a null of a built-in type to null', () {
      expect(decode(23, null), isNull);
    });

    test('leaves a type outside the built-in range to the package', () {
      final value = decode(16384, Uint8List.fromList(utf8.encode('mood')));
      expect(value, isA<UndecodedBytes>());
      expect((value! as UndecodedBytes).asString, 'mood');
    });

    test('still encodes parameters with the package\'s encoders', () {
      final encoded = rawTypeRegistry.encode(
        TypedValue(Type.integer, 42),
        context,
      );
      expect(encoded, isA<EncodedValue>());
      expect((encoded! as EncodedValue).bytes, isNotNull);
    });
  });

  group('firstText', () {
    final schema = ResultSchema([
      ResultSchemaColumn(typeOid: 25, type: Type.text),
    ]);

    Result result(List<Object?> values) => Result(
      rows: [
        for (final v in values) ResultRow(values: [v], schema: schema),
      ],
      affectedRows: values.length,
      schema: schema,
    );

    test('is null for no rows and for a null value', () {
      expect(firstText(result([])), isNull);
      expect(firstText(result([null])), isNull);
    });

    test('decodes raw and undecoded bytes as UTF-8', () {
      expect(firstText(result([raw('12345')])), '12345');
      expect(
        firstText(
          result([
            UndecodedBytes(
              typeOid: 50000,
              isBinary: false,
              bytes: Uint8List.fromList(utf8.encode('ü')),
              encoding: utf8,
            ),
          ]),
        ),
        'ü',
      );
    });

    test(
      'writes any other value as its string and reads only the first row',
      () {
        expect(firstText(result([7, raw('ignored')])), '7');
      },
    );
  });
}
