import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/schema_providers.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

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
  final shop = ConnectionProfile.file('/data/shop.sqlite');
  final crm = ConnectionProfile.file('/data/crm.sqlite');

  ProviderContainer newContainer() =>
      ProviderContainer(overrides: [...appOverrides(db)]);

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

  group('SQL files', () {
    test('open once, on any data source, and are not numbered', () {
      final file = workspace().openSqlFile(shop, '/work/report.sql');
      workspace().openConsole(shop);
      expect(workspace().openSqlFile(crm, '/work/report.sql').id, file.id);
      expect(state().activeId, file.id);
      expect(state().tabs.map((t) => t.title), ['report.sql', 'shop.sqlite']);
    });

    test('a console saved as a file keeps its tab and moves with its file', () {
      final console = workspace().openConsole(shop);
      final other = workspace().openSqlFile(shop, '/work/report.sql');
      workspace().setConsoleFile(console.id, '/work/report.sql');
      expect(state().tabs.map((t) => t.id), [console.id]);
      expect(state().tabs.single.title, 'report.sql');
      expect(state().tabs.map((t) => t.id), isNot(contains(other.id)));
      final moved = workspace().changeConsoleSource(console.id, crm)!;
      expect(moved.file, '/work/report.sql');
    });
  });

  test('closing others or those after a tab leaves the pinned ones', () {
    final a = workspace().openConsole(shop);
    final b = workspace().openConsole(shop);
    final c = workspace().openConsole(crm);
    workspace().pin(c.id);
    expect(state().closedBy(.others, a.id), {b.id});
    expect(state().closedBy(.after, a.id), {b.id});
    expect(state().closedBy(.all, a.id), {a.id, b.id});
    expect(state().closedBy(.tab, c.id), {c.id});
  });

  group('moving a console to another data source', () {
    test('puts a console of it in its place, with the text and the pin', () {
      final console = workspace().openConsole(shop);
      workspace()
        ..openConsole(crm)
        ..pin(console.id)
        ..activate(console.id);
      db.saveConsoleDraft(console.id, (
        sql: 'SELECT 1;',
        selectionStart: 0,
        selectionEnd: 9,
      ));
      final moved = workspace().changeConsoleSource(console.id, crm)!;
      expect(moved.id, isNot(console.id));
      expect(state().tabs.map((t) => t.title), [
        'crm.sqlite (2)',
        'crm.sqlite',
      ]);
      expect(state().activeId, moved.id);
      expect(state().isPinned(moved.id), isTrue);
      expect(db.consoleDraft(moved.id)?.sql, 'SELECT 1;');
      expect(db.consoleDraft(console.id), isNull);
    });

    test("leaves a table's console on its table", () {
      final console = workspace().openTableConsole(shop, 'orders');
      expect(workspace().changeConsoleSource(console.id, crm), isNull);
      expect(state().tabs.single, same(console));
    });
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

  test('a structure tab opens once per table, shown for the last target, '
      'and is restored with it', () {
    const column = (kind: StructureKind.column, name: 'id');
    final table = workspace().openStructure(shop, 'orders');
    workspace().openConsole(shop);
    final first = workspace().openStructure(shop, 'orders', target: column);
    expect(first.id, table.id);
    expect(first.target, column);
    expect(state().activeId, table.id);
    final other = workspace().openStructure(
      shop,
      'orders',
      target: (kind: .column, name: 'total'),
    );
    expect(other.id, table.id);
    expect(workspace().openStructure(shop, 'orders').target, (
      kind: StructureKind.column,
      name: 'total',
    ), reason: 'the table itself keeps the chosen item');
    workspace().openStructure(shop, 'items');
    expect(state().tabs.whereType<StructureTab>(), hasLength(2));

    container.dispose();
    container = newContainer();
    final restored = state().tabs.whereType<StructureTab>().toList();
    expect(restored.map((t) => t.title), ['orders', 'items']);
    expect(restored.first.target, (kind: StructureKind.column, name: 'total'));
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
      expect(container.read(consoleInboxProvider(first.id)).waiting, [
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
    final id = panelQueryTabId('tab-3', .changes);
    expect(historyTabOf(id), 'tab-3');
    expect(historyTabOf('tab-3'), 'tab-3');
  });

  test('closing a table tab lets go of its editor and connection', () async {
    final tab = workspace().openTable(shop, 'orders');
    final key = (
      tabId: tab.id,
      profileId: shop.id,
      schema: null,
      table: 'orders',
    );
    final details = tableDetailsProvider((
      profileId: shop.id,
      schema: null,
      table: 'orders',
    ));
    // A hidden tab's view watches nothing: what it holds must stay.
    container.listen(tableEditorProvider(key), (_, _) {}).close();
    await container.pump();
    expect(container.read(tableEditorProvider(key).exists), isTrue);
    expect(container.read(details.exists), isTrue);

    workspace().close(tab.id);
    await container.pump();
    expect(container.read(tableEditorProvider(key).exists), isFalse);
    expect(container.read(queryTabProvider(tab.id).exists), isFalse);
    expect(container.read(details.exists), isFalse);
    expect(container.read(schemaConnectionProvider(shop.id).exists), isFalse);
  });

  test('closing a tab drops the requests and edits waiting for it', () async {
    final console = workspace().openConsole(shop);
    container.read(consoleInboxProvider(console.id)).append('x');
    container
        .read(structureRequestsProvider(console.id).notifier)
        .add(const RenameStructureItem(null));
    workspace().close(console.id);
    await container.pump();
    expect(container.read(consoleInboxProvider(console.id).exists), isFalse);
    expect(
      container.read(structureRequestsProvider(console.id).exists),
      isFalse,
    );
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

  List<String> titles() => [for (final t in state().tabs) t.title];

  group('pinned tabs', () {
    test('a pinned tab goes after the other pinned ones', () {
      workspace()
        ..openTable(shop, 'a')
        ..openTable(shop, 'b')
        ..openTable(shop, 'c');
      final ids = [for (final t in state().tabs) t.id];
      workspace()
        ..pin(ids[2])
        ..pin(ids[1]);
      expect(titles(), ['c', 'b', 'a']);
      expect(state().pinned, {ids[1], ids[2]});
    });

    test('an unpinned tab goes right after the tabs that stay pinned', () {
      workspace()
        ..openTable(shop, 'a')
        ..openTable(shop, 'b')
        ..openTable(shop, 'c');
      final ids = [for (final t in state().tabs) t.id];
      workspace()
        ..pin(ids[0])
        ..pin(ids[1])
        ..unpin(ids[1]);
      expect(titles(), ['a', 'b', 'c'], reason: 'the last pinned stays put');
      workspace()
        ..pin(ids[1])
        ..unpin(ids[0]);
      expect(titles(), ['b', 'a', 'c']);
      expect(state().pinned, {ids[1]});
    });

    test('unpinning all leaves the tabs in their order', () {
      workspace()
        ..openTable(shop, 'a')
        ..openTable(shop, 'b')
        ..openTable(shop, 'c');
      final ids = [for (final t in state().tabs) t.id];
      workspace()
        ..pin(ids[2])
        ..pin(ids[1])
        ..unpinAll();
      expect(titles(), ['c', 'b', 'a']);
      expect(state().pinned, isEmpty);
    });

    test('a tab moves only among the tabs of its group', () {
      workspace()
        ..openTable(shop, 'a')
        ..openTable(shop, 'b')
        ..openTable(shop, 'c');
      final ids = [for (final t in state().tabs) t.id];
      workspace()
        ..pin(ids[0])
        ..move(ids[2], 0);
      expect(titles(), ['a', 'c', 'b']);
      workspace().move(ids[0], 2);
      expect(titles(), ['a', 'c', 'b']);
    });

    test('tabs moved together keep their order and stay after the pinned '
        'ones', () {
      for (final name in ['a', 'b', 'c', 'd', 'e']) {
        workspace().openTable(shop, name);
      }
      final ids = [for (final t in state().tabs) t.id];
      workspace().pin(ids[0]);
      workspace().moveAll([ids[3], ids[1]], 3);
      expect(titles(), ['a', 'c', 'e', 'b', 'd']);
      workspace().moveAll([ids[3], ids[1]], 0);
      expect(titles(), ['a', 'b', 'd', 'c', 'e']);
      workspace().moveAll([ids[0], ids[4]], 1);
      expect(titles(), ['a', 'e', 'b', 'd', 'c'], reason: 'a stays pinned');
    });

    test('closing several tabs leaves the pinned ones open', () {
      for (final name in ['a', 'b', 'c', 'd', 'e']) {
        workspace().openTable(shop, name);
      }
      final ids = [for (final t in state().tabs) t.id];
      workspace()
        ..pin(ids[4])
        ..closeAfter(ids[2]);
      expect(titles(), ['e', 'a', 'b', 'c']);
      workspace()
        ..activate(ids[0])
        ..closeOthers(ids[1]);
      expect(titles(), ['e', 'b']);
      expect(state().activeId, ids[1]);
      workspace().closeAll();
      expect(titles(), ['e']);
      expect(state().activeId, ids[4]);
    });

    test('stay pinned in the next session', () {
      workspace()
        ..openTable(shop, 'a')
        ..openTable(shop, 'b');
      final b = state().tabs.last.id;
      workspace().pin(b);

      container.dispose();
      container = newContainer();

      expect(titles(), ['b', 'a']);
      expect(state().pinned, {b});
    });
  });

  group('reopening a closed tab', () {
    test('puts it back where it was, the last closed first', () {
      for (final name in ['a', 'b', 'c']) {
        workspace().openTable(shop, name);
      }
      final ids = [for (final t in state().tabs) t.id];
      expect(state().canReopen, isFalse);
      workspace()
        ..close(ids[1])
        ..close(ids[0]);
      expect(state().canReopen, isTrue);
      workspace().reopenClosed();
      expect(titles(), ['a', 'c']);
      expect(state().activeId, ids[0]);
      workspace().reopenClosed();
      expect(titles(), ['a', 'b', 'c']);
      expect(state().canReopen, isFalse);
    });

    test("keeps a console's text and whether the tab was pinned", () {
      final console = workspace().openConsole(shop);
      workspace()
        ..openTable(shop, 'a')
        ..pin(console.id);
      db.saveConsoleDraft(console.id, (
        sql: 'SELECT 1;',
        selectionStart: 0,
        selectionEnd: 0,
      ));
      workspace().close(console.id);
      expect(db.consoleDraft(console.id), isNull);

      workspace().reopenClosed();
      expect(state().tabs.first.id, console.id);
      expect(state().isPinned(console.id), isTrue);
      expect(db.consoleDraft(console.id)?.sql, 'SELECT 1;');
    });

    test('shows a table already open again instead of a second tab', () {
      final first = workspace().openTable(shop, 'a');
      workspace()
        ..close(first.id)
        ..openConsole(shop);
      final again = workspace().openTable(shop, 'a');
      workspace()
        ..openConsole(crm)
        ..reopenClosed();
      expect(state().tabs.whereType<TableTab>(), hasLength(1));
      expect(state().activeId, again.id);
    });

    test('skips a tab whose data source is gone', () {
      final a = workspace().openConsole(shop);
      final b = workspace().openConsole(crm);
      workspace()
        ..close(a.id)
        ..close(b.id);
      container.read(profilesProvider.notifier).remove(crm.id);
      workspace().reopenClosed();
      expect(titles(), ['shop.sqlite']);
    });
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

    test('opens a SQL file in a console on its data source again', () {
      final file = workspace().openSqlFile(crm, '/work/report.sql');

      container.dispose();
      container = newContainer();

      final restored = state().tabs.single as ConsoleTab;
      expect(restored.id, file.id);
      expect(restored.file, '/work/report.sql');
      expect(restored.profile.id, crm.id);
      expect(restored.title, 'report.sql');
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

  test('a console keeps the schema it is opened in, closed and reopened', () {
    final notifier = container.read(workspaceProvider.notifier);
    final tab = notifier.openConsole(shop, schema: 'crm');
    expect(db.consoleSchema(tab.id), 'crm');
    db.saveConsoleSchema(tab.id, 'sales');
    notifier.close(tab.id);
    expect(db.consoleSchema(tab.id), isNull);
    notifier.reopenClosed();
    expect(db.consoleSchema(tab.id), 'sales');
  });
}
