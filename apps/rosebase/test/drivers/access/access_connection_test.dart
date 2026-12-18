import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_connection.dart';
import 'package:rosebase/drivers/access/jet_complex.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';

const _data = 'test/drivers/access/data';

void main() {
  late AccessConnection connection;

  setUp(() async {
    connection = await AccessConnection.open(
      '$_data/common1V2010.accdb',
      readOnly: true,
    );
  });

  tearDown(() => connection.close());

  test('lists the user tables, not the system ones', () async {
    expect(await connection.listObjects(), [
      const SchemaObject('Table1', .table),
      const SchemaObject('Table2', .table),
      const SchemaObject('Table3', .table),
      const SchemaObject('Table4', .table),
    ]);
  });

  test('describes a table with its key and indexes', () async {
    final details = await connection.describeTable('Table1');
    expect(
      [for (final c in details.columns) c.name],
      ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'],
    );
    expect(details.columns.first.declaredType, 'TEXT(50)');
    expect(details.columns.first.primaryKeyPosition, 1);
    expect(details.columns[1].primaryKeyPosition, 0);
    expect([for (final i in details.indexes) i.name], ['B', 'PrimaryKey']);
    expect(
      await connection.tableDdl('Table1'),
      startsWith('CREATE TABLE [Table1] (\n  [A] TEXT(50),'),
    );
  });

  test('a query copies the tables it names and runs in SQLite', () async {
    final rows = await queryAll(
      connection,
      connection.dialect.selectAll(
        const TableSource('Table1'),
        orderBy: '[E] DESC',
      ),
    );
    expect(rows.rowCount, 2);
    expect(rows.format(0, 0), 'abcdefg');
    expect(rows.format(0, 6), '1974-09-21 00:00:00');
    expect(rows.format(1, 1), 'b');

    final joined = await queryAll(
      connection,
      'SELECT COUNT(*) FROM table1 t JOIN Table3 ON t.E = Table3.a',
    );
    expect(joined.format(0, 0), '0');
  });

  test('explains a query on the tables it names', () async {
    final plan = await queryAll(
      connection,
      connection.dialect.explain('SELECT * FROM Table1 WHERE [B] = \'b\''),
    );
    expect(plan.rowCount, greaterThan(0));
  });

  test('the copy refuses changes, which would not reach the file', () async {
    await queryAll(connection, 'SELECT * FROM Table1');
    await expectLater(
      queryAll(connection, "UPDATE Table1 SET B = 'x'"),
      throwsA(isA<SqlException>()),
    );
  });

  test('a console speaks Access SQL', () async {
    final rows = await queryAll(
      connection,
      'SELECT TOP 1 [A] & "/" & UCase(B) AS ab, Year([G]) '
      'FROM Table1 WHERE A Like "ABC*" AND G < #1/1/2000# ORDER BY [E] DESC;',
    );
    expect(rows.rowCount, 1);
    expect(rows.format(0, 0), 'abcdefg/HIJKLMNOP');
    expect(rows.format(0, 1), '1974');
  });

  test('an Access SQL error points into the script', () async {
    await expectLater(
      queryAll(connection, 'SELECT 1;\nSELECT #2/30/2024#;'),
      throwsA(
        isA<SqlException>()
            .having((e) => e.message, 'message', 'Not a date: #2/30/2024#')
            .having((e) => e.offset, 'offset', 17)
            .having((e) => e.statementStart, 'statementStart', 10),
      ),
    );
  });

  test('domain functions read the table they name in a string', () async {
    final rows = await queryAll(
      connection,
      "SELECT DLookUp('[B]', 'Table1', \"[A] = 'a'\"), "
      "DCount('*', 'Table1'), DSum('[C]', '[Table1]'), "
      "DLookUp('[B]', 'Table1', '[A] = ''none''')",
    );
    expect(
      [
        for (var c = 0; c < 4; c++)
          rows.isNull(0, c) ? null : rows.format(0, c),
      ],
      ['b', '2', '2', null],
    );
    await expectLater(
      queryAll(connection, "SELECT DLookUp('[B]', 'No Such Table')"),
      throwsA(isA<SqlException>()),
    );
  });

  test('a reference to a form reads the values the open forms gave', () async {
    await queryAll(
      connection,
      """SELECT acc_set_forms('{"Main": {"City": "Paris"}}')""",
    );
    final rows = await queryAll(
      connection,
      'SELECT Forms!Main!City, [Forms]![Main]![Other], Forms!Closed!City',
    );
    expect(rows.format(0, 0), 'Paris');
    expect(rows.isNull(0, 1), isTrue);
    expect(rows.isNull(0, 2), isTrue);
  });

  test('a crosstab query has a column for each value of its pivot', () async {
    final rows = await queryAll(
      connection,
      'TRANSFORM Count(*) AS N SELECT B FROM Table1 GROUP BY B PIVOT C',
    );
    expect([for (final c in rows.columns) c.name], ['B', '0', '2']);
    final listed = await queryAll(
      connection,
      'TRANSFORM Count(*) SELECT Count(*) AS [All] FROM Table1 '
      'PIVOT C IN (2, 7)',
    );
    expect([for (final c in listed.columns) c.name], ['All', '2', '7']);
    final inner = await queryAll(
      connection,
      'SELECT Count(*) FROM (TRANSFORM Count(*) SELECT B FROM Table1 '
      'GROUP BY B PIVOT C) AS x',
    );
    expect(inner.format(0, 0), '2');
    expect([for (var c = 0; c < 3; c++) listed.format(0, c)], ['2', '1', '0']);
  });

  group('saved queries', () {
    late AccessConnection queries;

    setUp(() async {
      queries = await AccessConnection.open(
        '$_data/queryV2010.accdb',
        readOnly: true,
      );
    });

    tearDown(() => queries.close());

    test('are listed as views, action queries as routines', () async {
      expect(await queries.listObjects(), [
        const SchemaObject('Table1', .table),
        const SchemaObject('Table2', .table),
        const SchemaObject('Table3', .table),
        const SchemaObject('CrosstabQuery', .view),
        const SchemaObject('SelectQuery', .view),
        const SchemaObject('UnionQuery', .view),
        const SchemaObject('AppendQuery', .routine, detail: 'INSERT'),
        const SchemaObject('DataDefinitionQuery', .routine, detail: 'DDL'),
        const SchemaObject('DeleteQuery', .routine, detail: 'DELETE'),
        const SchemaObject('MakeTableQuery', .routine, detail: 'SELECT INTO'),
        const SchemaObject(
          'PassthroughQuery',
          .routine,
          detail: 'PASS-THROUGH',
        ),
        const SchemaObject('UpdateQuery', .routine, detail: 'UPDATE'),
      ]);
      expect(
        await queries.actionQuery('DeleteQuery'),
        startsWith('DELETE Table1.col1'),
      );
      expect(await queries.actionQuery('SelectQuery'), isNull);
    });

    test('a make-table query changes no file open read-only', () async {
      await expectLater(
        queryAll(queries, 'EXECUTE MakeTableQuery'),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('read-only'),
          ),
        ),
      );
    });

    test('show their Access SQL and open as their rows', () async {
      expect(
        await queries.tableDdl('SelectQuery'),
        startsWith('SELECT DISTINCT Table1.*, Table2.col1'),
      );
      final details = await queries.describeTable('SelectQuery');
      expect(
        [for (final c in details.columns) c.name],
        ['col1', 'col2', 'col3', 'col1:1', 'col2:1', 'col3:1'],
      );
      final rows = await queryAll(
        queries,
        queries.dialect.selectAll(const TableSource('SelectQuery'), limit: 10),
      );
      expect(rows.rowCount, 0);
    });

    test('every query is in the catalog with its SQL', () async {
      final rows = await queryAll(
        queries,
        "SELECT type FROM jet.queries WHERE name = 'updatequery'",
      );
      expect(rows.format(0, 0), 'update');
    });

    test('one Access SQL cannot run here says so', () async {
      await expectLater(
        queryAll(queries, 'SELECT * FROM CrosstabQuery'),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            // An aggregate in its WHERE, which Access refuses too.
            'Query CrosstabQuery: misuse of aggregate function Avg()',
          ),
        ),
      );
    });
  });

  group('writing', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rosebase_access_');
      path = File('$_data/common1V2010.accdb')
          .copySync('${dir.path}/db.accdb')
          .path;
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Future<List<List<String>>> rowsOf(String sql) async {
      final reader = await AccessConnection.open(path, readOnly: true);
      try {
        final rows = await queryAll(reader, sql);
        return [
          for (var r = 0; r < rows.rowCount; r++)
            [for (var c = 0; c < rows.columns.length; c++) rows.format(r, c)],
        ];
      } finally {
        await reader.close();
      }
    }

    test('a change reaches the file, after a backup of it', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(writer, "UPDATE Table1 SET B = 'changed' WHERE A = 'a'");
      await queryAll(
        writer,
        "INSERT INTO Table1 (A, B, C) VALUES ('new', 'row', 3)",
      );
      await writer.close();
      expect(await rowsOf('SELECT A, B, C FROM Table1 ORDER BY A'), [
        ['a', 'changed', '0'],
        ['abcdefg', 'hijklmnop', '2'],
        ['new', 'row', '3'],
      ]);
      final files = [for (final f in dir.listSync()) f.uri.pathSegments.last];
      expect(files.where((f) => f.startsWith('db (backup ')), hasLength(1));
    });

    test(
      'a transaction reaches the file at COMMIT, never after ROLLBACK',
      () async {
        final writer = await AccessConnection.open(path, readOnly: false);
        await queryAll(writer, 'BEGIN');
        await queryAll(writer, "UPDATE Table1 SET B = 'gone' WHERE A = 'a'");
        await queryAll(writer, 'ROLLBACK');
        await queryAll(writer, 'BEGIN');
        await queryAll(writer, "DELETE FROM Table1 WHERE A = 'a'");
        await queryAll(writer, "UPDATE Table1 SET C = 9 WHERE A = 'abcdefg'");
        await queryAll(writer, 'COMMIT');
        await writer.close();
        expect(await rowsOf('SELECT A, B, C FROM Table1'), [
          ['abcdefg', 'hijklmnop', '9'],
        ]);
      },
    );

    test('CREATE TABLE and DROP TABLE change the file', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        'CREATE TABLE [New Things] (ID COUNTER PRIMARY KEY, '
        'Name TEXT(40), Price CURRENCY, Made DATETIME, '
        'CONSTRAINT ByName UNIQUE (Name DESC))',
      );
      await queryAll(
        writer,
        "INSERT INTO [New Things] (Name, Price) VALUES ('a', 1.5), ('b', 2)",
      );
      expect(
        (await writer.listObjects()).map((o) => o.name),
        contains('New Things'),
      );
      await writer.close();

      expect(
        await rowsOf('SELECT ID, Name, Price FROM [New Things] ORDER BY ID'),
        [
          ['1', 'a', '1.5'],
          ['2', 'b', '2.0'],
        ],
      );
      final reader = await AccessConnection.open(path, readOnly: true);
      final details = await reader.describeTable('New Things');
      await reader.close();
      expect(
        [for (final c in details.columns) c.declaredType],
        ['LONG', 'TEXT(40)', 'CURRENCY', 'DATETIME'],
      );
      expect(
        [for (final i in details.indexes) i.name],
        ['ByName', 'PrimaryKey'],
      );

      final dropper = await AccessConnection.open(path, readOnly: false);
      await queryAll(dropper, 'DROP TABLE [New Things]');
      expect(
        (await dropper.listObjects()).map((o) => o.name),
        isNot(contains('New Things')),
      );
      await dropper.close();
      expect(await rowsOf('SELECT COUNT(*) FROM Table1'), [
        ['2'],
      ]);
    });

    test('SELECT INTO makes a table of the rows', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        'SELECT A, C AS Small, E * 2 AS Twice, G, F INTO Copied FROM Table1',
      );
      await writer.close();
      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      final details = await reader.describeTable('Copied');
      expect(
        [for (final c in details.columns) '${c.name} ${c.declaredType}'],
        ['A TEXT(255)', 'Small LONG', 'Twice LONG', 'G DATETIME', 'F DOUBLE'],
      );
      expect(
        (await queryAll(
          reader,
          'SELECT A, Twice FROM Copied ORDER BY A',
        )).rowCount,
        2,
      );
    });

    test(
      'CREATE INDEX indexes the rows a table has, ADD COLUMN adds one',
      () async {
        final writer = await AccessConnection.open(path, readOnly: false);
        await queryAll(writer, 'CREATE UNIQUE INDEX ByC ON Table1 (C DESC)');
        await queryAll(writer, 'ALTER TABLE Table1 ADD COLUMN Remark MEMO');
        await queryAll(
          writer,
          "UPDATE Table1 SET Remark = 'kept' WHERE A = 'a'",
        );
        await queryAll(
          writer,
          "INSERT INTO Table1 (A, B, C) VALUES ('new', 'row', 7)",
        );
        await expectLater(
          queryAll(writer, "INSERT INTO Table1 (A, B, C) VALUES ('x', 'y', 7)"),
          throwsA(isA<SqlException>()),
        );
        await expectLater(
          queryAll(writer, 'DROP INDEX ByC ON Table1'),
          throwsA(isA<SqlException>()),
        );
        await writer.close();
        final reader = await AccessConnection.open(path, readOnly: true);
        addTearDown(reader.close);
        final details = await reader.describeTable('Table1');
        expect(
          [for (final i in details.indexes) i.name],
          ['B', 'ByC', 'PrimaryKey'],
        );
        expect(
          (await queryAll(reader, 'SELECT COUNT(*) FROM Table1')).format(0, 0),
          '3',
        );
        expect(
          (await queryAll(
            reader,
            "SELECT A, Remark FROM Table1 WHERE Remark IS NOT NULL",
          )).format(0, 1),
          'kept',
        );
      },
    );

    test('NOT NULL and DEFAULT are kept as Access keeps them', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        "CREATE TABLE Kept (a TEXT(10) NOT NULL, b TEXT(5) DEFAULT 'M', "
        'n LONG DEFAULT 7)',
      );
      await queryAll(writer, "INSERT INTO Kept (a) VALUES ('x')");
      await expectLater(
        queryAll(writer, "INSERT INTO Kept (b) VALUES ('y')"),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('a'),
          ),
        ),
      );
      await queryAll(writer, 'ALTER TABLE Kept ADD COLUMN c SHORT DEFAULT 3');
      await queryAll(writer, "INSERT INTO Kept (a) VALUES ('z')");
      await writer.close();

      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      final rows = await queryAll(
        reader,
        'SELECT a, b, n, c FROM Kept ORDER BY a',
      );
      expect(
        [
          for (var r = 0; r < rows.rowCount; r++)
            [for (var c = 0; c < 4; c++) rows.format(r, c)],
        ],
        [
          ['x', 'M', '7', '0'],
          ['z', 'M', '7', '3'],
        ],
      );
      // The row there before the column has none in it, as in Access.
      expect(rows.isNull(0, 3), isTrue);
      final details = await reader.describeTable('Kept');
      expect(
        [for (final c in details.columns) c.notNull],
        [true, false, false, false],
      );
    });

    test('what a table definition cannot take here is refused', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      addTearDown(writer.close);
      Future<void> refused(String sql, String reason) => expectLater(
        queryAll(writer, sql),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains(reason),
          ),
        ),
      );
      await refused('CREATE TABLE Table1 (a TEXT)', 'already');
      await refused('ALTER TABLE Table1 DROP COLUMN B', 'ALTER TABLE');
      await refused('CREATE TABLE t (a WHATEVER)', 'no type');
      await queryAll(writer, 'BEGIN');
      await refused('CREATE TABLE t (a TEXT)', 'transaction');
      await queryAll(writer, 'ROLLBACK');
    });

    test('a new row gets the next AutoNumber', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(writer, "INSERT INTO Table3 (b) VALUES ('x')");
      await queryAll(writer, "INSERT INTO Table3 (b) VALUES ('y')");
      expect(
        (await queryAll(
          writer,
          'SELECT a FROM Table3 ORDER BY a',
        )).format(1, 0),
        '2',
      );
      await writer.close();
      expect(await rowsOf('SELECT a, b FROM Table3 ORDER BY a'), [
        ['1', 'x'],
        ['2', 'y'],
      ]);
    });

    test('a refused change leaves the copy as the file is', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await expectLater(
        queryAll(writer, "INSERT INTO Table1 (A, B) VALUES ('A', 'twice')"),
        throwsA(isA<SqlException>()),
      );
      final rows = await queryAll(writer, 'SELECT COUNT(*) FROM Table1');
      expect(rows.format(0, 0), '2');
      await writer.close();
    });

    test('a change made by another connection is read, never undone', () async {
      final a = await AccessConnection.open(path, readOnly: false);
      final b = await AccessConnection.open(path, readOnly: false);
      // Both copy the table.
      await queryAll(a, 'SELECT * FROM Table1');
      await queryAll(b, 'SELECT * FROM Table1');
      await queryAll(a, "UPDATE Table1 SET B = 'from a' WHERE A = 'a'");
      expect(
        (await queryAll(b, "SELECT B FROM Table1 WHERE A = 'a'")).format(0, 0),
        'from a',
      );
      await queryAll(b, "UPDATE Table1 SET C = 7 WHERE A = 'a'");
      await queryAll(b, 'BEGIN');
      await queryAll(b, "UPDATE Table1 SET C = 8 WHERE A = 'a'");
      await queryAll(a, "UPDATE Table1 SET D = 5 WHERE A = 'a'");
      await expectLater(
        queryAll(b, 'COMMIT'),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('changed elsewhere'),
          ),
        ),
      );
      await queryAll(b, 'ROLLBACK');
      await a.close();
      await b.close();
      expect(await rowsOf("SELECT B, C, D FROM Table1 WHERE A = 'a'"), [
        ['from a', '7', '5'],
      ]);
    });

    test('a file Access has open stays read-only', () async {
      File('${dir.path}/db.laccdb').writeAsStringSync('');
      final writer = await AccessConnection.open(path, readOnly: false);
      expect(
        (await writer.describeTable('Table1')).writeBlock,
        TableWriteBlock.openInAccess,
      );
      await writer.close();
    });

    test('a table with a feature the writer lacks says which', () async {
      path = File('$_data/common1V1997.mdb')
          .copySync('${dir.path}/old.mdb')
          .path;
      final writer = await AccessConnection.open(path, readOnly: false);
      expect(
        (await writer.describeTable('Table1')).writeBlock,
        TableWriteBlock.oldFormat,
      );
      await writer.close();
    });
  });

  group('calculated columns', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rosebase_access_');
      path = File('$_data/calcFieldV2010.accdb')
          .copySync('${dir.path}/db.accdb')
          .path;
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Future<List<String>> rowOf(DatabaseConnection connection) async {
      final rows = await queryAll(
        connection,
        'SELECT FirstName, LastFirst, LastFirstLen, AllNames, MonthlySalary, '
        'BigNumTest FROM Table1 WHERE ID = 3',
      );
      return [for (var c = 0; c < rows.columns.length; c++) rows.format(0, c)];
    }

    test('are computed again when a column they read changes', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        "UPDATE Table1 SET FirstName = 'Jon' WHERE ID = 3",
      );
      final expected = ['Jon', 'Doe, Jon', '8', 'Doe, Jon=Doe, Jon', '0', '0'];
      expect(await rowOf(writer), expected);
      await writer.close();
      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      expect(await rowOf(reader), expected);
    });

    test('refuse what Access would compute otherwise', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      addTearDown(writer.close);
      Future<void> refused(String sql, String reason) => expectLater(
        queryAll(writer, sql),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains(reason),
          ),
        ),
      );
      await refused(
        "UPDATE Table1 SET LastFirst = 'x' WHERE ID = 3",
        'is calculated',
      );
      // BigNumTest multiplies Decimals, whose digits the copy does not keep.
      await refused(
        'UPDATE Table1 SET Salary = 5 WHERE ID = 3',
        'decimal arithmetic',
      );
      await refused(
        "INSERT INTO Table1 (ID, FirstName) VALUES (9, 'New')",
        'decimal arithmetic',
      );
      expect((await rowOf(writer)).first, 'John');
    });
  });

  group('complex columns', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rosebase_access_');
      path = File('$_data/complexDataV2010.accdb')
          .copySync('${dir.path}/db.accdb')
          .path;
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Future<List<List<String>>> rowsOf(
      DatabaseConnection connection,
      String sql,
    ) async {
      final rows = await queryAll(connection, sql);
      return [
        for (var r = 0; r < rows.rowCount; r++)
          [for (var c = 0; c < rows.columns.length; c++) rows.format(r, c)],
      ];
    }

    /// The hidden table holding the values of [column], as (number, value).
    List<(Object?, Object?)> valuesIn(String table, int value) {
      final db = JetDatabase.open(path);
      try {
        final t = db.table(table)!;
        return [for (final r in t.rows(db.file)) (r[0], r[value])];
      } finally {
        db.close();
      }
    }

    const multiValue = 'f_FCC66D28D650455480D923D1BD446BA6_multi-value-data';
    const history =
        'f_0BFE159C44334BFB968A820EA89C2D7E_VersionHistory_'
        'F5F8918F-0A3F-';

    test('a cell shows the values, attachments or versions', () async {
      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      expect(
        await rowsOf(
          reader,
          'SELECT id, [multi-value-data], [attach-data] FROM Table1 '
          'ORDER BY id',
        ),
        [
          ['row1', '', ''],
          ['row2', 'value1, value4', 'test_data.txt, test_data2.txt'],
          ['row3', 'value1, value2, value3, value4', ''],
          ['row4', '', 'test_data2.txt'],
        ],
      );
      final versions = await rowsOf(
        reader,
        "SELECT [VersionHistory_F5F8918F-0A3F-4DA9-AE71-184EE5012880] "
        "FROM Table1 WHERE id = 'row3'",
      );
      expect(versions.single.single.split('\n'), [
        endsWith(' row3-memo'),
        endsWith(' row3-memo-revised'),
        endsWith(' row3-memo-again'),
      ]);
    });

    test('a row is changed, added and deleted with its values', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        "UPDATE Table1 SET [memo-data] = 'plain', "
        "[append-memo-data] = 'row2-next' WHERE id = 'row2'",
      );
      await queryAll(
        writer,
        "INSERT INTO Table1 (id, [append-memo-data]) VALUES ('row5', 'first')",
      );
      await queryAll(writer, "DELETE FROM Table1 WHERE id = 'row3'");
      final shown = await rowsOf(
        writer,
        "SELECT [VersionHistory_F5F8918F-0A3F-4DA9-AE71-184EE5012880] "
        "FROM Table1 WHERE id = 'row2'",
      );
      expect(shown.single.single.split('\n'), [
        endsWith(' row2-memo'),
        endsWith(' row2-next'),
      ]);
      await writer.close();

      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      expect(
        await rowsOf(
          reader,
          'SELECT id, [memo-data], [append-memo-data], [multi-value-data] '
          'FROM Table1 ORDER BY id',
        ),
        [
          ['row1', '', '', ''],
          ['row2', 'plain', 'row2-next', 'value1, value4'],
          ['row4', 'row4-memo', 'row4-memo', ''],
          ['row5', '', 'first', ''],
        ],
      );
      expect(valuesIn(multiValue, 2), [(2, 'value1'), (2, 'value4')]);
      expect(
        [for (final (n, v) in valuesIn(history, 1)) '$n $v'],
        // The file's counter of complex numbers was at 8.
        ['2 row2-memo', '4 row4-memo', '2 row2-next', '9 first'],
      );
    });

    test('multiple values change with their cell', () async {
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        "UPDATE Table1 SET [multi-value-data] = 'value4, value9' "
        "WHERE id = 'row2'",
      );
      await queryAll(
        writer,
        "INSERT INTO Table1 (id, [multi-value-data]) VALUES ('row6', 'x, y')",
      );
      await writer.close();

      final reader = await AccessConnection.open(path, readOnly: true);
      addTearDown(reader.close);
      expect(
        await rowsOf(
          reader,
          'SELECT id, [multi-value-data] FROM Table1 ORDER BY id',
        ),
        [
          ['row1', ''],
          ['row2', 'value4, value9'],
          ['row3', 'value1, value2, value3, value4'],
          ['row4', ''],
          ['row6', 'x, y'],
        ],
      );
    });

    test("a row's attachments are read with their files", () async {
      Future<Map<String, String>> filesOf(
        DatabaseConnection connection,
        String id,
      ) async {
        final rows = await queryAll(
          connection,
          "SELECT acc_attachments('Table1', rowid, 'attach-data') "
          "FROM Table1 WHERE id = '$id'",
        );
        return {
          for (final file in jsonDecode(rows.format(0, 0)) as List<Object?>)
            if (file case {
              'name': final String name,
              'data': final String data,
            })
              name: ascii.decode(base64.decode(data)),
        };
      }

      final reader = await AccessConnection.open(path, readOnly: true);
      expect(await filesOf(reader, 'row2'), {
        'test_data.txt': 'this is some test data for attachment.',
        'test_data2.txt': 'this is some more test data for attachment.',
      });
      expect(await filesOf(reader, 'row1'), isEmpty);
      await reader.close();

      final attached = File('${dir.path}/new.txt')..writeAsStringSync('new');
      final writer = await AccessConnection.open(path, readOnly: false);
      addTearDown(writer.close);
      await queryAll(
        writer,
        "INSERT INTO Table1 (id, [attach-data]) VALUES ('row7', '${attached.path}')",
      );
      expect(await filesOf(writer, 'row7'), {'new.txt': 'new'});
    });

    test('an attachment goes with its name, a file comes with its path', () async {
      final attached = File('${dir.path}/notes.txt')
        ..writeAsStringSync('attached here');
      final writer = await AccessConnection.open(path, readOnly: false);
      await queryAll(
        writer,
        "UPDATE Table1 SET [attach-data] = 'test_data2.txt, ${attached.path}' "
        "WHERE id = 'row2'",
      );
      expect(
        await rowsOf(
          writer,
          "SELECT [attach-data] FROM Table1 WHERE id = 'row2'",
        ),
        [
          ['test_data2.txt, notes.txt'],
        ],
      );
      await expectLater(
        queryAll(
          writer,
          "UPDATE Table1 SET [attach-data] = 'missing.txt' WHERE id = 'row4'",
        ),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('not a file'),
          ),
        ),
      );
      await writer.close();

      final db = JetDatabase.open(path);
      addTearDown(db.close);
      final table = db.table('f_3B07F994AD0A4B56A3A1E13B3A1D3B70_attach-data')!;
      int at(String name) => table.columns.indexWhere((c) => c.name == name);
      final files = {
        for (final row in table.rows(db.file))
          if (row[0] == 2)
            row[at('FileName')]: ascii.decode(
              jetAttachmentFile(row[at('FileData')]! as Uint8List),
            ),
      };
      expect(files, {
        'test_data2.txt': 'this is some more test data for attachment.',
        'notes.txt': 'attached here',
      });
    });
  });

  test('a file that is not an Access database does not open', () async {
    await expectLater(
      AccessConnection.open('$_data/README.md', readOnly: true),
      throwsA(isA<SqlException>()),
    );
  });
}
