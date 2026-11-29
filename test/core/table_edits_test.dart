import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/drivers/edit_statements.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';

/// id, name, note: (1, Ann, NULL), (2, Bo, x)
EditedTable people() {
  final b = ResultChunkBuilder(['id', 'name', 'note']);
  b.columns[0]
    ..addInt(1)
    ..addInt(2);
  b.columns[1]
    ..addText('Ann')
    ..addText('Bo');
  b.columns[2]
    ..addNull()
    ..addText('x');
  return EditedTable(b.build(), TableEdits());
}

List<String> sql(EditedTable t) => editStatements(
  dialect: const PostgresDialect(),
  table: 'people',
  schema: 'crm',
  original: t.base,
  keyColumns: const ['id'],
  edits: t.edits,
);

void main() {
  test('edited values show in place and are marked', () {
    final t = people()..setValue(0, 1, 'Anna');
    expect(t.format(0, 1), 'Anna');
    expect(t.changeAt(0, 1), CellChange.modified);
    expect(t.changeAt(0, 0), CellChange.none);
    t.setValue(0, 2, 'hi');
    expect(t.isNull(0, 2), isFalse);
  });

  test('setting the original value back drops the edit', () {
    final t = people()
      ..setValue(0, 1, 'Anna')
      ..setValue(0, 1, 'Ann');
    expect(t.edits.isEmpty, isTrue);
    t.setValue(0, 2, null); // already NULL
    expect(t.edits.isEmpty, isTrue);
  });

  test('new rows come after existing ones; deleting them drops them', () {
    final t = people();
    final row = t.insertRow();
    expect((row, t.rowCount), (2, 3));
    t.setValue(row, 1, 'Cy');
    expect(t.changeAt(row, 0), CellChange.inserted);
    expect(t.isNull(row, 0), isTrue);
    t.toggleDeleted([row]);
    expect(t.rowCount, 2);
    expect(t.edits.isEmpty, isTrue);
  });

  test('deleting an existing row marks it; again restores it', () {
    final t = people()..toggleDeleted([1]);
    expect(t.changeAt(1, 0), CellChange.deleted);
    t.toggleDeleted([1]);
    expect(t.edits.isEmpty, isTrue);
  });

  test('statements: deletes, updates, inserts, by primary key', () {
    final t = people()
      ..setValue(0, 1, "O'Neil")
      ..setValue(0, 2, null)
      ..setValue(1, 1, 'gone anyway')
      ..toggleDeleted([1]);
    final row = t.insertRow();
    t
      ..setValue(row, 0, '3')
      ..setValue(row, 2, null);
    t.insertRow();
    expect(sql(t), [
      'DELETE FROM "crm"."people" WHERE "id" = \'2\'',
      'UPDATE "crm"."people" SET "name" = \'O\'\'Neil\' WHERE "id" = \'1\'',
      'INSERT INTO "crm"."people" ("id", "note") VALUES (\'3\', NULL)',
      'INSERT INTO "crm"."people" DEFAULT VALUES',
    ]);
  });

  ColumnInfo info(
    String name, {
    int pk = 0,
    bool notNull = false,
    String type = '',
  }) => ColumnInfo(
    name: name,
    declaredType: type,
    notNull: notNull,
    primaryKeyPosition: pk,
  );

  test('editing needs the key columns present in the result', () {
    final t = people();
    expect(
      editingBlockedReason(
        key: const RowKey(RowKeyKind.allValues, []),
        columns: t.columns,
      ),
      isA<NoPrimaryKey>(),
    );
    expect(
      editingBlockedReason(
        key: const RowKey(RowKeyKind.primaryKey, ['uid']),
        columns: t.columns,
      ),
      isA<KeyColumnsMissing>().having((b) => b.columns, 'columns', ['uid']),
    );
    expect(
      editingBlockedReason(
        key: const RowKey(RowKeyKind.primaryKey, ['id']),
        columns: t.columns,
      ),
      isNull,
    );
  });

  test('rows are found by the primary key, in key order', () {
    final key = rowKey(
      details: TableDetails(
        name: 'people',
        columns: [info('id', pk: 2), info('name', pk: 1), info('note')],
        indexes: const [],
      ),
      columns: people().columns,
    );
    expect(key.kind, RowKeyKind.primaryKey);
    expect(key.columns, ['name', 'id']);
  });

  test('without a primary key, by a unique index over NOT NULL columns', () {
    final key = rowKey(
      details: TableDetails(
        name: 'people',
        columns: [info('id', notNull: true), info('name'), info('note')],
        indexes: const [
          IndexInfo(name: 'by_name', unique: true, columns: ['name']),
          IndexInfo(name: 'by_note', unique: false, columns: ['id']),
          IndexInfo(name: 'by_id', unique: true, columns: ['id']),
        ],
      ),
      columns: people().columns,
    );
    expect(key.kind, RowKeyKind.uniqueIndex);
    expect(key.columns, ['id']);
  });

  test('without a key, by every column compared as text', () {
    final b = ResultChunkBuilder(['id', 'doc', 'shape', 'bytes', 'ratio']);
    b.columns[0].addInt(1);
    b.columns[1].addText('{}');
    b.columns[2].addText('(0,0)');
    b.columns[3].addBlob(Uint8List(1));
    b.columns[4].addDouble(0.1);
    final t = b.build();
    final key = rowKey(
      details: TableDetails(
        name: 't',
        columns: [
          info('id', type: 'integer'),
          info('doc', type: 'json'),
          info('shape', type: 'point'),
          info('bytes', type: 'bytea'),
          info('ratio', type: 'double precision'),
        ],
        indexes: const [],
      ),
      columns: t.columns,
    );
    expect(key.kind, RowKeyKind.allValues);
    expect(key.columns, ['id']);
  });
}
