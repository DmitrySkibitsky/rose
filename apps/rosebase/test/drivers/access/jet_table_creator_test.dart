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
        } on Object {
          db.file.discard();
          rethrow;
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

      test('an index added to a table holds each of its rows', () {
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
          final w = JetTableWriter(db.file, db.table('People')!);
          for (var i = 0; i < 2000; i++) {
            w.insert([
              w.nextAutoNumber(),
              'person ${i % 700}',
              null,
              null,
              '${i % 13}',
              0,
              null,
            ]);
          }
          w.finish();
        });
        change(
          (db) => jetCreateIndex(
            db,
            'People',
            const JetNewIndex(name: 'ByPaid', columns: [('Paid', false)]),
          ),
        );
        final db = JetDatabase.open(path);
        addTearDown(db.close);
        final t = db.table('People')!;
        expect(t.indexes.map((i) => i.name), contains('ByPaid'));
        final index = t.physicalIndexes.last;
        final entries = readIndexEntries(db.file, index.rootPage);
        expect(entries, hasLength(2000));
        final rows = {
          for (final r in t.storedRows(db.file)) (r.page, r.row): r,
        };
        for (final e in entries) {
          final row = rows[(e.page, e.row)]!;
          expect(e.key, jetIndexKey(index, [row.raw[4]], db.version));
        }
        // The other indexes, and the rows, are as they were.
        expect(t.rows(db.file), hasLength(2000));
        expect(
          readIndexEntries(db.file, t.physicalIndexes.first.rootPage),
          hasLength(2000),
        );
      });

      test('a unique index over values found twice is refused', () {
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
          final w = JetTableWriter(db.file, db.table('People')!);
          for (var i = 0; i < 3; i++) {
            w.insert([w.nextAutoNumber(), 'same', null, null, '1', 0, null]);
          }
          w.finish();
        });
        final before = File(path).readAsBytesSync();
        expect(
          () => change(
            (db) => jetCreateIndex(
              db,
              'People',
              const JetNewIndex(
                name: 'Once',
                columns: [('Name', true)],
                unique: true,
              ),
            ),
          ),
          throwsA(isA<Exception>()),
        );
        expect(File(path).readAsBytesSync(), before);
      });

      test('a column added is Null in the rows there, and takes values', () {
        final accdb = file == 'common1V2010.accdb';
        final table = accdb ? 'Table1' : 'MSP_PROJECTS';
        change((db) {
          jetAddColumn(
            db,
            table,
            const JetNewColumn(name: 'Extra', type: .text, length: 20),
          );
          jetAddColumn(
            db,
            table,
            const JetNewColumn(name: 'Notes', type: .memo),
          );
          jetAddColumn(
            db,
            table,
            const JetNewColumn(name: 'Count', type: .long),
          );
        });
        late int before;
        change((db) {
          final t = db.table(table)!;
          final rows = t.storedRows(db.file).toList();
          before = rows.length;
          for (final r in rows) {
            expect(r.values.sublist(r.values.length - 3), [null, null, null]);
          }
          final w = JetTableWriter(db.file, t);
          final values = List<Object?>.filled(t.columns.length, null);
          for (final (i, c) in t.columns.indexed) {
            if (c.autoNumber) values[i] = w.nextAutoNumber();
          }
          values[0] = accdb ? 'zz-added' : 999;
          values[t.columns.length - 3] = 'new text';
          values[t.columns.length - 2] = 'note ' * 30;
          values[t.columns.length - 1] = 42;
          w.insert(values);
          w.update(
            (page: rows.first.page, row: rows.first.row),
            rows.first,
            [
              ...rows.first.values.sublist(0, t.columns.length - 3),
              'x',
              'y',
              1,
            ],
          );
          w.finish();
        });
        final db = JetDatabase.open(path);
        addTearDown(db.close);
        final t = db.table(table)!;
        expect(
          t.columns.map((c) => c.name).toList().sublist(t.columns.length - 3),
          ['Extra', 'Notes', 'Count'],
        );
        final rows = t.rows(db.file).toList();
        expect(rows, hasLength(before + 1));
        expect(
          rows.map((r) => r.sublist(r.length - 3)),
          containsAll([
            ['new text', 'note ' * 30, 42],
            ['x', 'y', 1],
          ]),
        );
      });

      test('a definition wider than a page spans pages', () {
        final columns = [
          for (var i = 0; i < 150; i++)
            JetNewColumn(
              name: 'A rather long column name $i',
              type: .text,
              length: 10,
            ),
        ];
        change(
          (db) => jetCreateTable(
            db,
            'Wide',
            columns,
            const [],
            now: '2026-12-16 10:00:00',
          ),
        );
        change(
          (db) => jetCreateIndex(
            db,
            'Wide',
            const JetNewIndex(
              name: 'First',
              columns: [('A rather long column name 0', true)],
            ),
          ),
        );
        final db = JetDatabase.open(path);
        addTearDown(db.close);
        final t = db.table('Wide')!;
        expect(t.columns, hasLength(150));
        expect(t.columns.last.name, 'A rather long column name 149');
        expect(t.indexes.single.name, 'First');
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
