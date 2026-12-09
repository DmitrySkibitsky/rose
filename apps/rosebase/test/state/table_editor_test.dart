import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/edit_statements.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

void main() {
  late Directory dir;
  late String path;
  late AppDatabase appDb;
  late ProviderContainer container;
  late OpenedConnections connections;

  /// The table editors opened in the test, whose changes [settled] checks
  /// its condition on.
  final editors = <TableEditorKey>[];
  late ConnectionProfile profile;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('rosebase_edit');
    path = '${dir.path}/edit.sqlite';
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT NOT NULL, note TEXT);
        INSERT INTO people VALUES (1, 'Ann', NULL), (2, 'Bo', 'x'), (3, 'Cy', 'y');
        CREATE TABLE loose(a TEXT, b TEXT, c BLOB, d REAL);
        INSERT INTO loose VALUES
          ('1', '2', x'00', 0.1), ('1', '2', x'00', 0.1), ('3', NULL, NULL, 0.1);
        CREATE TABLE coded(code TEXT NOT NULL, label TEXT);
        CREATE UNIQUE INDEX coded_label ON coded(label);
        CREATE UNIQUE INDEX coded_code ON coded(code);
        INSERT INTO coded VALUES ('a', 'A'), ('b', 'B');
        CREATE TABLE bin(x BLOB);
        INSERT INTO bin VALUES (x'00');
      ''')
      ..close();
    appDb = AppDatabase.inMemory();
    final secrets = MemorySecretStore();
    connections = OpenedConnections(secrets);
    editors.clear();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(appDb),
        secretStoreProvider.overrideWithValue(secrets),
        connections.override,
      ],
    );
    profile = container.read(profilesProvider.notifier).addSqliteFile(path);
  });

  tearDown(() async {
    await connections.closeAll();
    container.dispose();
    appDb.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> settled(bool Function() done) => until(container, [
    queryTabProvider('t'),
    for (final key in editors) tableEditorProvider(key),
  ], done);

  /// Opens [table] like a table tab and waits until it can be edited (or
  /// is refused).
  Future<TableEditorNotifier> openTable(String table) async {
    final key = (tabId: 't', profileId: profile.id, schema: null, table: table);
    container.listen(queryTabProvider('t'), (_, _) {});
    container.listen(tableEditorProvider(key), (_, _) {});
    editors.add(key);
    final query = container.read(queryTabProvider('t').notifier);
    await query.open(profile);
    await query.showTable(table);
    await settled(() {
      final s = container.read(tableEditorProvider(key));
      return s.table != null &&
          container.read(queryTabProvider('t')).status ==
              QueryStatus.finished &&
          s.blocked is! DefinitionLoading;
    });
    return container.read(tableEditorProvider(key).notifier);
  }

  TableEditorState stateOf(TableEditorNotifier n) =>
      container.read(tableEditorProvider(n.key));

  List<List<Object?>> rows(String sql) {
    final db = sqlite3.open(path);
    try {
      return [for (final r in db.select(sql)) r.values];
    } finally {
      db.close();
    }
  }

  Future<void> reloaded(TableEditorNotifier n) => settled(
    () =>
        container.read(queryTabProvider('t')).status == QueryStatus.finished &&
        stateOf(n).table != null &&
        !stateOf(n).busy,
  );

  test(
    'changes are written by primary key, then the rows are read again',
    () async {
      final editor = await openTable('people');
      expect(stateOf(editor).blocked, isNull);
      expect(stateOf(editor).key?.kind, RowKeyKind.primaryKey);
      expect(stateOf(editor).key?.columns, ['id']);
      editor
        ..setValue(0, 1, "Ann O'Neil")
        ..setValue(1, 2, null)
        ..toggleDeleted([2]);
      final row = editor.addRow()!;
      editor
        ..setValue(row, 0, '10')
        ..setValue(row, 1, 'Dee');
      expect(editor.statements(), hasLength(4));

      expect(await editor.submit(), isTrue);
      await reloaded(editor);
      expect(rows('SELECT * FROM people ORDER BY id'), [
        [1, "Ann O'Neil", null],
        [2, 'Bo', null],
        [10, 'Dee', null],
      ]);
      expect(stateOf(editor).hasChanges, isFalse);
      expect(stateOf(editor).table!.rowCount, 3);
    },
  );

  test('a statement that misses its row undoes all of them', () async {
    final editor = await openTable('people');
    editor
      ..setValue(0, 1, 'Anna')
      ..setValue(1, 1, 'Bob');
    // Someone else changes row 2's key after it was read.
    final db = sqlite3.open(path)
      ..execute('UPDATE people SET id = 20 WHERE id = 2');
    db.close();

    expect(await editor.submit(), isFalse);
    expect('${stateOf(editor).error}', contains('changed 0 rows'));
    expect(stateOf(editor).hasChanges, isTrue);
    expect(rows('SELECT name FROM people ORDER BY id'), [
      ['Ann'],
      ['Cy'],
      ['Bo'],
    ]);
  });

  test('a failing statement leaves the changes pending', () async {
    final editor = await openTable('people');
    editor.addRow(); // name is NOT NULL
    expect(await editor.submit(), isFalse);
    expect('${stateOf(editor).error}', contains('NOT NULL'));
    expect(stateOf(editor).hasChanges, isTrue);
    expect(rows('SELECT count(*) FROM people'), [
      [3],
    ]);
  });

  test('manual mode keeps the transaction open until commit', () async {
    final editor = await openTable('people');
    editor
      ..setMode(TransactionMode.manual)
      ..setValue(0, 1, 'Anna');
    expect(await editor.submit(), isTrue);
    await reloaded(editor);
    expect(stateOf(editor).inTransaction, isTrue);
    // The tab sees its own change; other connections do not yet.
    expect(stateOf(editor).table!.format(0, 1), 'Anna');
    expect(rows('SELECT name FROM people WHERE id = 1'), [
      ['Ann'],
    ]);

    editor.setValue(1, 1, 'Bob');
    expect(await editor.submit(), isTrue);
    await reloaded(editor);
    await editor.finishTransaction(commit: true);
    expect(stateOf(editor).inTransaction, isFalse);
    expect(rows('SELECT name FROM people WHERE id <= 2 ORDER BY id'), [
      ['Anna'],
      ['Bob'],
    ]);
  });

  test('rollback drops everything written in the transaction', () async {
    final editor = await openTable('people');
    editor
      ..setMode(TransactionMode.manual)
      ..toggleDeleted([0]);
    expect(await editor.submit(), isTrue);
    await reloaded(editor);
    expect(stateOf(editor).table!.rowCount, 2);
    await editor.finishTransaction(commit: false);
    await reloaded(editor);
    expect(stateOf(editor).table!.rowCount, 3);
    expect(rows('SELECT count(*) FROM people'), [
      [3],
    ]);
  });

  test('without a primary key a unique index over NOT NULL columns finds '
      'the rows', () async {
    final editor = await openTable('coded');
    expect(stateOf(editor).blocked, isNull);
    expect(stateOf(editor).key?.kind, RowKeyKind.uniqueIndex);
    expect(stateOf(editor).key?.columns, ['code']);
    editor.setValue(1, 1, 'Bee');
    expect(editor.statements(), [
      'UPDATE "coded" SET "label" = \'Bee\' WHERE "code" = \'b\'',
    ]);
    expect(await editor.submit(), isTrue);
    await reloaded(editor);
    expect(rows('SELECT label FROM coded ORDER BY code'), [
      ['A'],
      ['Bee'],
    ]);
  });

  test('without a key a row is found by its comparable values', () async {
    final editor = await openTable('loose');
    expect(stateOf(editor).blocked, isNull);
    expect(stateOf(editor).key?.kind, RowKeyKind.allValues);
    expect(stateOf(editor).key?.columns, ['a', 'b']);
    editor.setValue(2, 1, 'z');
    expect(editor.statements(), [
      'UPDATE "loose" SET "b" = \'z\' WHERE "a" = \'3\' AND "b" IS NULL',
    ]);
    expect(await editor.submit(), isTrue);
    await reloaded(editor);
    expect(rows('SELECT b FROM loose WHERE a = \'3\''), [
      ['z'],
    ]);
  });

  test('a change that matches duplicate rows is refused', () async {
    final editor = await openTable('loose');
    editor.setValue(0, 1, 'z');
    expect(await editor.submit(), isFalse);
    expect(
      stateOf(editor).error,
      isA<RowCountMismatch>().having((e) => e.changed, 'changed', 2),
    );
    expect(stateOf(editor).hasChanges, isTrue);
    expect(rows('SELECT count(*) FROM loose WHERE b = \'z\''), [
      [0],
    ]);
  });

  test('a table with no column to compare cannot be edited', () async {
    final editor = await openTable('bin');
    expect(stateOf(editor).blocked, isA<NoPrimaryKey>());
    expect(stateOf(editor).canEdit, isFalse);
  });
}
