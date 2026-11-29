import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/state/profiles.dart';
import 'package:wingbase/state/query_tab.dart';
import 'package:wingbase/state/workspace.dart';
import 'package:wingbase/storage/app_database.dart';

/// A tab's title; the settings tab's is the interface language's.
extension on WorkspaceTab {
  String get title => switch (this) {
    ConnectionTab(:final title) => title,
    SettingsTab() => 'Settings',
  };
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  final crm = ConnectionProfile.sqliteFile('/data/crm.sqlite');

  ProviderContainer newContainer() =>
      ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(db)]);

  setUp(() {
    db = AppDatabase.inMemory()
      ..saveProfile(shop)
      ..saveProfile(crm);
    container = newContainer();
  });
  tearDown(() {
    container.dispose();
    db.close();
  });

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

  group('a table\'s query console', () {
    test('opens once per table, and takes queries in turn', () {
      final first = workspace().appendToTableConsole(
        shop,
        'people',
        'SELECT 1',
      );
      workspace().openTable(shop, 'people');
      final again = workspace().appendToTableConsole(
        shop,
        'people',
        'SELECT 2',
      );
      expect(again.id, first.id);
      expect(again.target, (
        kind: TableConsole.queries,
        table: 'people',
        schema: null,
      ));
      expect(again.title, 'people');
      expect(state().activeId, first.id);
      expect(container.read(consoleAppendsProvider(first.id)), [
        (sql: 'SELECT 1', replace: false),
        (sql: 'SELECT 2', replace: false),
      ]);
      expect(
        workspace().appendToTableConsole(shop, 'jobs', 'SELECT 3').id,
        isNot(first.id),
      );
      expect(workspace().openTableConsole(crm, 'people').id, isNot(first.id));
    });

    test('does not count among the numbered consoles', () {
      workspace().openTableConsole(shop, 'people');
      expect(workspace().openConsole(shop).title, 'shop.sqlite');
    });
  });

  test('the consoles of a tab\'s panels record into its history', () {
    final id = panelQueryTabId('tab-3', TableConsole.changes);
    expect(historyTabOf(id), 'tab-3');
    expect(historyTabOf('tab-3'), 'tab-3');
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

  group('the next session', () {
    test('opens the tabs again, in order, with the same one active', () {
      final console = workspace().openConsole(shop);
      final second = workspace().openConsole(shop);
      final table = workspace().openTable(crm, 'orders', schema: 'main');
      workspace()
        ..openSettings()
        ..move(table.id, 0)
        ..activate(console.id);
      final before = [for (final t in state().tabs) (t.id, t.title)];

      container.dispose();
      container = newContainer();

      expect([for (final t in state().tabs) (t.id, t.title)], before);
      expect(state().activeId, console.id);
      final restored = state().tabs[0] as TableTab;
      expect(restored.profile.id, crm.id);
      expect(restored.schema, 'main');
      expect((state().tabs[2] as ConsoleTab).number, second.number);
    });

    test('opens a table\'s query console for the same table', () {
      final console = workspace().openTableConsole(
        shop,
        'people',
        schema: 'main',
      );

      container.dispose();
      container = newContainer();

      final restored = state().tabs.single as ConsoleTab;
      expect(restored.id, console.id);
      expect(restored.profile.id, shop.id);
      expect(restored.target, console.target);
    });

    test('new tabs get ids the restored ones do not have', () {
      final a = workspace().openConsole(shop);
      container.dispose();
      container = newContainer();
      final b = workspace().openConsole(shop);
      expect(b.id, isNot(a.id));
      expect(b.title, 'shop.sqlite (2)');
    });

    test('closed tabs and tabs of removed data sources stay closed', () {
      final closed = workspace().openConsole(shop);
      workspace()
        ..openConsole(crm)
        ..openTable(shop, 'orders')
        ..close(closed.id);
      container.read(profilesProvider.notifier).remove(crm.id);

      container.dispose();
      container = newContainer();

      expect([for (final t in state().tabs) t.title], ['orders']);
      expect(state().activeId, state().tabs.single.id);
    });

    test("a console's draft is kept until its tab closes", () {
      final tab = workspace().openConsole(shop);
      db.saveConsoleDraft(tab.id, (
        sql: 'SELECT 1;',
        selectionStart: 7,
        selectionEnd: 8,
      ));
      workspace().openConsole(shop);
      expect(db.consoleDraft(tab.id), (
        sql: 'SELECT 1;',
        selectionStart: 7,
        selectionEnd: 8,
      ));
      workspace().close(tab.id);
      expect(db.consoleDraft(tab.id), isNull);
    });
  });
}
