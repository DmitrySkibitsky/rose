import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/structure_dialect.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/object_change.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

import '../features/query/fake_connection.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late FakeConnection connection;
  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  const orders = SchemaObject('orders', SchemaObjectKind.table);

  setUp(() {
    db = AppDatabase.inMemory()..saveProfile(shop);
    connection = FakeConnection();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password}) async => connection,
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
    expect(await runner().run(shop, orders, ObjectChange.drop), isTrue);
    expect(connection.executed, ['DROP TABLE "orders"']);
    expect(connection.closed, isTrue);
    expect(tabsOf('orders'), [ConsoleTab]);
    expect(tabsOf('items'), [TableTab]);
    container.read(workspaceProvider.notifier).reopenClosed();
    expect(tabsOf('orders'), [ConsoleTab]);
  });

  test('a truncated table\'s tab stays and reads its rows again', () async {
    connection.changesOneRow = (_) => true;
    expect(await runner().run(shop, orders, ObjectChange.truncate), isTrue);
    expect(connection.executed, ['DELETE FROM "orders"']);
    expect(tabsOf('orders'), contains(TableTab));
    expect(writes(), 1);
  });

  test('a failed or cancelled statement changes no tab', () async {
    var done = runner().run(shop, orders, ObjectChange.drop);
    await pumpEventQueue();
    connection.fail(const SqlError('locked'));
    expect(await done, isFalse);
    expect(container.read(objectChangeProvider), (
      running: false,
      error: 'locked',
    ));

    done = runner().run(shop, orders, ObjectChange.drop);
    await pumpEventQueue();
    runner().cancel();
    expect(connection.cancels, 1);
    connection.finish(cancelled: true);
    expect(await done, isFalse);
    expect(container.read(objectChangeProvider), (running: false, error: null));
    expect(tabsOf('orders'), hasLength(3));
  });

  test('a statement cancelled while it connects never runs', () async {
    final done = runner().run(shop, orders, ObjectChange.drop);
    runner().cancel();
    expect(await done, isFalse);
    expect(connection.executed, isEmpty);
  });
}
