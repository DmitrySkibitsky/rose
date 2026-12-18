import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/chunked_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/postgres/postgres_connection.dart';
import 'package:rosebase/drivers/routine_parameters.dart';
import 'package:rosebase/drivers/schema.dart';

import '../../support/providers.dart';

/// Server for these tests, e.g. from `make pg-start`; they are skipped
/// without it.
final _url = Platform.environment['ROSEBASE_PG'];

PgTarget target({String? password, String? searchPath}) {
  final uri = Uri.parse(_url!);
  final user = uri.userInfo.split(':');
  return PgTarget(
    host: uri.host,
    port: uri.port,
    database: uri.pathSegments.first,
    user: user.first,
    password: password ?? (user.length > 1 ? user[1] : null),
    sslMode: .disable,
    searchPath: searchPath,
  );
}

class Result() {
  final events = <QueryEvent>[];
  Object? error;

  ChunkedTable get table {
    final chunks = events.whereType<QueryRows>().map((e) => e.chunk).toList();
    final t = ChunkedTable(chunks.first.columns);
    chunks.forEach(t.append);
    return t;
  }

  QueryFinished get finished => events.whereType<QueryFinished>().single;
}

Future<Result> run(DatabaseConnection c, String sql, {int? limit}) async {
  final result = Result();
  try {
    await (limit == null ? c.execute(sql) : c.execute(sql, fetchLimit: limit))
        .forEach(result.events.add);
  } on SqlException catch (e) {
    result.error = e;
  }
  return result;
}

void main() {
  final schema = 'wb_test_${Random().nextInt(1 << 30)}';
  late PostgresConnection c;

  setUpAll(() async {
    if (_url == null) return;
    c = await PostgresConnection.open(target(searchPath: schema));
    final setup = await run(c, '''
      CREATE SCHEMA $schema;
      CREATE TABLE $schema.items (
        id integer PRIMARY KEY,
        price numeric(10, 2) NOT NULL DEFAULT 0,
        weight double precision,
        created timestamptz,
        plain_time timestamp,
        doc jsonb,
        code uuid,
        tags int[],
        active boolean,
        raw bytea,
        wait interval,
        note text
      );
      CREATE INDEX items_note ON $schema.items (lower(note), active);
      CREATE VIEW $schema.active_items AS SELECT id FROM $schema.items;
      INSERT INTO $schema.items VALUES
        (1, 12.5, 1.25, '2024-01-02 03:04:05+00', '2024-01-02 03:04:05',
         '{"a": 1, "b": [true]}', 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11',
         '{1,2,3}', true, '\\x0001ff', '1 day 2 hours', 'привет'),
        (2, 0, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL, NULL, NULL);
    ''');
    expect(setup.error, isNull, reason: '${setup.error}');
  });

  tearDownAll(() async {
    if (_url == null) return;
    await run(c, 'DROP SCHEMA $schema CASCADE');
    await c.close();
  });

  final skip = _url == null ? 'set ROSEBASE_PG to run (make pg-start)' : null;

  test('values show as the server writes them', () async {
    final result = await run(c, 'SELECT * FROM items ORDER BY id');
    final t = result.table;
    String cell(String column) =>
        t.format(0, t.columns.indexWhere((s) => s.name == column));
    expect(cell('price'), '12.50');
    expect(cell('weight'), '1.25');
    expect(cell('plain_time'), '2024-01-02 03:04:05');
    expect(cell('created'), matches(r'^2024-01-0\d \d\d:\d\d:05[+-]\d\d'));
    expect(cell('doc'), '{"a": 1, "b": [true]}');
    expect(cell('code'), 'a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11');
    expect(cell('tags'), '{1,2,3}');
    expect(cell('active'), 'true');
    expect(cell('raw'), r'\x0001ff');
    expect(cell('wait'), '1 day 02:00:00');
    expect(cell('note'), 'привет');
    expect(t.isNull(1, t.columns.indexWhere((s) => s.name == 'note')), isTrue);
    expect(t.columns.map((s) => s.kind).take(4), [
      ColumnKind.integer,
      ColumnKind.decimal,
      ColumnKind.real,
      ColumnKind.timestamp,
    ]);
  }, skip: skip);

  test('a large result arrives in pages and pauses at the limit', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    c
        .execute('SELECT g FROM generate_series(1, 12000) g', fetchLimit: 5000)
        .listen((e) {
          events.add(e);
          if (e is QueryPaused) c.fetchMore();
        }, onDone: done.complete);
    await done.future;
    expect(events.whereType<QueryPaused>().map((e) => e.rows), [5000]);
    expect(events.whereType<QueryRows>().first.chunk.rowCount, 500);
    final rows = events.whereType<QueryRows>().fold(
      0,
      (n, e) => n + e.chunk.rowCount,
    );
    expect(rows, 12000);
  }, skip: skip);

  test('a cursor leaves no transaction open', () async {
    final pid = (await run(c, 'SELECT pg_backend_pid()')).table.format(0, 0);
    await run(c, 'SELECT g FROM generate_series(1, 10) g');
    final observer = await PostgresConnection.open(target());
    addTearDown(observer.close);
    final state = await run(
      observer,
      'SELECT state FROM pg_stat_activity WHERE pid = $pid',
    );
    expect(state.table.format(0, 0), 'idle');
  }, skip: skip);

  test('explains a query as rows', () async {
    final result = await run(c, c.dialect.explain('SELECT 1 AS one'));
    expect(result.error, isNull);
    expect(result.table.rowCount, greaterThan(0));
  }, skip: skip);

  test('each statement that succeeds reports its range', () async {
    const sql = 'SELECT 1;\nSELECT 2;\nSELEC 3;';
    final result = await run(c, sql);
    expect(result.error, isA<SqlException>());
    final done = result.events.whereType<QueryStatementFinished>();
    expect(
      [for (final s in done) sql.substring(s.start, s.end).trim()],
      ['SELECT 1;', 'SELECT 2;'],
    );
    expect(done.every((s) => s.elapsed >= Duration.zero), isTrue);
  }, skip: skip);

  test('a script can run its own transaction', () async {
    final result = await run(c, '''
      BEGIN;
      CREATE TABLE scratch (n int);
      INSERT INTO scratch VALUES (1), (2);
      SELECT count(*) FROM scratch;
    ''');
    expect(result.table.format(0, 0), '2');
    expect(result.finished.affectedRows, 2);
    await run(c, 'ROLLBACK');
    final gone = await run(c, 'SELECT to_regclass(\'scratch\') IS NULL');
    expect(gone.table.format(0, 0), 'true');
  }, skip: skip);

  test('errors point into the script', () async {
    const syntax = 'SELECT 1;\nSELEC 2;';
    final e1 = (await run(c, syntax)).error! as SqlException;
    expect(e1.offset, syntax.indexOf('SELEC 2'));

    const column = 'SELECT 1;\nSELECT nope FROM items';
    final e2 = (await run(c, column)).error! as SqlException;
    expect(e2.message, contains('nope'));
    expect(e2.offset, column.indexOf('nope'));
  }, skip: skip);

  test('cancel stops a statement running on the server', () async {
    final pid = (await run(c, 'SELECT pg_backend_pid()')).table.format(0, 0);
    final result = Completer<Result>();
    unawaited(run(c, 'SELECT pg_sleep(30)').then(result.complete));
    final watcher = await PostgresConnection.open(target());
    await untilChecked(() async {
      final state = await run(
        watcher,
        'SELECT state FROM pg_stat_activity WHERE pid = $pid',
      );
      return state.table.format(0, 0) == 'active';
    });
    await watcher.close();
    final watch = Stopwatch()..start();
    c.cancel();
    expect((await result.future).finished.cancelled, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    expect((await run(c, 'SELECT 42')).table.format(0, 0), '42');
  }, skip: skip);

  test('cancel closes a paused result', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    c
        .execute('SELECT g FROM generate_series(1, 5000) g', fetchLimit: 1000)
        .listen((e) {
          events.add(e);
          if (e is QueryPaused) c.cancel();
        }, onDone: done.complete);
    await done.future;
    expect((events.last as QueryFinished).cancelled, isTrue);
    expect((await run(c, 'SELECT 1')).table.format(0, 0), '1');
  }, skip: skip);

  test('a wrong password fails to open', () async {
    await expectLater(
      PostgresConnection.open(target(password: 'not-it')),
      throwsA(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('password'),
        ),
      ),
    );
  }, skip: skip);

  test('lists schemas, tables, views and routines', () async {
    final created = await run(c, '''
      CREATE FUNCTION $schema.twice(n integer) RETURNS integer
        LANGUAGE sql AS 'SELECT n * 2';
      CREATE FUNCTION $schema.twice(s text) RETURNS text
        LANGUAGE sql AS 'SELECT s || s';
      CREATE PROCEDURE $schema.touch() LANGUAGE sql AS 'SELECT 1';
    ''');
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(
      () => run(
        c,
        'DROP FUNCTION $schema.twice(integer); '
        'DROP FUNCTION $schema.twice(text); DROP PROCEDURE $schema.touch()',
      ),
    );
    expect(await c.listSchemas(), contains(schema));
    expect(await c.listObjects(schema: schema), [
      SchemaObject('active_items', .view, schema: schema),
      SchemaObject('items', .table, schema: schema),
      SchemaObject('touch', .routine, schema: schema, detail: '()'),
      SchemaObject('twice', .routine, schema: schema, detail: '(n integer)'),
      SchemaObject('twice', .routine, schema: schema, detail: '(s text)'),
    ]);
  }, skip: skip);

  test('reads the parameters calls pass to routines', () async {
    final created = await run(c, '''
      CREATE FUNCTION $schema.clip(value integer, low integer, high integer,
        OUT clipped integer) LANGUAGE sql AS 'SELECT greatest(low, least(high, value))';
      CREATE FUNCTION $schema.clip(text) RETURNS text LANGUAGE sql AS 'SELECT \$1';
      CREATE PROCEDURE $schema.store(key text, INOUT result integer)
        LANGUAGE sql AS 'SELECT 1';
    ''');
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(
      () => run(
        c,
        'DROP FUNCTION $schema.clip(integer, integer, integer); '
        'DROP FUNCTION $schema.clip(text); DROP PROCEDURE $schema.store',
      ),
    );
    final routines = await readRoutineParameters(c, schema: schema);
    expect(routines, {
      'clip': [
        ['value', 'low', 'high'],
      ],
      'store': [
        ['key', 'result'],
      ],
    }, reason: 'an unnamed parameter gives no list; OUT is not passed');
    expect(await readRoutineParameters(c), routines, reason: 'search_path');
  }, skip: skip);

  test('describes columns and indexes', () async {
    final items = await c.describeTable('items', schema: schema);
    final id = items.columns.first;
    expect(
      (id.name, id.declaredType, id.isPrimaryKey, id.notNull),
      ('id', 'integer', true, true),
    );
    final price = items.columns[1];
    expect((price.declaredType, price.defaultValue), ('numeric(10,2)', '0'));
    final byName = {for (final i in items.indexes) i.name: i};
    expect(byName['items_pkey']!.columns, ['id']);
    expect(byName['items_pkey']!.unique, isTrue);
    expect(byName['items_note']!.columns, ['lower(note)', 'active']);
  }, skip: skip);

  test('puts together the DDL of a table and of a view', () async {
    final created = await run(c, '''
      CREATE TABLE $schema.ddl_parent (
        id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        code text UNIQUE,
        price numeric(10, 2) NOT NULL DEFAULT 0 CHECK (price >= 0),
        doubled numeric GENERATED ALWAYS AS (price * 2) STORED,
        parent bigint REFERENCES $schema.ddl_parent (id)
      );
      CREATE INDEX ddl_parent_price ON $schema.ddl_parent (price);
    ''');
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(() => run(c, 'DROP TABLE $schema.ddl_parent'));
    expect(
      await c.tableDdl('ddl_parent', schema: schema),
      'CREATE TABLE "$schema"."ddl_parent" (\n'
      '  "id" bigint GENERATED ALWAYS AS IDENTITY NOT NULL,\n'
      '  "code" text,\n'
      '  "price" numeric(10,2) DEFAULT 0 NOT NULL,\n'
      '  "doubled" numeric GENERATED ALWAYS AS ((price * (2)::numeric)) '
      'STORED,\n'
      '  "parent" bigint,\n'
      '  CONSTRAINT "ddl_parent_pkey" PRIMARY KEY (id),\n'
      '  CONSTRAINT "ddl_parent_code_key" UNIQUE (code),\n'
      '  CONSTRAINT "ddl_parent_parent_fkey" FOREIGN KEY (parent) '
      'REFERENCES ddl_parent(id),\n'
      '  CONSTRAINT "ddl_parent_price_check" CHECK (price >= 0::numeric)\n'
      ');\n'
      '\n'
      'CREATE INDEX ddl_parent_price ON $schema.ddl_parent '
      'USING btree (price);',
    );
    expect(
      await c.tableDdl('active_items', schema: schema),
      'CREATE VIEW "$schema"."active_items" AS\nSELECT id\n   FROM items;',
    );
  }, skip: skip);

  test('an empty result keeps its column types', () async {
    final result = await run(c, 'SELECT id, note FROM items WHERE id < 0');
    final columns = result.events.whereType<QueryColumns>().single;
    expect(columns.kinds, [ColumnKind.integer, ColumnKind.text]);
    expect(result.finished.rows, 0);
  }, skip: skip);
}
