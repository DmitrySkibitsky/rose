import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/table_data.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/drivers/database_connection.dart';
import 'package:wingbase/state/query_tab.dart';
import 'package:wingbase/state/connection_providers.dart';
import 'package:wingbase/state/profiles.dart';
import 'package:wingbase/state/settings.dart';
import 'package:wingbase/storage/app_database.dart';

import '../features/query/fake_connection.dart';

void main() {
  late FakeConnection fake;
  late AppDatabase db;
  late ProviderContainer container;
  final profile = ConnectionProfile.sqliteFile('/data/fake.sqlite');

  QueryTabNotifier notifier() => container.read(queryTabProvider('t').notifier);
  QueryTabState read() => container.read(queryTabProvider('t'));
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    fake = FakeConnection();
    db = AppDatabase.inMemory();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password}) async => fake,
        ),
      ],
    );
    // Keep the tab alive the way an open tab's widget does.
    container.listen(queryTabProvider('t'), (_, _) {});
    await notifier().open(profile);
  });

  tearDown(() {
    container.dispose();
    db.close();
  });

  test(
    'finished and failed queries are recorded, a table tab\'s too',
    () async {
      unawaited(notifier().run('SELECT 1'));
      fake.emit(const QueryColumns(['?column?']));
      fake.finish(rows: 1);
      await settle();
      unawaited(notifier().run('SELEC 2'));
      fake.fail(const SqlError('syntax error'));
      await settle();
      unawaited(notifier().showTable('people'));
      await settle();
      fake.finish(rows: 3);
      await settle();

      final history = db.history(profile.id, tabId: 't');
      expect(history.map((e) => (e.sql, e.rows, e.error)), [
        ('SELECT * FROM "people"\nLIMIT 1001', 0, null),
        ('SELEC 2', null, 'syntax error'),
        ('SELECT 1', 1, null),
      ]);
      expect(container.read(historyRevisionProvider), 3);
    },
  );

  test('a failed open keeps the error and no connection', () async {
    final failing = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password}) async => throw const SqlError('unable to open'),
        ),
      ],
    );
    addTearDown(failing.dispose);
    await failing.read(queryTabProvider('x').notifier).open(profile);
    final state = failing.read(queryTabProvider('x'));
    expect(state.connected, isFalse);
    expect(state.openError, 'unable to open');
  });

  test('closing the tab closes its connection', () async {
    container.invalidate(queryTabProvider('t'));
    await settle();
    expect(fake.closed, isTrue);
  });

  test('rows of a query fill a growing table', () async {
    notifier().run('SELECT * FROM people');
    expect(read().status, QueryStatus.running);
    expect(fake.lastSql, 'SELECT * FROM people');

    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
      ..emit(QueryRows(people([(3, 'Cy')])));
    await settle();
    expect(read().table!.rowCount, 3);
    expect(read().rowsFetched, 3);
    expect(read().table!.format(2, 1), 'Cy');

    fake.finish(rows: 3);
    await settle();
    expect(read().status, QueryStatus.finished);
    expect((read().table! as GrowingTableData).isComplete, isTrue);
  });

  test('an empty result keeps its columns', () async {
    notifier().run('SELECT id, name FROM people WHERE 0');
    fake.emit(const QueryColumns(['id', 'name']));
    fake.finish();
    await settle();
    expect(read().table!.rowCount, 0);
    expect(read().table!.columns.map((c) => c.name), ['id', 'name']);
  });

  test('a statement without rows reports affected rows only', () async {
    notifier().run('DELETE FROM people');
    fake.finish(affected: 7);
    await settle();
    expect(read().table, isNull);
    expect(read().finished!.affectedRows, 7);
  });

  test('a later result set replaces an earlier one', () async {
    notifier().run('SELECT 1; SELECT 2');
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann')])));
    await settle();
    final first = read().table;
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(9, 'Zed')])));
    await settle();
    expect(read().table, isNot(same(first)));
    expect(read().table!.format(0, 1), 'Zed');
  });

  test('errors are placed in the editor text', () async {
    notifier().run('SELEC 1', offsetInEditor: 20);
    fake.fail(
      const SqlError(
        'syntax error',
        offset: 0,
        statementStart: 0,
        statementEnd: 7,
      ),
    );
    await settle();
    expect(read().status, QueryStatus.failed);
    expect(read().error!.offset, 20);
    expect(read().error!.statementEnd, 27);
  });

  test('a console run keeps each statement\'s outcome in the editor', () async {
    const script = 'SELECT 1;\nSELEC 2;';
    unawaited(notifier().run(script, offsetInEditor: 10));
    fake.emit(
      const QueryStatementFinished(
        start: 0,
        end: 9,
        elapsed: Duration(milliseconds: 37),
      ),
    );
    fake.fail(
      const SqlError('syntax error', statementStart: 10, statementEnd: 18),
    );
    await settle();
    expect(
      read().statementRuns.map((r) => (r.start, r.sql, r.outcome, r.elapsed)),
      [
        (
          10,
          'SELECT 1;',
          StatementOutcome.succeeded,
          const Duration(milliseconds: 37),
        ),
        (20, 'SELEC 2;', StatementOutcome.failed, null),
      ],
    );

    // Running the second statement alone replaces only its outcome.
    unawaited(notifier().run('SELECT 2;', offsetInEditor: 20));
    await settle();
    expect(read().statementRuns.map((r) => r.sql), ['SELECT 1;']);
    fake.emit(
      const QueryStatementFinished(start: 0, end: 9, elapsed: Duration.zero),
    );
    fake.finish();
    await settle();
    expect(read().statementRuns.map((r) => (r.start, r.sql)), [
      (10, 'SELECT 1;'),
      (20, 'SELECT 2;'),
    ]);
  });

  test('statements run for a table tab\'s edits are in its history', () async {
    fake.changesOneRow = (_) => true;
    await notifier().execute(['BEGIN', "UPDATE t SET a = 'x'", 'COMMIT']);
    expect(db.history(profile.id, tabId: 't').map((e) => (e.sql, e.rows)), [
      ('COMMIT', 1),
      ("UPDATE t SET a = 'x'", 1),
      ('BEGIN', 1),
    ]);
  });

  test('a result paused for more rows is in the history already', () async {
    unawaited(notifier().run('SELECT * FROM big'));
    fake
      ..emit(const QueryColumns(['n']))
      ..emit(const QueryPaused(0));
    await settle();
    expect(db.history(profile.id, tabId: 't').map((e) => (e.sql, e.rows)), [
      ('SELECT * FROM big', 0),
    ]);
    fake.finish(rows: 5);
    await settle();
    expect(db.history(profile.id), hasLength(1));
  });

  test('a requery reads the result again without a history entry', () async {
    unawaited(notifier().run('SELECT * FROM t', readQuery: 'SELECT * FROM t'));
    fake.finish();
    await settle();
    expect((read().resultQuery, read().resultRun), ('SELECT * FROM t', 1));

    unawaited(notifier().requery('SELECT * FROM (SELECT * FROM t) q WHERE x'));
    await settle();
    expect(fake.lastFetchLimit, read().pageSize);
    fake.fail(const SqlError('no column x', offset: 40));
    await settle();
    expect(read().error?.offset, isNull, reason: 'not a place in the editor');
    expect((read().resultQuery, read().resultRun), ('SELECT * FROM t', 1));
    expect(db.history(profile.id).map((e) => e.sql), ['SELECT * FROM t']);
  });

  test('a table tab keeps no statement outcomes', () async {
    unawaited(notifier().showTable('people'));
    await settle();
    fake.emit(
      const QueryStatementFinished(start: 0, end: 5, elapsed: Duration.zero),
    );
    fake.finish();
    await settle();
    expect(read().statementRuns, isEmpty);
  });

  test('a paused query fetches another page or everything', () async {
    notifier().run('SELECT * FROM big');
    fake.emit(const QueryPaused(100000));
    await settle();
    expect(read().status, QueryStatus.paused);

    notifier().fetchMore();
    expect(read().status, QueryStatus.running);
    fake.emit(const QueryPaused(200000));
    await settle();
    notifier().fetchMore(all: true);
    expect(fake.fetches, [AppSettings.defaultPageSize, null]);
  });

  test(
    'a table page hides the row read past it and knows a page follows',
    () async {
      notifier().setPageSize(2);
      await notifier().showTable('people', offset: 4);
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 3 OFFSET 4');
      expect(read().page, (offset: 4, size: 2));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(5, 'e'), (6, 'f'), (7, 'g')])))
        ..finish(rows: 3);
      await settle();
      expect(read().table!.rowCount, 2);
      expect(read().hasNextPage, isTrue);

      await notifier().showTable('people', offset: 6);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(7, 'g')])))
        ..finish(rows: 1);
      await settle();
      expect((read().table!.rowCount, read().hasNextPage), (1, false));

      await notifier().run('SELECT 1');
      expect(read().page, isNull, reason: 'a console query is not paged');
    },
  );

  test('the shown page stays until the next one has arrived', () async {
    notifier().setPageSize(2);
    await notifier().showTable('people');
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'a'), (2, 'b'), (3, 'c')])))
      ..finish(rows: 3);
    await settle();
    final first = read().table;

    await notifier().showTable('people', offset: 2);
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(3, 'c')])));
    await settle();
    expect(read().isRunning, isTrue);
    expect((read().table, read().page), (first, (offset: 0, size: 2)));
    expect(read().hasNextPage, isTrue);

    fake
      ..emit(QueryRows(people([(4, 'd')])))
      ..finish(rows: 2);
    await settle();
    expect(read().page, (offset: 2, size: 2));
    expect((read().table!.rowCount, read().hasNextPage), (2, false));
  });

  test('a failed page replaces the shown one with its error', () async {
    await notifier().showTable('people');
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'a')])))
      ..finish(rows: 1);
    await settle();

    await notifier().showTable('people', offset: 1000);
    fake.fail(const SqlError('no such table'));
    await settle();
    expect(read().error?.message, 'no such table');
    expect(read().page?.offset, 1000);
  });

  test('a tab follows the page size setting until it picks its own', () async {
    final settings = container.read(settingsProvider.notifier);
    void setting(int? rows) => settings.update(
      container.read(settingsProvider).copyWith(pageSize: () => rows),
    );

    notifier().run('SELECT 1');
    expect(fake.lastFetchLimit, 1000);
    fake.finish();
    await settle();

    setting(500);
    expect(read().pageSize, 500);
    notifier().setPageSize(10000);
    setting(100);
    expect(read().pageSize, 10000);
    expect(
      container.read(queryTabProvider('other')).pageSize,
      100,
      reason: 'another tab still follows the setting',
    );
  });

  test('cancel reaches the connection only while a query runs', () async {
    notifier().cancel();
    expect(fake.cancels, 0);
    notifier().run('SELECT 1');
    notifier().cancel();
    expect(fake.cancels, 1);
    fake.finish(cancelled: true);
    await settle();
    expect(read().status, QueryStatus.cancelled);
  });

  test('a new run closes a result paused at the fetch limit', () async {
    unawaited(notifier().run('SELECT * FROM big'));
    fake.emit(const QueryPaused(100000));
    await settle();

    final second = notifier().run('SELECT 2');
    expect(fake.cancels, 1);
    expect(fake.lastSql, 'SELECT * FROM big');
    fake.finish(cancelled: true);
    await second;
    expect(fake.lastSql, 'SELECT 2');
    expect(read().status, QueryStatus.running);
  });

  test('a second run waits for the first to end', () async {
    notifier().run('SELECT 1');
    notifier().run('SELECT 2');
    expect(fake.lastSql, 'SELECT 1');
  });

  test('an applied filter is kept for the next session', () {
    db.saveSessionTabs(const [
      SessionTab(id: 't', kind: SessionTabKind.table, table: 'people'),
    ]);
    notifier().setFilter((where: 'id > 1', orderBy: 'name'));
    final next = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(next.dispose);
    expect(next.read(queryTabProvider('t')).filter, (
      where: 'id > 1',
      orderBy: 'name',
    ));
  });
}
