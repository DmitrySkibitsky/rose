import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_index.dart';
import 'package:rosebase/drivers/access/jet_table.dart';

const _data = 'test/drivers/access/data';

/// Jet 4 and ACE files: Jet 3's indexes are not written.
const _files = [
  'common2V2000.mdb',
  'common2V2003.mdb',
  'overflowV2003.mdb',
  'unicodeCompV2003.mdb',
  'common1V2007.accdb',
  'fixedNumericV2007.accdb',
  'oldDatesV2007.accdb',
  'common1V2010.accdb',
  'complexDataV2010.accdb',
  'calcFieldV2010.accdb',
  'extDateV2019.accdb',
  'queryV2010.accdb',
];

/// A row's values of [index]'s columns as the key encoder takes them.
List<JetKeyValue> _keyValues(
  JetTable table,
  JetPhysicalIndex index,
  JetStoredRow row,
) => [
  for (final c in index.columns)
    switch (c.column.type) {
      .boolean => row.values[table.columns.indexOf(c.column)] == 1,
      .text || .memo => row.values[table.columns.indexOf(c.column)],
      _ => row.raw[table.columns.indexOf(c.column)],
    },
];

void main() {
  for (final file in _files) {
    test('$file: every index has one entry per row, with the key Access '
        'wrote', () {
      final db = JetDatabase.open('$_data/$file');
      addTearDown(db.close);
      var matched = 0;
      for (final object in db.objects.where((o) => o.type == .table)) {
        final table = db.table(object.name)!;
        final rows = table.storedRows(db.file).toList();
        for (final index in table.physicalIndexes) {
          final keys = {
            for (final e in readIndexEntries(db.file, index.rootPage))
              (e.page, e.row): e.key,
          };
          expect(keys.length, rows.length, reason: '${table.name} $index');
          if (jetIndexSupport(index, db.version) != null) continue;
          for (final row in rows) {
            final values = _keyValues(table, index, row);
            final Uint8List key;
            try {
              key = jetIndexKey(index, values, db.version);
            } on JetUnsupported {
              continue;
            }
            expect(
              key,
              keys[(row.page, row.row)],
              reason: '${table.name} ${index.number} $values',
            );
            matched++;
          }
        }
      }
      expect(matched, greaterThan(0));
    });
  }

  test('a key over 510 bytes is refused, not shortened', () {
    final db = JetDatabase.open('$_data/unicodeCompV2003.mdb');
    addTearDown(db.close);
    final table = db.table('Table')!;
    final index = table.physicalIndexes[1];
    final row = table
        .storedRows(db.file)
        .firstWhere((r) => r.values.any((v) => v is String && v.length == 255));
    expect(
      () => jetIndexKey(index, _keyValues(table, index, row), db.version),
      throwsA(isA<JetUnsupported>()),
    );
  });
}
