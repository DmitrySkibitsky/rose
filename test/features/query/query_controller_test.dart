import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/table_data.dart';
import 'package:wingbase/drivers/database_connection.dart';
import 'package:wingbase/features/query/query_controller.dart';

import 'fake_connection.dart';

void main() {
  late FakeConnection fake;
  late QueryController query;

  setUp(() async {
    fake = FakeConnection();
    query = QueryController(openConnection: (_) async => fake);
    await query.open('fake.sqlite');
  });

  tearDown(() => query.dispose());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a failed open keeps the error and no connection', () async {
    final failing = QueryController(
      openConnection: (_) async => throw const SqlError('unable to open'),
    );
    await failing.open('nope.sqlite');
    expect(failing.connection, isNull);
    expect(failing.openError, 'unable to open');
  });

  test('rows of a query fill a growing table', () async {
    query.run('SELECT * FROM people');
    expect(query.status, QueryStatus.running);
    expect(fake.lastSql, 'SELECT * FROM people');

    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
      ..emit(QueryRows(people([(3, 'Cy')])));
    await settle();
    expect(query.table!.rowCount, 3);
    expect(query.rowsFetched, 3);
    expect(query.table!.format(2, 1), 'Cy');

    fake.finish(rows: 3);
    await settle();
    expect(query.status, QueryStatus.finished);
    expect((query.table! as GrowingTableData).isComplete, isTrue);
  });

  test('an empty result keeps its columns', () async {
    query.run('SELECT id, name FROM people WHERE 0');
    fake.emit(const QueryColumns(['id', 'name']));
    fake.finish();
    await settle();
    expect(query.table!.rowCount, 0);
    expect(query.table!.columns.map((c) => c.name), ['id', 'name']);
  });

  test('a statement without rows reports affected rows only', () async {
    query.run('DELETE FROM people');
    fake.finish(affected: 7);
    await settle();
    expect(query.table, isNull);
    expect(query.finished!.affectedRows, 7);
  });

  test('a later result set replaces an earlier one', () async {
    query.run('SELECT 1; SELECT 2');
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann')])));
    await settle();
    final first = query.table;
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(9, 'Zed')])));
    await settle();
    expect(query.table, isNot(same(first)));
    expect(query.table!.format(0, 1), 'Zed');
  });

  test('errors are placed in the editor text', () async {
    query.run('SELEC 1', offsetInEditor: 20);
    fake.fail(
      const SqlError(
        'syntax error',
        offset: 0,
        statementStart: 0,
        statementEnd: 7,
      ),
    );
    await settle();
    expect(query.status, QueryStatus.failed);
    expect(query.error!.offset, 20);
    expect(query.error!.statementEnd, 27);
  });

  test('a paused query fetches another page or everything', () async {
    query.run('SELECT * FROM big');
    fake.emit(const QueryPaused(100000));
    await settle();
    expect(query.status, QueryStatus.paused);

    query.fetchMore();
    expect(query.status, QueryStatus.running);
    fake.emit(const QueryPaused(200000));
    await settle();
    query.fetchMore(all: true);
    expect(fake.fetches, [defaultFetchLimit, null]);
  });

  test('cancel reaches the connection only while a query runs', () async {
    query.cancel();
    expect(fake.cancels, 0);
    query.run('SELECT 1');
    query.cancel();
    expect(fake.cancels, 1);
    fake.finish(cancelled: true);
    await settle();
    expect(query.status, QueryStatus.cancelled);
  });

  test('a new run closes a result paused at the fetch limit', () async {
    unawaited(query.run('SELECT * FROM big'));
    fake.emit(const QueryPaused(100000));
    await settle();

    final second = query.run('SELECT 2');
    expect(fake.cancels, 1);
    expect(fake.lastSql, 'SELECT * FROM big');
    fake.finish(cancelled: true);
    await second;
    expect(fake.lastSql, 'SELECT 2');
    expect(query.status, QueryStatus.running);
  });

  test('a second run waits for the first to end', () async {
    query.run('SELECT 1');
    query.run('SELECT 2');
    expect(fake.lastSql, 'SELECT 1');
  });
}
