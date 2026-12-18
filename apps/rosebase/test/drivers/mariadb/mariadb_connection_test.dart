import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/chunked_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/connection_profile.dart' show SslMode;
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/mariadb/mariadb_connection.dart';
import 'package:rosebase/drivers/routine_parameters.dart';
import 'package:rosebase/drivers/schema.dart';

import '../../support/providers.dart';

/// Server for these tests, e.g. from `make mariadb-start`; they are
/// skipped without it. The user must be allowed to create databases.
final _url = Platform.environment['ROSEBASE_MARIADB'];

MariaDbTarget target({
  String? password,
  String? database,
  SslMode sslMode = .disable,
}) {
  final uri = Uri.parse(_url!);
  final user = uri.userInfo.split(':');
  return MariaDbTarget(
    host: uri.host,
    port: uri.port,
    database: database ?? uri.pathSegments.first,
    user: user.first,
    password: password ?? (user.length > 1 ? user[1] : null),
    sslMode: sslMode,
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
  final db = 'wb_test_${Random().nextInt(1 << 30)}';
  late MariaDbConnection c;

  setUpAll(() async {
    if (_url == null) return;
    final admin = await MariaDbConnection.open(target());
    final created = await run(admin, 'CREATE DATABASE $db');
    await admin.close();
    expect(created.error, isNull, reason: '${created.error}');
    c = await MariaDbConnection.open(target(database: db));
    final setup = await run(c, r'''
      CREATE TABLE items (
        id int PRIMARY KEY,
        price decimal(10, 2) NOT NULL DEFAULT 0,
        weight double,
        created datetime(3),
        day date,
        doc json,
        flags bit(4),
        raw varbinary(8),
        kind enum('a', 'b'),
        active boolean,
        note text
      );
      CREATE INDEX items_note ON items (note(10), active);
      CREATE VIEW active_items AS SELECT id FROM items;
      INSERT INTO items VALUES
        (1, 12.5, 1.25, '2024-01-02 03:04:05.678', '2024-01-02',
         '{"a": 1, "b": [true]}', b'1010', x'0001ff', 'b', true, 'привет'),
        (2, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, false, NULL);
    ''');
    expect(setup.error, isNull, reason: '${setup.error}');
  });

  tearDownAll(() async {
    if (_url == null) return;
    await run(c, 'DROP DATABASE $db');
    await c.close();
  });

  final skip = _url == null
      ? 'set ROSEBASE_MARIADB to run (make mariadb-start)'
      : null;

  test('values show as the server writes them', () async {
    final result = await run(c, 'SELECT * FROM items ORDER BY id');
    final t = result.table;
    String cell(String column) =>
        t.format(0, t.columns.indexWhere((s) => s.name == column));
    expect(cell('price'), '12.50');
    expect(cell('weight'), '1.25');
    expect(cell('created'), '2024-01-02 03:04:05.678');
    expect(cell('day'), '2024-01-02');
    expect(cell('doc'), '{"a": 1, "b": [true]}');
    expect(cell('flags'), '10');
    expect(cell('raw'), '0x0001ff');
    expect(cell('kind'), 'b');
    expect(cell('active'), '1');
    expect(cell('note'), 'привет');
    expect(t.isNull(1, t.columns.indexWhere((s) => s.name == 'note')), isTrue);
    expect(t.columns.map((s) => s.kind).take(5), [
      ColumnKind.integer,
      ColumnKind.decimal,
      ColumnKind.real,
      ColumnKind.timestamp,
      ColumnKind.timestamp,
    ]);
    expect(
      t.columns[t.columns.indexWhere((s) => s.name == 'raw')].kind,
      ColumnKind.blob,
    );
  }, skip: skip);

  test('a large result arrives in chunks and pauses at the limit', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    c.execute('SELECT seq FROM seq_1_to_12000', fetchLimit: 5000).listen((e) {
      events.add(e);
      if (e is QueryPaused) c.fetchMore();
    }, onDone: done.complete);
    await done.future;
    expect(events.whereType<QueryPaused>().map((e) => e.rows), [5000]);
    final rows = events.whereType<QueryRows>().fold(
      0,
      (n, e) => n + e.chunk.rowCount,
    );
    expect(rows, 12000);
    expect(events.whereType<QueryFinished>().single.rows, 12000);
  }, skip: skip);

  test('a result that ends at the limit does not pause', () async {
    final result = await run(c, 'SELECT seq FROM seq_1_to_100', limit: 100);
    expect(result.events.whereType<QueryPaused>(), isEmpty);
    expect(result.finished.rows, 100);
  }, skip: skip);

  test('a paused result waits for longer than the default write timeout '
      'allows', () async {
    // net_write_timeout is raised for the session; check it is.
    final result = await run(c, 'SELECT @@net_write_timeout');
    expect(int.parse(result.table.format(0, 0)), greaterThan(3600));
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

  test('a script runs statement by statement', () async {
    final result = await run(c, '''
      CREATE TABLE scratch (n int);
      INSERT INTO scratch VALUES (1), (2);
      UPDATE scratch SET n = n;
      SELECT count(*) FROM scratch;
      DROP TABLE scratch
    ''');
    expect(result.error, isNull, reason: '${result.error}');
    // The UPDATE changed nothing but matched both rows.
    expect(result.finished.affectedRows, 4);
    expect(result.finished.statements, 5);
  }, skip: skip);

  test('DELIMITER lets a routine body hold semicolons', () async {
    final result = await run(c, r'''
      DELIMITER $$
      CREATE PROCEDURE two_results()
      BEGIN
        SELECT 1 AS a;
        SELECT 2 AS b;
      END$$
      DELIMITER ;
      CALL two_results();
    ''');
    expect(result.error, isNull, reason: '${result.error}');
    expect(result.table.columns.single.name, 'a');
    expect(result.table.format(0, 0), '1');
    expect((await run(c, 'SELECT 3')).table.format(0, 0), '3');
    await run(c, 'DROP PROCEDURE two_results');
  }, skip: skip);

  test('a transaction spans statements', () async {
    await run(c, 'CREATE TABLE tx (n int)');
    await run(c, 'BEGIN; INSERT INTO tx VALUES (1)');
    await run(c, 'ROLLBACK');
    final count = await run(c, 'SELECT count(*) FROM tx');
    expect(count.table.format(0, 0), '0');
    await run(c, 'DROP TABLE tx');
  }, skip: skip);

  test('errors point into the script', () async {
    const syntax = 'SELECT 1;\nSELECT 2\nFROM items WHERE;';
    final e1 = (await run(c, syntax)).error! as SqlException;
    expect(e1.offset, syntax.length - 1, reason: 'near the final ;');
    expect(e1.statementStart, syntax.indexOf('SELECT 2'));

    const middle = 'SELECT 1;\nSELECT 2 FROM items items items';
    final e3 = (await run(c, middle)).error! as SqlException;
    expect(e3.offset, middle.lastIndexOf('items'));

    const column = 'SELECT 1;\nSELECT nope FROM items';
    final e2 = (await run(c, column)).error! as SqlException;
    expect(e2.message, contains('nope'));
    expect(e2.code, 1054);
    expect(e2.statementStart, column.indexOf('SELECT nope'));
  }, skip: skip);

  test('cancel stops a statement running on the server', () async {
    final result = Completer<Result>();
    unawaited(
      run(
        c,
        'SELECT * FROM seq_1_to_10 WHERE SLEEP(3) = 0',
      ).then(result.complete),
    );
    final watcher = await MariaDbConnection.open(target());
    await untilChecked(() async {
      final running = await run(
        watcher,
        'SELECT count(*) FROM information_schema.processlist '
        "WHERE info = 'SELECT * FROM seq_1_to_10 WHERE SLEEP(3) = 0'",
      );
      return running.table.format(0, 0) != '0';
    });
    await watcher.close();
    final watch = Stopwatch()..start();
    c.cancel();
    final done = await result.future;
    expect(done.error, isNull, reason: '${done.error}');
    expect(done.finished.cancelled, isTrue);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    expect((await run(c, 'SELECT 42')).table.format(0, 0), '42');
  }, skip: skip);

  test('cancel closes a paused result', () async {
    final events = <QueryEvent>[];
    final done = Completer<void>();
    c.execute('SELECT seq FROM seq_1_to_2000000', fetchLimit: 1000).listen((e) {
      events.add(e);
      if (e is QueryPaused) c.cancel();
    }, onDone: done.complete);
    await done.future;
    expect((events.last as QueryFinished).cancelled, isTrue);
    expect((await run(c, 'SELECT 1')).table.format(0, 0), '1');
    expect((await run(c, 'SELECT 2')).table.format(0, 0), '2');
  }, skip: skip);

  test('a wrong password fails to open', () async {
    await expectLater(
      MariaDbConnection.open(target(password: 'not-it')),
      throwsA(
        isA<SqlException>()
            .having((e) => e.message, 'message', contains('Access denied'))
            .having((e) => e.code, 'code', 1045),
      ),
    );
  }, skip: skip);

  // MariaDB 11.4 makes itself a certificate when none is configured.
  test('TLS without checking the certificate', () async {
    final tls = await MariaDbConnection.open(target(sslMode: .require));
    addTearDown(tls.close);
    final cipher = await run(tls, "SHOW SESSION STATUS LIKE 'Ssl_cipher'");
    expect(cipher.table.format(0, 1), isNotEmpty);
  }, skip: skip);

  test('TLS with a certificate that does not verify fails', () async {
    await expectLater(
      MariaDbConnection.open(target(sslMode: .verifyFull)),
      throwsA(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('TLS'),
        ),
      ),
    );
  }, skip: skip);

  test('lists databases, tables, views and routines', () async {
    final created = await run(c, '''
      CREATE FUNCTION touch(n int) RETURNS int RETURN n;
      CREATE PROCEDURE touch() SELECT 1;
    ''');
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(() => run(c, 'DROP FUNCTION touch; DROP PROCEDURE touch'));
    final schemas = await c.listSchemas();
    expect(schemas, contains(db));
    expect(schemas, isNot(contains('mysql')));
    expect(await c.listObjects(schema: db), [
      SchemaObject('active_items', .view, schema: db),
      SchemaObject('items', .table, schema: db),
      SchemaObject('touch', .routine, schema: db, detail: 'function'),
      SchemaObject('touch', .routine, schema: db, detail: 'procedure'),
    ]);
    expect((await c.listObjects()).map((o) => o.name), [
      'active_items',
      'items',
      'touch',
      'touch',
    ], reason: 'the default database');
  }, skip: skip);

  test('reads the parameters calls pass to routines', () async {
    final created = await run(c, '''
      CREATE FUNCTION clip(value int, low int, high int) RETURNS int
        RETURN greatest(low, least(high, value));
      CREATE PROCEDURE clip(IN v int, OUT result int) SELECT v INTO result;
    ''');
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(() => run(c, 'DROP FUNCTION clip; DROP PROCEDURE clip'));
    final routines = await readRoutineParameters(c, schema: db);
    expect(routines, {
      'clip': [
        ['value', 'low', 'high'],
        ['v', 'result'],
      ],
    });
    expect(await readRoutineParameters(c), routines, reason: 'the default');
  }, skip: skip);

  test('describes columns and indexes', () async {
    final items = await c.describeTable('items', schema: db);
    final id = items.columns.first;
    expect(
      (id.name, id.declaredType, id.isPrimaryKey, id.notNull),
      ('id', 'int(11)', true, true),
    );
    final price = items.columns[1];
    expect((price.declaredType, price.defaultValue), ('decimal(10,2)', '0.00'));
    expect(items.columns[2].defaultValue, isNull);
    final byName = {for (final i in items.indexes) i.name: i};
    expect(byName['PRIMARY']!.columns, ['id']);
    expect(byName['PRIMARY']!.unique, isTrue);
    expect(byName['items_note']!.columns, ['note', 'active']);
    expect(byName['items_note']!.unique, isFalse);
  }, skip: skip);

  test('a composite primary key keeps its column order', () async {
    final created = await run(
      c,
      'CREATE TABLE pairs (a int, b int, note text, PRIMARY KEY (b, a))',
    );
    expect(created.error, isNull, reason: '${created.error}');
    addTearDown(() => run(c, 'DROP TABLE pairs'));
    final pairs = await c.describeTable('pairs', schema: db);
    expect(
      [for (final col in pairs.columns) (col.name, col.primaryKeyPosition)],
      [('a', 2), ('b', 1), ('note', 0)],
    );
  }, skip: skip);

  test('shows the DDL of a table and of a view', () async {
    final table = await c.tableDdl('items', schema: db);
    expect(
      table,
      startsWith('CREATE TABLE `items` (\n  `id` int(11) NOT NULL,'),
    );
    expect(table, contains('KEY `items_note` (`note`(10),`active`)'));
    expect(table, endsWith(';'));
    expect(
      await c.tableDdl('active_items', schema: db),
      allOf(contains('VIEW `active_items` AS select'), endsWith(';')),
    );
  }, skip: skip);

  test('an empty result keeps its column types', () async {
    final result = await run(c, 'SELECT id, note FROM items WHERE id < 0');
    final columns = result.events.whereType<QueryColumns>().single;
    expect(columns.kinds, [ColumnKind.integer, ColumnKind.text]);
    expect(result.finished.rows, 0);
  }, skip: skip);
}
