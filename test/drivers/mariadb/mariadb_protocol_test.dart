import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/table_data.dart';
import 'package:wingbase/drivers/mariadb/mariadb_protocol.dart';
import 'package:wingbase/drivers/mariadb/mariadb_splitter.dart';
import 'package:wingbase/drivers/mariadb/mariadb_values.dart';
import 'package:wingbase/drivers/mariadb/mariadb_worker.dart';
import 'package:wingbase/drivers/sql_dialect.dart';

List<String> split(String sql) => [
  for (final s in splitMariaDbScript(sql)) sql.substring(s.start, s.textEnd),
];

String hex(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

/// A packet with its four-byte header.
List<int> frame(List<int> payload, int sequence) => [
  payload.length & 0xFF,
  payload.length >> 8 & 0xFF,
  payload.length >> 16,
  sequence,
  ...payload,
];

/// A column definition packet.
Uint8List column(String name, int type, {int charset = 45}) {
  List<int> str(String s) => [s.length, ...utf8.encode(s)];
  return Uint8List.fromList([
    ...str('def'),
    ...str('db'),
    ...str('t'),
    ...str('t'),
    ...str(name),
    ...str(name),
    0x0C,
    charset & 0xFF,
    charset >> 8,
    0, 0, 0, 0, // display length
    type,
    0, 0, // flags
    0, // decimals
    0, 0,
  ]);
}

void main() {
  group('script splitting', () {
    test('splits on semicolons and drops empty statements', () {
      expect(split('SELECT 1; ; SELECT 2'), ['SELECT 1', 'SELECT 2']);
    });

    test('strings, identifiers and comments keep their semicolons', () {
      expect(
        split(
          r'''SELECT 'a;b', 'it\'s;', "c;\"d", `e;f` # g;h'''
          '\n-- i;j\n/* k; */ FROM t; SELECT 2',
        ),
        [
          r'''SELECT 'a;b', 'it\'s;', "c;\"d", `e;f` # g;h'''
              '\n-- i;j\n/* k; */ FROM t',
          'SELECT 2',
        ],
      );
    });

    test('-- needs a space to start a comment', () {
      expect(split('SELECT 1--1; SELECT 2'), ['SELECT 1--1', 'SELECT 2']);
    });

    test('DELIMITER changes what ends a statement', () {
      const sql =
          'DELIMITER //\n'
          'CREATE PROCEDURE p() BEGIN SELECT 1; SELECT 2; END//\n'
          'delimiter ;\n'
          'CALL p();';
      expect(split(sql), [
        'CREATE PROCEDURE p() BEGIN SELECT 1; SELECT 2; END',
        'CALL p()',
      ]);
      final ranges = splitMariaDbStatements(sql);
      expect(
        sql.substring(ranges.first.start, ranges.first.end),
        endsWith('END//'),
      );
    });

    test(r'a $$ delimiter right after a word', () {
      expect(split('DELIMITER \$\$\nSELECT 1; END\$\$ SELECT 2'), [
        'SELECT 1; END',
        'SELECT 2',
      ]);
    });
  });

  group('error positions', () {
    const message =
        'You have an error in your SQL syntax; check the manual that '
        'corresponds to your MariaDB server version for the right syntax to '
        'use near';

    test('the quoted rest of the statement places the error', () {
      const statement = 'SELECT a\nFROM t t t';
      expect(errorOffset(statement, "$message 't' at line 2"), 18);
    });

    test('a quote cut short is found from its line on', () {
      final statement = 'SELECT 1 FROM\nWHERE ${'x' * 100}';
      final quote = statement.substring(14, 94);
      expect(errorOffset(statement, "$message '$quote' at line 2"), 14);
    });

    test('an empty quote means the end of the statement', () {
      expect(errorOffset('SELECT', "$message '' at line 1"), 6);
    });

    test('other messages have no position', () {
      expect(errorOffset('SELECT nope', "Unknown column 'nope'"), isNull);
    });
  });

  group('dialect', () {
    const d = MariaDbDialect();

    test('quotes identifiers with backticks', () {
      expect(d.qualifiedName('my`t', schema: 'db'), '`db`.`my``t`');
    });

    test('writes a value with a backslash in hex', () {
      expect(d.quoteLiteral("it's"), "'it''s'");
      expect(d.quoteLiteral(r'a\b'), "_utf8mb4 X'615c62'");
    });

    test('inserts a row of defaults', () {
      expect(d.insertDefaults('`t`'), 'INSERT INTO `t` () VALUES ()');
    });
  });

  group('authentication', () {
    final scramble = List.generate(20, (i) => i + 1);

    test('mysql_native_password', () {
      expect(
        hex(nativePasswordToken('wingbase', scramble)),
        '5e591a09250aa474d06a355d8dcb54b9914be5c2',
      );
      expect(nativePasswordToken('', scramble), isEmpty);
    });

    test('caching_sha2_password', () {
      expect(
        hex(cachingSha2Token('wingbase', scramble)),
        '1d1f19c38a0dbc0a90b130238ceaad9705bda2c47833bcceb9683f4ba4fbce2d',
      );
    });
  });

  group('packet reader', () {
    test('reassembles packets split across socket reads', () async {
      final socket = StreamController<Uint8List>();
      final reader = PacketReader()..listen(socket.stream);
      final bytes = [
        ...frame([1, 2, 3], 1),
        ...frame([4], 2),
      ];
      for (final b in bytes) {
        socket.add(Uint8List.fromList([b]));
      }
      expect(await reader.read(), [1, 2, 3]);
      await pumpEventQueue();
      expect(reader.tryRead(), [4]);
      expect(reader.sequence, 2);
      expect(reader.tryRead(), isNull);
      await socket.close();
    });

    test('joins a payload of 16 MiB or more', () async {
      final socket = StreamController<Uint8List>();
      final reader = PacketReader()..listen(socket.stream);
      final first = List.filled(0xFFFFFF, 7);
      socket
        ..add(Uint8List.fromList(frame(first, 0)))
        ..add(Uint8List.fromList(frame([8, 9], 1)));
      final packet = await reader.read();
      expect(packet.length, 0xFFFFFF + 2);
      expect(packet.sublist(packet.length - 3), [7, 8, 9]);
      await socket.close();
    });

    test('a closed socket ends reading with an error', () async {
      final socket = StreamController<Uint8List>();
      final reader = PacketReader()..listen(socket.stream);
      await socket.close();
      await expectLater(reader.read(), throwsA(anything));
    });
  });

  test('length-encoded integers', () {
    final p = Payload(
      Uint8List.fromList([
        0xFA,
        0xFC,
        0x34,
        0x12,
        0xFD,
        1,
        2,
        3,
        0xFE,
        ...List.filled(8, 1),
      ]),
    );
    expect(p.lenenc(), 0xFA);
    expect(p.lenenc(), 0x1234);
    expect(p.lenenc(), 0x030201);
    expect(p.lenenc(), 0x0101010101010101);
  });

  test('rows become columns with kinds and NULLs', () {
    final columns = [
      MariaDbColumn.parse(column('id', 3, charset: 63)),
      MariaDbColumn.parse(column('name', 253)),
      MariaDbColumn.parse(column('raw', 252, charset: 63)),
      MariaDbColumn.parse(column('bits', 16, charset: 63)),
    ];
    final builder = MariaDbChunkBuilder(columns)
      ..addRow(
        Uint8List.fromList([
          1, 0x37, // '7'
          3, ...utf8.encode('Ann'),
          2, 0x00, 0xFF,
          2, 0x01, 0x02,
        ]),
      )
      ..addRow(Uint8List.fromList([1, 0x38, 0xFB, 0xFB, 0xFB]));
    final t = builder.build();
    expect(t.columns.map((c) => c.kind), [
      ColumnKind.integer,
      ColumnKind.text,
      ColumnKind.blob,
      ColumnKind.integer,
    ]);
    expect(
      [for (var c = 0; c < 4; c++) t.format(0, c)],
      ['7', 'Ann', '0x00ff', '258'],
    );
    expect(
      [for (var c = 0; c < 4; c++) t.isNull(1, c)],
      [false, true, true, true],
    );
  });
}
