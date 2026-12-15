import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_file.dart';
import 'package:rosebase/drivers/access/jet_format.dart';
import 'package:rosebase/drivers/access/jet_values.dart';

const _data = 'test/drivers/access/data';

/// Every row of [table] in the file [name] of the test data.
List<List<Object?>> _rows(String name, String table) {
  final db = JetDatabase.open('$_data/$name');
  try {
    return db.table(table)!.rows(db.file).toList();
  } finally {
    db.close();
  }
}

void main() {
  group('common1 in every format', () {
    for (final (file, version) in [
      ('common1V1997.mdb', JetVersion.jet3),
      ('common1V2007.accdb', JetVersion.ace12),
      ('common1V2010.accdb', JetVersion.ace14),
    ]) {
      test('$file lists its tables and reads every type of Table1', () {
        final db = JetDatabase.open('$_data/$file');
        addTearDown(db.close);
        expect(db.version, version);
        expect(
          [for (final t in db.userTables) t.name],
          ['Table1', 'Table2', 'Table3', 'Table4'],
        );
        final table = db.table('table1')!;
        expect(
          [for (final c in table.columns) c.sqlType(db.version)],
          [
            'TEXT(50)',
            'TEXT(100)',
            'BYTE',
            'SHORT',
            'LONG',
            'DOUBLE',
            'DATETIME',
            'CURRENCY',
            'BIT',
          ],
        );
        expect(
          [
            for (final i in table.indexes)
              '${i.name} ${i.columns} '
                  '${i.primary ? 'primary' : ''} ${i.unique ? 'unique' : ''}',
          ],
          ['B [B]  ', 'PrimaryKey [A] primary unique'],
        );
        expect(table.rows(db.file).toList(), [
          ['a', 'b', 0, 0, 0, 0.0, '1981-12-12 00:00:00', '0.0000', 0],
          [
            'abcdefg',
            'hijklmnop',
            2,
            222,
            333333333,
            444.555,
            '1974-09-21 00:00:00',
            '3.5000',
            1,
          ],
        ]);
      });
    }
  });

  test('a table definition over several pages keeps every column', () {
    final db = JetDatabase.open('$_data/common1V1997.mdb');
    addTearDown(db.close);
    final table = db.table('Table2')!;
    expect(table.columns, hasLength(89));
    expect(table.columns.last.name, 'column89');
  });

  test('memos are read from LVAL pages', () {
    final row = _rows('common2V2003.mdb', 'MSP_PROJECTS').single;
    expect(row[1], 'Project1');
    expect(row[2], startsWith('Jon Iles this is a a vawesrasoih'));
    expect((row[2]! as String).length, greaterThan(300));
  });

  test('rows moved to overflow pages are read where they went', () {
    final rows = _rows('overflowV2003.mdb', 'Table1');
    expect(rows, hasLength(7));
    expect(rows[2][0], isNull);
    expect(rows[2][1], 'row3col3');
    expect(rows[2][7], 'row3col9');
  });

  test('compressed Unicode text is expanded', () {
    final rows = _rows('unicodeCompV2003.mdb', 'Table');
    expect(
      [for (final r in rows.take(4)) r[1]],
      [
        'only ascii chars',
        'ääkkösiä',
        'Мир',
        // Greek with the oxia accents U+1F79 and U+1F7B, as mdbtools reads it.
        'ϰαὶ τ\u{1F79}τ\' ἐγὼ Κ\u{1F7B}ϰλωπα',
      ],
    );
  });

  test('dates before 1899-12-30 count their time forward', () {
    expect(
      [for (final r in _rows('oldDatesV2007.accdb', 'Table1')) r[1]],
      [
        '1582-10-15 00:00:00',
        '1582-10-14 00:00:00',
        '1492-01-10 00:00:00',
        '1392-01-10 00:00:00',
      ],
    );
    expect(formatJetDate(-1.25), '1899-12-29 06:00:00');
    expect(formatJetDate(0.5), '1899-12-30 12:00:00');
  });

  test('Decimal keeps its sign and scale', () {
    final row = _rows('fixedNumericV2007.accdb', 'test').single;
    expect(row, ['some data', '1', '0', '0', '4', '-1', '1']);
  });

  test('Date/Time Extended keeps its seven digits of fraction', () {
    final rows = _rows('extDateV2019.accdb', 'Table1');
    expect(rows[2][2], '2021-06-14 12:45:00');
    expect(
      formatExtendedDate('0000000000000737954:0000000819123456789:7'),
      '2021-06-14 22:45:12.3456789',
    );
  });

  test('calculated columns hold values of their result type', () {
    final row = _rows('calcFieldV2010.accdb', 'Table1').first;
    expect(row, [
      1,
      'Bruce',
      'Wayne',
      'Wayne, Bruce',
      'Gotham',
      12,
      '1000000.0000',
      '83333.3333',
      1,
      'Wayne, Bruce=Wayne, Bruce',
      '19230.7692307692',
      '1000000.0000',
      1,
      '50.325000',
      '50.325000',
      2583.2092,
      '56505085819.424791296572280180',
    ]);
  });

  test('a complex column shows the key of its values', () {
    final rows = _rows('complexDataV2010.accdb', 'Table1');
    expect([for (final r in rows) r[4]], [1, 2, 3, 4]);
    expect(rows[2][3], 'row3-memo-again');
  });

  test('GUIDs read as Access shows them', () {
    final bytes = Uint8List.fromList(List.generate(16, (i) => i));
    expect(formatGuid(bytes, 0), '{03020100-0504-0706-0809-0A0B0C0D0E0F}');
  });

  test('a file that is not an Access database is refused', () async {
    final dir = await Directory.systemTemp.createTemp('rosebase_jet_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/fake.mdb';
    File(path).writeAsBytesSync(Uint8List(8192));
    expect(() => JetDatabase.open(path), throwsA(isA<JetFormatException>()));
  });
}
