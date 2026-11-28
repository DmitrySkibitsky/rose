import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/state/workspace.dart';

void main() {
  late ProviderContainer container;
  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  final crm = ConnectionProfile.sqliteFile('/data/crm.sqlite');

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  WorkspaceNotifier workspace() => container.read(workspaceProvider.notifier);
  Workspace state() => container.read(workspaceProvider);

  test('consoles are numbered per data source', () {
    workspace()
      ..openConsole(shop)
      ..openConsole(shop)
      ..openConsole(crm);
    expect(state().tabs.map((t) => t.title), [
      'shop.sqlite',
      'shop.sqlite (2)',
      'crm.sqlite',
    ]);
    expect(state().active!.title, 'crm.sqlite');
  });

  test('a table opens once per data source', () {
    final first = workspace().openTable(shop, 'orders');
    workspace().openConsole(shop);
    final again = workspace().openTable(shop, 'orders');
    expect(again.id, first.id);
    expect(state().activeId, first.id);
    workspace().openTable(crm, 'orders');
    expect(state().tabs, hasLength(3));
  });

  test('closing the active tab activates its left neighbour', () {
    final a = workspace().openConsole(shop);
    final b = workspace().openConsole(shop);
    final c = workspace().openConsole(shop);
    workspace()
      ..activate(b.id)
      ..close(b.id);
    expect(state().activeId, a.id);
    workspace()
      ..activate(a.id)
      ..close(a.id);
    expect(state().activeId, c.id);
    workspace().close(c.id);
    expect(state().activeId, isNull);
  });

  test('a moved tab ends at the given index and stays active', () {
    final a = workspace().openConsole(shop);
    final b = workspace().openConsole(shop);
    final c = workspace().openConsole(shop);
    List<String> order() => [for (final t in state().tabs) t.id];
    workspace().move(a.id, 2);
    expect(order(), [b.id, c.id, a.id]);
    workspace().move(a.id, 0);
    expect(order(), [a.id, b.id, c.id]);
    workspace().move(c.id, 99);
    expect(order(), [a.id, b.id, c.id]);
    expect(state().activeId, c.id);
  });

  test('cycling wraps around', () {
    final a = workspace().openConsole(shop);
    final b = workspace().openConsole(shop);
    workspace().cycle(1);
    expect(state().activeId, a.id);
    workspace().cycle(-1);
    expect(state().activeId, b.id);
  });
}
