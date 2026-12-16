import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_crypto.dart';
import 'package:rosebase/drivers/access/jet_database.dart';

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
}
