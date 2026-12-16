import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_index.dart';
import 'package:rosebase/drivers/access/jet_table_creator.dart';
import 'package:rosebase/drivers/access/jet_table_writer.dart';

const _data = 'test/drivers/access/data';

String _copy(String name) {
  final dir = Directory.systemTemp.createTempSync('rosebase_create_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return File('$_data/$name').copySync('${dir.path}/$name').path;
}

const _columns = [
  JetNewColumn(name: 'ID', type: .long, autoNumber: true),
  JetNewColumn(name: 'Name', type: .text, length: 40, required: true),
  JetNewColumn(name: 'Notes', type: .memo),
  JetNewColumn(name: 'Born', type: .dateTime),
  JetNewColumn(name: 'Paid', type: .money),
  JetNewColumn(name: 'Active', type: .boolean),
  JetNewColumn(name: 'Score', type: .numeric, precision: 10, scale: 2),
];

const _indexes = [
  JetNewIndex(name: 'PrimaryKey', columns: [('ID', true)], primary: true),
  JetNewIndex(name: 'Name', columns: [('Name', true), ('Born', false)]),
];

void main() {
  for (final file in ['common1V2010.accdb', 'common2V2003.mdb']) {
    group(file, () {
      late String path;
      setUp(() => path = _copy(file));

      void change(void Function(JetDatabase db) work) {
        final db = JetDatabase.open(path, writable: true);
        try {
          work(db);
          db.file.commit();
        } finally {
          db.close();
        }
      }

      test('a created table is read back, takes rows and is dropped', () {
        change(
          (db) => jetCreateTable(
            db,
            'People',
            _columns,
            _indexes,
            now: '2026-12-16 10:00:00',
          ),
        );
        change((db) {
          final t = db.table('People')!;
          expect(
            [for (final c in t.columns) c.name],
            [for (final c in _columns) c.name],
          );
          expect(
            [for (final c in t.columns) c.type],
            [for (final c in _columns) c.type],
          );
          expect(t.columns[1].length, 80);
          expect(t.columns.first.autoNumber, isTrue);
          expect(
            [for (final i in t.indexes) '${i.name} ${i.columns} ${i.primary}'],
            ['PrimaryKey [ID] true', 'Name [Name, Born] false'],
          );
          final w = JetTableWriter(db.file, t);
          for (var i = 0; i < 300; i++) {
            w.insert([
              w.nextAutoNumber(),
              'person $i',
              'note ' * (i % 50),
              '2000-01-02 00:00:00',
              '12.5',
              i.isOdd ? 1 : 0,
              '3.25',
            ]);
          }
          w.finish();
        });
        final db = JetDatabase.open(path);
        expect(db.userTables.map((o) => o.name), contains('People'));
        final t = db.table('People')!;
        final rows = t.rows(db.file).toList();
        expect(rows, hasLength(300));
        expect(rows.last, [
          300,
          'person 299',
          'note ' * 49,
          '2000-01-02 00:00:00',
          '12.5000',
          1,
          '3.25',
        ]);
        for (final index in t.physicalIndexes) {
          expect(readIndexEntries(db.file, index.rootPage), hasLength(300));
        }
        db.close();

        change((db) => jetDropTable(db, 'People'));
        final after = JetDatabase.open(path);
        addTearDown(after.close);
        expect(after.table('People'), isNull);
        // The other tables read as before.
        for (final o in after.userTables) {
          after.table(o.name)!.rows(after.file).toList();
        }
        expect(after.userTables, isNotEmpty);
      });

      test('a name Access refuses, or one taken, is refused', () {
        expect(
          () => change(
            (db) => jetCreateTable(db, 'Table1', _columns, const [], now: ''),
          ),
          throwsA(isA<Exception>()),
        );
        expect(
          () => change(
            (db) => jetCreateTable(db, 'a.b', _columns, const [], now: ''),
          ),
          throwsA(isA<Exception>()),
        );
      });
    });
  }
}
