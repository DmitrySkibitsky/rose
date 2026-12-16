import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import 'fake_connection.dart';

/// The app runs on Linux, and the SQL editor takes another code path on
/// mobile platforms (the test default), so these tests run as desktop.
void testDesktop(String description, WidgetTesterCallback body) =>
    testWidgets(description, body, variant: TargetPlatformVariant.only(.linux));

/// A tab's title; the settings tab's is the interface language's.
extension TabTitle on WorkspaceTab {
  String get title => switch (this) {
    ConnectionTab(:final title) => title,
    SettingsTab() => 'Settings',
  };
}

late FakeConnection fake;
late AppDatabase db;
late MemorySecretStore secrets;

/// While set, connections opened by [pumpApp]'s opener wait for it.
Completer<void>? connecting;

/// Registers the set-up of every workspace test: a fresh fake connection,
/// app database and keyring.
void setUpWorkspace() {
  setUp(() {
    fake = FakeConnection()
      ..objects = const [
        SchemaObject('people', .table),
        SchemaObject('top_people', .view),
      ]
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
            ColumnInfo(
              name: 'name',
              declaredType: 'TEXT',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [
            IndexInfo(name: 'people_name', unique: true, columns: ['name']),
          ],
        ),
      };
    connecting = null;
    db = AppDatabase.inMemory();
    // Tests that do not choose a placement keep the one they were laid out
    // for, whatever the default.
    db.setSetting('tab_placement', TabPlacement.top.name);
    secrets = MemorySecretStore();
  });

  tearDown(() => db.close());
}

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String? database = '/data/shop.sqlite',
  List<Override> overrides = const [],
  double scale = 1,
}) async {
  // Wide enough for the explorer, a tab's content and the tab column at
  // their default widths, whatever the scale.
  tester.view.physicalSize = Size(1600 * math.max(1, scale), 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...appOverrides(db),
        secretStoreProvider.overrideWithValue(secrets),
        connectionOpenerProvider.overrideWithValue((
          _, {
          password,
          sshSecret,
        }) async {
          await connecting?.future;
          return fake;
        }),
        ...overrides,
      ],
      child: MaterialApp(
        builder: (_, child) => UiScale(scale: scale, child: child!),
        home: WorkspacePage(initialDatabase: database),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(WorkspacePage)));
}

/// The arrows that open nodes of the database tree; the tables' and
/// the consoles' toolbars have the same icon for their next page.
Finder treeExpanders() => find.descendant(
  of: find.byType(ExplorerPanel),
  matching: find.byIcon(Icons.chevron_right),
);

Finder editor() => find.byType(CodeEditor);

CodeLineEditingController code(WidgetTester tester) =>
    tester.widget<CodeEditor>(editor()).controller!;

Future<void> typeSql(WidgetTester tester, String sql) async {
  code(tester).text = sql;
  await tester.pump();
}

/// Types [text] at the editor's caret as the platform's text input does:
/// completion opens only for typed text, not for text set in code. The
/// editor's text must have been set in code since the last call: the
/// text input knows only what the editor last sent it.
Future<void> typeIntoEditor(WidgetTester tester, String text) async {
  final input = tester.testTextInput;
  final client =
      (input.log
                  .lastWhere((call) => call.method == 'TextInput.setClient')
                  .arguments
              as List<Object?>)
          .first;
  final state = Map<String, dynamic>.from(
    input.log
            .lastWhere((call) => call.method == 'TextInput.setEditingState')
            .arguments
        as Map,
  );
  final old = state['text'] as String;
  final at = state['selectionExtent'] as int;
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.textInput.name,
    SystemChannels.textInput.codec.encodeMethodCall(
      MethodCall('TextInputClient.updateEditingStateWithDeltas', [
        client,
        {
          'deltas': [
            {
              'oldText': old,
              'deltaText': text,
              'deltaStart': at,
              'deltaEnd': at,
              'selectionBase': at + text.length,
              'selectionExtent': at + text.length,
              'selectionAffinity': 'TextAffinity.downstream',
              'selectionIsDirectional': false,
              'composingBase': -1,
              'composingExtent': -1,
            },
          ],
        },
      ]),
    ),
    (_) {},
  );
  await tester.pump();
}

Future<void> pressCtrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<void> doubleClick(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Lets file reads and writes started by the app finish: they complete
/// outside the test's fake time, one step per pump.
Future<void> realIo(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
