import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_index.dart';
import 'package:rosebase/drivers/access/jet_row_writer.dart';
import 'package:rosebase/drivers/access/jet_table.dart';
import 'package:rosebase/drivers/access/jet_table_writer.dart';

const _data = 'test/drivers/access/data';

/// A copy of test file [name] to write into.
String _copy(String name) {
  final dir = Directory.systemTemp.createTempSync('rosebase_access_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return File('$_data/$name').copySync('${dir.path}/$name').path;
}

/// Changes table [table] of [path] with [change], then writes the file.
void _write(
  String path,
  String table,
  void Function(JetTableWriter writer, JetTable table, JetDatabase db) change,
) {
  final db = JetDatabase.open(path, writable: true);
  try {
    final t = db.table(table)!;
    final writer = JetTableWriter(db.file, t);
    change(writer, t, db);
    writer.finish();
    db.file.commit();
  } finally {
    db.close();
  }
}

/// The rows of [table], read afresh, after checking that the definition
/// counts them and every index holds each with the key Access would give.
List<List<Object?>> _verified(String path, String table) {
  final db = JetDatabase.open(path);
  addTearDown(db.close);
  final t = db.table(table)!;
  final rows = t.storedRows(db.file).toList();
  expect(t.rowCount, rows.length, reason: 'row count');
  for (final index in t.physicalIndexes) {
    final entries = readIndexEntries(db.file, index.rootPage);
    expect(entries.length, rows.length, reason: 'index ${index.number}');
    final byRow = {for (final e in entries) (e.page, e.row): e.key};
    for (var i = 1; i < entries.length; i++) {
      expect(
        _compare(entries[i - 1].key, entries[i].key) <= 0,
        isTrue,
        reason: 'index ${index.number} in order at $i',
      );
    }
    for (final row in rows) {
      final values = [
        for (final c in index.columns)
          switch (c.column.type) {
            .boolean => row.values[t.columns.indexOf(c.column)] == 1,
            .text || .memo => row.values[t.columns.indexOf(c.column)],
            _ => row.raw[t.columns.indexOf(c.column)],
          },
      ];
      expect(
        byRow[(row.page, row.row)],
        jetIndexKey(index, values, db.version),
        reason: 'index ${index.number} key of $values',
      );
    }
  }
  return [for (final r in rows) r.values];
}

int _compare(Uint8List a, Uint8List b) {
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
}

const _first = ['a', 'b', 0, 0, 0, 0.0, '1981-12-12 00:00:00', '0.0000', 0];
const _second = [
  'abcdefg',
  'hijklmnop',
  2,
  222,
  333333333,
  444.555,
  '1974-09-21 00:00:00',
  '3.5000',
  1,
];

void main() {
  for (final file in ['common1V2010.accdb', 'common2V2003.mdb']) {
    group(file, () {
      late String path;
      setUp(() {
        path = _copy(file == 'common2V2003.mdb' ? 'common1V2007.accdb' : file);
      });

      test('a row inserted is read back and indexed', () {
        _write(path, 'Table1', (w, t, db) {
          w.insert([
            'new', 'naïve Ünicode', 7, -5, 123456, 1.5, //
            '2024-02-29 13:45:00', 12.34, 1,
          ]);
        });
        expect(_verified(path, 'Table1'), [
          _first,
          _second,
          [
            'new',
            'naïve Ünicode',
            7,
            -5,
            123456,
            1.5,
            '2024-02-29 13:45:00',
            '12.3400',
            1,
          ],
        ]);
      });

      test('a row updated in place and one that grows out of its place', () {
        _write(path, 'Table1', (w, t, db) {
          final rows = t.storedRows(db.file).toList();
          w.update(
            (page: rows[0].page, row: rows[0].row),
            rows[0],
            ['a', 'c', 1, 1, 1, 2.0, '1981-12-12 00:00:00', '1.0000', 1],
          );
          w.update(
            (page: rows[1].page, row: rows[1].row),
            rows[1],
            [
              'abcdefg', 'x' * 100, 2, 222, 333333333, 444.555, //
              '1974-09-21 00:00:00', '3.5000', 0,
            ],
          );
        });
        expect(_verified(path, 'Table1'), [
          ['a', 'c', 1, 1, 1, 2.0, '1981-12-12 00:00:00', '1.0000', 1],
          [
            'abcdefg', 'x' * 100, 2, 222, 333333333, 444.555, //
            '1974-09-21 00:00:00', '3.5000', 0,
          ],
        ]);
      });

      test('a row deleted is gone from the rows and the indexes', () {
        _write(path, 'Table1', (w, t, db) {
          final row = t.storedRows(db.file).first;
          w.delete((page: row.page, row: row.row));
        });
        expect(_verified(path, 'Table1'), [_second]);
      });

      test('thousands of rows fill new data pages and index pages', () {
        _write(path, 'Table1', (w, t, db) {
          for (var i = 0; i < 3000; i++) {
            w.insert([
              'key ${i.toString().padLeft(5, '0')}', 'value $i' * 3, //
              i % 256,
              i,
              i * 7,
              i / 3,
              '2000-01-01 00:00:00',
              i,
              i.isOdd ? 1 : 0,
            ]);
          }
        });
        final rows = _verified(path, 'Table1');
        expect(rows, hasLength(3002));
        expect(rows.last[0], 'key 02999');
      });

      test('a duplicate primary key is refused and nothing is written', () {
        final before = File(path).readAsBytesSync();
        expect(
          () => _write(path, 'Table1', (w, t, db) {
            w.insert(['A', 'dup', 0, 0, 0, 0.0, null, 0, 0]);
          }),
          throwsA(isA<JetValueException>()),
        );
        expect(File(path).readAsBytesSync(), before);
      });

      test('text an index cannot weigh as Access would is refused', () {
        // In the General order Ü weighs as two letters, which moves the
        // accent of the ï after it; General Legacy weighs it as one.
        void insert() => _write(path, 'Table1', (w, t, db) {
          w.insert(['Üï', 'b', 0, 0, 0, 0.0, null, 0, 0]);
        });
        if (file == 'common1V2010.accdb') {
          expect(insert, throwsA(isA<JetValueException>()));
        } else {
          insert();
          expect(_verified(path, 'Table1'), hasLength(3));
        }
      });

      test('a value that does not fit its column is refused', () {
        expect(
          () => _write(path, 'Table1', (w, t, db) {
            w.insert(['z', 'b', 300, 0, 0, 0.0, null, 0, 0]);
          }),
          throwsA(isA<JetValueException>()),
        );
        expect(
          () => _write(path, 'Table1', (w, t, db) {
            w.insert(['z', 'b', 0, 0, 0, 0.0, null, '1.23456', 0]);
          }),
          throwsA(isA<JetValueException>()),
        );
      });
    });
  }

  group('an index whose keys cannot be made', () {
    late String path;
    setUp(() {
      path = _copy('common1V2010.accdb');
      _sortColumnAs(path, 'Table1', 'B', 1049);
    });

    test('keeps its entries for a change to other columns and a delete', () {
      final before = _entries(path, 'Table1', 0);
      _write(path, 'Table1', (w, t, db) {
        final rows = t.storedRows(db.file).toList();
        w.update(
          (page: rows[1].page, row: rows[1].row),
          rows[1],
          [...rows[1].values.sublist(0, 2), 9, ...rows[1].values.sublist(3)],
        );
        w.delete((page: rows[0].page, row: rows[0].row));
      });
      final db = JetDatabase.open(path);
      addTearDown(db.close);
      final rows = db.table('Table1')!.storedRows(db.file).toList();
      expect(rows.single.values[2], 9);
      expect(_entries(path, 'Table1', 0), [before.last]);
      expect(_entries(path, 'Table1', 1), hasLength(1));
    });

    test('takes a new row whose indexed column is Null', () {
      _write(path, 'Table1', (w, t, db) {
        w.insert(['new', null, 0, 0, 0, 0.0, null, 0, 0]);
      });
      expect(_entries(path, 'Table1', 0), hasLength(3));
    });

    test('refuses a new key, and nothing is written', () {
      final before = File(path).readAsBytesSync();
      expect(
        () => _write(path, 'Table1', (w, t, db) {
          w.insert(['new', 'b', 0, 0, 0, 0.0, null, 0, 0]);
        }),
        throwsA(
          isA<JetValueException>().having(
            (e) => e.message,
            'message',
            contains("another language's order"),
          ),
        ),
      );
      expect(
        () => _write(path, 'Table1', (w, t, db) {
          final row = t.storedRows(db.file).first;
          w.update(
            (page: row.page, row: row.row),
            row,
            [row.values[0], 'changed', ...row.values.sublist(2)],
          );
        }),
        throwsA(isA<JetValueException>()),
      );
      expect(File(path).readAsBytesSync(), before);
    });
  });

  test('a row with a key over 510 bytes takes a change to another index', () {
    final path = _copy('unicodeCompV2003.mdb');
    final before = _entries(path, 'Table', 1);
    final ids = _entries(path, 'Table', 0);
    _write(path, 'Table', (w, t, db) {
      final row = t.storedRows(db.file).last;
      w.update((page: row.page, row: row.row), row, [80, row.values[1]]);
    });
    final db = JetDatabase.open(path);
    addTearDown(db.close);
    expect(db.table('Table')!.storedRows(db.file).last.values[0], 80);
    expect(_entries(path, 'Table', 1), before);
    expect(_entries(path, 'Table', 0), isNot(ids));
  });
}

/// The entries of physical index [index] of [table], each its key bytes,
/// page and row.
List<String> _entries(String path, String table, int index) {
  final db = JetDatabase.open(path);
  try {
    final root = db.table(table)!.physicalIndexes[index].rootPage;
    return [
      for (final e in readIndexEntries(db.file, root))
        '${e.key.join(' ')} @ ${e.page}:${e.row}',
    ];
  } finally {
    db.close();
  }
}

/// Marks text column [column] of [table] in the file at [path] as sorted
/// in the order of [locale], which the key encoder does not have.
void _sortColumnAs(String path, String table, String column, int locale) {
  final db = JetDatabase.open(path);
  final t = db.table(table)!;
  final c = t.columns.firstWhere((c) => c.name == column);
  final pageSize = db.file.pageSize;
  final start = t.definitionPage * pageSize;
  db.close();
  final file = File(path);
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  // A Jet 4 column descriptor: type, then the number at 5 and the sort
  // order's locale at 11.
  final at = [
    for (var p = start; p < start + pageSize - 13; p++)
      if (bytes[p] == 0x0A &&
          data.getUint16(p + 5, .little) == c.number &&
          data.getUint16(p + 11, .little) == c.sortLocale)
        p,
  ].single;
  data.setUint16(at + 11, locale, .little);
  file.writeAsBytesSync(bytes);
}
