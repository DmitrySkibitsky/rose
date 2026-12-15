import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_connection.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';

const _data = 'test/drivers/access/data';

void main() {
  late AccessConnection connection;

  setUp(() async {
    connection = await AccessConnection.open('$_data/common1V2010.accdb');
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

  group('saved queries', () {
    late AccessConnection queries;

    setUp(() async {
      queries = await AccessConnection.open('$_data/queryV2010.accdb');
    });

    tearDown(() => queries.close());

    test('are listed as views, those that select', () async {
      expect(await queries.listObjects(), [
        const SchemaObject('Table1', .table),
        const SchemaObject('Table2', .table),
        const SchemaObject('Table3', .table),
        const SchemaObject('CrosstabQuery', .view),
        const SchemaObject('SelectQuery', .view),
        const SchemaObject('UnionQuery', .view),
      ]);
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
            'Query CrosstabQuery: Crosstab queries are not supported',
          ),
        ),
      );
    });
  });

  test('a file that is not an Access database does not open', () async {
    await expectLater(
      AccessConnection.open('$_data/README.md'),
      throwsA(isA<SqlException>()),
    );
  });
}
