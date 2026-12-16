import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_crypto.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_table_writer.dart';

const _data = 'test/drivers/access/data/encrypted';

void main() {
  for (final (file, password, table, rows) in [
    (
      'db2007-oldenc.accdb',
      'Test123',
      'Table1',
      [
        [1, 'foo'],
      ],
    ),
    (
      'db2007-enc.accdb',
      'Test123',
      'Table1',
      [
        [1, 'foo'],
      ],
    ),
    (
      'db2013-enc.accdb',
      '1234',
      'Customers',
      [
        [1, 'Test'],
        [2, 'Test2'],
        [3, 'a'],
        [4, null],
        [5, 'c'],
        [6, 'd'],
        [7, 'f'],
      ],
    ),
    ('db-nonstandard.accdb', 'password', 'Table_One', null),
  ]) {
    group(file, () {
      test('opens with its password and reads its rows', () {
        final db = JetDatabase.open('$_data/$file', password: password);
        addTearDown(db.close);
        expect(db.file.encrypted, isTrue);
        final t = db.table(table)!;
        expect(t.columns.first.name, 'ID');
        if (rows != null) {
          expect([for (final r in t.rows(db.file)) r.take(2).toList()], rows);
        }
      });

      test('asks for a password, and refuses a wrong one', () {
        expect(
          () => JetDatabase.open('$_data/$file'),
          throwsA(
            isA<JetPasswordException>().having((e) => e.given, 'given', false),
          ),
        );
        expect(
          () => JetDatabase.open('$_data/$file', password: 'WrongPassword'),
          throwsA(
            isA<JetPasswordException>().having((e) => e.given, 'given', true),
          ),
        );
      });
    });
  }

  for (final (file, password) in [
    ('db2007-oldenc.accdb', 'Test123'),
    ('db2007-enc.accdb', 'Test123'),
    ('db2013-enc.accdb', '1234'),
    ('db-nonstandard.accdb', 'password'),
    ('db-enc.mdb', null),
  ]) {
    group(file, () {
      test('each page encrypted again is the bytes Access wrote', () {
        final db = JetDatabase.open('$_data/$file', password: password);
        addTearDown(db.close);
        final raw = File('$_data/$file').readAsBytesSync();
        final size = db.file.pageSize;
        for (var n = 1; n < db.file.pageCount; n++) {
          expect(
            db.file.stored(n, db.file.page(n)),
            raw.sublist(n * size, (n + 1) * size),
            reason: 'page $n',
          );
        }
      });

      test('a row written is read back with the password', () {
        final dir = Directory.systemTemp.createTempSync('rosebase_crypt_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final path = File('$_data/$file').copySync('${dir.path}/$file').path;
        final writer = JetDatabase.open(
          path,
          writable: true,
          password: password,
        );
        final name = writer.userTables.first.name;
        final table = writer.table(name)!;
        final before = table.rows(writer.file).length;
        final w = JetTableWriter(writer.file, table);
        w.insert([
          for (final c in table.columns)
            c.autoNumber
                ? w.nextAutoNumber()
                : c.type == .text || c.type == .memo
                ? 'written here'
                : null,
        ]);
        w.finish();
        writer.file.commit();
        writer.close();

        final reader = JetDatabase.open(path, password: password);
        addTearDown(reader.close);
        final rows = reader.table(name)!.rows(reader.file).toList();
        expect(rows, hasLength(before + 1));
        expect(rows.last, contains('written here'));
      });
    });
  }
}
