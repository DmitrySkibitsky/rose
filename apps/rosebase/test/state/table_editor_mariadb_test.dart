import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/edit_statements.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

/// Server for these tests, e.g. from `make mariadb-start`; they are
/// skipped without it. The user must be allowed to create databases.
final _url = Platform.environment['ROSEBASE_MARIADB'];

void main() {
  final skip = _url == null
      ? 'set ROSEBASE_MARIADB to run (make mariadb-start)'
      : null;
  final schema = 'wb_edit_${Random().nextInt(1 << 30)}';
  late ConnectionProfile profile;
  late String password;
  late DatabaseConnection check;
  late AppDatabase appDb;
  late ProviderContainer container;
  late OpenedConnections connections;

  /// The table editors opened in the test, whose changes [settled] checks
  /// its condition on.
  final editors = <TableEditorKey>[];
  var tabId = '';

  setUpAll(() async {
    if (_url == null) return;
    final uri = Uri.parse(_url!);
    final user = uri.userInfo.split(':');
    password = user.length > 1 ? user[1] : '';
    profile = ConnectionProfile(
      id: 'mariadb:edit-test',
      name: 'edit test',
      driver: DriverKind.mariadb,
      host: uri.host,
      port: uri.port,
      user: user.first,
    );
    check = await openConnection(
      profile,
      secrets: MemorySecretStore(),
      password: password,
    );
    await queryAll(check, 'CREATE DATABASE $schema');
  });

  tearDownAll(() async {
    if (_url == null) return;
    await queryAll(check, 'DROP DATABASE $schema');
    await check.close();
  });

  setUp(() async {
    if (_url == null) return;
    await queryAll(check, '''
      DROP TABLE IF EXISTS $schema.people;
      CREATE TABLE $schema.people (
        id integer PRIMARY KEY,
        name varchar(40) NOT NULL,
        active boolean,
        born date
      );
      INSERT INTO $schema.people VALUES
        (1, 'Ann', true, '1990-01-02'), (2, 'Bo', false, NULL);
    ''');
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
    await container
        .read(profilesProvider.notifier)
        .save(profile, password: password);
    tabId = 't${DateTime.now().microsecondsSinceEpoch}';
  });

  tearDown(() async {
    if (_url == null) return;
    await connections.closeAll();
    container.dispose();
    appDb.close();
  });

  Future<void> settled(bool Function() done) => until(container, [
    queryTabProvider(tabId),
    for (final key in editors) tableEditorProvider(key),
  ], done);

  TableEditorState stateOf(TableEditorNotifier n) =>
      container.read(tableEditorProvider(n.key));

  bool loaded(TableEditorNotifier n) =>
      container.read(queryTabProvider(tabId)).status != QueryStatus.running &&
      stateOf(n).table != null &&
      !stateOf(n).busy;

  Future<TableEditorNotifier> openTable(String table) async {
    final key = (
      tabId: tabId,
      profileId: profile.id,
      schema: schema,
      table: table,
    );
    container.listen(queryTabProvider(tabId), (_, _) {});
    container.listen(tableEditorProvider(key), (_, _) {});
    editors.add(key);
    final query = container.read(queryTabProvider(tabId).notifier);
    await query.open(profile);
    await query.showTable(table, schema: schema);
    final editor = container.read(tableEditorProvider(key).notifier);
    await settled(
      () => loaded(editor) && stateOf(editor).blocked is! DefinitionLoading,
    );
    return editor;
  }

  /// The grid row of [id]: without ORDER BY the server may return rows in
  /// any order.
  int rowOf(TableEditorNotifier n, int id) {
    final t = stateOf(n).table!;
    return [for (var r = 0; r < t.rowCount; r++) r]
        .firstWhere((r) => t.format(r, 0) == '$id');
  }

  Future<List<String>> names() async {
    final t = await queryAll(
      check,
      'SELECT name FROM $schema.people ORDER BY id',
    );
    return [for (var r = 0; r < t.rowCount; r++) t.format(r, 0)];
  }

  test('changes are written to the database-qualified table', () async {
    final editor = await openTable('people');
    expect(stateOf(editor).blocked, isNull);
    editor
      ..setValue(0, 1, 'Anna')
      ..setValue(0, 2, '0')
      ..toggleDeleted([1]);
    final row = editor.addRow()!;
    editor
      ..setValue(row, 0, '3')
      ..setValue(row, 1, 'Cy')
      ..setValue(row, 3, '2001-02-03');
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    await settled(() => loaded(editor));
    expect(await names(), ['Anna', 'Cy']);
    final t = await queryAll(
      check,
      'SELECT active, born FROM $schema.people ORDER BY id',
    );
    expect([t.format(0, 0), t.format(1, 1)], ['0', '2001-02-03']);
  }, skip: skip);

  test('a failed submit leaves the connection usable', () async {
    final editor = await openTable('people');
    editor.setValue(0, 3, 'not a date');
    expect(await editor.submit(), isFalse);
    expect('${stateOf(editor).error}', contains('Incorrect date'));
    editor
      ..revert()
      ..setValue(0, 1, 'Anna');
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    expect(await names(), ['Anna', 'Bo']);
  }, skip: skip);

  test('in a manual transaction a failed submit undoes only itself', () async {
    final editor = await openTable('people');
    editor
      ..setMode(TransactionMode.manual)
      ..setValue(0, 1, 'Anna');
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    await settled(() => loaded(editor));
    expect(await names(), ['Ann', 'Bo'], reason: 'not committed yet');

    editor.setValue(rowOf(editor, 2), 3, 'not a date');
    expect(await editor.submit(), isFalse);
    expect(stateOf(editor).inTransaction, isTrue);
    editor
      ..revert()
      ..setValue(rowOf(editor, 2), 1, 'Bob');
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    await settled(() => loaded(editor));
    await editor.finishTransaction(commit: true);
    expect(stateOf(editor).error, isNull);
    expect(await names(), ['Anna', 'Bob']);
  }, skip: skip);

  // A table tab reads one page with LIMIT and does not pause; a console
  // does, and the editor writes through the same [QueryTabNotifier.execute].
  test('statements run after a result paused at the fetch limit', () async {
    await queryAll(check, '''
      CREATE TABLE IF NOT EXISTS $schema.big (PRIMARY KEY (id))
        SELECT seq AS id, CONCAT('row ', seq) AS name FROM $schema.seq_1_to_100010;
    ''');
    container.listen(queryTabProvider(tabId), (_, _) {});
    final query = container.read(queryTabProvider(tabId).notifier);
    await query.open(profile);
    await query.run('SELECT * FROM $schema.big');
    await settled(() => container.read(queryTabProvider(tabId)).isPaused);
    expect(
      await query.execute([
        "UPDATE $schema.big SET name = 'first' WHERE id = 1",
      ]),
      [1],
    );
    final t = await queryAll(
      check,
      'SELECT name FROM $schema.big WHERE id = 1',
    );
    expect(t.format(0, 0), 'first');
  }, skip: skip);
  test('text with quotes and backslashes is written as typed', () async {
    await queryAll(check, '''
      CREATE TABLE IF NOT EXISTS $schema.notes (
        code varchar(10) PRIMARY KEY,
        body text
      );
      DELETE FROM $schema.notes;
      INSERT INTO $schema.notes VALUES ('a\\\\b', 'x');
    ''');
    final editor = await openTable('notes');
    expect(stateOf(editor).table!.format(0, 0), r'a\b');
    editor.setValue(0, 1, r"it's C:\temp");
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    final t = await queryAll(check, 'SELECT body FROM $schema.notes');
    expect(t.format(0, 0), r"it's C:\temp");
  }, skip: skip);

  test('a row without a key is found by its values of every type', () async {
    await queryAll(check, '''
      DROP TABLE IF EXISTS $schema.loose;
      CREATE TABLE $schema.loose (
        id int, doc json, ratio float, at datetime(6), note text
      );
      INSERT INTO $schema.loose VALUES
        (1, '{"a": 1}', 0.1, '2024-01-02 03:04:05.123456', NULL);
    ''');
    final editor = await openTable('loose');
    expect(stateOf(editor).blocked, isNull);
    expect(stateOf(editor).key?.columns, ['id', 'doc', 'at', 'note']);
    editor.setValue(0, 4, 'changed');
    expect(await editor.submit(), isTrue, reason: '${stateOf(editor).error}');
    final t = await queryAll(check, 'SELECT note FROM $schema.loose');
    expect(t.format(0, 0), 'changed');
  }, skip: skip);
}
