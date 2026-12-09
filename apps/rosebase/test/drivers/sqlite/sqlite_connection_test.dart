import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' hide SqlError;
import 'package:rosebase/core/chunked_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sqlite/sqlite_connection.dart';

/// Everything a query produced.
class Result() {
  final events = <QueryEvent>[];
  Object? error;

  List<String> get columns => events.whereType<QueryColumns>().last.names;

  ChunkedTable get table {
    final rows = events.whereType<QueryRows>().map((e) => e.chunk).toList();
    final t = ChunkedTable(rows.first.columns);
    rows.forEach(t.append);
    return t;
  }

  int get chunks => events.whereType<QueryRows>().length;

  QueryFinished get finished => events.whereType<QueryFinished>().single;
}

Future<Result> run(
  DatabaseConnection connection,
  String sql, {
  int? limit,
}) async {
  final result = Result();
  final stream = limit == null
      ? connection.execute(sql)
      : connection.execute(sql, fetchLimit: limit);
  try {
    await stream.forEach(result.events.add);
  } on SqlError catch (e) {
    result.error = e;
  }
  return result;
}

void main() {
  late Directory dir;
  late String path;
  late SqliteConnection connection;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rosebase_sqlite_');
    path = '${dir.path}/test.sqlite';
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT, score REAL,
                            photo BLOB, misc);
        INSERT INTO people VALUES
          (1, 'Ann', 1.5, x'00FF', 1),
          (2, 'Борис', NULL, NULL, 'two'),
          (3, NULL, 3, x'', 3.5);
        CREATE TABLE numbers(n INTEGER);
        WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x + 1 FROM c
                                WHERE x < 5000)
        INSERT INTO numbers SELECT x FROM c;
        CREATE UNIQUE INDEX people_name ON people(name, score);
        CREATE VIEW top_people AS SELECT name FROM people;
        CREATE TABLE "odd ""name""" (k TEXT NOT NULL DEFAULT 'x');
      ''')
      ..close();
    connection = await SqliteConnection.open(path);
  });

  tearDown(() async {
    await connection.close();
    await dir.delete(recursive: true);
  });

  test('a query streams typed columns', () async {
    final result = await run(connection, 'SELECT * FROM people ORDER BY id');
    expect(result.columns, ['id', 'name', 'score', 'photo', 'misc']);
    final table = result.table;
    expect(table.rowCount, 3);
    expect(table.columns.map((c) => c.kind), [
      ColumnKind.integer,
      ColumnKind.text,
      ColumnKind.real,
      ColumnKind.blob,
      ColumnKind.text, // integer, text and real mixed
    ]);
    expect(table.format(1, 1), 'Борис');
    expect(table.isNull(2, 1), isTrue);
    expect(table.format(0, 3), '00FF');
    expect(table.format(2, 4), '3.5');
    expect(result.finished.rows, 3);
    expect(result.finished.cancelled, isFalse);
  });

  test('rows arrive in several chunks, the first one small', () async {
    final result = await run(connection, 'SELECT n FROM numbers');
    expect(result.chunks, greaterThan(1));
    expect(result.events.whereType<QueryRows>().first.chunk.rowCount, 500);
    expect(result.table.rowCount, 5000);
    expect(result.table.format(4999, 0), '5000');
  });

  test('an empty result still reports its columns', () async {
    final result = await run(connection, 'SELECT id, name FROM people WHERE 0');
    expect(result.columns, ['id', 'name']);
    expect(result.chunks, 0);
    expect(result.finished.rows, 0);
  });

  test('a script runs statement by statement', () async {
    final result = await run(connection, '''
      CREATE TABLE t(a);
      INSERT INTO t VALUES (1), (2), (3);
      UPDATE t SET a = a * 10 WHERE a > 1;
      SELECT a FROM t ORDER BY a;
    ''');
    expect(result.error, isNull);
    expect(result.finished.statements, 4);
    expect(result.finished.affectedRows, 5);
    expect(
      [for (var r = 0; r < 3; r++) result.table.format(r, 0)],
      ['1', '20', '30'],
    );
  });

  test('each statement that succeeds reports its range', () async {
    const sql = 'SELECT 1;\nSELECT 2;\nSELEC 3;';
    final result = await run(connection, sql);
    expect(result.error, isA<SqlError>());
    final done = result.events.whereType<QueryStatementFinished>();
    expect(
      [for (final s in done) sql.substring(s.start, s.end).trim()],
      ['SELECT 1;', 'SELECT 2;'],
    );
    expect(done.every((s) => s.elapsed >= Duration.zero), isTrue);
  });

  test('a syntax error points at its token in the script', () async {
    const sql = 'SELECT 1;\n-- comment\nSELEC 2;';
    final result = await run(connection, sql);
    final error = result.error! as SqlError;
    expect(error.message, contains('syntax error'));
    expect(error.offset, sql.indexOf('SELEC 2'));
    expect(error.statementStart, sql.indexOf('SELEC 2'));
    expect(error.statementEnd, sql.length);
  });

  test('error offsets count characters, not UTF-8 bytes', () async {
    const sql = "SELECT 'привет' FRM people";
    final result = await run(connection, sql);
    expect((result.error! as SqlError).offset, sql.indexOf('people'));
  });

  test('statements before a failing one have run', () async {
    final result = await run(
      connection,
      'INSERT INTO numbers VALUES (-1); SELECT * FROM missing;',
    );
    expect((result.error! as SqlError).message, contains('no such table'));
    final count = await run(connection, 'SELECT count(*) FROM numbers');
    expect(count.table.format(0, 0), '5001');
  });

  test('a query pauses at the fetch limit and continues on demand', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    connection.execute('SELECT n FROM numbers', fetchLimit: 2000).listen((
      event,
    ) {
      events.add(event);
      if (event is QueryPaused) {
        // First 1000 more, then the rest.
        connection.fetchMore(limit: event.rows == 2000 ? 1000 : null);
      }
    }, onDone: done.complete);
    await done.future;
    expect(events.whereType<QueryPaused>().map((e) => e.rows), [2000, 3000]);
    final rows = events.whereType<QueryRows>().fold(
      0,
      (sum, e) => sum + e.chunk.rowCount,
    );
    expect(rows, 5000);
    expect(events.last, isA<QueryFinished>());
    // Reported once, before the first pause: the rest may never be read.
    final reported = events.indexWhere((e) => e is QueryStatementFinished);
    expect(events.whereType<QueryStatementFinished>(), hasLength(1));
    expect(reported, events.indexWhere((e) => e is QueryPaused) - 1);
  });

  test('cancel interrupts a query stuck in one long step', () async {
    // Counting an endless sequence never returns a row until it is stopped.
    final result = Completer<Result>();
    unawaited(
      run(connection, '''
        WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x + 1 FROM c)
        SELECT count(*) FROM c''').then(result.complete),
    );
    // SQLite tells no one that a statement is running, and an interrupt
    // before its first step would be lost: give it time to get there.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final watch = Stopwatch()..start();
    connection.cancel();
    final finished = (await result.future).finished;
    expect(finished.cancelled, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));

    // The connection works afterwards.
    final next = await run(connection, 'SELECT 42');
    expect(next.table.format(0, 0), '42');
  });

  test('cancel stops a paused query', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    connection.execute('SELECT n FROM numbers', fetchLimit: 1000).listen((
      event,
    ) {
      events.add(event);
      if (event is QueryPaused) connection.cancel();
    }, onDone: done.complete);
    await done.future;
    expect((events.last as QueryFinished).cancelled, isTrue);
  });

  test('opening a missing file fails instead of creating it', () async {
    await expectLater(
      SqliteConnection.open('${dir.path}/missing.sqlite'),
      throwsA(isA<SqlError>()),
    );
    expect(File('${dir.path}/missing.sqlite').existsSync(), isFalse);
  });

  test('a read-only connection refuses writes', () async {
    final readOnly = await SqliteConnection.open(path, readOnly: true);
    addTearDown(readOnly.close);
    final result = await run(readOnly, 'DELETE FROM numbers');
    expect((result.error! as SqlError).message, contains('readonly'));
  });

  test('lists tables and views by name, without internal tables', () async {
    expect(await connection.listObjects(), const [
      SchemaObject('numbers', SchemaObjectKind.table),
      SchemaObject('odd "name"', SchemaObjectKind.table),
      SchemaObject('people', SchemaObjectKind.table),
      SchemaObject('top_people', SchemaObjectKind.view),
    ]);
  });

  test('describes columns with declared types and indexes', () async {
    final people = await connection.describeTable('people');
    expect(
      people.columns.map((c) => (c.name, c.declaredType, c.isPrimaryKey)),
      [
        ('id', 'INTEGER', true),
        ('name', 'TEXT', false),
        ('score', 'REAL', false),
        ('photo', 'BLOB', false),
        ('misc', '', false),
      ],
    );
    final index = people.indexes.single;
    expect((index.name, index.unique), ('people_name', true));
    expect(index.columns, ['name', 'score']);
  });

  test('tells the indexes SQLite made for keys from created ones', () async {
    await run(connection, 'CREATE TABLE codes(code TEXT UNIQUE, label TEXT)');
    await run(connection, 'CREATE INDEX by_label ON codes(label)');
    final codes = await connection.describeTable('codes');
    expect(codes.indexes.map((i) => (i.name, i.automatic)), [
      ('by_label', false),
      ('sqlite_autoindex_codes_1', true),
    ]);
  });

  test('describes a table whose name needs quoting', () async {
    final odd = await connection.describeTable('odd "name"');
    final column = odd.columns.single;
    expect(
      (column.name, column.notNull, column.defaultValue),
      ('k', true, "'x'"),
    );
    expect(odd.indexes, isEmpty);
  });

  test('only one query runs at a time', () async {
    final first = connection.execute('SELECT n FROM numbers');
    expect(() => connection.execute('SELECT 1'), throwsStateError);
    await first.drain<void>();
  });

  test('shows the DDL of a table with its indexes', () async {
    expect(
      await connection.tableDdl('people'),
      'CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT, score REAL,\n'
      '                            photo BLOB, misc);\n'
      '\n'
      'CREATE UNIQUE INDEX people_name ON people(name, score);',
    );
  });
}
