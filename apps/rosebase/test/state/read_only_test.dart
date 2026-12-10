import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/edit_statements.dart';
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
import '../support/providers.dart';

/// What a read-only data source lets the user do
/// (`docs/architecture/005-editing.md#read-only-data-sources`).
void main() {
  group('a SQLite file', () {
    late Directory dir;
    late String path;
    late AppDatabase appDb;
    late ProviderContainer container;
    late OpenedConnections connections;
    late ConnectionProfile profile;
    late TableEditorKey key;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rosebase_ro');
      path = '${dir.path}/ro.sqlite';
      sqlite3.open(path)
        ..execute('''
          CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT NOT NULL);
          INSERT INTO people VALUES (1, 'Ann');
        ''')
        ..close();
      appDb = AppDatabase.inMemory();
      final secrets = MemorySecretStore();
      connections = OpenedConnections(secrets);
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
    QueryTabNotifier query() => container.read(queryTabProvider('t').notifier);
    TableEditorState editing() => container.read(tableEditorProvider(key));

    Future<void> settled(bool Function() done) => until(container, [
      queryTabProvider('t'),
      tableEditorProvider(key),
    ], done);

    Future<void> openPeople() async {
      container
        ..listen(queryTabProvider('t'), (_, _) {})
        ..listen(tableEditorProvider(key), (_, _) {});
      await query().open(profile);
      await query().showTable('people');
      await settled(
        () =>
            tab().status == .finished &&
            editing().table != null &&
            editing().blocked is! DefinitionLoading,
      );
    }

    void setReadOnly(bool readOnly) => container
        .read(profilesProvider.notifier)
        .setReadOnly(profile.id, readOnly: readOnly);

    Future<String?> run(String sql) async {
      await query().run(sql);
      await settled(() => !tab().isRunning && !tab().opening);
      return tab().error?.message;
    }

    test('rows of a read-only source cannot be edited, and say why', () async {
      setReadOnly(true);
      await openPeople();
      expect(editing().blocked, isA<ReadOnlySource>());
      expect(editing().canEdit, isFalse);
      expect(
        container.read(tableEditorProvider(key).notifier).importRows([
          {1: 'Bo'},
        ]),
        isNull,
      );
    });

    test('switching an open tab to read-only connects it again in that '
        'mode, and back', () async {
      await openPeople();
      expect(editing().blocked, isNull);
      container.read(tableEditorProvider(key).notifier).setValue(0, 1, 'Anna');

      setReadOnly(true);
      await settled(() => editing().blocked is ReadOnlySource);
      expect(tab().connected, isFalse, reason: 'the session was writable');
      expect(editing().hasChanges, isTrue, reason: 'pending, not written');
      expect(
        await run("INSERT INTO people VALUES (2, 'Bo')"),
        contains('readonly'),
      );

      setReadOnly(false);
      await settled(() => editing().blocked == null);
      expect(await run("INSERT INTO people VALUES (2, 'Bo')"), isNull);
    });
  });

  group('a structure', () {
    test('of a read-only source is not executed', () async {
      const profile = ConnectionProfile(
        id: ProfileId('sqlite:/data/shop.sqlite'),
        name: 'shop',
        driver: .sqlite,
        path: '/data/shop.sqlite',
        readOnly: true,
      );
      final db = AppDatabase.inMemory()..saveProfile(profile);
      final connection = FakeConnection()
        ..structures = {
          'orders': const TableStructure(
            name: 'orders',
            columns: [ColumnDef(name: 'id', type: 'INTEGER')],
          ),
        }
        ..changesOneRow = (_) => true;
      final container = ProviderContainer(
        overrides: [
          ...appOverrides(db),
          connectionOpenerProvider.overrideWithValue(
            (_, {password, sshSecret}) async => connection,
          ),
        ],
      );
      addTearDown(() {
        container.dispose();
        db.close();
      });
      final tab = container
          .read(workspaceProvider.notifier)
          .openStructure(profile, 'orders');
      container.listen(structureEditorProvider(tab.id), (_, _) {});
      await pumpEventQueue();
      final editor = container.read(structureEditorProvider(tab.id).notifier)
        ..add(.column);
      expect(
        container.read(structureEditorProvider(tab.id)).hasChanges,
        isTrue,
      );

      connection.executed.clear();
      await editor.apply();
      expect(connection.executed, isEmpty);
      expect(
        container.read(structureEditorProvider(tab.id)).hasChanges,
        isTrue,
      );
    });
  });
}
