import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/sqlite/sqlite_connection.dart';
import 'package:rosebase/drivers/sqlite/sqlite_ddl_parser.dart';
import 'package:rosebase/drivers/structure/sqlite_structure.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const dialect = SqliteStructure();

  group('parser', () {
    test('reads columns, constraints and options', () {
      final table = parseCreateTable('''
        CREATE TABLE "orders" (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          [customer id] integer NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
          code varchar(20) COLLATE NOCASE UNIQUE,
          total NUMERIC(10, 2) DEFAULT -1 CHECK (total >= -1),
          note TEXT DEFAULT 'a, b',
          made TEXT DEFAULT (datetime('now')),
          doubled AS (total * 2) STORED,
          CONSTRAINT positive CHECK (id > 0)
        ) STRICT''');
      expect(table.columns.map((c) => c.name), [
        'id',
        'customer id',
        'code',
        'total',
        'note',
        'made',
        'doubled',
      ]);
      final [id, customer, code, total, note, made, doubled] = table.columns;
      expect(id.autoIncrement, isTrue);
      expect(customer.type, 'integer');
      expect(customer.notNull, isTrue);
      expect(code.type, 'varchar(20)');
      expect(code.collation, 'NOCASE');
      expect(total.type, 'NUMERIC(10, 2)');
      expect(total.expression, '-1');
      expect(note.expression, "'a, b'");
      expect(made.expression, "(datetime('now'))");
      expect(doubled.generation, ColumnGeneration.stored);
      expect(doubled.expression, 'total * 2');
      expect(table.keys.map((k) => '${k.primary} ${k.columns}'), [
        'true [id]',
        'false [code]',
      ]);
      expect(table.foreignKeys.single.targetTable, 'customers');
      expect(table.foreignKeys.single.columns, ['customer id']);
      expect(table.foreignKeys.single.onDelete, ReferenceAction.cascade);
      expect(table.checks.map((c) => (c.name, c.expression)), [
        ('', 'total >= -1'),
        ('positive', 'id > 0'),
      ]);
      expect(table.options, 'STRICT');
    });

    test('reads an index with an expression and a trigger', () {
      final index = parseCreateIndex(
        'CREATE UNIQUE INDEX "i" ON t (a COLLATE NOCASE, lower(b)) WHERE a > 0',
      )!;
      expect(index.unique, isTrue);
      expect(index.columns, ['a', '(lower(b))']);
      final trigger = parseCreateTrigger(
        'CREATE TRIGGER tr AFTER UPDATE OF a ON t FOR EACH ROW '
        'WHEN new.a > 0 BEGIN SELECT 1; END',
      )!;
      expect(trigger.timing, TriggerTiming.after);
      expect(trigger.events, {TriggerEvent.update});
      expect(trigger.condition, 'new.a > 0');
      expect(trigger.body, 'BEGIN SELECT 1; END');
    });
  });

  group('on a database', () {
    late Directory dir;
    late SqliteConnection connection;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('rosebase_structure_');
      final path = '${dir.path}/test.sqlite';
      sqlite3.open(path)
        ..execute('''
          CREATE TABLE people(
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            age INTEGER DEFAULT 0
          );
          CREATE INDEX people_name ON people(name);
          CREATE TABLE log(id INTEGER, what TEXT);
          CREATE TRIGGER people_log AFTER INSERT ON people
          BEGIN INSERT INTO log VALUES (new.id, 'added'); END;
          INSERT INTO people(name, age) VALUES ('Ann', 30), ('Bob', 40);
        ''')
        ..close();
      connection = await SqliteConnection.open(path);
    });

    tearDown(() async {
      await connection.close();
      await dir.delete(recursive: true);
    });

    Future<TableStructure> read() async =>
        (await connection.tableStructure('people')).numbered();

    test('finds the keys that point at a table', () async {
      await connection.execute('''
        CREATE TABLE teams(id INTEGER PRIMARY KEY, a INT, b INT,
          UNIQUE (a, b));
        CREATE TABLE members(team INTEGER REFERENCES teams ON DELETE CASCADE,
          x INT, y INT, FOREIGN KEY (x, y) REFERENCES Teams(a, b));
        CREATE TABLE other(id INTEGER REFERENCES people);
      ''').drain<void>();
      final references = await connection.referencesTo('teams');
      expect(
        references.map(
          (r) =>
              '${r.schema}.${r.table}(${r.key.columns.join(', ')}) → '
              '${r.key.targetColumns.join(', ')}',
        ),
        unorderedEquals([
          'null.members(team) → id',
          'null.members(x, y) → a, b',
        ]),
      );
      final team = references.firstWhere((r) => r.key.columns.length == 1);
      expect(team.key.onDelete, ReferenceAction.cascade);
      expect(team.key.targetTable, 'teams');
      expect(await connection.referencesTo('other'), isEmpty);
    });

    Future<void> apply(TableStructure from, TableStructure to) async {
      final script = dialect.script(dialect.alter(from, to));
      await connection.execute(script).drain<void>();
    }

    Future<List<String>> rows(String sql) async {
      final table = await queryAll(connection, sql);
      return [
        for (var r = 0; r < table.rowCount; r++)
          [for (var c = 0; c < table.columns.length; c++) table.format(r, c)]
              .join('|'),
      ];
    }

    test('reads the table, its index and trigger', () async {
      final table = await read();
      expect(table.columns.map((c) => c.name), ['id', 'name', 'age']);
      expect(table.primaryKey!.columns, ['id']);
      expect(table.indexes.single.name, 'people_name');
      expect(table.triggers.single.name, 'people_log');
    });

    test('unchanged makes no statements', () async {
      final table = await read();
      expect(dialect.alter(table, table), isEmpty);
    });

    test('renames and adds a column without rebuilding', () async {
      final from = await read();
      final to = from.copyWith(
        columns: [
          ...from.columns.take(2),
          from.columns[2].renamed('years'),
          const ColumnDef(name: 'city', type: 'TEXT'),
        ],
      );
      final statements = dialect.alter(from, to);
      expect(statements, [
        'ALTER TABLE "people" RENAME COLUMN "age" TO "years"',
        'ALTER TABLE "people" ADD COLUMN "city" TEXT',
      ]);
      await apply(from, to);
      expect(await rows('SELECT name, years, city FROM people ORDER BY id'), [
        'Ann|30|',
        'Bob|40|',
      ]);
    });

    test('a changed type rebuilds the table, keeping rows, index and '
        'trigger', () async {
      final from = await read();
      final to = from.copyWith(
        columns: [
          from.columns[0],
          from.columns[1].copyWith(type: 'VARCHAR(100)'),
        ],
        checks: [const CheckDef(name: 'named', expression: 'length(name) > 0')],
      );
      await apply(from, to);
      final after = await read();
      expect(after.columns.map((c) => (c.name, c.type)), [
        ('id', 'INTEGER'),
        ('name', 'VARCHAR(100)'),
      ]);
      expect(after.checks.single.expression, 'length(name) > 0');
      expect(after.indexes.single.name, 'people_name');
      expect(after.triggers.single.name, 'people_log');
      expect(await rows('SELECT id, name FROM people ORDER BY id'), [
        '1|Ann',
        '2|Bob',
      ]);
      // The trigger fires on the rebuilt table.
      await connection.execute('DELETE FROM log').drain<void>();
      await connection
          .execute("INSERT INTO people(name) VALUES ('Cid')")
          .drain<void>();
      expect(await rows('SELECT what FROM log'), ['added']);
    });

    test('a renamed table keeps its index under the new name', () async {
      final from = await read();
      final to = from.copyWith(
        name: 'persons',
        columns: [from.columns[0], from.columns[1].copyWith(notNull: false)],
      );
      await apply(from, to);
      final after = (await connection.tableStructure('persons')).numbered();
      expect(after.indexes.single.columns, ['name']);
      expect(after.columns[1].notNull, isFalse);
      expect(
        () => connection.tableStructure('people'),
        throwsA(isA<SqlException>()),
      );
    });

    test('adds and drops indexes and triggers', () async {
      final from = await read();
      final to = from.copyWith(
        indexes: [
          const IndexDef(
            name: 'people_age',
            columns: ['age', 'name'],
            unique: true,
          ),
        ],
        triggers: const [],
      );
      expect(dialect.alter(from, to), [
        'DROP TRIGGER "people_log"',
        'DROP INDEX "people_name"',
        'CREATE UNIQUE INDEX "people_age" ON "people" ("age", "name")',
      ]);
      await apply(from, to);
      final after = await read();
      expect(after.indexes.single.name, 'people_age');
      expect(after.triggers, isEmpty);
    });
  });
}
