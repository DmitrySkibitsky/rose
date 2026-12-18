import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/sql_dialect.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

import '../support/fake_connection.dart';

void main() {
  late FakeConnection fake;
  late AppDatabase db;
  late ProviderContainer container;
  final profile = ConnectionProfile.file('/data/fake.sqlite');

  QueryTabNotifier notifier() => container.read(queryTabProvider('t').notifier);
  QueryTabState read() => container.read(queryTabProvider('t'));
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    fake = FakeConnection();
    db = AppDatabase.inMemory();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password, sshSecret}) async => fake,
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
      fake.fail(const SqlException('syntax error'));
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
        ...appOverrides(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password, sshSecret}) async =>
              throw const SqlException('unable to open'),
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
    unawaited(notifier().run('SELECT * FROM people'));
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
    unawaited(notifier().run('SELECT id, name FROM people WHERE 0'));
    fake.emit(const QueryColumns(['id', 'name']));
    fake.finish();
    await settle();
    expect(read().table!.rowCount, 0);
    expect(read().table!.columns.map((c) => c.name), ['id', 'name']);
  });

  test('a statement without rows reports affected rows only', () async {
    unawaited(notifier().run('DELETE FROM people'));
    fake.finish(affected: 7);
    await settle();
    expect(read().table, isNull);
    expect(read().finished!.affectedRows, 7);
  });

  test('a later result set replaces an earlier one', () async {
    unawaited(notifier().run('SELECT 1; SELECT 2'));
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
    unawaited(notifier().run('SELEC 1', offsetInEditor: 20));
    fake.fail(
      const SqlException(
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
      const SqlException('syntax error', statementStart: 10, statementEnd: 18),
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
    fake.fail(const SqlException('no column x', offset: 40));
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
    unawaited(notifier().run('SELECT * FROM big'));
    fake.emit(const QueryPaused(100000));
    await settle();
    expect(read().status, QueryStatus.paused);

    notifier().fetchMore();
    expect(read().status, QueryStatus.running);
    fake.emit(const QueryPaused(200000));
    await settle();
    notifier().fetchMore(all: true);
    expect(fake.fetches, [DbSettings.defaultPageSize, null]);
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
    fake.fail(const SqlException('no such table'));
    await settle();
    expect(read().error?.message, 'no such table');
    expect(read().page?.offset, 1000);
  });

  test('a tab follows the page size setting until it picks its own', () async {
    final settings = container.read(dbSettingsProvider.notifier);
    void setting(int? rows) => settings.update(
      container.read(dbSettingsProvider).copyWith(pageSize: () => rows),
    );

    unawaited(notifier().run('SELECT 1'));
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
    unawaited(notifier().run('SELECT 1'));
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
    unawaited(notifier().run('SELECT 1'));
    unawaited(notifier().run('SELECT 2'));
    expect(fake.lastSql, 'SELECT 1');
  });

  test('an applied filter is kept for the next session', () {
    db.saveSessionTabs(const [
      SessionTab(id: 't', kind: .table, table: 'people'),
    ]);
    notifier().setFilter((where: 'id > 1', orderBy: 'name'));
    final next = ProviderContainer(overrides: [...appOverrides(db)]);
    addTearDown(next.dispose);
    expect(next.read(queryTabProvider('t')).filter, (
      where: 'id > 1',
      orderBy: 'name',
    ));
  });

  group('the schema of a console', () {
    const server = ConnectionProfile(
      id: ProfileId('mariadb:1'),
      name: 'server',
      driver: .mariadb,
      host: 'localhost',
      user: 'me',
      database: 'shop',
    );

    /// Runs [sql], one statement; the change of schema before it, if any,
    /// ends by itself.
    Future<void> run(String sql) async {
      unawaited(notifier().run(sql));
      await settle();
      expect(fake.executed.last, sql);
      fake
        ..emit(
          QueryStatementFinished(
            start: 0,
            end: sql.length,
            elapsed: Duration.zero,
          ),
        )
        ..finish();
      await settle();
    }

    List<String> ran() {
      final sql = [...fake.executed];
      fake.executed.clear();
      return sql;
    }

    setUp(() async {
      fake
        ..dialect = const MariaDbDialect()
        ..changesOneRow = (sql) => sql.startsWith('USE `');
      await notifier().open(server);
    });

    test('starts as the profile\'s, or the one it is opened with', () async {
      expect(read().schema, 'shop');
      await run('SELECT 1');
      expect(ran(), ['SELECT 1']);
      await notifier().open(server, schema: 'crm');
      expect(read().schema, 'crm');
      await run('SELECT 1');
      expect(ran(), ['USE `crm`', 'SELECT 1']);
    });

    test('is entered once, by the next run and not by a requery', () async {
      await run('SELECT 1');
      ran();
      notifier().setSchema('crm');
      unawaited(notifier().requery('SELECT 1'));
      await settle();
      fake.finish();
      await settle();
      expect(ran(), ['SELECT 1']);
      expect(read().resultSchema, 'shop');
      await run('SELECT 2');
      await run('SELECT 3');
      expect(ran(), ['USE `crm`', 'SELECT 2', 'SELECT 3']);
      expect(read().resultSchema, 'crm');
    });

    test('follows USE, which wins over the chosen one', () async {
      notifier().setSchema('gone');
      await run('use crm;');
      expect(read().schema, 'crm');
      await run('SELECT 1');
      expect(ran(), ['use crm;', 'SELECT 1']);
    });

    test('is recorded with the query: where it ran, or was to run', () async {
      await run('SELECT 1');
      await run('use crm;');
      await run('SELECT 1');
      fake.changesOneRow = null;
      notifier().setSchema('gone');
      unawaited(notifier().run('SELECT 1'));
      await settle();
      fake.fail(const SqlException('Unknown database'));
      await settle();
      expect(db.history(server.id).map((e) => (e.sql, e.schema)), [
        ('SELECT 1', 'gone'),
        ('SELECT 1', 'crm'),
        ('use crm;', 'crm'),
        ('SELECT 1', 'shop'),
      ]);
    });

    test('a table\'s queries are recorded with the table\'s', () async {
      await notifier().open(server, schema: 'crm');
      unawaited(notifier().showTable('leads', schema: 'crm'));
      await settle();
      fake.finish();
      await settle();
      expect(db.history(server.id).single.schema, 'crm');
      expect(fake.executed, hasLength(1), reason: 'no change of schema');
    });

    test('is entered again after a transaction ends', () async {
      notifier().setSchema('crm');
      await run('SELECT 1');
      await run('ROLLBACK');
      await run('SELECT 2');
      expect(ran(), [
        'USE `crm`',
        'SELECT 1',
        'ROLLBACK',
        'USE `crm`',
        'SELECT 2',
      ]);
    });

    test('that cannot be entered keeps the query from running', () async {
      fake.changesOneRow = null;
      notifier().setSchema('gone');
      unawaited(notifier().run('DROP TABLE orders'));
      await settle();
      fake.fail(const SqlException('Unknown database', offset: 4));
      await settle();
      expect(ran(), ['USE `gone`']);
      expect(read().status, QueryStatus.failed);
      expect(read().error!.offset, isNull);

      unawaited(notifier().run('DROP TABLE orders'));
      await settle();
      notifier().cancel();
      fake.finish(cancelled: true);
      await settle();
      expect(ran(), ['USE `gone`']);
      expect(read().status, QueryStatus.cancelled);
    });
  });

  group('a script run statement by statement', () {
    Future<void> rows(List<(int, String)> people_) async {
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people(people_)))
        ..finish(rows: people_.length);
      await settle();
    }

    test('leaves a result of each, shown in turn, and its messages', () async {
      await notifier().run(
        'SELECT 1;\nUPDATE t SET a = 1;\nSELECT 2;',
        eachStatement: true,
      );
      expect(fake.lastSql, 'SELECT 1;');
      await rows([(1, 'a')]);
      expect(fake.lastSql, 'UPDATE t SET a = 1;');
      fake.finish(affected: 3);
      await settle();
      expect(fake.lastSql, 'SELECT 2;');
      await rows([(2, 'b'), (3, 'c')]);

      final state = read();
      expect(state.scriptRunning, isFalse);
      expect(
        [for (final r in state.results) r.statement.sql],
        ['SELECT 1;', 'UPDATE t SET a = 1;', 'SELECT 2;'],
      );
      expect(state.shownResult, state.results.last.id);
      expect(state.table!.rowCount, 2);
      expect(
        [for (final m in state.messages) (m.rows, m.affected)],
        [(1, 0), (null, 3), (2, 0)],
      );

      await notifier().showResult(state.results.first.id);
      expect(read().table!.rowCount, 1);
      expect(read().resultQuery, 'SELECT 1;');
    });

    test('stops at a failure: the statements after it do not run', () async {
      await notifier().run(
        'SELECT 1;\nSELEC 2;\nSELECT 3;',
        eachStatement: true,
      );
      await rows([(1, 'a')]);
      fake.fail(
        const SqlException('syntax error', statementStart: 0, statementEnd: 8),
      );
      await settle();
      expect(fake.executed.last, 'SELEC 2;');
      expect(read().results.last.error?.message, 'syntax error');
      expect(read().shownResult, read().results.last.id);
      expect(read().messages.last.outcome, StatementOutcome.failed);
      expect(read().scriptRunning, isFalse);
    });

    test('a result paused at its page ends, keeping its rows, for the next '
        'statement', () async {
      notifier().setPageSize(1);
      await notifier().run('SELECT 1;\nSELECT 2;', eachStatement: true);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'a')])))
        ..emit(const QueryPaused(1));
      await settle();
      expect(fake.cancels, 1);
      fake.finish(cancelled: true);
      await settle();
      expect(fake.lastSql, 'SELECT 2;');
      await rows([(2, 'b')]);
      final first = read().results.first;
      expect((first.cut, first.table!.rowCount), (true, 1));
    });

    test('Stop ends the script', () async {
      await notifier().run('SELECT 1;\nSELECT 2;', eachStatement: true);
      notifier().cancel();
      fake.finish(cancelled: true);
      await settle();
      expect(fake.executed.where((s) => s.startsWith('SELECT')), ['SELECT 1;']);
      expect(read().isRunning, isFalse);
    });
  });
}
