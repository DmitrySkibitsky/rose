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

  test('a file that is not an Access database does not open', () async {
    await expectLater(
      AccessConnection.open('$_data/README.md'),
      throwsA(isA<SqlException>()),
    );
  });
}
