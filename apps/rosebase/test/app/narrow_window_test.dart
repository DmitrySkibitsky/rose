import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/query/rows_toolbar.dart';
import 'package:rosebase/features/settings/settings_catalog.dart';
import 'package:rosebase/features/settings/settings_page.dart';
import 'package:rosebase/features/structure/structure_view.dart';
import 'package:rosebase/state/app_spec.dart';
import 'package:rosebase/state/connection_providers.dart';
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

  for (final placement in TabPlacement.values) {
    for (final size in [rosebaseSpec.minimumWindowSize]) {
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
        final rows = find.byType(RowsToolbar);
        expect(
          tester.getSize(rows).width,
          greaterThanOrEqualTo(
            WorkspaceTabs.contentMinWidth(tester.element(rows)),
          ),
          reason: 'the content keeps its least width',
        );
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
      });
    }
  }
}
