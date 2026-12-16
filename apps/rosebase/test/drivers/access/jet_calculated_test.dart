import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_functions.dart';
import 'package:rosebase/drivers/access/access_sql.dart';
import 'package:rosebase/drivers/access/access_writes.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_row_writer.dart';
import 'package:rosebase/drivers/access/jet_table.dart';
import 'package:sqlite3/sqlite3.dart';

const _path = 'test/drivers/access/data/calcFieldV2010.accdb';

void main() {
  test('each calculated value computed in a copy is the bytes Access '
      'wrote', () {
    final jet = JetDatabase.open(_path);
    addTearDown(jet.close);
    final table = jet.table('Table1')!;
    final rows = table.storedRows(jet.file).toList();

    // A copy of the table as the worker makes one.
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    registerAccessFunctions(db);
    db.execute(
      'CREATE TABLE Table1 (${[for (final c in table.columns) '"${c.name}" ${c.sqlType(jet.version)}'].join(', ')})',
    );
    for (final (i, row) in rows.indexed) {
      db.execute(
        'INSERT INTO Table1 (rowid, ${[for (final c in table.columns) '"${c.name}"'].join(', ')}) '
        'VALUES (${List.filled(table.columns.length + 1, '?').join(', ')})',
        [i + 1, ...row.values],
      );
    }

    final writer = JetRowWriter(jet.file, table);
    var compared = 0;
    for (final (at, column) in table.columns.indexed) {
      // BigNumTest is Decimal arithmetic, which the writer refuses.
      if (!column.calculated || column.name == 'BigNumTest') continue;
      final select = translateAccessSql(
        'SELECT (${column.expression}) FROM [Table1]',
      );
      for (final (i, row) in rows.indexed) {
        // The copy holds a Decimal as REAL: a copy of one with more than 15
        // digits keeps only those, as the Decimal column itself is written
        // from them.
        if (column.name == 'DecimalTest' && '${row.values[at]}'.length > 16) {
          continue;
        }
        final result = db
            .select('$select WHERE rowid = ?', [i + 1])
            .single
            .values
            .first;
        final value = accessCalculatedValue(table, column, result);
        final bytes = writer.rawBytes(writer.bytesOf(column, value)!);
        var stored = _stored(jet, table, row, column);
        if (column.type == .memo) {
          // Only a value inside the row is compared: one in LVAL pages is
          // written to new ones.
          if (stored[3] & 0x80 == 0) continue;
          stored = stored.sublist(12);
        }
        expect(
          bytes,
          stored,
          reason: '${column.name} of row ${i + 1}: $result as $value',
        );
        compared++;
      }
    }
    expect(compared, 36);
  });
}

/// The bytes of variable-length [column] in [row], its wrapper with them.
Uint8List _stored(
  JetDatabase jet,
  JetTable table,
  JetStoredRow row,
  JetColumn column,
) {
  final place = table.finalPlaceOf(jet.file, row.page, row.row)!;
  final bytes = Uint8List.sublistView(place.page, place.start, place.end);
  final data = ByteData.sublistView(bytes);
  final mask = (table.maxColumns + 7) ~/ 8;
  final end = bytes.length;
  int offset(int i) => data.getUint16(end - mask - 4 - i * 2, .little);
  return Uint8List.fromList(
    bytes.sublist(offset(column.varIndex), offset(column.varIndex + 1)),
  );
}
