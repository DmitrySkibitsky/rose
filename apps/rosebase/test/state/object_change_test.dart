import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/structure_dialect.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/object_change.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/schema_index.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/fake_connection.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late FakeConnection connection;
  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  const orders = ObjectTarget(SchemaObject('orders', .table));
  const items = ObjectTarget(SchemaObject('items', .table));

  setUp(() {
    db = AppDatabase.inMemory()..saveProfile(shop);
    connection = FakeConnection();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        connectionOpenerProvider.overrideWithValue(
          (_, {password, sshSecret}) async => connection,
        ),
      ],
    );
    container.listen(objectChangeProvider, (_, _) {});
    final workspace = container.read(workspaceProvider.notifier);
    workspace
      ..closeAll()
      ..openTable(shop, 'orders')
      ..openTable(shop, 'items')
      ..openStructure(shop, 'orders')
      ..appendToTableConsole(shop, 'orders', 'SELECT 1');
  });
  tearDown(() {
    container.dispose();
    db.close();
  });

  ObjectChangeNotifier runner() =>
      container.read(objectChangeProvider.notifier);
  List<Type> tabsOf(String table) => [
    for (final t in container.read(workspaceProvider).tabs)
      if (t case ConnectionTab(:final title) when title == table) t.runtimeType,
  ];
  int writes() => container.read(
    tableWritesProvider((profileId: shop.id, schema: null, table: 'orders')),
  );

  test('a dropped table\'s tabs close for good, its console stays', () async {
    connection.changesOneRow = (_) => true;
    expect(await runner().run(shop, const [orders], .drop), [orders]);
    expect(connection.executed, ['DROP TABLE "orders"']);
    expect(connection.closed, isTrue);
    expect(tabsOf('orders'), [ConsoleTab]);
    expect(tabsOf('items'), [TableTab]);
    container.read(workspaceProvider.notifier).reopenClosed();
    expect(tabsOf('orders'), [ConsoleTab]);
  });

  test('a truncated table\'s tab stays and reads its rows again', () async {
    connection.changesOneRow = (_) => true;
    expect(await runner().run(shop, const [orders], .truncate), [orders]);
    expect(connection.executed, ['DELETE FROM "orders"']);
    expect(tabsOf('orders'), contains(TableTab));
    expect(writes(), 1);
  });

  test('a failed or cancelled statement changes no tab', () async {
    var done = runner().run(shop, const [orders], .drop);
    await pumpEventQueue();
    connection.fail(const SqlException('locked'));
    expect(await done, isEmpty);
    expect(container.read(objectChangeProvider), (
      running: false,
      error: 'locked',
    ));

    done = runner().run(shop, const [orders], .drop);
    await pumpEventQueue();
    runner().cancel();
    expect(connection.cancels, 1);
    connection.finish(cancelled: true);
    expect(await done, isEmpty);
    expect(container.read(objectChangeProvider), (running: false, error: null));
    expect(tabsOf('orders'), hasLength(3));
  });

  test('a statement cancelled while it connects never runs', () async {
    final done = runner().run(shop, const [orders], .drop);
    runner().cancel();
    expect(await done, isEmpty);
    expect(connection.executed, isEmpty);
  });

  test('one that fails does not stop the others, and is tried again after '
      'them', () async {
    connection.changesOneRow = (_) => true;
    // As a table that the foreign key of another refers to.
    connection.failsAt = (sql) =>
        sql == 'DROP TABLE "orders"' &&
        !connection.executed.contains('DROP TABLE "items"');
    expect(await runner().run(shop, const [orders, items], .drop), [
      items,
      orders,
    ]);
    expect(container.read(objectChangeProvider).error, isNull);

    connection.executed.clear();
    connection.failsAt = (sql) => sql == 'DROP TABLE "orders"';
    expect(await runner().run(shop, const [orders, items], .drop), [items]);
    expect(connection.executed, [
      'DROP TABLE "orders"',
      'DROP TABLE "items"',
      'DROP TABLE "orders"',
    ]);
    expect(
      container.read(objectChangeProvider).error,
      'failed: DROP TABLE "orders"',
    );
  });

  test('nothing is tried after the connection is lost', () async {
    connection.losesAt = (_) => true;
    expect(await runner().run(shop, const [orders, items], .drop), isEmpty);
    expect(connection.executed, ['DROP TABLE "orders"']);
    expect(container.read(objectChangeProvider).error, 'connection lost');
  });

  test('a dropped database takes the tabs of its tables with it, and a '
      'default one leaves the data source without', () async {
    const server = ConnectionProfile(
      id: ProfileId('mariadb:1'),
      name: 'server',
      driver: .mariadb,
      host: 'db',
      port: 3306,
      user: 'me',
      database: 'crm',
    );
    await container.read(profilesProvider.notifier).save(server);
    container.read(workspaceProvider.notifier)
      ..closeAll()
      ..openTable(server, 'people', schema: 'crm')
      ..openStructure(server, 'people', schema: 'crm')
      ..openConsole(server, schema: 'crm')
      ..openTable(server, 'logs', schema: 'other');
    container.read(schemaIndexProvider.notifier)
      ..recordObjects(server.id, 'crm', const [SchemaObject('people', .table)])
      ..recordObjects(server.id, 'other', const [SchemaObject('logs', .table)]);
    connection.changesOneRow = (_) => true;

    const crm = SchemaTarget('crm');
    expect(await runner().run(server, const [crm], .drop), [crm]);
    expect(connection.executed, ['DROP DATABASE `crm`']);
    expect(
      [for (final t in container.read(workspaceProvider).tabs) t.runtimeType],
      [ConsoleTab, TableTab],
    );
    expect(container.read(schemaIndexProvider)[server.id]!.objects.keys, [
      'other',
    ]);
    ConnectionProfile saved() =>
        container.read(profilesProvider).firstWhere((p) => p.id == server.id);
    expect(saved().database, isNull);
    expect(db.profiles().firstWhere((p) => p.id == server.id).database, isNull);
  });
}
