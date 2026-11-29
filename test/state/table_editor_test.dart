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

void main() {
  late Directory dir;
  late String path;
  late AppDatabase appDb;
  late ProviderContainer container;
  late ConnectionProfile profile;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('rosebase_edit');
    path = '${dir.path}/edit.sqlite';
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT NOT NULL, note TEXT);
        INSERT INTO people VALUES (1, 'Ann', NULL), (2, 'Bo', 'x'), (3, 'Cy', 'y');
        CREATE TABLE loose(a TEXT, b TEXT);
        INSERT INTO loose VALUES ('1', '2');
      ''')
      ..close();
    appDb = AppDatabase.inMemory();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDb),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
      ],
    );
    profile = container.read(profilesProvider.notifier).addSqliteFile(path);
  });

  tearDown(() async {
    container.dispose();
    appDb.close();
    // Workers close their files asynchronously.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    dir.deleteSync(recursive: true);
  });

  Future<void> until(bool Function() done) async {
    final watch = Stopwatch()..start();
    while (!done()) {
      if (watch.elapsed > const Duration(seconds: 10)) {
        fail('timed out');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  /// Opens [table] like a table tab and waits until it can be edited (or
  /// is refused).
  Future<TableEditorNotifier> openTable(String table) async {
    final key = (tabId: 't', profileId: profile.id, schema: null, table: table);
    container.listen(queryTabProvider('t'), (_, _) {});
    container.listen(tableEditorProvider(key), (_, _) {});
    final query = container.read(queryTabProvider('t').notifier);
    await query.open(profile);
    await query.showTable(table);
    await until(() {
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

  Future<void> reloaded(TableEditorNotifier n) => until(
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
      expect(stateOf(editor).keyColumns, ['id']);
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

  test('a table without a primary key cannot be edited', () async {
    final editor = await openTable('loose');
    expect(stateOf(editor).blocked, isA<NoPrimaryKey>());
    expect(stateOf(editor).canEdit, isFalse);
    editor.setValue(0, 0, 'changed');
    expect(stateOf(editor).hasChanges, isFalse);
  });
}
