import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/pane_toggle.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/features/settings/settings_catalog.dart';
import 'package:rosebase/features/settings/settings_page.dart';
import 'package:rosebase/features/structure/structure_view.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/fake_connection.dart';

/// Desktop, as the SQL editor needs.
void testDesktop(String description, WidgetTesterCallback body) =>
    testWidgets(description, body, variant: TargetPlatformVariant.only(.linux));

void main() {
  late AppDatabase db;
  late FakeConnection fake;

  setUp(() {
    db = AppDatabase.inMemory();
    db.setSetting('tab_placement', TabPlacement.right.name);
    fake = FakeConnection()
      ..objects = const [SchemaObject('people', .table)]
      ..details = const {
        'people': TableDetails(
          name: 'people',
          columns: [
            ColumnInfo(
              name: 'id',
              declaredType: 'INTEGER',
              notNull: true,
              primaryKeyPosition: 1,
            ),
          ],
          indexes: [],
        ),
      }
      ..structures = const {
        'people': TableStructure(
          name: 'people',
          columns: [ColumnDef(name: 'id', type: 'INTEGER', notNull: true)],
          keys: [
            KeyDef(name: '', primary: true, columns: ['id']),
          ],
        ),
      };
  });
  tearDown(() => db.close());

  void resize(WidgetTester tester, Size size) =>
      tester.view.physicalSize = size;

  Future<ProviderContainer> pumpApp(
    WidgetTester tester,
    Size size, {
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    resize(tester, size);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(db),
          secretStoreProvider.overrideWithValue(MemorySecretStore()),
          connectionOpenerProvider.overrideWithValue(
            (_, {password, sshSecret}) async => fake,
          ),
        ],
        child: MaterialApp(
          builder: (_, child) => UiScale(scale: scale, child: child!),
          home: const WorkspacePage(initialDatabase: '/data/shop.sqlite'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(WorkspacePage)),
    );
  }

  final explorerToggle = find.descendant(
    of: find.byType(ExplorerPanel),
    matching: find.byType(PaneToggle),
  );
  final tabColumnToggle = find.descendant(
    of: find.byType(WorkspaceTabs),
    matching: find.byType(PaneToggle),
  );
  bool explorerOpen(WidgetTester tester) =>
      tester.getRect(find.byType(ExplorerPanel)).left >= 0;
  double tabsWidth(WidgetTester tester) =>
      tester.getSize(find.byType(WorkspaceTabs)).width;

  testDesktop('a narrow window folds the tree, which opens over the tabs', (
    tester,
  ) async {
    await pumpApp(tester, const Size(500, 700));
    expect(explorerOpen(tester), isFalse);
    final width = tabsWidth(tester);
    expect(width, 500 - PaneToggle.hiddenWidth);

    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isTrue);
    expect(tabsWidth(tester), width, reason: 'the tabs stay where they are');

    await tester.tapAt(const Offset(400, 400));
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isFalse, reason: 'a press beside closes it');

    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isFalse, reason: 'Escape closes it');
  });

  testDesktop('the tab column folds while the content still has room', (
    tester,
  ) async {
    // Whole in sight, its right edge is the window's; folded, it is past it.
    bool columnOpen() =>
        tester.getRect(find.widgetWithText(TextField, 'Search tabs')).right <=
        tester.view.physicalSize.width;
    final container = await pumpApp(tester, const Size(900, 900));
    expect(columnOpen(), isTrue);

    resize(tester, const Size(840, 900));
    await tester.pumpAndSettle();
    expect(columnOpen(), isFalse);

    await tester.tap(tabColumnToggle);
    await tester.pumpAndSettle();
    expect(container.read(floatingPaneProvider), Pane.tabColumn);
    expect(columnOpen(), isTrue);
  });

  testDesktop('folding follows the interface scale', (tester) async {
    await pumpApp(tester, const Size(1000, 900), scale: 1.5);
    expect(explorerOpen(tester), isFalse);
  });

  testDesktop('a wide window shows the tree again, and opening it in a narrow '
      'one is not saved', (tester) async {
    final container = await pumpApp(tester, const Size(1200, 700));
    expect(explorerOpen(tester), isTrue);

    resize(tester, const Size(500, 700));
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isFalse);
    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    expect(db.setting('pane_hidden.explorer'), isNull);

    resize(tester, const Size(1200, 700));
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isTrue);
    expect(container.read(floatingPaneProvider), isNull);

    resize(tester, const Size(500, 700));
    await tester.pumpAndSettle();
    expect(explorerOpen(tester), isFalse);
  });

  testDesktop('opening a tab from the floating tree uncovers it', (
    tester,
  ) async {
    final container = await pumpApp(tester, const Size(500, 700));
    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    final source = find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text('shop.sqlite'),
    );
    await tester.tap(source.first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(source.first);
    await tester.pumpAndSettle();
    expect(container.read(workspaceProvider).tabs, hasLength(2));
    expect(explorerOpen(tester), isFalse);
  });

  testDesktop('one pane floats at a time, and choosing a tab closes the '
      'column', (tester) async {
    final container = await pumpApp(tester, const Size(500, 700));
    await tester.tap(tabColumnToggle);
    await tester.pumpAndSettle();
    expect(container.read(floatingPaneProvider), Pane.tabColumn);

    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    expect(container.read(floatingPaneProvider), Pane.explorer);

    await tester.tap(explorerToggle);
    await tester.pumpAndSettle();
    await tester.tap(tabColumnToggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.terminal));
    await tester.pumpAndSettle();
    expect(container.read(floatingPaneProvider), isNull);
  });

  for (final placement in TabPlacement.values) {
    for (final size in const [
      Size(700, 600),
      Size(500, 500),
      WindowGeometry.minimumSize,
    ]) {
      testDesktop('nothing overflows at ${size.width.toInt()}×'
          '${size.height.toInt()}, tabs ${placement.name}', (tester) async {
        db.setSetting('tab_placement', placement.name);
        // As narrow as the pane goes.
        db.setSetting('pane_size.explorer', '160');
        final container = await pumpApp(tester, size);
        final workspace = container.read(workspaceProvider.notifier);
        final profile = db.profiles().single;
        // A layout overflow is reported as an exception.
        void check(String what) =>
            expect(tester.takeException(), isNull, reason: what);
        check('console');
        workspace.openTable(profile, 'people');
        await tester.pumpAndSettle();
        check('table');
        workspace.openStructure(profile, 'people');
        await tester.pumpAndSettle();
        expect(find.byType(StructureView), findsOneWidget);
        check('structure');
        workspace.openSettings();
        await tester.pumpAndSettle();
        check('settings');
        for (final category in SettingsCategory.values) {
          // In the strip the folded categories leave.
          await tester.tap(
            find.descendant(
              of: find.byType(SettingsPage),
              matching: find.widgetWithIcon(IconButton, category.icon),
            ),
          );
          await tester.pumpAndSettle();
          check('settings: ${category.name}');
        }
        await tester.tap(explorerToggle);
        await tester.pumpAndSettle();
        check('explorer');
      });
    }
  }
}
