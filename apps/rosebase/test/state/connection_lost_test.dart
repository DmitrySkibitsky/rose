import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/structure_editor.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/fake_connection.dart';
import '../support/losing_connection.dart';
import '../support/providers.dart';

/// What a lost connection does to a tab, to pending row changes and to a
/// structure change (`docs/architecture/005-editing.md#broken-connections`).
void main() {
  group('rows', () {
    late Directory dir;
    late String path;
    late AppDatabase appDb;
    late ProviderContainer container;
    late OpenedConnections connections;
    late ConnectionProfile profile;

    /// Every connection opened: the tab's and the tree's.
    final wrapped = <LosingConnection>[];
    late TableEditorKey key;

    /// The statements matching [sql] lose their connection, before they
    /// run, or once they ran when [after].
    void loseAt(bool Function(String sql) sql, {bool after = false}) {
      for (final c in wrapped) {
        c
          ..loseAt = sql
          ..after = after;
      }
    }

    /// The network drops: every open connection is lost.
    Future<void> loseAll() => Future.wait([for (final c in wrapped) c.lose()]);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rosebase_lost');
      path = '${dir.path}/lost.sqlite';
      sqlite3.open(path)
        ..execute('''
          CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT NOT NULL);
          INSERT INTO people VALUES (1, 'Ann'), (2, 'Bo');
        ''')
        ..close();
      appDb = AppDatabase.inMemory();
      final secrets = MemorySecretStore();
      wrapped.clear();
      connections = OpenedConnections(
        secrets,
        wrap: (inner) {
          final connection = LosingConnection(inner);
          wrapped.add(connection);
          return connection;
        },
      );
      container = ProviderContainer(
        overrides: [
          ...appOverrides(appDb),
          secretStoreProvider.overrideWithValue(secrets),
          connections.override,
        ],
      );
      profile = container.read(profilesProvider.notifier).addSqliteFile(path);
      key = (tabId: 't', profileId: profile.id, schema: null, table: 'people');
    });

    tearDown(() async {
      await connections.closeAll();
      container.dispose();
      appDb.close();
      dir.deleteSync(recursive: true);
    });

    QueryTabState tab() => container.read(queryTabProvider('t'));
    TableEditorState editing() => container.read(tableEditorProvider(key));
    TableEditorNotifier editor() =>
        container.read(tableEditorProvider(key).notifier);

    Future<void> settled(bool Function() done) => until(container, [
      queryTabProvider('t'),
      tableEditorProvider(key),
    ], done);

    Future<void> shown() => settled(
      () =>
          tab().status == .finished &&
          editing().table != null &&
          editing().blocked == null &&
          !editing().busy,
    );

    Future<void> openPeople() async {
      container
        ..listen(queryTabProvider('t'), (_, _) {})
        ..listen(tableEditorProvider(key), (_, _) {});
      final query = container.read(queryTabProvider('t').notifier);
      await query.open(profile);
      await query.showTable('people');
      await shown();
    }

    List<String> names() {
      final db = sqlite3.open(path);
      try {
        return [
          for (final r in db.select('SELECT name FROM people ORDER BY id'))
            r['name'] as String,
        ];
      } finally {
        db.close();
      }
    }

    test('a tab that lost its connection says so, and its next query '
        'connects again', () async {
      await openPeople();
      await loseAll();
      await settled(() => tab().lost != null);
      expect(tab().connected, isFalse);
      expect(tab().lost!.message, LosingConnection.error.message);

      final before = wrapped.length;
      await container.read(queryTabProvider('t').notifier).run('SELECT 1');
      await settled(() => tab().status == .finished);
      expect(wrapped.length, greaterThan(before));
      expect(tab().connected, isTrue);
      expect(tab().lost, isNull);
      expect(tab().error, isNull);
    });

    test(
      'lost before COMMIT, nothing is written and the changes stay',
      () async {
        await openPeople();
        editor().setValue(0, 1, 'Anna');
        loseAt((sql) => sql.startsWith('UPDATE'));

        expect(await editor().submit(), isFalse);
        expect(editing().error, isA<NothingWritten>());
        expect(editing().hasChanges, isTrue);
        expect(names(), ['Ann', 'Bo']);

        // Submitting again connects again and writes them.
        expect(await editor().submit(), isTrue);
        await shown();
        expect(names(), ['Anna', 'Bo']);
        expect(editing().hasChanges, isFalse);
      },
    );

    test('lost during COMMIT, the changes may be written', () async {
      await openPeople();
      editor().setValue(0, 1, 'Anna');
      loseAt((sql) => sql == 'COMMIT', after: true);

      expect(await editor().submit(), isFalse);
      expect(editing().error, isA<CommitUnknown>());
      expect(editing().hasChanges, isTrue);
      expect(names(), ['Anna', 'Bo'], reason: 'the commit went through');
    });

    test('a manual transaction lost between submits is rolled back, and '
        'the editor says so', () async {
      await openPeople();
      editor()
        ..setMode(.manual)
        ..setValue(0, 1, 'Anna');
      expect(await editor().submit(), isTrue);
      await shown();
      expect(editing().inTransaction, isTrue);

      await loseAll();
      await settled(() => editing().error != null);
      expect(editing().error, isA<TransactionLost>());
      expect(editing().inTransaction, isFalse);
      expect(names(), ['Ann', 'Bo']);
    });

    test('a manual transaction lost during a submit takes the earlier '
        'submits with it', () async {
      await openPeople();
      editor()
        ..setMode(.manual)
        ..setValue(0, 1, 'Anna');
      expect(await editor().submit(), isTrue);
      await shown();
      editor().setValue(1, 1, 'Bob');
      loseAt((sql) => sql.startsWith('UPDATE'));

      expect(await editor().submit(), isFalse);
      expect(editing().error, isA<TransactionLost>());
      expect(editing().inTransaction, isFalse);
      expect(editing().hasChanges, isTrue);
      expect(names(), ['Ann', 'Bo']);
    });

    test('a rollback lost with its connection is a rollback', () async {
      await openPeople();
      editor()
        ..setMode(.manual)
        ..setValue(0, 1, 'Anna');
      expect(await editor().submit(), isTrue);
      await shown();
      loseAt((sql) => sql == 'ROLLBACK');

      await editor().finishTransaction(commit: false);
      await shown();
      expect(editing().error, isNull);
      expect(editing().inTransaction, isFalse);
      expect(names(), ['Ann', 'Bo']);
      expect(editing().table!.valueAt(0, 1), 'Ann');
    });

    test('a commit lost with its connection may have been written', () async {
      await openPeople();
      editor()
        ..setMode(.manual)
        ..setValue(0, 1, 'Anna');
      expect(await editor().submit(), isTrue);
      await shown();
      loseAt((sql) => sql == 'COMMIT');

      await editor().finishTransaction(commit: true);
      expect(editing().error, isA<CommitUnknown>());
      expect(editing().inTransaction, isFalse);
    });
  });

  group('structure', () {
    late AppDatabase db;
    late ProviderContainer container;
    late FakeConnection connection;

    const orders = TableStructure(
      name: 'orders',
      columns: [
        ColumnDef(name: 'id', type: 'INT', notNull: true),
        ColumnDef(name: 'total', type: 'DECIMAL'),
      ],
      keys: [
        KeyDef(name: '', primary: true, columns: ['id']),
      ],
    );

    ProviderContainer start(ConnectionProfile profile) {
      db = AppDatabase.inMemory()..saveProfile(profile);
      connection = FakeConnection()
        ..structures = {'orders': orders}
        ..changesOneRow = (_) => true;
      return container = ProviderContainer(
        overrides: [
          ...appOverrides(db),
          connectionOpenerProvider.overrideWithValue(
            (_, {password, sshSecret}) async => connection,
          ),
        ],
      );
    }

    tearDown(() {
      container.dispose();
      db.close();
    });

    Future<(String, StructureEditorNotifier)> open(
      ConnectionProfile profile,
    ) async {
      final tab = container
          .read(workspaceProvider.notifier)
          .openStructure(profile, 'orders');
      container.listen(structureEditorProvider(tab.id), (_, _) {});
      await pumpEventQueue();
      final editor = container.read(structureEditorProvider(tab.id).notifier);
      // Three statements where each commits: two columns added, one
      // renamed.
      editor
        ..select((kind: .column, index: 1))
        ..add(.column)
        ..add(.column);
      final edited = container.read(structureEditorProvider(tab.id)).edited!;
      editor.updateItem((
        kind: .column,
        index: 1,
      ), edited.columns[1].renamed('amount'));
      return (tab.id, editor);
    }

    StructureEditorState stateOf(String id) =>
        container.read(structureEditorProvider(id));

    const sqlite = ConnectionProfile(
      id: ProfileId('sqlite:/data/shop.sqlite'),
      name: 'shop',
      driver: .sqlite,
      path: '/data/shop.sqlite',
    );
    const mariadb = ConnectionProfile(
      id: ProfileId('mariadb:1'),
      name: 'shop',
      driver: .mariadb,
      host: 'db',
      port: 3306,
      database: 'shop',
      user: 'me',
    );

    test('in a transaction, lost before COMMIT changes nothing', () async {
      start(sqlite);
      final (id, editor) = await open(sqlite);
      final statements = stateOf(id).statements;
      connection.losesAt = (sql) => sql != 'BEGIN' && sql != 'COMMIT';

      await editor.apply();
      final error = stateOf(id).applyError! as StructureConnectionLost;
      expect(error.unchanged, isTrue);
      expect(error.notRun, statements);
      // The changes stay to execute again.
      expect(stateOf(id).statements, statements);
    });

    test(
      'in a transaction, lost during COMMIT reads the table again',
      () async {
        start(sqlite);
        final (id, editor) = await open(sqlite);
        connection.losesAt = (sql) => sql == 'COMMIT';

        await editor.apply();
        await pumpEventQueue();
        final error = stateOf(id).applyError! as StructureConnectionLost;
        expect(error.applied, isEmpty);
        expect(error.uncertain, 'COMMIT');
        expect(error.notRun, isEmpty);
        expect(stateOf(id).hasChanges, isFalse, reason: 'read again');
      },
    );

    test('where each statement commits, the loss tells what ran', () async {
      start(mariadb);
      final (id, editor) = await open(mariadb);
      final statements = stateOf(id).statements;
      expect(statements, hasLength(3));
      connection.losesAt = (sql) => sql.startsWith(statements[1]);

      await editor.apply();
      await pumpEventQueue();
      final error = stateOf(id).applyError! as StructureConnectionLost;
      expect(error.applied, [statements[0]]);
      expect(error.uncertain, statements[1]);
      expect(error.notRun, [statements[2]]);
      expect(stateOf(id).hasChanges, isFalse, reason: 'read again');
    });

    test('where each statement commits, a failure after some ran reads the '
        'table again', () async {
      start(mariadb);
      final (id, editor) = await open(mariadb);
      final statements = stateOf(id).statements;
      connection.failsAt = (sql) => sql.startsWith(statements[2]);

      await editor.apply();
      await pumpEventQueue();
      final error = stateOf(id).applyError! as StructureStatementFailed;
      expect(error.applied, statements.sublist(0, 2));
      expect(stateOf(id).hasChanges, isFalse, reason: 'read again');
      expect(
        connection.executed.where((s) => s.startsWith('ALTER')),
        hasLength(3),
        reason: 'one statement at a time',
      );
    });

    test('a failure before anything ran keeps the changes', () async {
      start(mariadb);
      final (id, editor) = await open(mariadb);
      final statements = stateOf(id).statements;
      connection.failsAt = (sql) => sql.startsWith(statements[0]);

      await editor.apply();
      final error = stateOf(id).applyError! as StructureStatementFailed;
      expect(error.applied, isEmpty);
      expect(stateOf(id).statements, statements);
    });
  });
}
