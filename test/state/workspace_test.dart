import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/state/profiles.dart';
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

  group('a console for a table', () {
    test('opens once per table and kind', () {
      workspace().openTable(shop, 'people');
      final ddl = workspace().openTableConsole(
        shop,
        TableConsole.ddl,
        'people',
      );
      workspace().openTableConsole(shop, TableConsole.ddl, 'jobs');
      final again = workspace().openTableConsole(
        shop,
        TableConsole.ddl,
        'people',
      );
      expect(again.id, ddl.id);
      expect(state().activeId, ddl.id);
      workspace()
        ..openTableConsole(shop, TableConsole.changes, 'people', sql: 'X;')
        ..openTableConsole(crm, TableConsole.ddl, 'people');
      expect(state().tabs, hasLength(5));
      expect(ddl.target, (
        kind: TableConsole.ddl,
        table: 'people',
        schema: null,
      ));
    });

    test('does not count among the numbered consoles', () {
      workspace().openTableConsole(shop, TableConsole.ddl, 'people');
      expect(workspace().openConsole(shop).title, 'shop.sqlite');
    });

    test('given new text, opens again in its place with it', () {
      final first = workspace().openTableConsole(
        shop,
        TableConsole.changes,
        'people',
        sql: 'DELETE FROM people;',
      );
      final table = workspace().openTable(shop, 'people');
      final second = workspace().openTableConsole(
        shop,
        TableConsole.changes,
        'people',
        sql: 'UPDATE people SET name = 1;',
      );
      expect(second.id, isNot(first.id));
      expect([for (final t in state().tabs) t.id], [second.id, table.id]);
      expect(state().activeId, second.id);
      expect(db.consoleDraft(first.id), isNull);
      expect(db.consoleDraft(second.id)?.sql, 'UPDATE people SET name = 1;');
    });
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

    test('opens the consoles for tables for the same tables', () {
      final ddl = workspace().openTableConsole(
        shop,
        TableConsole.ddl,
        'people',
        schema: 'main',
      );
      final changes = workspace().openTableConsole(
        crm,
        TableConsole.changes,
        'jobs',
        sql: 'DELETE FROM jobs;',
      );

      container.dispose();
      container = newContainer();

      final [restoredDdl, restoredChanges] = state().tabs.cast<ConsoleTab>();
      expect(restoredDdl.id, ddl.id);
      expect(restoredDdl.profile.id, shop.id);
      expect(restoredDdl.target, ddl.target);
      expect(restoredChanges.target, changes.target);
      expect(db.consoleDraft(changes.id)?.sql, 'DELETE FROM jobs;');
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
