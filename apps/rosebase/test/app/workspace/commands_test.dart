import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/branding.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('commands', () {
    Future<void> press(
      WidgetTester tester,
      LogicalKeyboardKey key, {
      bool control = false,
      bool alt = false,
    }) async {
      final modifiers = [
        if (control) LogicalKeyboardKey.controlLeft,
        if (alt) LogicalKeyboardKey.altLeft,
      ];
      for (final m in modifiers) {
        await tester.sendKeyDownEvent(m);
      }
      await tester.sendKeyEvent(key);
      for (final m in modifiers.reversed) {
        await tester.sendKeyUpEvent(m);
      }
      await tester.pumpAndSettle();
    }

    testDesktop('Ctrl+T opens another console on the same data source', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      final tabs = container.read(workspaceProvider).tabs;
      expect(tabs.map((t) => t.title), ['shop.sqlite', 'shop.sqlite (2)']);
      expect(container.read(workspaceProvider).activeId, tabs.last.id);
    });

    testDesktop('a database handed over by the Flatpak portal is refused', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        database: '/run/user/1000/doc/ba967daa/shop.sqlite',
      );
      expect(container.read(workspaceProvider).tabs, isEmpty);
      expect(container.read(profilesProvider), isEmpty);
      expect(find.textContaining('flatpak override'), findsOneWidget);
    });

    testDesktop('Alt+arrows switch tabs and Ctrl+F4 closes one', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      final tabs = container.read(workspaceProvider).tabs;
      await press(tester, LogicalKeyboardKey.arrowLeft, alt: true);
      expect(container.read(workspaceProvider).activeId, tabs.first.id);
      await press(tester, LogicalKeyboardKey.arrowRight, alt: true);
      expect(container.read(workspaceProvider).activeId, tabs.last.id);
      await press(tester, LogicalKeyboardKey.f4, control: true);
      expect(container.read(workspaceProvider).tabs.single.id, tabs.first.id);
    });

    testDesktop('the active console takes the keyboard', (tester) async {
      await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pump();
      final editors = tester.widgetList<CodeEditor>(editor()).toList();
      expect(editors.last.focusNode!.hasFocus, isTrue);
    });

    testDesktop('Ctrl+F5 reloads the schema of the current data source', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      final reads = fake.schemaReads;
      await press(tester, LogicalKeyboardKey.f5, control: true);
      expect(fake.schemaReads, reads + 1);
    });

    testDesktop('commands keep working after a click outside the editor', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.tap(find.text(appName));
      await tester.pump();
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      expect(container.read(workspaceProvider).tabs, hasLength(2));
    });

    testDesktop('commands work with no tab open inside the app scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      db.saveProfile(ConnectionProfile.sqliteFile('/data/crm.sqlite'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password, sshSecret}) async => fake,
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => UiScale(scale: 1, child: child!),
            home: const WorkspacePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WorkspacePage)),
      );
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      expect(container.read(workspaceProvider).active?.title, 'crm.sqlite');
    });

    for (final placement in TabPlacement.values) {
      testDesktop('the settings button is there with no tab open '
          '(${placement.name})', (tester) async {
        db.setSetting('tab_placement', placement.name);
        final container = await pumpApp(tester, database: null);
        expect(container.read(workspaceProvider).tabs, isEmpty);
        expect(find.textContaining('Double-click a data source'), findsOne);
        expect(find.text('No matching tabs'), findsNothing);
        await tester.tap(find.byTooltip('Settings (Ctrl+Alt+S)'));
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).active, isA<SettingsTab>());
      });
    }

    testDesktop('commands work with no tab open', (tester) async {
      final container = await pumpApp(tester, database: null);
      ProfilesNotifier profiles() => container.read(profilesProvider.notifier);
      profiles().addSqliteFile('/data/crm.sqlite');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyT, control: true);
      expect(container.read(workspaceProvider).active!.title, 'crm.sqlite');
    });
  });
}
