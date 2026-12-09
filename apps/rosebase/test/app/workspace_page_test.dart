import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_shell/app_version.dart';
import 'package:rose_shell/system_fonts.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/color_themes.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/panel.dart';
import 'package:rose_ui/tree_view.dart';
import 'package:rose_ui/ui_scale.dart';
import 'package:rosebase/app/branding.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/transposed_table.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/editor/completion_field.dart';
import 'package:rosebase/features/editor/completion_list.dart';
import 'package:rosebase/features/editor/sql_editor.dart';
import 'package:rosebase/features/editor/sql_highlight.dart';
import 'package:rosebase/features/editor/statement_marks.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/features/explorer/schema_picker.dart';
import 'package:rosebase/features/query/console_view.dart';
import 'package:rosebase/features/query/rows_toolbar.dart';
import 'package:rosebase/features/query/table_data_view.dart';
import 'package:rosebase/features/query/table_panel.dart';
import 'package:rosebase/features/results/result_side_panel.dart';
import 'package:rosebase/features/settings/font_choice.dart';
import 'package:rosebase/features/settings/settings_catalog.dart';
import 'package:rosebase/features/settings/settings_page.dart';
import 'package:rosebase/features/structure/structure_view.dart';
import 'package:rosebase/grid/cell_editor.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/grid/temporal_picker.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/main.dart' show RosebaseApp;
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/structure_editor.dart';
import 'package:rosebase/state/table_editor.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../features/query/fake_connection.dart';
import '../grid/data_grid_test.dart' show cellCenter;

/// The app runs on Linux, and the SQL editor takes another code path on
/// mobile platforms (the test default), so these tests run as desktop.
void testDesktop(String description, WidgetTesterCallback body) => testWidgets(
  description,
  body,
  variant: TargetPlatformVariant.only(TargetPlatform.linux),
);

/// A tab's title; the settings tab's is the interface language's.
extension on WorkspaceTab {
  String get title => switch (this) {
    ConnectionTab(:final title) => title,
    SettingsTab() => 'Settings',
  };
}

void main() {
  late FakeConnection fake;
  late AppDatabase db;
  late MemorySecretStore secrets;

  /// While set, connections opened by [pumpApp]'s opener wait for it.
  Completer<void>? connecting;

  setUp(() {
    fake = FakeConnection()
      ..objects = const [
        SchemaObject('people', SchemaObjectKind.table),
        SchemaObject('top_people', SchemaObjectKind.view),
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

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    String? database = '/data/shop.sqlite',
    List<Override> overrides = const [],
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(db),
          secretStoreProvider.overrideWithValue(secrets),
          connectionOpenerProvider.overrideWithValue((_, {password}) async {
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
    return ProviderScope.containerOf(
      tester.element(find.byType(WorkspacePage)),
    );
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

  group('console', () {
    testDesktop('a database name completes to the tables in it', (
      tester,
    ) async {
      fake
        ..schemas = const ['crm', 'shop']
        ..objects = const [
          SchemaObject('leads', SchemaObjectKind.table, schema: 'crm'),
          SchemaObject('orders', SchemaObjectKind.table, schema: 'shop'),
        ];
      await pumpApp(tester);
      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SELECT * FROM cr');
      await tester.pumpAndSettle();
      final list = find.byType(CompletionList);
      expect(find.descendant(of: list, matching: find.text('crm')), findsOne);

      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SELECT * FROM crm.');
      await tester.pumpAndSettle();
      expect(find.descendant(of: list, matching: find.text('leads')), findsOne);
      expect(
        find.descendant(of: list, matching: find.text('orders')),
        findsNothing,
      );
    });

    testDesktop('completions show in a list as large as they need', (
      tester,
    ) async {
      await pumpApp(tester);
      code(tester).text = '';
      await tester.pump();
      await typeIntoEditor(tester, 'SEL');
      await tester.pumpAndSettle();
      final list = find.byType(CompletionList);
      expect(list, findsOneWidget);
      expect(
        find.descendant(of: list, matching: find.text('SELECT')),
        findsOneWidget,
      );
      final size = tester.getSize(list);
      expect(size.width, lessThan(450));
      expect(size.height, lessThan(100));
    });

    testDesktop('a file given on start is saved and opened in a console', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      expect(db.profiles().single.path, '/data/shop.sqlite');
      expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      expect(code(tester).text, contains('sqlite_master'));
      expect(find.text('Run a query with Ctrl+Enter'), findsOneWidget);
    });

    testDesktop('the first console takes the keyboard on start', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);
    });

    testDesktop('a saved data source can be named on start', (tester) async {
      db.saveProfile(
        const ConnectionProfile(
          id: 'pg:1',
          name: 'prod',
          driver: DriverKind.postgres,
          host: 'h',
          port: 5432,
          database: 'd',
          user: 'u',
        ),
      );
      final container = await pumpApp(tester, database: 'prod');
      expect(container.read(workspaceProvider).activeProfile!.id, 'pg:1');
      expect(db.profiles(), hasLength(1));
    });

    testDesktop('Ctrl+Enter runs the editor text and shows the rows', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT * FROM people');

      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])));
      fake.finish(rows: 2);
      await tester.pumpAndSettle();
      expect(find.byType(DataGrid), findsOneWidget);
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2'), findsOneWidget);
    });

    testDesktop('each statement run shows its outcome and time', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'DELETE FROM a;\nDELETE FROM b;');
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake
        ..emit(
          const QueryStatementFinished(
            start: 0,
            end: 14,
            elapsed: Duration(milliseconds: 37),
          ),
        )
        ..emit(
          const QueryStatementFinished(
            start: 15,
            end: 29,
            elapsed: Duration(milliseconds: 8),
          ),
        )
        ..finish(affected: 2);
      await tester.pumpAndSettle();

      Finder painted<T>() =>
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is T);
      // One check per statement, in the gutter; a time after each.
      expect(
        painted<OutcomePainter>(),
        paints
          ..paragraph()
          ..paragraph(),
      );
      expect(
        painted<StatementTimePainter>(),
        paints
          ..paragraph()
          ..paragraph(),
      );

      // An edited statement loses its marks.
      code(tester).text = 'DELETE FROM a;\nDELETE FROM c;';
      await tester.pump();
      expect(painted<StatementTimePainter>(), paints..paragraph());
      expect(
        painted<StatementTimePainter>(),
        isNot(
          paints
            ..paragraph()
            ..paragraph(),
        ),
      );
    });

    testDesktop('only the selection runs when there is one', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1; SELECT 2; SELECT 3;');
      code(tester).selectRange(10, 19);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT 2;');
    });

    testDesktop('without a selection the statement at the caret runs', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;\nSELECT 3;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 3,
      );
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELECT 2;');
    });

    testDesktop('Ctrl+Shift+Enter runs the whole script', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(fake.lastSql, 'SELECT 1;\nSELECT 2;');
    });

    testDesktop('an error shows its position and selects the token', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELEC 2;');
      code(tester).selection = const CodeLineSelection.collapsed(
        index: 1,
        offset: 0,
      );
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      expect(fake.lastSql, 'SELEC 2;');
      // Offsets are in the executed statement, which starts at 10.
      fake.fail(
        const SqlError(
          'near "SELEC": syntax error',
          offset: 0,
          statementStart: 0,
          statementEnd: 8,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Error at line 2, column 1'), findsOneWidget);
      final alert = tester.widget<Alert>(find.byType(Alert));
      expect(alert.kind, AlertKind.error);
      expect(alert.message, 'near "SELEC": syntax error');
      expect(
        code(tester).selection,
        const CodeLineSelection(
          baseIndex: 1,
          baseOffset: 0,
          extentIndex: 1,
          extentOffset: 5,
        ),
      );
    });

    testDesktop('Ctrl+H finds a past query and inserts it', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people WHERE id = 7');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake.finish();
      await tester.pumpAndSettle();
      await typeSql(tester, '');

      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      final search = find.byWidgetPredicate(
        (w) => w is TextField && w.focusNode?.debugLabel == 'history search',
      );
      expect(tester.widget<TextField>(search).focusNode!.hasFocus, isTrue);
      await tester.enterText(search, 'id = 7');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(code(tester).text, 'SELECT * FROM people WHERE id = 7');
    });

    testDesktop('the history shows a chosen query whole, highlighted', (
      tester,
    ) async {
      await pumpApp(tester);
      const long =
          'SELECT id, name FROM people\nWHERE name LIKE \'A%\'\nORDER BY id';
      await typeSql(tester, long);
      await tester.tap(find.byIcon(Icons.fast_forward));
      await tester.pump();
      fake.finish();
      await tester.pumpAndSettle();
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      final whole = find.byWidgetPredicate(
        (w) => w is SelectableText && w.textSpan?.toPlainText() == long,
      );
      expect(whole, findsOneWidget);
      // Keywords are coloured: the text is more than one span.
      expect(
        tester.widget<SelectableText>(whole).textSpan!.children,
        isNotEmpty,
      );
      expect(
        find.text(
          "SELECT id, name FROM people WHERE name LIKE 'A%' ORDER BY id",
        ),
        findsOneWidget,
      );
    });

    testDesktop('a console pages through the rows it read, and filters', (
      tester,
    ) async {
      db.setSetting('page_size', '2');
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people;');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..emit(const QueryPaused(2));
      await tester.pumpAndSettle();
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2+'), findsOneWidget);

      await tester.tap(find.byTooltip('Next page'));
      await tester.pump();
      expect(fake.fetches, [2]);
      fake
        ..emit(QueryRows(people([(3, 'Cy'), (4, 'Di')])))
        ..emit(const QueryPaused(4));
      await tester.pumpAndSettle();
      expect(find.text('3-4'), findsOneWidget);
      final shown = tester.widget<DataGrid>(find.byType(DataGrid)).data;
      expect((shown.rowCount, shown.format(0, 1)), (2, 'Cy'));
      expect(fake.executed, ['SELECT * FROM people;']);

      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      // The paused result is closed first, as a driver does on cancel.
      expect(fake.cancels, 1);
      fake.finish(cancelled: true);
      await tester.pumpAndSettle();
      expect(
        fake.lastSql,
        'SELECT * FROM (\nSELECT * FROM people\n) q WHERE id > 1',
      );
    });

    testDesktop('a console\'s sort icons show the ORDER BY it applied', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      Future<void> answer() async {
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
          ..finish(rows: 2);
        await tester.pumpAndSettle();
      }

      await answer();
      List<ColumnSort?>? sorts() =>
          tester.widget<DataGrid>(find.byType(DataGrid)).columnSorts;
      expect(sorts(), [null, null]);

      Future<void> clickSort(int column) async {
        final render = tester.allRenderObjects
            .whereType<RenderDataGrid>()
            .single;
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth + render.sortIconLeft(column) + 2,
              render.style.headerHeight / 2,
            ),
          ),
        );
        await tester.pump();
        await answer();
      }

      await clickSort(1);
      expect(sorts(), [
        null,
        (direction: SortDirection.ascending, order: null),
      ]);
      await clickSort(1);
      expect(sorts(), [
        null,
        (direction: SortDirection.descending, order: null),
      ]);
    });

    testDesktop('a result that cannot be read again has no filter', (
      tester,
    ) async {
      await pumpApp(tester);
      await typeSql(tester, 'INSERT INTO t VALUES (1) RETURNING *');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['a']))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'WHERE'), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Reload'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testDesktop('Ctrl+F2 stops a running query', (tester) async {
      await pumpApp(tester);
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await pressCtrl(tester, LogicalKeyboardKey.f2);
      expect(fake.cancels, 1);
    });
  });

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
              (_, {password}) async => fake,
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

  group('settings', () {
    // The hint stays in the tree under typed text.
    Finder settingsSearch() => find.ancestor(
      of: find.text('Search settings'),
      matching: find.byType(TextField),
    );

    Future<void> openSettings(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testDesktop('Ctrl+Alt+S opens the settings in a tab of their own', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());
      expect(find.text('Settings'), findsOneWidget, reason: 'the tab');
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(db.setting('theme'), 'dark');

      container.read(workspaceProvider.notifier).cycle(1);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings (Ctrl+Alt+S)'));
      await tester.pumpAndSettle();
      final tabs = container.read(workspaceProvider).tabs;
      expect(tabs.whereType<SettingsTab>(), hasLength(1));
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());
    });

    testDesktop(
      'the categories are on the right, and the divider resizes them',
      (tester) async {
        await pumpApp(tester);
        await openSettings(tester);
        final handle = find.descendant(
          of: find.byType(SettingsPage),
          matching: find.byWidgetPredicate(
            (w) =>
                w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
          ),
        );
        double categories() =>
            tester.getSize(find.widgetWithText(NavItem, 'Appearance')).width;
        final before = categories();
        final drag = await tester.startGesture(
          tester.getCenter(handle),
          kind: PointerDeviceKind.mouse,
        );
        await drag.moveBy(const Offset(-80, 0));
        await drag.up();
        await tester.pumpAndSettle();
        expect(categories(), before + 80);
        expect(
          tester.getRect(find.widgetWithText(NavItem, 'Appearance')).left,
          greaterThan(tester.getRect(find.text('Theme')).right),
          reason: 'the categories are right of their settings',
        );
      },
    );

    testDesktop('the header names the release stage beside the app name', (
      tester,
    ) async {
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(
            const AppVersion('0.4.0-beta.2', buildNumber: '7'),
          ),
        ],
      );
      expect(find.text('Beta'), findsOneWidget);
      expect(
        tester.getRect(find.text('Beta')).left,
        greaterThan(tester.getRect(find.text(appName)).right),
      );
      expect(find.byTooltip('$appName 0.4.0-beta.2'), findsOneWidget);
    });

    testDesktop('a stable release shows no stage', (tester) async {
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(const AppVersion('1.0.0')),
        ],
      );
      expect(find.text(appName), findsOneWidget);
      for (final channel in ReleaseChannel.values) {
        if (channel.label case final label?) {
          expect(find.text(label), findsNothing);
        }
      }
    });

    testDesktop('the panes share their header height and inset', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      await pumpApp(tester);
      await openSettings(tester);
      final headers = [
        for (final element in find.byType(PanelHeader).evaluate())
          tester.getRect(find.byElementPredicate((e) => e == element)),
      ];
      // The tree, the settings' title and search, the tab column.
      expect(headers, hasLength(4));
      for (final header in headers) {
        expect(
          (header.top, header.bottom),
          (headers[0].top, headers[0].bottom),
        );
      }
      final body = headers[0].bottom + 1 + Panel.inset;
      Rect card(Finder content) => tester.getRect(
        find.ancestor(
          of: content,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                (w.decoration as BoxDecoration?)?.border != null,
          ),
        ),
      );
      expect(card(find.widgetWithText(NavItem, 'Appearance')).top, body);
      expect(
        tester.getRect(find.widgetWithText(TextField, 'Search tabs')).top,
        body,
      );
      final settings = card(find.text('Theme'));
      expect(settings.top, body);
      final title = tester.getRect(
        find.ancestor(
          of: find
              .descendant(
                of: find.byType(SettingsPage),
                matching: find.text('Appearance'),
              )
              .first,
          matching: find.byType(PanelHeader),
        ),
      );
      expect(settings.left, title.left + Panel.inset);
      expect(
        settings.right,
        title.right - Panel.inset,
        reason: 'the full width',
      );
    });

    testDesktop('the row of tabs ends level with the tree\'s band', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'top');
      await pumpApp(tester);
      final tree = tester.getRect(
        find.descendant(
          of: find.byType(ExplorerPanel),
          matching: find.byType(PanelHeader),
        ),
      );
      final console = tester.getRect(
        find
            .descendant(
              of: find.byType(ConsoleView),
              matching: find.byType(PanelHeader),
            )
            .first,
      );
      expect(console.top, tree.bottom + 1);
      expect(console.height, tree.height - WindowFrame.inset);
    });

    testDesktop('a narrow page puts the controls under their text', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      Rect rect(String text) => tester.getRect(find.text(text));
      final description =
          'Light or dark colours, or whichever the system '
          'uses.';
      expect(
        rect('System').center.dy,
        lessThan(rect(description).bottom),
        reason: 'beside the text',
      );

      final drag = await tester.startGesture(
        tester.getCenter(
          find.descendant(
            of: find.byType(SettingsPage),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is MouseRegion &&
                  w.cursor == SystemMouseCursors.resizeColumn,
            ),
          ),
        ),
        kind: PointerDeviceKind.mouse,
      );
      await drag.moveBy(const Offset(-2000, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(rect('System').top, greaterThan(rect(description).bottom));
      final card = find.ancestor(
        of: find.text('Theme'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              (w.decoration as BoxDecoration?)?.border != null,
        ),
      );
      expect(
        tester.getSize(card).width,
        greaterThanOrEqualTo(420),
        reason: 'the card keeps its smallest width',
      );
    });

    testDesktop('the settings show one category at a time', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Page size'), findsNothing);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      expect(find.text('Theme'), findsNothing);
      expect(find.text('Page size'), findsOneWidget);
    });

    testDesktop('a search keeps the categories and settings that match', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      // A hidden keyword: nothing shown says "zoom".
      await tester.enterText(settingsSearch(), 'zoom');
      await tester.pumpAndSettle();
      expect(find.text('Tabs'), findsNothing);
      expect(
        find.textContaining('Interface scale', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('Theme', findRichText: true), findsNothing);

      // An option of a setting in another category than the chosen one.
      await tester.enterText(settingsSearch(), 'Right');
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsNothing);
      expect(
        find.textContaining('Tab placement', findRichText: true),
        findsOneWidget,
      );

      await tester.enterText(settingsSearch(), 'nothing like it');
      await tester.pumpAndSettle();
      expect(find.text('No settings match "nothing like it"'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.textContaining('Theme', findRichText: true), findsOneWidget);
    });

    testDesktop('a table tab starts at the page size from the settings and '
        'can pick its own', (tester) async {
      final container = await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1,000'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('500').last);
      await tester.pumpAndSettle();
      expect(db.setting('page_size'), '500');

      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      expect(fake.lastSql, endsWith('\nLIMIT 501'));

      Finder item(String size) =>
          find.ancestor(of: find.text(size), matching: find.byType(InkWell));
      bool checked(String size) => find
          .descendant(of: item(size).first, matching: find.byIcon(Icons.check))
          .evaluate()
          .isNotEmpty;
      await tester.tap(find.byTooltip('Page size'));
      await tester.pumpAndSettle();
      expect(checked('500'), isTrue);
      expect(checked('100'), isFalse);
      await tester.tap(find.text('10,000'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Page size'));
      await tester.pumpAndSettle();
      expect(checked('10,000'), isTrue);
      expect(db.setting('page_size'), '500');
    });

    testDesktop('Ctrl+= and Ctrl+- zoom the interface, Ctrl+0 resets', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      double scale() => container.read(shellSettingsProvider).uiScale;
      Future<void> ctrl(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await ctrl(LogicalKeyboardKey.equal);
      await ctrl(LogicalKeyboardKey.equal);
      expect(scale(), 1.25);
      expect(db.setting('ui_scale'), '1.25');
      await ctrl(LogicalKeyboardKey.minus);
      expect(scale(), 1.1);
      await ctrl(LogicalKeyboardKey.digit0);
      expect(scale(), 1);
    });

    testDesktop('zooming keeps the console and its keyboard focus', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            connectionOpenerProvider.overrideWithValue(
              (_, {password}) async => fake,
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) => MaterialApp(
              builder: (context, child) => UiScale(
                scale: ref.watch(
                  shellSettingsProvider.select((s) => s.uiScale),
                ),
                child: child!,
              ),
              home: const WorkspacePage(initialDatabase: '/data/shop.sqlite'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await typeSql(tester, 'SELECT 42');
      tester.widget<CodeEditor>(editor()).focusNode!.requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      final field = tester.widget<CodeEditor>(editor());
      expect(field.controller!.text, 'SELECT 42');
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testDesktop('font size and row height reach the grid', (tester) async {
      final container = await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();

      container
          .read(dbSettingsProvider.notifier)
          .update(const DbSettings(fontSize: 16, rowHeight: 36));
      await tester.pumpAndSettle();
      final grid = tester.widget<DataGrid>(find.byType(DataGrid));
      expect((grid.fontSize, grid.rowHeight), (16.0, 36.0));
      final editorStyle = tester.widget<CodeEditor>(editor()).style!;
      expect(editorStyle.fontSize, 17);
    });

    testDesktop('a typed font size is saved, at most the largest one', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(NumberBox),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, '24');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(container.read(dbSettingsProvider).fontSize, 24);
      expect(db.setting('font_size'), '24.0');

      await tester.enterText(field, '99');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        container.read(dbSettingsProvider).fontSize,
        ShellSettings.maxFontSize,
      );
    });

    testDesktop('the interface font size leaves the data views alone', (
      tester,
    ) async {
      db.setSetting('ui_font_size', '21');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password}) async => fake,
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.element(find.byType(WorkspacePage));
      expect(Theme.of(page).textTheme.bodyMedium!.fontSize, 21);
      expect(
        tester.widget<CodeEditor>(editor()).style!.fontSize,
        DbSettings.defaultFontSize + 1,
      );
    });

    testDesktop('the desktop\'s fonts and the chosen ones reach the '
        'interface, the grid and the editor', (tester) async {
      db.setSetting('grid_font', 'Iosevka');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password}) async => fake,
            ),
            systemFontsProvider.overrideWithValue(
              const SystemFonts(interface: 'Inter', monospace: 'Fira Code'),
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();

      final page = tester.element(find.byType(WorkspacePage));
      expect(Theme.of(page).textTheme.bodyMedium!.fontFamily, 'Inter');
      expect(
        tester.widget<DataGrid>(find.byType(DataGrid)).fontFamily,
        'Iosevka',
      );
      expect(
        tester.widget<CodeEditor>(editor()).style!.fontFamily,
        'Fira Code',
      );
    });

    testDesktop('the interface follows the system language until the '
        'settings pick one', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('uk', 'UA')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password}) async => fake,
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WorkspacePage)),
      );
      final ukrainian = lookupAppLocalizations(const Locale('uk'));
      final russian = lookupAppLocalizations(const Locale('ru'));
      expect(
        container.read(shellSettingsProvider).language,
        AppLanguage.system,
      );
      expect(find.byTooltip(ukrainian.addDataSourceTooltip), findsOneWidget);

      container
          .read(shellSettingsProvider.notifier)
          .update(
            container
                .read(shellSettingsProvider)
                .copyWith(language: AppLanguage.russian),
          );
      await tester.pumpAndSettle();
      expect(find.byTooltip(russian.addDataSourceTooltip), findsOneWidget);
      expect(
        Localizations.localeOf(tester.element(find.byType(WorkspacePage))),
        const Locale('ru'),
      );
      expect(db.setting('language'), 'russian');
    });

    testDesktop('a font picked in the settings is saved', (tester) async {
      final container = await pumpApp(
        tester,
        overrides: [
          fontFamiliesProvider.overrideWith(
            (ref) async => const [
              FontFamily('DejaVu Sans Mono', monospace: true),
              FontFamily('Fira Code', monospace: true),
            ],
          ),
        ],
      );
      await openSettings(tester);
      await tester.tap(find.text('SQL editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FontChoice));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fira Code'));
      await tester.pumpAndSettle();
      expect(container.read(dbSettingsProvider).editorFont, 'Fira Code');
      expect(db.setting('editor_font'), 'Fira Code');
      expect(
        container.read(dbSettingsProvider).gridFont,
        isNull,
        reason: 'the other fonts stay the system\'s',
      );
    });

    testDesktop('a colour scheme picker offers the schemes of its theme '
        'only and saves the choice', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      final latte = find.text('Catppuccin Latte').evaluate().length;
      final dracula = find.text('Dracula').evaluate().length;
      await tester.tap(find.text('Everforest Light'));
      await tester.pumpAndSettle();
      expect(
        find.text('Catppuccin Latte').evaluate().length,
        greaterThan(latte),
      );
      expect(
        find.text('Dracula').evaluate().length,
        dracula,
        reason: 'the open menu adds no dark scheme',
      );

      await tester.tap(find.text('Catppuccin Latte').last);
      await tester.pumpAndSettle();
      expect(db.setting('light_color_theme'), 'catppuccinLatte');
      expect(db.setting('dark_color_theme'), 'everforestDark');
    });

    testDesktop('the app takes the colour scheme of the theme in use', (
      tester,
    ) async {
      db
        ..setSetting('theme', 'dark')
        ..setSetting('dark_color_theme', 'dracula')
        ..setSetting('light_color_theme', 'solarizedLight');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
          ],
          child: const RosebaseApp(),
        ),
      );
      await tester.pumpAndSettle();
      BuildContext page() => tester.element(find.byType(WorkspacePage));
      Color surface() => Theme.of(page()).colorScheme.surface;
      expect(surface(), ColorTheme.dracula.palette.background);

      final settings = ProviderScope.containerOf(page())
          .read(shellSettingsProvider);
      ProviderScope.containerOf(page())
          .read(shellSettingsProvider.notifier)
          .update(settings.copyWith(themeMode: ThemeMode.light));
      await tester.pumpAndSettle();
      expect(surface(), ColorTheme.solarizedLight.palette.background);
    });

    group('keymap', () {
      Future<void> openKeymap(WidgetTester tester) async {
        await openSettings(tester);
        await tester.tap(find.widgetWithText(NavItem, 'Keymap'));
        await tester.pumpAndSettle();
      }

      Finder row(String command) =>
          find.byKey(ValueKey((SettingsCategory.keymap, command)));

      Future<void> press(
        WidgetTester tester,
        LogicalKeyboardKey key, {
        bool shift = false,
        PhysicalKeyboardKey? physicalKey,
      }) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyDownEvent(key, physicalKey: physicalKey);
        await tester.sendKeyUpEvent(key, physicalKey: physicalKey);
        if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      Future<void> record(WidgetTester tester, String command) async {
        await tester.tap(
          find.descendant(
            of: row(command),
            matching: find.byTooltip('Add a shortcut'),
          ),
        );
        await tester.pumpAndSettle();
      }

      testDesktop('a recorded shortcut runs its command and is saved', (
        tester,
      ) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        await record(tester, 'Query history');
        expect(find.text('Press a shortcut…'), findsOneWidget);
        await press(tester, LogicalKeyboardKey.keyK, shift: true);
        expect(
          find.descendant(
            of: row('Query history'),
            matching: find.text('Ctrl+Shift+K'),
          ),
          findsOneWidget,
        );
        expect(db.setting('keymap'), contains('control+shift+k'));
        expect(
          container
              .read(keymapProvider)
              .commandOf(
                const KeyCombo(ShortcutKey.k, control: true, shift: true),
              ),
          DbCommand.openHistory,
        );

        await tester.tap(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Remove Ctrl+H'),
          ),
        );
        await tester.pumpAndSettle();
        expect(container.read(keymapProvider).of(DbCommand.openHistory), [
          const KeyCombo(ShortcutKey.k, control: true, shift: true),
        ]);
        await tester.tap(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Restore the default shortcuts'),
          ),
        );
        await tester.pumpAndSettle();
        expect(container.read(keymapProvider), defaultKeymap);
        expect(db.setting('keymap'), '{}');
      });

      testDesktop('a shortcut of another command is refused until it is '
          'reassigned, under any keyboard layout', (tester) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        final tabs = container.read(workspaceProvider).tabs.length;
        await record(tester, 'New console');
        // Ctrl with the key at W, which types a comma on a Dvorak layout.
        await press(
          tester,
          LogicalKeyboardKey.comma,
          physicalKey: PhysicalKeyboardKey.keyW,
        );
        expect(
          container.read(workspaceProvider).active,
          isA<SettingsTab>(),
          reason: 'recording keeps Ctrl+W from closing the tab',
        );
        expect(
          find.text('Ctrl+W is already bound to “Close tab”.'),
          findsOneWidget,
        );
        expect(container.read(keymapProvider), defaultKeymap);

        await tester.tap(find.text('Reassign'));
        await tester.pumpAndSettle();
        final keymap = container.read(keymapProvider);
        expect(keymap.of(CommonCommand.closeTab), [
          const KeyCombo(ShortcutKey.f4, control: true),
        ]);
        expect(
          keymap.commandOf(const KeyCombo(ShortcutKey.w, control: true)),
          DbCommand.newConsole,
        );

        await press(tester, LogicalKeyboardKey.keyW);
        expect(container.read(workspaceProvider).tabs, hasLength(tabs + 1));
        expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      });

      testDesktop('a key that would type is refused', (tester) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        await record(tester, 'Run');
        await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
        await tester.pumpAndSettle();
        expect(find.text('Q needs Ctrl, Alt or Super'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Press a shortcut…'), findsNothing);
        expect(container.read(keymapProvider), defaultKeymap);
      });

      testDesktop('a pressed shortcut finds the command bound to it', (
        tester,
      ) async {
        await pumpApp(tester);
        await openSettings(tester);
        await tester.tap(find.byTooltip('Find an action by its shortcut'));
        await tester.pumpAndSettle();
        expect(find.text('Press a shortcut…'), findsOneWidget);
        await press(tester, LogicalKeyboardKey.keyW);
        expect(find.text('Ctrl+W'), findsWidgets);
        final shown = [
          for (final title in ['Close tab', 'New console', 'Theme'])
            if (row(title).evaluate().isNotEmpty ||
                find.text(title).evaluate().isNotEmpty)
              title,
        ];
        expect(shown, ['Close tab']);

        await press(tester, LogicalKeyboardKey.keyQ);
        expect(find.text('No action is bound to Ctrl+Q'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(settingsSearch(), findsOneWidget);
        expect(find.text('Theme'), findsOneWidget);
      });
    });
  });

  group('server sources', () {
    Finder field(String label) => find.widgetWithText(TextField, label);

    testDesktop('a new source is tested, saved and shown in the tree', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PostgreSQL…'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Host'), 'db.local');
      await tester.enterText(field('Database'), 'shop');
      await tester.enterText(field('User'), 'reader');
      await tester.enterText(field('Password'), 'secret');
      await tester.tap(find.text('Test connection'));
      await tester.pump();
      expect(fake.lastSql, 'SHOW server_version');
      final version = ResultChunkBuilder(['server_version']);
      version.columns[0].addText('17.12');
      fake
        ..emit(const QueryColumns(['server_version']))
        ..emit(QueryRows(version.build()));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.text('Connected · PostgreSQL 17.12'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = db.profiles().single;
      expect(
        (saved.driver, saved.host, saved.port, saved.database, saved.user),
        (DriverKind.postgres, 'db.local', 5432, 'shop', 'reader'),
      );
      expect(await secrets.read(saved.passwordKey), 'secret');
      expect(find.text('reader@db.local/shop'), findsOneWidget);
      expect(find.text('reader@db.local:5432/shop'), findsOneWidget);
    });

    testDesktop('missing fields are named instead of saving', (tester) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PostgreSQL…'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Database'), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Fill in: Database, User'), findsOneWidget);
      expect(db.profiles(), isEmpty);
    });

    testDesktop('a MariaDB source needs no database', (tester) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MariaDB…'));
      await tester.pumpAndSettle();
      expect(find.text('New MariaDB source'), findsOneWidget);
      expect(field('Default schema'), findsNothing);

      await tester.enterText(field('Host'), 'db.local');
      await tester.enterText(field('User'), 'reader');
      await tester.tap(find.text('Test connection'));
      await tester.pump();
      expect(fake.lastSql, 'SELECT VERSION()');
      final version = ResultChunkBuilder(['VERSION()']);
      version.columns[0].addText('11.4.13-MariaDB');
      fake
        ..emit(const QueryColumns(['VERSION()']))
        ..emit(QueryRows(version.build()));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.text('Connected · MariaDB 11.4.13-MariaDB'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = db.profiles().single;
      expect(
        (saved.driver, saved.port, saved.database, saved.searchPath),
        (DriverKind.mariadb, 3306, null, null),
      );
      expect(find.text('reader@db.local:3306'), findsOneWidget);
    });
  });

  group('tabs', () {
    Future<ProviderContainer> openTables(
      WidgetTester tester,
      List<String> names, {
      double scale = 1,
    }) async {
      final container = await pumpApp(tester, scale: scale);
      final workspace = container.read(workspaceProvider.notifier);
      final profile = db.profiles().single;
      for (final name in names) {
        workspace.openTable(profile, name);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      return container;
    }

    Rect visibleArea(WidgetTester tester) =>
        tester.getRect(find.byType(WorkspaceTabs));

    testDesktop('a row of many tabs scrolls to the active one and by wheel', (
      tester,
    ) async {
      final names = [for (var i = 0; i < 40; i++) 'table_$i'];
      final container = await openTables(tester, names);
      final strip = visibleArea(tester);
      expect(
        strip.contains(tester.getCenter(find.text('table_39'))),
        isTrue,
        reason: 'the active tab is scrolled into view',
      );
      expect(find.text('table_0').hitTestable(), findsNothing);

      final list = find
          .ancestor(
            of: find.text('table_39'),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)),
      );
      final before = scrollable.position.pixels;
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: tester.getCenter(find.text('table_39')),
          scrollDelta: const Offset(0, -300),
        ),
      );
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, before - 300);

      await tester.tap(find.byTooltip('All tabs'));
      await tester.pumpAndSettle();
      // The list opens at the active tab; typing finds the first one.
      await tester.enterText(
        find.ancestor(
          of: find.text('Search'),
          matching: find.byType(TextField),
        ),
        'table_0',
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        (container.read(workspaceProvider).active! as TableTab).table,
        'table_0',
      );
      expect(strip.contains(tester.getCenter(find.text('table_0'))), isTrue);
    });

    for (final placement in ['top', 'right']) {
      testDesktop('pinned tabs stay in view while the others scroll '
          '($placement)', (tester) async {
        db.setSetting('tab_placement', placement);
        final names = [for (var i = 0; i < 60; i++) 'table_$i'];
        final container = await openTables(tester, names);
        final workspace = container.read(workspaceProvider.notifier);
        String idOf(String name) => container
            .read(workspaceProvider)
            .tabs
            .whereType<TableTab>()
            .firstWhere((t) => t.table == name)
            .id;
        workspace
          ..pin(idOf('table_0'))
          ..pin(idOf('table_1'))
          ..activate(idOf('table_59'));
        await tester.pumpAndSettle();

        expect(find.text('table_59').hitTestable(), findsOneWidget);
        expect(
          find.text('table_2').hitTestable(),
          findsNothing,
          reason: 'the unpinned tabs scrolled',
        );
        for (final name in ['table_0', 'table_1']) {
          expect(find.text(name).hitTestable(), findsOneWidget);
        }
        await tester.tap(find.text('table_1'));
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).activeId, idOf('table_1'));
        expect(
          find.text('table_59').hitTestable(),
          findsOneWidget,
          reason: 'a pinned tab is shown without scrolling the others',
        );

        final pinnedEnd = tester.getRect(find.text('table_1'));
        final outline = Theme.of(tester.element(find.byType(WorkspaceTabs)))
            .colorScheme
            .outlineVariant;
        // The line across the scrolling tabs' start: one pixel thick.
        Iterable<Rect> lines() => tester
            .widgetList<ColoredBox>(
              find.descendant(
                of: find.byType(WorkspaceTabs),
                matching: find.byType(ColoredBox),
              ),
            )
            .where((box) => box.color == outline)
            .map((box) => tester.getRect(find.byWidget(box)))
            .where(
              (r) => placement == 'top'
                  ? r.width == 1 &&
                        r.top <= pinnedEnd.top &&
                        r.bottom >= pinnedEnd.bottom
                  : r.height == 1 &&
                        r.left <= pinnedEnd.left &&
                        r.right >= pinnedEnd.right,
            );
        expect(lines(), hasLength(1), reason: 'the others are scrolled');
        expect(
          placement == 'top' ? lines().single.left : lines().single.top,
          greaterThan(placement == 'top' ? pinnedEnd.right : pinnedEnd.bottom),
          reason: 'after the pinned tabs',
        );

        final scrollable = tester.state<ScrollableState>(
          find
              .ancestor(
                of: find.text('table_59'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        // The first unpinned tab, after the two pinned ones.
        workspace.activate(container.read(workspaceProvider).tabs[2].id);
        await tester.pumpAndSettle();
        expect(scrollable.position.pixels, lessThan(10));
        expect(lines(), isEmpty, reason: 'nothing has scrolled under it');
      });
    }

    for (final placement in ['top', 'right']) {
      testDesktop('the wheel glides the tabs, adding up ticks ($placement)', (
        tester,
      ) async {
        db.setSetting('tab_placement', placement);
        await openTables(tester, [for (var i = 0; i < 60; i++) 'table_$i']);
        final scrollable = tester.state<ScrollableState>(
          find
              .ancestor(
                of: find.text('table_59'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final before = scrollable.position.pixels;
        // A point that stays over the tabs while they move.
        final over = tester.getCenter(find.byWidget(scrollable.widget));
        void tick() => tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: over,
            scrollDelta: const Offset(0, -100),
          ),
        );

        tick();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        final midway = scrollable.position.pixels;
        expect(midway, lessThan(before));
        expect(midway, greaterThan(before - 100), reason: 'not a jump');
        tick();
        await tester.pumpAndSettle();
        expect(scrollable.position.pixels, before - 200);
      });
    }

    testDesktop('tabs on the right are as wide as the first one needs', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      await openTables(tester, [
        'people',
        'a_table_with_a_name_much_longer_than_the_first_one',
      ]);
      final column = tester.getRect(
        find
            .ancestor(
              of: find.text('people'),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      expect(column.right, visibleArea(tester).right);
      expect(column.width, lessThan(visibleArea(tester).width / 3));

      Finder tip(String text) =>
          find.ancestor(of: find.text(text), matching: find.byType(Tooltip));
      // The first tab is the console opened on start.
      expect(tip('shop.sqlite'), findsNothing);
      expect(tip('people'), findsNothing);
      expect(
        tester
            .widget<Tooltip>(
              tip('a_table_with_a_name_much_longer_than_the_first_one'),
            )
            .message,
        'a_table_with_a_name_much_longer_than_the_first_one',
      );
    });

    Finder tabText(String text) => find.descendant(
      of: find.byType(WorkspaceTabs),
      matching: find.text(text),
    );

    String? activeTable(ProviderContainer container) =>
        switch (container.read(workspaceProvider).active) {
          TableTab(:final table) => table,
          _ => null,
        };

    for (final placement in TabPlacement.values) {
      testDesktop('the tab list takes the keyboard: arrows, search, Enter '
          '(${placement.name})', (tester) async {
        db.setSetting('tab_placement', placement.name);
        final container = await openTables(tester, [
          'orders',
          'order_items',
          'people',
        ]);
        await tester.tap(tabText('orders'));
        await tester.pumpAndSettle();
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'workspace tabs',
        );
        expect(activeTable(container), 'orders');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(activeTable(container), 'order_items');
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'workspace tabs',
          reason: 'switching keeps the keyboard in the list',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).active, isA<ConsoleTab>());

        // Typing finds a tab; arrows then go from match to match.
        for (final key in [
          LogicalKeyboardKey.keyP,
          LogicalKeyboardKey.keyE,
          LogicalKeyboardKey.keyO,
        ]) {
          await tester.sendKeyEvent(key);
        }
        await tester.pumpAndSettle();
        expect(tabText('peo'), findsOneWidget);
        expect(activeTable(container), 'people');
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(
          container.read(workspaceProvider).active,
          isA<ConsoleTab>(),
          reason: 'shop.sqlite has a p and an e; the order tables have no p',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(tabText('pe'), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        final editors = tester.widgetList<CodeEditor>(editor()).toList();
        expect(editors.single.focusNode!.hasFocus, isTrue);
      });
    }

    Finder tabSearch() => find.widgetWithText(TextField, 'Search tabs');

    Finder settingsButton() => find.byTooltip('Settings (Ctrl+Alt+S)');

    testDesktop('tabs on the right have the settings over them, in line with '
        'the toolbar, and a search field under it', (tester) async {
      db.setSetting('tab_placement', 'right');
      await openTables(tester, ['orders']);
      final header = tester.getRect(
        find.ancestor(of: settingsButton(), matching: find.byType(PanelHeader)),
      );
      final toolbarLine = tester.getRect(
        find
            .descendant(
              of: find.byType(TableDataView),
              matching: find.byType(Divider),
            )
            .first,
      );
      expect(header.bottom, toolbarLine.top);
      expect(header.right, tester.getRect(find.byType(WorkspaceTabs)).right);
      expect(
        tester.getRect(settingsButton()).right,
        greaterThan(header.right - 8),
        reason: 'at the right end',
      );
      expect(
        find.descendant(
          of: find.byType(ExplorerPanel),
          matching: settingsButton(),
        ),
        findsNothing,
      );

      final field = tester.getRect(tabSearch());
      expect(field.top, header.bottom + 1 + Panel.inset, reason: 'under it');
      expect(field.left, header.left + Panel.inset);
      expect(field.right, header.right - Panel.inset);
      final tab = tester.getRect(
        find
            .ancestor(
              of: tabText('shop.sqlite'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(tab.left, field.left, reason: 'the tiles line up with it');
      expect(tab.top - field.bottom, Panel.inset);
      final text = tester.getRect(
        find.descendant(of: tabSearch(), matching: find.byType(EditableText)),
      );
      expect(
        text.center.dy,
        moreOrLessEquals(field.center.dy, epsilon: 1),
        reason: 'the frame is as high as the field, the text in its middle',
      );
    });

    testDesktop('the search field finds tabs and keeps the keyboard', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      final container = await openTables(tester, [
        'orders',
        'order_items',
        'people',
      ]);
      await tester.tap(tabSearch());
      await tester.enterText(tabSearch(), 'ord');
      await tester.pumpAndSettle();
      expect(
        activeTable(container),
        'order_items',
        reason: 'the match nearest to people, the active tab',
      );
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'tab search',
        reason: 'a tab that comes to the front does not take the keyboard',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(activeTable(container), 'orders');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(activeTable(container), 'order_items');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(tabSearch()).controller!.text, isEmpty);

      // Typing into the list shows in the field.
      await tester.tap(tabText('people'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(tabSearch()).controller!.text, 'o');
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'workspace tabs');

      // The console opened on start.
      await tester.enterText(tabSearch(), 'shop');
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.widget<CodeEditor>(editor()).focusNode!.hasFocus, isTrue);
      expect(
        tester.widget<TextField>(tabSearch()).controller!.text,
        isEmpty,
        reason: 'the search ends with the keyboard leaving the tabs',
      );
    });

    testDesktop('the search field shows only the matching tabs', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      final container = await openTables(tester, [
        'orders',
        'people',
        'order_items',
      ]);
      List<String> order() => [
        for (final tab in container.read(workspaceProvider).tabs) tab.title,
      ];
      await tester.enterText(tabSearch(), 'ord');
      await tester.pumpAndSettle();
      expect(tabText('people'), findsNothing);
      expect(tabText('shop.sqlite'), findsNothing);
      expect(find.text('No matching tabs'), findsNothing);

      // Dropped on orders: before it in the workspace too, not first.
      final drag = await tester.startGesture(
        tester.getCenter(tabText('order_items')),
        kind: PointerDeviceKind.mouse,
      );
      for (var step = 1; step <= 10; step++) {
        await drag.moveBy(const Offset(0, -6));
        await tester.pump();
      }
      await drag.up();
      await tester.pumpAndSettle();
      expect(order(), ['shop.sqlite', 'order_items', 'orders', 'people']);
      expect(tabText('people'), findsNothing, reason: 'still searching');

      await tester.enterText(tabSearch(), 'nothing like it');
      await tester.pumpAndSettle();
      expect(find.text('No matching tabs'), findsOneWidget);

      await tester.enterText(tabSearch(), '');
      await tester.pumpAndSettle();
      for (final title in order()) {
        expect(tabText(title), findsOneWidget, reason: title);
      }
    });

    testDesktop('moving or switching tabs leaves their views as they are', (
      tester,
    ) async {
      final container = await openTables(tester, ['orders', 'people']);
      List<Widget> views() => tester
          .widgetList(find.byType(TableDataView, skipOffstage: false))
          .toList();
      final before = views();
      final workspace = container.read(workspaceProvider.notifier);
      final tabs = container.read(workspaceProvider).tabs;
      workspace.move(tabs.last.id, 0);
      await tester.pumpAndSettle();
      workspace.activate(tabs.first.id);
      await tester.pumpAndSettle();
      expect(
        container.read(workspaceProvider).tabs.first.title,
        'people',
        reason: 'the tab moved',
      );
      final after = views();
      expect(after, hasLength(before.length));
      for (final (i, view) in after.indexed) {
        expect(
          identical(view, before[i]),
          isTrue,
          reason: 'the same view in the same place: not rebuilt, not moved',
        );
      }
    });

    for (final placement in TabPlacement.values) {
      testDesktop('dragging a tab moves it (${placement.name})', (
        tester,
      ) async {
        db.setSetting('tab_placement', placement.name);
        final container = await openTables(tester, [
          'orders',
          'people',
        ], scale: 1.5);
        // The console is the first tab, behind the tables.
        final console = tester
            .widget<CodeEditor>(find.byType(CodeEditor, skipOffstage: false))
            .controller!;
        console.text = 'SELECT 42';
        await tester.pump();
        expect(console.text, 'SELECT 42');
        final horizontal = placement == TabPlacement.top;
        Offset along(double distance) =>
            horizontal ? Offset(distance, 0) : Offset(0, distance);
        List<String> order() => [
          for (final tab in container.read(workspaceProvider).tabs) tab.title,
        ];

        // A click that shakes a little is still a click.
        final click = await tester.startGesture(
          tester.getCenter(tabText('orders')),
          kind: PointerDeviceKind.mouse,
        );
        await click.moveBy(along(3));
        await click.up();
        await tester.pumpAndSettle();
        expect(activeTable(container), 'orders');
        expect(order(), ['shop.sqlite', 'orders', 'people']);

        final drag = await tester.startGesture(
          tester.getCenter(tabText('people')),
          kind: PointerDeviceKind.mouse,
        );
        await drag.moveBy(along(-10));
        await tester.pump();
        await drag.moveTo(
          tester.getCenter(tabText('shop.sqlite')) + along(-10),
        );
        await tester.pump();
        expect(
          activeTable(container),
          'people',
          reason: 'the dragged tab becomes active',
        );
        expect(
          tabText('people'),
          findsNWidgets(2),
          reason: 'a copy follows the pointer',
        );
        expect(order(), ['shop.sqlite', 'orders', 'people']);
        await drag.up();
        await tester.pumpAndSettle();

        expect(order(), ['people', 'shop.sqlite', 'orders']);
        double position(String title) {
          final center = tester.getCenter(tabText(title));
          return horizontal ? center.dx : center.dy;
        }

        expect(position('people'), lessThan(position('shop.sqlite')));
        expect(position('shop.sqlite'), lessThan(position('orders')));

        Future<void> dragBy(String title, Offset offset) async {
          final gesture = await tester.startGesture(
            tester.getCenter(tabText(title)),
            kind: PointerDeviceKind.mouse,
          );
          for (var step = 1; step <= 10; step++) {
            await gesture.moveBy(offset / 10);
            await tester.pump();
          }
          await gesture.up();
          await tester.pumpAndSettle();
        }

        // The tile stops at the end of the line, wider or not than the
        // last one.
        await dragBy('shop.sqlite', along(2000));
        expect(order(), ['people', 'orders', 'shop.sqlite']);
        await dragBy('orders', along(-2000));
        expect(order(), ['orders', 'people', 'shop.sqlite']);
        await tester.tap(tabText('shop.sqlite'));
        await tester.pumpAndSettle();
        expect(code(tester), same(console));
        expect(code(tester).text, 'SELECT 42');
      });
    }

    testDesktop('closing a tab keeps what the tabs after it hold', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      final first = container.read(workspaceProvider).tabs.single;
      workspace.openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      await typeSql(tester, 'SELECT 42');
      workspace.close(first.id);
      await tester.pumpAndSettle();
      expect(code(tester).text, 'SELECT 42');
    });

    testDesktop('moving the tabs keeps what the console holds', (tester) async {
      final container = await pumpApp(tester);
      await typeSql(tester, 'SELECT 42');
      final settings = container.read(shellSettingsProvider.notifier);
      settings.update(
        container
            .read(shellSettingsProvider)
            .copyWith(tabPlacement: TabPlacement.right),
      );
      await tester.pumpAndSettle();
      expect(code(tester).text, 'SELECT 42');
      expect(db.setting('tab_placement'), 'right');
    });

    testDesktop('the tab column fits the tab that opens into it empty, '
        'then keeps the width the user gives it', (tester) async {
      db.setSetting('tab_placement', TabPlacement.right.name);
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      final sizes = container.read(paneSizeProvider(Pane.tabColumn).notifier);
      double? saved() => container.read(paneSizeProvider(Pane.tabColumn));
      // From the window's right edge to the search field's left.
      double column() =>
          1600 -
          tester.getTopLeft(find.widgetWithText(TextField, 'Search tabs')).dx;

      workspace.close(container.read(workspaceProvider).tabs.single.id);
      await tester.pumpAndSettle();
      sizes.resize(600);
      await tester.pumpAndSettle();
      workspace.openTable(
        db.profiles().single,
        'a_table_with_a_rather_long_name',
      );
      await tester.pumpAndSettle();
      final fitted = saved()!;
      expect(fitted, inExclusiveRange(200, 600));

      sizes.resize(170);
      await tester.pumpAndSettle();
      expect(column(), lessThan(170));
      workspace.openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      expect(saved(), 170);
    });
  });

  group('table toolbar', () {
    /// Opens the people table in a tab and shows two of its rows.
    Future<ProviderContainer> openPeople(
      WidgetTester tester, {
      List<Override> overrides = const [],
      double scale = 1,
    }) async {
      final container = await pumpApp(
        tester,
        overrides: overrides,
        scale: scale,
      );
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> chooseFromMenu(
      WidgetTester tester,
      Finder button,
      String item,
    ) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text(item).last);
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

    testDesktop('WHERE and ORDER BY go into the query on Enter', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.enterText(
        find.widgetWithText(TextField, 'ORDER BY'),
        'name DESC',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 ORDER BY name DESC\nLIMIT 1001',
      );
    });

    Finder whereField() => find.byType(CompletionField).first;
    Finder orderByField() => find.byType(CompletionField).last;

    TextEditingController fieldText(WidgetTester tester, Finder field) => tester
        .widget<TextField>(
          find.descendant(of: field, matching: find.byType(TextField)),
        )
        .controller!;

    testDesktop('a sort icon writes ORDER BY and applies it', (tester) async {
      await openPeople(tester);
      Future<void> clickSort(int column, {bool shift = false}) async {
        final render = tester.allRenderObjects
            .whereType<RenderDataGrid>()
            .single;
        if (shift) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth + render.sortIconLeft(column) + 2,
              render.style.headerHeight / 2,
            ),
          ),
        );
        if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
          ..finish(rows: 2);
        await tester.pumpAndSettle();
      }

      String orderBy() => fieldText(tester, orderByField()).text;

      await clickSort(1);
      expect(orderBy(), 'name ASC');
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name ASC\nLIMIT 1001',
      );
      await clickSort(0, shift: true);
      expect(orderBy(), 'name ASC, id ASC');
      await clickSort(1);
      expect(orderBy(), 'name DESC', reason: 'without Shift it sorts alone');
      await clickSort(1);
      expect(orderBy(), '');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 1001');
    });

    testDesktop('the view menu transposes the rows, and edits reach them', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final tab = container.read(workspaceProvider).active!;
      final editor = tableEditorProvider((
        tabId: tab.id,
        profileId: db.profiles().single.id,
        schema: null,
        table: 'people',
      ));
      DataGrid grid() => tester.widget<DataGrid>(find.byType(DataGrid));

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      expect(grid().data, isA<TransposedTable>());
      expect([for (final c in grid().data.columns) c.name], ['1', '2']);
      expect([for (final c in grid().rowHeaders!) c.name], ['id', 'name']);
      expect(grid().data.format(1, 1), 'Bo');
      expect(grid().onRowHeaderMenu, isNotNull);
      expect(grid().columnSorts, isNull);

      grid().onEditCell!((row: 1, column: 1), 'Bea');
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(1, 1), 'Bea');
      expect(grid().data.format(1, 1), 'Bea');

      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      await tester.tapAt(cellCenter(tester, 0, 1));
      await tester.pumpAndSettle();
      final side = tester.widget<ResultSidePanel>(find.byType(ResultSidePanel));
      expect(side.cell, (row: 1, column: 0));

      // A field of the record goes to that column of the result, a row
      // of the turned grid.
      await tester.tap(find.text('Bea'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ResultSidePanel>(find.byType(ResultSidePanel)).cell,
        (row: 1, column: 1),
      );

      // The selected column is the second row of the result.
      await tester.tap(find.byTooltip(RegExp('^Delete or restore')));
      await tester.pumpAndSettle();
      final edited = container.read(editor).table!;
      expect(edited.changeAt(1, 0), CellChange.deleted);
      expect(edited.changeAt(0, 0), CellChange.none);

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      expect(grid().data, isNot(isA<TransposedTable>()));
      expect(grid().rowHeaders, isNull);
    });

    testDesktop('a field of the record edits the result as its cell in the '
        'grid does, turned or not', (tester) async {
      final container = await openPeople(tester);
      final tab = container.read(workspaceProvider).active!;
      final editor = tableEditorProvider((
        tabId: tab.id,
        profileId: db.profiles().single.id,
        schema: null,
        table: 'people',
      ));
      await tester.tapAt(cellCenter(tester, 1, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(CellEditor),
          matching: find.byType(TextField),
        ),
        'Bea',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(1, 1), 'Bea');
      expect(container.read(editor).table!.changeAt(1, 1), CellChange.modified);

      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      await tester.tapAt(cellCenter(tester, 0, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ann'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(CellEditor),
          matching: find.byType(TextField),
        ),
        'Ada',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(container.read(editor).table!.format(0, 1), 'Ada');
    });

    testDesktop('the side panel takes a width dragged from its edge and keeps '
        'it, and the grid its selection', (tester) async {
      await openPeople(tester);
      await tester.tapAt(cellCenter(tester, 1, 1));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      final panel = find.byType(ResultSidePanel);
      expect(tester.widget<ResultSidePanel>(panel).cell, (row: 1, column: 1));

      final width = tester.getSize(panel).width;
      final edge = tester.getRect(panel).centerLeft - const Offset(3, 0);
      final drag = await tester.startGesture(edge);
      await drag.moveBy(const Offset(-60, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, closeTo(width + 60, 1));

      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(RegExp('^Value panel')));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, closeTo(width + 60, 1));
    });

    testDesktop('a sort icon waits while changes are pending', (tester) async {
      await openPeople(tester);
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final before = fake.executed.length;

      final render = tester.allRenderObjects.whereType<RenderDataGrid>().single;
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.gutterWidth + render.sortIconLeft(1) + 2,
            render.style.headerHeight / 2,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, hasLength(before));
      expect(fieldText(tester, orderByField()).text, isEmpty);
      expect(
        find.text('Submit or revert the changes to sort the rows'),
        findsOneWidget,
      );
    });

    Finder suggestion(String word) => find.descendant(
      of: find.byType(CompletionList),
      matching: find.text(word),
    );

    testDesktop('WHERE lists the columns and Enter inserts one', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(whereField(), 'id > 1 AND na');
      await tester.pump();
      expect(suggestion('name'), findsOneWidget);
      expect(suggestion('TEXT'), findsOneWidget);
      fake.executed.clear();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(fieldText(tester, whereField()).text, 'id > 1 AND name');
      expect(find.byType(CompletionList), findsNothing);
      expect(fake.executed, isEmpty);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 AND name\nLIMIT 1001',
      );
    });

    testDesktop('ORDER BY completes on Tab and Escape closes the list', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.enterText(orderByField(), 'na');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(fieldText(tester, orderByField()).text, 'name');

      await tester.enterText(orderByField(), 'name DESC, i');
      await tester.pump();
      expect(suggestion('id'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byType(CompletionList), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name DESC, i\nLIMIT 1001',
      );
    });

    RenderDataGrid tableGrid(WidgetTester tester) =>
        tester.allRenderObjects.whereType<RenderDataGrid>().single;

    List<String> gridColumns(WidgetTester tester) => [
      for (final c in tableGrid(tester).data.columns) c.name,
    ];

    /// Opens [column]'s header menu with a secondary click and picks
    /// [item], or leaves the menu open without one.
    Future<void> headerMenu(
      WidgetTester tester,
      int column, [
      String? item,
    ]) async {
      final render = tableGrid(tester);
      final layout = render.columnLayout;
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.gutterWidth + layout.startOf(column) + 8,
            render.style.headerHeight / 2,
          ),
        ),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      if (item == null) return;
      await tester.tap(find.text(item).last);
      await tester.pumpAndSettle();
    }

    testDesktop('a transposed grid opens a column\'s menu from its row', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      List<String> rowNames() => [
        for (final c
            in tester.widget<DataGrid>(find.byType(DataGrid)).rowHeaders!)
          c.name,
      ];
      Future<void> rowMenu(int row) async {
        final render = tableGrid(tester);
        await tester.tapAt(
          render.localToGlobal(
            Offset(
              render.gutterWidth / 2,
              render.style.headerHeight + (row + 0.5) * render.style.rowHeight,
            ),
          ),
          buttons: kSecondaryButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
      }

      await rowMenu(0);
      expect(find.text('Hide Column'), findsOneWidget);
      expect(find.text('Pin Column'), findsNothing);
      await tester.tap(find.text('Hide Column'));
      await tester.pumpAndSettle();
      expect(rowNames(), ['name']);
      expect(tableGrid(tester).data.format(0, 1), 'Bo');

      await rowMenu(0);
      await tester.tap(find.text('Show All Columns'));
      await tester.pumpAndSettle();
      expect(rowNames(), ['id', 'name']);

      await headerMenu(tester, 1);
      expect(find.text('Fit Columns to Window'), findsOneWidget);
      expect(find.text('Hide Column'), findsNothing);
    });

    testDesktop('a transposed grid sorts from its rows\' icons', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('View options'), 'Transpose');
      DataGrid grid() => tester.widget<DataGrid>(find.byType(DataGrid));
      expect(grid().rowSorts, [null, null]);

      final render = tableGrid(tester);
      await tester.tapAt(
        render.localToGlobal(
          Offset(
            render.rowSortIconLeft(1) + 2,
            render.style.headerHeight + 1.5 * render.style.rowHeight,
          ),
        ),
      );
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      expect(fieldText(tester, orderByField()).text, 'name ASC');
      expect(grid().rowSorts, [
        null,
        (direction: SortDirection.ascending, order: null),
      ]);
      expect(grid().data, isA<TransposedTable>());
    });

    testDesktop("a header's menu hides and shows columns", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 0, 'Hide Column');
      expect(gridColumns(tester), ['name']);
      expect(tableGrid(tester).data.format(1, 0), 'Bo');

      await headerMenu(tester, 0);
      expect(
        find.text('Hide Column'),
        findsOneWidget,
        reason: 'the last column cannot be hidden, but the item shows',
      );
      await tester.tap(find.text('Show All Columns'));
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['id', 'name']);

      await headerMenu(tester, 1, 'Hide Other Columns');
      expect(gridColumns(tester), ['name']);
    });

    testDesktop("a header's menu pins a column at the left", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 1, 'Pin Column');
      expect(gridColumns(tester), ['name', 'id']);
      expect(tableGrid(tester).pinnedColumns, 1);

      await headerMenu(tester, 0, 'Unpin Column');
      expect(gridColumns(tester), ['id', 'name']);
      expect(tableGrid(tester).pinnedColumns, 0);

      await headerMenu(tester, 0);
      expect(
        find.text('Unpin All Columns'),
        findsNothing,
        reason: 'shown only with pinned columns',
      );
      await tester.tap(find.text('Pin Columns Up to Here'));
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['id', 'name']);
      expect(tableGrid(tester).pinnedColumns, 1);

      await headerMenu(tester, 1, 'Pin Column');
      await headerMenu(tester, 0, 'Unpin All Columns');
      expect(tableGrid(tester).pinnedColumns, 0);
    });

    testDesktop('a pinned or unpinned column flashes where it went', (
      tester,
    ) async {
      await openPeople(tester);
      Set<int>? flashing() => tableGrid(tester).columnFlash?.value?.columns;
      Future<void> pick(int column, String item) async {
        await headerMenu(tester, column);
        await tester.tap(find.text(item).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      await pick(1, 'Pin Column');
      expect(gridColumns(tester), ['name', 'id']);
      expect(flashing(), {0});
      await tester.pumpAndSettle();
      expect(flashing(), isNull);

      await pick(0, 'Unpin Column');
      expect(gridColumns(tester), ['id', 'name']);
      expect(flashing(), {1});
      await tester.pumpAndSettle();
    });

    testDesktop("a header's menu shows icons and separates its groups", (
      tester,
    ) async {
      await openPeople(tester);
      await headerMenu(tester, 0);
      final menu = find.byType(ChoicePanel);
      expect(
        find.descendant(
          of: menu,
          matching: find.byIcon(Icons.push_pin_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: menu, matching: find.byIcon(Icons.arrow_downward)),
        findsOneWidget,
      );
      // Name | pinning | hiding | widths | sorting | structure.
      expect(
        find.descendant(of: menu, matching: find.byType(Divider)),
        findsNWidgets(5),
      );

      await tester.enterText(
        find.descendant(of: menu, matching: find.byType(TextField)),
        'col',
      );
      await tester.pump();
      expect(
        find.descendant(of: menu, matching: find.byType(Divider)),
        findsNothing,
        reason: 'a search mixes the groups',
      );
    });

    testDesktop('the column arrangement stays for the next page of rows', (
      tester,
    ) async {
      await openPeople(tester);
      await headerMenu(tester, 0, 'Hide Column');
      await tester.tap(find.byTooltip(RegExp('^Reload')));
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(3, 'Cy')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(gridColumns(tester), ['name']);
      expect(tableGrid(tester).data.format(0, 0), 'Cy');
    });

    testDesktop('an edit in a moved column changes that column', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await headerMenu(tester, 1, 'Pin Column');
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 0));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final tab = container.read(workspaceProvider).active!;
      final edited = container
          .read(
            tableEditorProvider((
              tabId: tab.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )),
          )
          .table!;
      expect(edited.format(0, 1), 'Anna');
      expect(edited.format(0, 0), '1');
      expect(tableGrid(tester).data.format(0, 0), 'Anna');
    });

    testDesktop("a header's menu sorts on its column", (tester) async {
      await openPeople(tester);
      await headerMenu(tester, 1, 'ORDER BY Descending');
      expect(fieldText(tester, orderByField()).text, 'name DESC');
      expect(
        fake.lastSql,
        'SELECT * FROM "people" ORDER BY name DESC\nLIMIT 1001',
      );
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(2, 'Bo'), (1, 'Ann')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      await headerMenu(tester, 1, 'ORDER BY Ascending');
      expect(fieldText(tester, orderByField()).text, 'name ASC');
    });

    testDesktop("a header's menu copies the column name", (tester) async {
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openPeople(tester);
      await headerMenu(tester, 1, 'Copy Column Name');
      expect(clipboard, 'name');
    });

    testDesktop("a header's menu opens the table's one structure tab at its "
        'column', (tester) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      await headerMenu(tester, 1, 'Modify Column…');
      final structure = container.read(workspaceProvider).active;
      expect(
        structure,
        isA<StructureTab>().having((t) => t.table, 'table', 'people').having(
          (t) => t.target,
          'target',
          (kind: StructureKind.column, name: 'name'),
        ),
      );

      container.read(workspaceProvider.notifier).activate(table.id);
      await tester.pumpAndSettle();
      await headerMenu(tester, 0, 'Modify Column…');
      expect(
        container.read(workspaceProvider).active,
        isA<StructureTab>().having((t) => t.id, 'id', structure!.id).having(
          (t) => t.target,
          'target',
          (kind: StructureKind.column, name: 'id'),
        ),
      );
      expect(
        container.read(workspaceProvider).tabs.whereType<StructureTab>(),
        hasLength(1),
      );
    });

    testDesktop("a view's header menu has no item to modify the column", (
      tester,
    ) async {
      fake.details = {...fake.details, 'top_people': fake.details['people']!};
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'top_people');
      await tester.pumpAndSettle();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      await headerMenu(tester, 1);
      expect(find.text('Copy Column Name'), findsOneWidget);
      expect(find.text('Modify Column…'), findsNothing);
    });

    testDesktop("a header's menu opens at the pointer at any scale", (
      tester,
    ) async {
      await openPeople(tester, scale: 1.5);
      final render = tableGrid(tester);
      final at = render.localToGlobal(
        Offset(
          render.gutterWidth + render.columnLayout.startOf(1) + 8,
          render.style.headerHeight / 2,
        ),
      );
      await headerMenu(tester, 1);
      final menu = tester.getRect(find.byType(ChoicePanel));
      expect(menu.top - at.dy, inInclusiveRange(0, 8));
      expect(menu.left - at.dx, inInclusiveRange(-1, 8));
    });

    testDesktop('the column list opens under its field at any scale', (
      tester,
    ) async {
      await openPeople(tester, scale: 1.5);
      await tester.enterText(whereField(), 'n');
      await tester.pump();
      final field = tester.getRect(whereField());
      final list = tester.getRect(find.byType(CompletionList));
      expect(list.top, closeTo(field.bottom, 1));
      expect(list.left, closeTo(field.left, 1));

      await tester.tap(suggestion('name'));
      await tester.pump();
      expect(fieldText(tester, whereField()).text, 'name');
    });

    testDesktop('WHERE and ORDER BY highlight SQL', (tester) async {
      await openPeople(tester);
      expect(fieldText(tester, whereField()), isA<SqlHighlightController>());
      expect(fieldText(tester, orderByField()), isA<SqlHighlightController>());
    });

    testDesktop('a table without rows shows its columns and says so', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      fake
        ..emit(
          const QueryColumns(
            ['id', 'name'],
            kinds: [ColumnKind.integer, ColumnKind.text],
          ),
        )
        ..finish();
      await tester.pumpAndSettle();
      final grid = find.descendant(
        of: find.byType(TableDataView),
        matching: find.byType(DataGrid),
      );
      expect(tester.widget<DataGrid>(grid).data.columns.map((c) => c.kind), [
        ColumnKind.integer,
        ColumnKind.text,
      ]);
      expect(find.text('No rows'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id < 0');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..finish();
      await tester.pumpAndSettle();
      expect(find.text('No rows match the filter'), findsOneWidget);
    });

    testDesktop('pages go forward and back, and the last one is counted', (
      tester,
    ) async {
      db.setSetting('page_size', '100');
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      Future<void> page(int from, int rows) async {
        fake
          ..emit(const QueryColumns(['id', 'name']))
          ..emit(
            QueryRows(
              people([for (var i = from; i < from + rows; i++) (i, 'p$i')]),
            ),
          )
          ..finish(rows: rows);
        await tester.pumpAndSettle();
      }

      Future<void> press(String tooltip) async {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }

      bool enabled(String tooltip) =>
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byTooltip(tooltip),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed !=
          null;

      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101');
      await page(1, 101);
      expect(find.text('1-100'), findsOneWidget);
      expect(find.text('of 101+'), findsOneWidget);
      expect(enabled('Previous page'), isFalse);

      await press('Next page');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101 OFFSET 100');
      expect(find.text('Running…'), findsNothing);
      expect(
        find.byType(DataGrid),
        findsOneWidget,
        reason: 'the shown page stays while the next one loads',
      );
      expect(find.text('1-100…'), findsOneWidget);
      await page(101, 30);
      expect(find.text('101-130'), findsOneWidget);
      expect(find.text('of 130'), findsOneWidget);
      expect(
        (enabled('Next page'), enabled('Last page')),
        (false, false),
        reason: 'this is the last page',
      );

      await press('First page');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 101');
      await page(1, 101);
      expect(
        find.text('of 130'),
        findsOneWidget,
        reason: 'the row count is known',
      );

      // A new filter forgets the count; the last page needs one.
      await tester.enterText(whereField(), 'id > 0');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await page(1, 101);
      expect(find.text('of 101+'), findsOneWidget);
      await tester.tap(find.byTooltip('Last page'));
      await tester.pump();
      expect(fake.lastSql, 'SELECT COUNT(*) FROM "people" WHERE id > 0');
      final count = ResultChunkBuilder(['count']);
      count.columns[0].addInt(250);
      fake
        ..emit(const QueryColumns(['count']))
        ..emit(QueryRows(count.build()))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 0\nLIMIT 101 OFFSET 200',
      );
      await page(201, 50);
      expect(find.text('201-250'), findsOneWidget);
      expect(find.text('of 250'), findsOneWidget);
    });

    testDesktop('the range opens the page size, for this tab only', (
      tester,
    ) async {
      await openPeople(tester);
      expect(find.text('1-2'), findsOneWidget);
      expect(find.text('of 2'), findsOneWidget);
      await chooseFromMenu(tester, find.text('1-2'), '500');
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 501');
      expect(db.setting('page_size'), isNull);
    });

    testDesktop('auto-refresh reloads on schedule until turned off', (
      tester,
    ) async {
      await openPeople(tester);
      await chooseFromMenu(tester, find.byTooltip('Auto-refresh'), 'Every 5 s');
      fake.executed.clear();
      await tester.pump(const Duration(seconds: 5));
      expect(fake.executed, ['SELECT * FROM "people"\nLIMIT 1001']);
      fake.finish();
      await tester.pumpAndSettle();

      await chooseFromMenu(
        tester,
        find.byTooltip('Auto-refresh every 5 s'),
        'Off',
      );
      await tester.pump(const Duration(seconds: 10));
      expect(fake.executed, hasLength(1));
    });

    Finder panel() => find.byType(TableToolPanel);

    /// The editor of the console shown in the table tab's panel.
    CodeLineEditingController panelCode(WidgetTester tester) => tester
        .widget<CodeEditor>(
          find.descendant(of: panel(), matching: find.byType(CodeEditor)),
        )
        .controller!;

    testDesktop('DDL opens over the grid with the statements, in no new tab', (
      tester,
    ) async {
      fake.ddl = 'CREATE TABLE people(id INTEGER PRIMARY KEY, name TEXT);';
      final container = await openPeople(tester);
      final tabs = container.read(workspaceProvider).tabs;
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      expect(panel(), findsOneWidget);
      expect(panelCode(tester).text, fake.ddl);
      expect(container.read(workspaceProvider).tabs, tabs);
      // Over the grid, as wide as it: the grid keeps its height.
      expect(
        tester.getRect(panel()).overlaps(tester.getRect(find.byType(DataGrid))),
        isTrue,
      );
      expect(
        tester.getSize(panel()).width,
        tester.getSize(find.byType(DataGrid)).width,
      );

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(panel(), findsNothing);
    });

    testDesktop('a width change lays the table tab out without building it', (
      tester,
    ) async {
      await openPeople(tester);
      var toolbarBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is RowsToolbar) toolbarBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      for (var width = 1500.0; width > 1400; width -= 20) {
        tester.view.physicalSize = Size(width, 1000);
        await tester.pump();
      }
      expect(toolbarBuilds, 0);
    });

    testDesktop('the panel grows only once the pointer is back at its edge', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      final top = tester.getRect(panel()).top;
      final drag = await tester.startGesture(Offset(400, top + 2));
      // Far below the smallest height: the panel stops there.
      await drag.moveBy(const Offset(0, 300));
      await tester.pump();
      await drag.moveBy(const Offset(0, 300));
      await tester.pump();
      final lowest = tester.getRect(panel()).top;
      // Back up, but still below the edge: the panel stays.
      await drag.moveBy(const Offset(0, -100));
      await tester.pump();
      expect(tester.getRect(panel()).top, lowest);
      // Above the edge it follows the pointer.
      await drag.moveTo(Offset(400, lowest - 50 + 2));
      await tester.pump();
      expect(tester.getRect(panel()).top, closeTo(lowest - 50, 1));
      await drag.up();
      await tester.pumpAndSettle();
    });

    testDesktop('the history opens over the grid, also with Ctrl+H', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final tabs = container.read(workspaceProvider).tabs;
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: panel(),
          matching: find.text('SELECT * FROM "people" LIMIT 1001'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DataGrid));
      await tester.pumpAndSettle();
      await pressCtrl(tester, LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(panel(), findsOneWidget);
      expect(container.read(workspaceProvider).tabs, tabs);
    });

    testDesktop('a tooltip goes when its button switches the tab', (
      tester,
    ) async {
      await openPeople(tester);
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      const tooltip = "Adds the query at the end of the table's console";
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      final button = find.text('To console');
      await mouse.addPointer(location: tester.getCenter(button));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(tooltip), findsOneWidget);

      await mouse.down(tester.getCenter(button));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(find.text('people console'), findsOneWidget);
      // The tooltip is in the overlay, under the hidden tab in the tree: a
      // finder that skips hidden widgets would miss it while it shows.
      expect(find.text(tooltip, skipOffstage: false), findsNothing);
    });

    testDesktop('a query from the table\'s history goes to its console', (
      tester,
    ) async {
      final container = await openPeople(tester);
      await tester.tap(find.byTooltip('Query history (Ctrl+H)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('To console'));
      await tester.pumpAndSettle();
      expect(find.text('people console'), findsOneWidget);
      expect(code(tester).text, 'SELECT * FROM "people"\nLIMIT 1001;');

      // Typed text without a semicolon is closed with one; the query goes
      // on a new line after it.
      await typeSql(tester, 'SELECT 1');
      await tester.tap(find.text('people'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('To console'));
      await tester.pumpAndSettle();
      expect(
        code(tester).text,
        'SELECT 1;\nSELECT * FROM "people"\nLIMIT 1001;',
      );
      expect(
        container
            .read(workspaceProvider)
            .tabs
            .whereType<ConsoleTab>()
            .where((t) => t.target?.kind == TableConsole.queries),
        hasLength(1),
      );
    });

    testDesktop('the changes panel follows the pending changes', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      final editor = container.read(
        tableEditorProvider((
          tabId: table.id,
          profileId: db.profiles().single.id,
          schema: null,
          table: 'people',
        )).notifier,
      );
      await tester.tap(find.text('DDL'));
      await tester.pumpAndSettle();
      editor.toggleDeleted([0]);
      await tester.pumpAndSettle();
      // Shown from the panel's own strip, without Preview.
      await tester.tap(
        find.descendant(of: panel(), matching: find.text('Changes')),
      );
      await tester.pumpAndSettle();
      const deleteAnn = 'DELETE FROM "people" WHERE "id" = \'1\';';
      expect(panelCode(tester).text, deleteAnn);

      editor.toggleDeleted([1]);
      await tester.pumpAndSettle();
      expect(
        panelCode(tester).text,
        '$deleteAnn\nDELETE FROM "people" WHERE "id" = \'2\';',
      );
      editor.revert();
      await tester.pumpAndSettle();
      expect(panelCode(tester).text, isEmpty);
    });

    testDesktop('changes that fail to run stay, with the rows', (tester) async {
      // A low panel, which a long error does not fit.
      db.setSetting('pane_size.tablePanel', '280');
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      container
          .read(
            tableEditorProvider((
              tabId: table.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )).notifier,
          )
          .toggleDeleted([0]);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      const delete = 'DELETE FROM "people" WHERE "id" = \'1\';';
      expect(panelCode(tester).text, delete);

      fake.executed.clear();
      await tester.tap(
        find.descendant(of: panel(), matching: find.byIcon(Icons.fast_forward)),
      );
      await tester.pump();
      final message = [
        'a foreign key constraint fails',
        for (var i = 0; i < 20; i++) 'detail $i',
      ].join('\n');
      fake.fail(
        SqlError(message, statementStart: 0, statementEnd: delete.length),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, [delete], reason: 'the rows are not read again');
      expect(panelCode(tester).text, delete);
      expect(find.text(message), findsOneWidget);
      expect(tester.takeException(), isNull);
      // The error's start is in view: the editor gave way, not the result.
      expect(
        tester.getRect(find.text(message)).top,
        lessThan(tester.getRect(panel()).bottom - 40),
      );
    });

    testDesktop('the changes open over the grid, and running them reloads', (
      tester,
    ) async {
      final container = await openPeople(tester);
      final table = container.read(workspaceProvider).active!;
      void rename(String name) => container
          .read(
            tableEditorProvider((
              tabId: table.id,
              profileId: db.profiles().single.id,
              schema: null,
              table: 'people',
            )).notifier,
          )
          .setValue(0, 1, name);
      rename('Anna');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      const update =
          'UPDATE "people" SET "name" = \'Anna\' WHERE "id" = \'1\';';
      expect(panelCode(tester).text, update);

      fake.executed.clear();
      await tester.tap(
        find.descendant(of: panel(), matching: find.byIcon(Icons.fast_forward)),
      );
      await tester.pumpAndSettle();
      expect(fake.executed, [update]);
      fake.finish(affected: 1);
      await tester.pumpAndSettle();
      expect(fake.executed, [update, 'SELECT * FROM "people"\nLIMIT 1001']);
      // Recorded in the table tab's history.
      expect(
        db.history(db.profiles().single.id, tabId: table.id).first.sql,
        update,
      );

      // A new preview replaces the console's text.
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Anna'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      rename('Ann');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Preview the changes'));
      await tester.pumpAndSettle();
      expect(panelCode(tester).text, contains("'Ann'"));
      expect(panelCode(tester).text, isNot(contains("'Anna'")));
    });

    testDesktop('export writes the rows to the chosen file', (tester) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_export_');
      addTearDown(() => dir.deleteSync(recursive: true));
      String? suggested;
      await openPeople(
        tester,
        overrides: [
          saveFileChooserProvider.overrideWithValue(({
            required suggestedName,
            required label,
            required extension,
          }) async {
            suggested = suggestedName;
            return '${dir.path}/$suggestedName';
          }),
        ],
      );
      await tester.tap(find.byTooltip('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV'));
      // The file is written with real I/O.
      await realIo(tester);
      await tester.pump();
      expect(suggested, 'people.csv');
      expect(
        File('${dir.path}/people.csv').readAsStringSync(),
        'id,name\n1,Ann\n2,Bo\n',
      );
    });

    testDesktop('import adds the rows of a CSV file as new rows', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_import_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/more.csv')
        ..writeAsStringSync('NAME,id\nCy,3\n,4\n');
      await openPeople(
        tester,
        overrides: [
          openFileChooserProvider.overrideWithValue(
            ({
              required label,
              required extensions,
              required allFilesLabel,
            }) async => file.path,
          ),
        ],
      );
      await tester.tap(find.byTooltip('Import rows from a CSV or TSV file'));
      await realIo(tester);
      await tester.pumpAndSettle();
      final grid = tester.widget<DataGrid>(
        find.descendant(
          of: find.byType(TableDataView),
          matching: find.byType(DataGrid),
        ),
      );
      final data = grid.data;
      expect(data.rowCount, 4);
      expect([data.format(2, 0), data.format(2, 1)], ['3', 'Cy']);
      expect(data.isNull(3, 1), isTrue, reason: 'an empty field is NULL');
      expect(find.text('2'), findsOneWidget, reason: 'the submit badge');
    });
  });

  group('explorer and tabs', () {
    // The tree's list, not the search field's own scrollable.
    Finder tree() => find
        .descendant(
          of: find.descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byType(ListView),
          ),
          matching: find.byType(Scrollable),
        )
        .first;

    Finder inTree(String label) => find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text(label),
    );

    testDesktop('data sources sit apart, each in its own card', (tester) async {
      final container = await pumpApp(tester);
      container
          .read(profilesProvider.notifier)
          .addSqliteFile('/data/crm.sqlite');
      await tester.pumpAndSettle();
      final gap =
          tester.getTopLeft(inTree('shop.sqlite')).dy -
          tester.getTopLeft(inTree('crm.sqlite')).dy;
      expect(gap, greaterThan(24), reason: 'one row is 24 pixels high');
    });

    group('rows that stick over the tree', () {
      /// Opens shop.sqlite and its tables, and scrolls far into them.
      Future<void> scrollIntoTables(WidgetTester tester) async {
        fake.objects = [
          for (var i = 0; i < 80; i++)
            SchemaObject('t${'$i'.padLeft(2, '0')}', SchemaObjectKind.table),
        ];
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        // From the keyboard: in tests every click has the same time stamp,
        // so a later click on "tables" would make a double click.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        tester.state<ScrollableState>(tree()).position.jumpTo(600);
        await tester.pumpAndSettle();
      }

      testDesktop('the data source and the open folder stay on top', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final top = tester.getTopLeft(tree()).dy;
        // The copies are drawn over the list, after its rows.
        expect(tester.getCenter(inTree('shop.sqlite').last).dy - top, 12);
        expect(tester.getCenter(inTree('tables').last).dy - top, 36);
      });

      testDesktop('a click on a stuck row scrolls to the row itself', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final at = tester.getCenter(inTree('tables').last);
        await tester.tap(inTree('tables').last);
        await tester.pumpAndSettle();
        expect(inTree('tables'), findsOneWidget);
        expect(tester.getCenter(inTree('tables')), at);
        expect(inTree('t00'), findsOneWidget);
      });

      testDesktop('the search field joins the rows stuck under it', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
        await tester.pumpAndSettle();
        bool square() => tester
            .widget<SearchField>(find.byType(SearchField).first)
            .squareBottom;
        // The search went back up to t00, where nothing sticks.
        expect(square(), isFalse);

        tester.state<ScrollableState>(tree()).position.jumpTo(600);
        await tester.pumpAndSettle();
        expect(square(), isTrue);
      });

      testDesktop('the wheel over the stuck rows scrolls the tree', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final position = tester.state<ScrollableState>(tree()).position;
        final before = position.pixels;
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: tester.getCenter(inTree('tables').last),
            scrollDelta: const Offset(0, 50),
          ),
        );
        await tester.pumpAndSettle();
        expect(position.pixels, before + 50);
      });

      testDesktop('the scrollbar is over the stuck rows', (tester) async {
        await scrollIntoTables(tester);
        final list = find.descendant(
          of: find.byType(ExplorerPanel),
          matching: find.byType(ListView),
        );
        bool isBar(Widget w) => w is RawScrollbar;
        final bar = find.ancestor(
          of: list,
          matching: find.byWidgetPredicate(isBar),
        );
        expect(bar, findsOneWidget, reason: 'the list draws none of its own');
        // The stack of the list and the stuck rows over it is under the bar.
        expect(
          find.descendant(
            of: bar,
            matching: find.ancestor(of: list, matching: find.byType(Stack)),
          ),
          findsWidgets,
        );
      });

      testDesktop('up arrow shows the row above under the stuck rows', (
        tester,
      ) async {
        await scrollIntoTables(tester);
        final top = tester.getTopLeft(tree()).dy;
        // The first table shown whole under the two stuck rows.
        final first = [for (var i = 0; i < 80; i++) 't${'$i'.padLeft(2, '0')}']
            .firstWhere((t) {
              final found = inTree(t);
              return found.evaluate().isNotEmpty &&
                  tester.getTopLeft(found).dy >= top + 48;
            });
        await tester.tap(inTree(first));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        final above =
            't${'${int.parse(first.substring(1)) - 1}'.padLeft(2, '0')}';
        expect(
          tester.getTopLeft(inTree(above)).dy,
          greaterThanOrEqualTo(top + 48),
        );
      });
    });

    testDesktop('expanding a data source lists its tables, columns, indexes', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('tables'), findsOneWidget);
      expect(find.text('views'), findsOneWidget);
      expect(find.text('routines'), findsNothing, reason: 'there are none');
      expect(find.text('people'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('people'), findsOneWidget);
      expect(find.text('top_people'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('id'), findsOneWidget);
      expect(find.text('INTEGER not null'), findsOneWidget);
      expect(find.byIcon(Icons.key), findsOneWidget);
      expect(find.text('indexes'), findsOneWidget);
    });

    testDesktop('a search shows only the matching rows and the nodes they '
        'are in', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
      }
      expect(inTree('id'), findsOneWidget);
      expect(inTree('views'), findsOneWidget);

      final field = find.widgetWithText(TextField, 'Search database');
      await tester.enterText(field, 'name');
      await tester.pumpAndSettle();
      for (final shown in ['shop.sqlite', 'tables', 'people']) {
        expect(inTree(shown), findsOneWidget, reason: shown);
      }
      // The column, and the search in the field.
      expect(inTree('name'), findsNWidgets(2));
      for (final hidden in ['views', 'id', 'indexes']) {
        expect(inTree(hidden), findsNothing, reason: hidden);
      }

      await tester.enterText(field, '');
      await tester.pumpAndSettle();
      expect(inTree('id'), findsOneWidget);
      expect(inTree('views'), findsOneWidget);
    });

    testDesktop('a table tab closed while it connects is left alone', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      connecting = Completer();
      workspace.openTable(db.profiles().single, 'people');
      await tester.pump();
      await tester.pump();
      final tab = container.read(workspaceProvider).active!;
      expect(tab, isA<TableTab>());
      workspace.close(tab.id);
      await tester.pump();

      connecting!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testDesktop('double-clicking a table opens its data in a tab', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      // Let the console tab finish its default query first.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));

      final active = container.read(workspaceProvider).active;
      expect(active, isA<TableTab>());
      expect(fake.lastSql, 'SELECT * FROM "people"\nLIMIT 1001');
      expect(find.text('people'), findsWidgets);
    });

    testDesktop('the count of changes leaves the submit icon visible', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2);
      await tester.pumpAndSettle();
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final submit = tester.getRect(find.byIcon(Icons.arrow_upward));
      final count = tester.getRect(
        find.descendant(of: find.byType(Badge), matching: find.text('1')),
      );
      expect(count.left, greaterThan(submit.center.dx));
      expect(count.bottom, lessThan(submit.center.dy));
    });

    testDesktop('an edited cell is written with Ctrl+Enter, then reloaded', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])))
        ..finish(rows: 2)
        ..changesOneRow = (sql) => !sql.startsWith('SELECT');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Submit (Ctrl+Enter)'), findsOneWidget);

      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      // Ctrl+Enter in the open editor keeps the value and submits it.
      fake.executed.clear();
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(fake.executed, [
        'BEGIN',
        'UPDATE "people" SET "name" = \'Anna\' WHERE "id" = \'1\'',
        'COMMIT',
        'SELECT * FROM "people"\nLIMIT 1001',
      ]);
    });

    testDesktop('a date column is edited with a calendar under the cell', (
      tester,
    ) async {
      fake.details = const {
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
              name: 'born',
              declaredType: 'DATE',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [],
        ),
      };
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      final rows = ResultChunkBuilder(['id', 'born']);
      rows.columns[0].addInt(1);
      rows.columns[1].addText('1990-05-17');
      fake
        ..emit(const QueryColumns(['id', 'born']))
        ..emit(QueryRows(rows.build()))
        ..finish(rows: 1);
      await tester.pumpAndSettle();

      final grid = tester.state<DataGridState>(
        find.descendant(
          of: find.byType(TableDataView),
          matching: find.byType(DataGrid),
        ),
      );
      grid.edit((row: 0, column: 0));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Next month'), findsNothing);
      grid.edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TemporalPicker),
          matching: find.text('20'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        '1990-05-20',
      );
    });

    testDesktop('a refused change shows its error behind an icon', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1)
        ..changesOneRow = (sql) => !sql.startsWith('UPDATE');
      await tester.pumpAndSettle();
      tester
          .state<DataGridState>(
            find.descendant(
              of: find.byType(TableDataView),
              matching: find.byType(DataGrid),
            ),
          )
          .edit((row: 0, column: 1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Anna');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      fake.fail(const SqlError('CHECK constraint failed: name'));
      await tester.pumpAndSettle();

      expect(find.textContaining('CHECK constraint'), findsNothing);
      await tester.tap(find.byTooltip(RegExp('CHECK constraint')));
      await tester.pumpAndSettle();
      expect(find.text('CHECK constraint failed: name'), findsOneWidget);
    });

    testDesktop('a table without a primary key says how its rows are found', (
      tester,
    ) async {
      fake.details = {
        'people': const TableDetails(
          name: 'people',
          columns: [
            ColumnInfo(
              name: 'id',
              declaredType: 'INTEGER',
              notNull: false,
              primaryKeyPosition: 0,
            ),
          ],
          indexes: [],
        ),
      };
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('people'));
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])))
        ..finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.byTooltip(RegExp('found by all its values')), findsOneWidget);
      expect(
        find.textContaining('no primary key'),
        findsNothing,
        reason: 'a sentence does not fit the toolbar',
      );
      final add = tester.widget<IconButton>(
        find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Add row (Alt+Insert)',
        ),
      );
      expect(add.onPressed, isNotNull);
    });

    testDesktop('databases with schemas show them as a level of the tree', (
      tester,
    ) async {
      fake
        ..schemas = const ['analytics', 'public']
        ..objects = const [
          SchemaObject(
            'daily_sales',
            SchemaObjectKind.table,
            schema: 'analytics',
          ),
          SchemaObject('orders', SchemaObjectKind.table, schema: 'public'),
        ];
      final container = await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('analytics'), findsOneWidget);
      expect(find.text('orders'), findsNothing);

      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      // The tables folder.
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      await doubleClick(tester, find.text('daily_sales'));
      final tab = container.read(workspaceProvider).active! as TableTab;
      expect(tab.title, 'analytics.daily_sales');
      expect(
        fake.lastSql,
        'SELECT * FROM "analytics"."daily_sales"\nLIMIT 1001',
      );
    });

    testDesktop('routines are listed in a folder of their own', (tester) async {
      fake.objects = const [
        SchemaObject('people', SchemaObjectKind.table),
        SchemaObject('touch', SchemaObjectKind.routine, detail: 'procedure'),
        SchemaObject('touch', SchemaObjectKind.routine, detail: 'function'),
      ];
      await pumpApp(tester);
      await tester.tap(treeExpanders().first);
      await tester.pumpAndSettle();
      expect(find.text('views'), findsNothing);
      await tester.tap(treeExpanders().last);
      await tester.pumpAndSettle();
      expect(find.text('touch'), findsNWidgets(2));
      expect(find.text('procedure'), findsOneWidget);
      expect(find.byIcon(Icons.functions), findsNWidgets(2));
    });

    group('keyboard in the tree', () {
      Finder inTree(String label) => find.descendant(
        of: find.byType(ExplorerPanel),
        matching: find.text(label),
      );

      bool isSelected(String label) => find
          .ancestor(
            of: inTree(label),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  (w.decoration as BoxDecoration?)?.color != null,
            ),
          )
          .evaluate()
          .isNotEmpty;

      Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      testDesktop('a click in the tree takes the keyboard from the editor', (
        tester,
      ) async {
        await pumpApp(tester);
        expect(FocusManager.instance.primaryFocus?.debugLabel, isNot('tree'));
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('a click beside a name selects its row', (tester) async {
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tapAt(
          tester.getTopRight(inTree('people')) +
              Offset(24, tester.getSize(inTree('people')).height / 2),
        );
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('a secondary click selects the row its menu is for', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(inTree('people'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);
        expect(isSelected('shop.sqlite'), isFalse);
      });

      testDesktop('every item of the tree\'s menus has an icon', (
        tester,
      ) async {
        await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        for (final (row, item) in [
          ('shop.sqlite', 'Refresh'),
          ('people', 'Open data'),
          ('name', 'Modify Column…'),
        ]) {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          expect(find.text(item), findsOneWidget, reason: row);
          final choices = tester.widgetList<ChoiceRow>(find.byType(ChoiceRow));
          expect(choices, isNotEmpty);
          for (final choice in choices) {
            expect(
              choice.leading,
              isA<Icon>(),
              reason: '$row: ${choice.label}',
            );
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      });

      testDesktop('a column\'s menu opens its table\'s structure at the '
          'column, whose rename shows as a statement', (tester) async {
        fake.structures = const {
          'people': TableStructure(
            name: 'people',
            columns: [
              ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
              ColumnDef(name: 'name', type: 'TEXT'),
            ],
            keys: [
              KeyDef(name: '', primary: true, columns: ['id']),
            ],
          ),
        };
        final container = await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        await tester.tap(inTree('name'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();

        final tab = container.read(workspaceProvider).active;
        expect(
          tab,
          isA<StructureTab>().having((t) => t.target, 'target', (
            kind: StructureKind.column,
            name: 'name',
          )),
        );
        expect(find.text('Modify people'), findsOneWidget);
        final view = find.byType(StructureView);
        expect(
          find.descendant(of: view, matching: find.text('No changes')),
          findsOneWidget,
        );
        expect(
          tester
              .getTopLeft(
                find.descendant(
                  of: view,
                  matching: find.byIcon(Icons.table_chart_outlined),
                ),
              )
              .dx,
          tester
              .getTopLeft(
                find.descendant(of: view, matching: find.byIcon(Icons.add)),
              )
              .dx,
          reason: 'the tree starts under the toolbar\'s first button',
        );
        final card = tester.getRect(
          find.descendant(
            of: view,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).borderRadius != null &&
                  (w.decoration as BoxDecoration).border != null,
            ),
          ),
        );
        for (final scroll in tester.widgetList<Scrollable>(
          find.descendant(of: view, matching: find.byType(Scrollable)),
        )) {
          final rect = tester.getRect(find.byWidget(scroll));
          // The toolbar over the card and the preview under it.
          if (rect.bottom <= card.top || rect.top > card.bottom) continue;
          expect(
            card.deflate(1).expandToInclude(rect),
            card.deflate(1),
            reason: 'rows scroll inside the card\'s frame',
          );
        }

        await tester.enterText(
          find.descendant(
            of: view,
            matching: find.widgetWithText(TextField, 'name'),
          ),
          'full_name',
        );
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is SelectableText &&
                w.textSpan!.toPlainText() ==
                    'ALTER TABLE "people" RENAME COLUMN "name" TO "full_name";',
          ),
          findsOneWidget,
        );

        // Another column's menu shows the same tab at that column, with
        // the rename kept.
        await tester.tap(inTree('id'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).tabs, hasLength(2));
        final editor = container.read(structureEditorProvider(tab!.id));
        expect(editor.selected, (kind: StructureKind.column, index: 0));
        expect(editor.statements, hasLength(1));

        // The renamed column is chosen by the name it was read with.
        await tester.tap(inTree('name'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Modify Column…'));
        await tester.pumpAndSettle();
        expect(container.read(structureEditorProvider(tab.id)).selected, (
          kind: StructureKind.column,
          index: 1,
        ));
      });

      testDesktop('a table\'s and a column\'s menus add items in the '
          'structure tab', (tester) async {
        fake.structures = const {
          'people': TableStructure(
            name: 'people',
            columns: [
              ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
              ColumnDef(name: 'name', type: 'TEXT'),
            ],
          ),
        };
        final container = await pumpApp(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(treeExpanders().first);
          await tester.pumpAndSettle();
        }
        Future<void> pick(String row, String item) async {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          await tester.tap(find.text('New'));
          await tester.pumpAndSettle();
          final choice = find.widgetWithText(ChoiceRow, item);
          expect(tester.widget<ChoiceRow>(choice).leading, isA<Icon>());
          await tester.tap(choice);
          await tester.pumpAndSettle();
        }

        await pick('people', 'Column');
        final tab = container.read(workspaceProvider).active!;
        expect(tab, isA<StructureTab>());
        StructureEditorState editor() =>
            container.read(structureEditorProvider(tab.id));
        expect(editor().edited!.columns.map((c) => c.name), [
          'id',
          'name',
          'column',
        ]);
        expect(
          find.descendant(
            of: find.byType(StructureView),
            matching: find.widgetWithText(TextField, 'column'),
          ),
          findsOneWidget,
          reason: 'the new column\'s properties are shown',
        );

        await pick('name', 'Index');
        expect(container.read(workspaceProvider).active!.id, tab.id);
        expect(editor().edited!.indexes.single.columns, ['name']);
        expect(editor().edited!.columns, hasLength(3));
      });

      group('menu actions', () {
        late String? clipboard;

        Future<ProviderContainer> pumpTree(WidgetTester tester) async {
          clipboard = null;
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async {
              if (call.method == 'Clipboard.setData') {
                clipboard = (call.arguments as Map)['text'] as String;
              }
              return null;
            },
          );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockMethodCallHandler(SystemChannels.platform, null),
          );
          fake.structures = const {
            'people': TableStructure(
              name: 'people',
              columns: [
                ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
                ColumnDef(name: 'name', type: 'TEXT'),
              ],
            ),
          };
          final container = await pumpApp(tester);
          for (var i = 0; i < 3; i++) {
            await tester.tap(treeExpanders().first);
            await tester.pumpAndSettle();
          }
          return container;
        }

        Future<void> pick(
          WidgetTester tester,
          String row,
          String search,
        ) async {
          await tester.tap(inTree(row), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          tester.testTextInput.enterText(search);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
        }

        testDesktop('copy names and the DDL', (tester) async {
          fake.ddl = 'CREATE TABLE people (id INTEGER);';
          await pumpTree(tester);
          for (final (row, search, text) in [
            ('people', 'copy name', 'people'),
            ('people', 'qualified', '"people"'),
            ('people', 'ddl', fake.ddl),
            ('name', 'copy name', 'name'),
            ('name', 'qualified', '"people"."name"'),
          ]) {
            await pick(tester, row, search);
            expect(clipboard, text, reason: '$row: $search');
          }
        });

        testDesktop('rename puts the keyboard into the name', (tester) async {
          final container = await pumpTree(tester);
          for (final (row, name) in [
            ('people', 'people'),
            ('name', 'name'),
            // Already selected in the open tab.
            ('name', 'name'),
          ]) {
            await pick(tester, row, 'rename');
            expect(
              container.read(workspaceProvider).active,
              isA<StructureTab>(),
            );
            final field = tester.widget<EditableText>(
              find.descendant(
                of: find.byType(StructureView),
                matching: find.byWidgetPredicate(
                  (w) => w is EditableText && w.focusNode.hasFocus,
                ),
              ),
            );
            expect(field.controller.text, name);
            expect(
              field.controller.selection.textInside(field.controller.text),
              name,
            );
          }
        });

        testDesktop('drop removes the column in the structure tab only', (
          tester,
        ) async {
          final container = await pumpTree(tester);
          await pick(tester, 'name', 'drop');
          final tab = container.read(workspaceProvider).active!;
          final editor = container.read(structureEditorProvider(tab.id));
          expect(editor.edited!.columns.single.name, 'id');
          expect(editor.hasChanges, isTrue);
          expect(fake.executed, isEmpty);
        });

        testDesktop('drop of a table asks first, with the statement', (
          tester,
        ) async {
          fake.changesOneRow = (_) => true;
          await pumpTree(tester);
          await pick(tester, 'people', 'drop');
          expect(find.text('Drop table people?'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is SelectableText &&
                  w.textSpan?.toPlainText() == 'DROP TABLE "people";',
            ),
            findsOneWidget,
          );
          expect(find.byType(CheckboxListTile), findsNothing);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(find.text('Drop table people?'), findsNothing);
          expect(fake.executed, isEmpty, reason: 'Enter is on Cancel');

          await pick(tester, 'people', 'drop');
          fake.objects = const [];
          await tester.tap(find.widgetWithText(FilledButton, 'Drop'));
          await tester.pumpAndSettle();
          expect(fake.executed, ['DROP TABLE "people"']);
          expect(find.text('Drop table people?'), findsNothing);
          expect(inTree('people'), findsNothing);
        });

        testDesktop('removing a data source asks first', (tester) async {
          final container = await pumpTree(tester);
          await pick(tester, 'shop.sqlite', 'remove');
          expect(find.text('Remove shop.sqlite?'), findsOneWidget);
          expect(container.read(profilesProvider), hasLength(1));
          await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
          await tester.pumpAndSettle();
          expect(container.read(profilesProvider), isEmpty);
          expect(find.text('Remove shop.sqlite?'), findsNothing);
        });

        testDesktop('a view has no Truncate', (tester) async {
          await pumpTree(tester);
          for (
            var i = 0;
            i < 3 && inTree('top_people').evaluate().isEmpty;
            i++
          ) {
            await tester.tap(treeExpanders().last);
            await tester.pumpAndSettle();
          }
          await tester.tap(inTree('top_people'), buttons: kSecondaryButton);
          await tester.pumpAndSettle();
          expect(find.text('Drop…'), findsOneWidget);
          expect(find.text('Truncate…'), findsNothing);
        });

        testDesktop('refresh reads the table again', (tester) async {
          await pumpTree(tester);
          fake.details = {
            ...fake.details,
            'people': const TableDetails(
              name: 'people',
              columns: [
                ColumnInfo(
                  name: 'nickname',
                  declaredType: 'TEXT',
                  notNull: false,
                  primaryKeyPosition: 0,
                ),
              ],
              indexes: [],
            ),
          };
          await pick(tester, 'people', 'refresh');
          expect(inTree('nickname'), findsOneWidget);
          expect(inTree('name'), findsNothing);
        });

        testDesktop('refresh of a folder reads the tables again', (
          tester,
        ) async {
          await pumpTree(tester);
          fake.objects = [
            ...fake.objects,
            const SchemaObject('pets', SchemaObjectKind.table),
          ];
          await pick(tester, 'tables', 'refresh');
          expect(inTree('pets'), findsOneWidget);
          expect(inTree('name'), findsOneWidget, reason: 'nodes stay open');
        });

        testDesktop('a table created in a console appears in the tree', (
          tester,
        ) async {
          final container = await pumpTree(tester);
          final tab = container.read(workspaceProvider).active!;
          final query = container.read(queryTabProvider(tab.id).notifier);
          Future<void> run(String sql) async {
            unawaited(query.run(sql));
            await tester.pump();
            fake
              ..emit(
                QueryStatementFinished(
                  start: 0,
                  end: sql.length,
                  elapsed: Duration.zero,
                ),
              )
              ..finish();
            await tester.pumpAndSettle();
          }

          fake.objects = [
            ...fake.objects,
            const SchemaObject('pets', SchemaObjectKind.table),
          ];
          final reads = fake.schemaReads;
          await run('UPDATE people SET id = 1');
          expect(fake.schemaReads, reads);
          await run('CREATE TABLE pets (id INTEGER)');
          expect(inTree('pets'), findsOneWidget);

          // In a transaction the tree's connection sees it at the commit.
          fake.objects = [
            ...fake.objects,
            const SchemaObject('toys', SchemaObjectKind.table),
          ];
          await run('COMMIT');
          expect(inTree('toys'), findsOneWidget);
        });

        testDesktop('refresh of a schema reads its objects again', (
          tester,
        ) async {
          fake
            ..schemas = const ['shop']
            ..objects = const [
              SchemaObject('orders', SchemaObjectKind.table, schema: 'shop'),
            ];
          await pumpTree(tester);
          expect(inTree('orders'), findsOneWidget);
          fake.objects = const [
            SchemaObject('invoices', SchemaObjectKind.table, schema: 'shop'),
          ];
          await pick(tester, 'shop', 'refresh');
          expect(inTree('invoices'), findsOneWidget);
          expect(inTree('orders'), findsNothing);
        });
      });

      testDesktop('a structure tab\'s tree keeps the table and the folder on '
          'top, and searches its items', (tester) async {
        fake.structures = {
          'people': TableStructure(
            name: 'people',
            columns: [
              for (var i = 0; i < 40; i++)
                ColumnDef(name: 'col_${'$i'.padLeft(2, '0')}', type: 'TEXT'),
            ],
          ),
        };
        final container = await pumpApp(tester);
        container
            .read(workspaceProvider.notifier)
            .openStructure(container.read(profilesProvider).first, 'people');
        await tester.pumpAndSettle();
        final view = find.descendant(
          of: find.byType(StructureView),
          matching: find.byType(TreeView),
        );
        Finder inStructure(String label) =>
            find.descendant(of: view, matching: find.text(label));
        // The first is the search field's.
        final list = find.descendant(
          of: view,
          matching: find.byType(Scrollable),
        );
        tester.state<ScrollableState>(list.at(1)).position.jumpTo(400);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(list.at(1)).dy;
        // The copies are drawn over the list, after its rows.
        expect(tester.getCenter(inStructure('people').last).dy - top, 12);
        expect(tester.getCenter(inStructure('columns').last).dy - top, 36);

        await tester.enterText(
          find.descendant(of: view, matching: find.byType(TextField)).first,
          'c17',
        );
        await tester.pumpAndSettle();
        expect(inStructure('col_17'), findsOneWidget);
        expect(inStructure('col_18'), findsNothing);
        expect(
          container
              .read(
                structureEditorProvider(
                  container.read(workspaceProvider).active!.id,
                ),
              )
              .selected,
          (kind: StructureKind.column, index: 17),
          reason: 'the match is selected',
        );
      });

      testDesktop('arrows walk the tree, opening and closing nodes', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();

        // Right opens a node and goes into it.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('tables'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('id'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('indexes'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people_name'), isTrue);

        // Left closes an open node and stays on it, or else goes to the
        // parent.
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('indexes'), isTrue);
        expect(inTree('people_name'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('indexes'), isTrue);
        expect(inTree('people_name'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        expect(inTree('id'), findsOneWidget);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        expect(inTree('id'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('tables'), isTrue);

        // On a leaf, right goes on to the next row.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('views'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowUp);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('tables'), isTrue);

        // Enter does what a double click does.
        await key(tester, LogicalKeyboardKey.enter);
        expect(inTree('people'), findsNothing);
      });

      testDesktop('the list scrolls to the selected row', (tester) async {
        fake.objects = [
          for (var i = 0; i < 80; i++)
            SchemaObject('table_$i', SchemaObjectKind.table),
        ];
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowRight);
        for (var i = 0; i < 79; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(isSelected('table_79'), isTrue);
        final list = tester.getRect(
          find.descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byType(ListView),
          ),
        );
        final row = tester.getRect(inTree('table_79'));
        expect(list.top <= row.top && row.bottom <= list.bottom, isTrue);

        for (var i = 0; i < 79; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(isSelected('table_0'), isTrue);
        final first = tester.getRect(inTree('table_0'));
        expect(list.top <= first.top, isTrue);
      });

      testDesktop('closing a node closes everything open inside it', (
        tester,
      ) async {
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        // Open the data source, its tables and the people table.
        for (var i = 0; i < 3; i++) {
          await key(tester, LogicalKeyboardKey.arrowRight);
        }
        expect(inTree('id'), findsOneWidget);

        // Back up to the data source and close it from the keyboard...
        for (var i = 0; i < 3; i++) {
          await key(tester, LogicalKeyboardKey.arrowUp);
        }
        expect(isSelected('shop.sqlite'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(inTree('tables'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('tables'), findsOneWidget);
        expect(inTree('people'), findsNothing, reason: 'tables stays closed');

        // ...and with the mouse.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('people'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.expand_more).first);
        await tester.pumpAndSettle();
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(inTree('tables'), findsOneWidget);
        expect(inTree('people'), findsNothing);
      });

      testDesktop('menus open where they are asked for at any scale', (
        tester,
      ) async {
        await pumpApp(tester, scale: 1.5);
        final click = tester.getCenter(inTree('shop.sqlite'));
        await tester.tapAt(click, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        final menu = tester.getTopLeft(
          find.ancestor(
            of: find.text('Search'),
            matching: find.byType(TextField),
          ),
        );
        expect((menu - click).distance, lessThan(30));
        expect(find.text('Open console'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        final add = tester.getRect(find.byTooltip('Add a data source'));
        await tester.tap(find.byTooltip('Add a data source'));
        await tester.pumpAndSettle();
        final list = tester.getTopLeft(
          find.ancestor(
            of: find.text('Search'),
            matching: find.byType(TextField),
          ),
        );
        expect(list.dx, closeTo(add.left + 6 * 1.5, 2), reason: 'under it');
        expect(list.dy, greaterThan(add.bottom));
        expect(list.dy - add.bottom, lessThan(30));
        expect(find.text('PostgreSQL…'), findsOneWidget);
      });

      testDesktop('typing searches the shown rows loosely', (tester) async {
        fake.objects = const [
          SchemaObject('order_items', SchemaObjectKind.table),
          SchemaObject('orders', SchemaObjectKind.table),
          SchemaObject('people', SchemaObjectKind.table),
        ];
        await pumpApp(tester);
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(isSelected('order_items'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
        await tester.pumpAndSettle();
        expect(inTree('oi'), findsOneWidget, reason: 'the search shows');
        expect(isSelected('order_items'), isTrue);

        await key(tester, LogicalKeyboardKey.backspace);
        expect(isSelected('order_items'), isTrue);
        // Up and down go from match to match: "orders", then "people".
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('orders'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('orders'), isTrue);

        await key(tester, LogicalKeyboardKey.escape);
        expect(inTree('o'), findsNothing);
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('order_items'), isTrue, reason: 'every row again');
      });

      testDesktop('the search field over the tree searches it from the '
          'keyboard', (tester) async {
        fake.objects = const [
          SchemaObject('order_items', SchemaObjectKind.table),
          SchemaObject('orders', SchemaObjectKind.table),
          SchemaObject('people', SchemaObjectKind.table),
        ];
        await pumpApp(tester);
        final field = find.widgetWithText(TextField, 'Search database');
        expect(field, findsOneWidget, reason: 'always shown');
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowDown);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('people'), isTrue);

        await tester.tap(field);
        await tester.enterText(field, 'ord');
        await tester.pumpAndSettle();
        expect(isSelected('orders'), isTrue, reason: 'the nearest match');
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree search');
        await key(tester, LogicalKeyboardKey.arrowUp);
        expect(isSelected('order_items'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowDown);
        expect(isSelected('orders'), isTrue);

        await key(tester, LogicalKeyboardKey.escape);
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);

        // Typing into the tree shows in the field; a click on a row keeps
        // the search.
        await tester.tap(inTree('people'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.keyO);
        expect(tester.widget<TextField>(field).controller!.text, 'o');
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(inTree('people'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.text, 'o');
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree');
      });

      testDesktop('Left and Right in the search field close and open the '
          'selected node, which shows all its rows', (tester) async {
        await pumpApp(tester);
        final field = find.widgetWithText(TextField, 'Search database');
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await key(tester, LogicalKeyboardKey.arrowRight);
        await key(tester, LogicalKeyboardKey.arrowRight);
        await tester.tap(field);
        await tester.enterText(field, 'peo');
        await tester.pumpAndSettle();
        expect(isSelected('people'), isTrue);

        // As in the tree: Right opens the node and goes to its first row.
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('id'), findsOneWidget, reason: 'no match, yet shown');
        expect(inTree('name'), findsOneWidget);
        expect(isSelected('id'), isTrue);
        expect(FocusManager.instance.primaryFocus?.debugLabel, 'tree search');
        expect(tester.widget<TextField>(field).controller!.text, 'peo');

        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(isSelected('people'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowLeft);
        expect(inTree('id'), findsNothing, reason: 'closed again');
        expect(isSelected('people'), isTrue, reason: 'stays on the node');

        // Nodes closed during the search stay, though the match is hidden.
        for (var i = 0; i < 4; i++) {
          await key(tester, LogicalKeyboardKey.arrowLeft);
        }
        expect(inTree('people'), findsNothing);
        expect(inTree('shop.sqlite'), findsOneWidget);
        expect(isSelected('shop.sqlite'), isTrue);
        await key(tester, LogicalKeyboardKey.arrowRight);
        expect(inTree('tables'), findsOneWidget, reason: 'opened again');
      });

      testDesktop('Alt with an arrow still switches tabs from the tree', (
        tester,
      ) async {
        final container = await pumpApp(tester);
        container
            .read(workspaceProvider.notifier)
            .openTable(db.profiles().single, 'people');
        await tester.pumpAndSettle();
        await tester.tap(inTree('shop.sqlite'));
        await tester.pumpAndSettle();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      });
    });

    group('shown schemas', () {
      const mariadb = ConnectionProfile(
        id: 'mariadb:1',
        name: 'shop server',
        driver: DriverKind.mariadb,
        host: 'db.local',
        port: 3306,
        database: 'shop',
        user: 'reader',
      );

      setUp(() {
        fake
          ..schemas = const ['analytics', 'shop', 'staging']
          ..objects = const [
            SchemaObject('orders', SchemaObjectKind.table, schema: 'shop'),
          ];
      });

      Finder schemaRow(String name) => find.descendant(
        of: find.byType(ExplorerPanel),
        matching: find.text(name),
      );

      testDesktop('a console runs in the database picked in its toolbar', (
        tester,
      ) async {
        fake
          ..dialect = const MariaDbDialect()
          ..changesOneRow = (_) => true;
        db.saveProfile(mariadb);
        final container = await pumpApp(tester, database: null);
        final workspace = container.read(workspaceProvider.notifier);
        Finder select() => find.descendant(
          of: find.byType(ConsoleView),
          matching: find.byType(SelectBox<String?>),
        );
        String shown() => tester.widget<SelectBox<String?>>(select()).value!;

        final tab = workspace.openConsole(mariadb);
        await tester.pumpAndSettle();
        expect(shown(), 'shop');
        await tester.tap(select());
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceRow, 'staging'));
        await tester.pumpAndSettle();
        expect(shown(), 'staging');
        code(tester).text = 'SELECT 1';
        await tester.pump();
        await tester.tap(find.byIcon(Icons.fast_forward));
        await tester.pumpAndSettle();
        expect(fake.executed, ['USE `staging`', 'SELECT 1']);
        expect(db.consoleSchema(tab.id), 'staging');

        await tester.tap(find.widgetWithText(PanelTab, 'History'));
        await tester.pumpAndSettle();
        expect(
          find.text('${mariadb.name} · staging'),
          findsNWidgets(2),
          reason: 'in the list and over the chosen query',
        );

        workspace
          ..close(tab.id)
          ..openTableConsole(mariadb, 'daily', schema: 'analytics');
        await tester.pumpAndSettle();
        expect(shown(), 'analytics');
      });

      testDesktop('a default database is the only one shown at first', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(schemaRow('shop'), findsOneWidget);
        expect(schemaRow('analytics'), findsNothing);
        expect(find.text('1 of 3'), findsOneWidget);
      });

      Finder picker() => find.byType(SchemaPicker);
      Finder boxes() =>
          find.descendant(of: picker(), matching: find.byType(Checkbox));
      List<bool?> ticks(WidgetTester tester) => [
        for (final box in tester.widgetList<Checkbox>(boxes())) box.value,
      ];

      testDesktop('the count opens a searchable list that adds databases', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1 of 3'));
        await tester.pumpAndSettle();

        // The shown database first, then all of them.
        expect(find.text('Shown databases'), findsOneWidget);
        expect(ticks(tester), [true, false, true, false]);
        final shop = tester.widget<Checkbox>(boxes().first);
        expect(shop.onChanged, isNull, reason: 'the default stays');

        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          'STA',
        );
        await tester.pumpAndSettle();
        expect(boxes(), findsOneWidget);
        await tester.tap(boxes());
        await tester.pumpAndSettle();
        expect(db.profiles().single.shownSchemas, ['staging']);

        await tester.enterText(
          find.descendant(of: picker(), matching: find.byType(TextField)),
          '',
        );
        await tester.pumpAndSettle();
        expect(ticks(tester), [
          true,
          false,
          true,
          true,
        ], reason: 'a ticked database keeps its place');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(picker(), findsNothing);
        expect(schemaRow('staging'), findsOneWidget);
        expect(schemaRow('analytics'), findsNothing);
        expect(find.text('2 of 3'), findsOneWidget);
        expect(
          tester.getTopLeft(schemaRow('shop')).dy,
          lessThan(tester.getTopLeft(schemaRow('staging')).dy),
        );
        expect(schemaRow('default'), findsOneWidget);
      });

      testDesktop('the list opens under the count at any interface scale', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        await pumpApp(tester, database: null, scale: 1.5);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        final count = tester.getRect(find.text('1 of 3'));
        await tester.tap(find.text('1 of 3'));
        await tester.pumpAndSettle();
        final list = tester.getRect(picker());
        expect(list.top, closeTo(count.bottom, 12));
        expect(list.left, closeTo(count.left, 12));
      });

      testDesktop('a tab names the database only when several are shown', (
        tester,
      ) async {
        db.saveProfile(mariadb);
        final container = await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        container
            .read(workspaceProvider.notifier)
            .openTable(db.profiles().single, 'orders', schema: 'shop');
        await tester.pumpAndSettle();
        Finder tabText(String text) => find.descendant(
          of: find.byType(WorkspaceTabs),
          matching: find.text(text),
        );
        expect(tabText('orders'), findsOneWidget);
        expect(tabText('shop.orders'), findsNothing);

        container.read(profilesProvider.notifier).showSchemas(mariadb.id, [
          'staging',
        ]);
        await tester.pumpAndSettle();
        expect(tabText('shop.orders'), findsOneWidget);
      });

      testDesktop('without a default database every one is shown', (
        tester,
      ) async {
        db.saveProfile(
          const ConnectionProfile(
            id: 'mariadb:2',
            name: 'any',
            driver: DriverKind.mariadb,
            host: 'db.local',
            port: 3306,
            user: 'reader',
          ),
        );
        await pumpApp(tester, database: null);
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        expect(schemaRow('analytics'), findsOneWidget);
        expect(find.text('3 of 3'), findsOneWidget);
      });
    });

    testDesktop('closing a tab closes its connection', (tester) async {
      final container = await pumpApp(tester);
      await tester.tap(find.byTooltip('Close (Ctrl+F4)'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
      expect(fake.closed, isTrue);
    });

    testDesktop('a tab\'s menu closes, pins and reopens tabs', (tester) async {
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      final console = container.read(workspaceProvider).tabs.single;
      workspace.openSettings();
      await tester.pumpAndSettle();
      // Stops short of settling: the flash of a moved tab is still on.
      Future<void> pick(String item) async {
        await tester.tapAt(
          tester.getCenter(find.byIcon(Icons.terminal)),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      Color tileColor() => tester
          .widget<Material>(
            find
                .ancestor(
                  of: find.byIcon(Icons.terminal),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color!;

      expect(tileColor().a, 0);
      await pick('Pin Tab');
      expect(container.read(workspaceProvider).isPinned(console.id), isTrue);
      expect(tileColor().a, greaterThan(0), reason: 'the moved tab flashes');
      await tester.pumpAndSettle();
      expect(tileColor().a, 0);
      expect(find.byTooltip('Unpin'), findsOneWidget);

      await pick('Close All Tabs');
      expect(container.read(workspaceProvider).tabs, [console]);

      await pick('Reopen Closed Tab');
      expect(container.read(workspaceProvider).tabs, hasLength(2));
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());

      await tester.tap(find.byTooltip('Unpin'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).pinned, isEmpty);
      expect(find.byTooltip('Unpin'), findsNothing);

      await pick('Pin Tab');
      await tester.pumpAndSettle();
      await tester.tapAt(
        // The settings tab's icon, not the settings button's.
        tester.getCenter(
          find.byWidgetPredicate(
            (w) =>
                w is Icon && w.icon == Icons.settings_outlined && w.size == 15,
          ),
        ),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Pin Tab'), findsOneWidget);
      expect(
        find.text('Unpin All Tabs'),
        findsNothing,
        reason: 'offered on pinned tabs only',
      );
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      await pick('Unpin All Tabs');
      expect(container.read(workspaceProvider).pinned, isEmpty);
      expect(tileColor().a, greaterThan(0), reason: 'unpinned tabs flash');
      await tester.pumpAndSettle();
    });

    testDesktop('middle-clicking a tab closes it', (tester) async {
      final container = await pumpApp(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.terminal)),
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs, isEmpty);
    });
  });

  group('the next session', () {
    /// Closes the app and starts it again on the same app database.
    Future<ProviderContainer> restart(
      WidgetTester tester, {
      String? database,
    }) async {
      await tester.pumpWidget(const SizedBox());
      return pumpApp(tester, database: database);
    }

    // The tree's list, not the search field's own scrollable.
    Finder tree() => find
        .descendant(
          of: find.descendant(
            of: find.byType(ExplorerPanel),
            matching: find.byType(ListView),
          ),
          matching: find.byType(Scrollable),
        )
        .first;

    ScrollPosition treeScroll(WidgetTester tester) =>
        tester.state<ScrollableState>(tree()).position;

    testDesktop("a console keeps its text and selection", (tester) async {
      await pumpApp(tester);
      await typeSql(tester, 'SELECT 1;\nSELECT 2;');
      code(tester).selectRange(17, 18);
      // Closed before the text rested: it is saved on the way out.
      final container = await restart(tester, database: '/data/shop.sqlite');
      expect(
        container.read(workspaceProvider).tabs,
        hasLength(1),
        reason: 'the start-up argument shows the console left open on it',
      );
      expect(code(tester).text, 'SELECT 1;\nSELECT 2;');
      expect(code(tester).selectedRange, (start: 17, end: 18));
    });

    testDesktop('an emptied console stays empty', (tester) async {
      await pumpApp(tester);
      await typeSql(tester, '');
      await tester.pump(const Duration(seconds: 1));
      await restart(tester);
      expect(code(tester).text, isEmpty);
    });

    testDesktop('a tab connects when it is first shown', (tester) async {
      var container = await pumpApp(tester);
      final hidden = container.read(workspaceProvider).active!;
      container
          .read(workspaceProvider.notifier)
          .openTable(container.read(profilesProvider).single, 'people');
      await tester.pumpAndSettle();

      container = await restart(tester);
      expect(container.read(queryTabProvider(hidden.id)).connected, isFalse);
      container.read(workspaceProvider.notifier).activate(hidden.id);
      await tester.pumpAndSettle();
      expect(container.read(queryTabProvider(hidden.id)).connected, isTrue);
    });

    testDesktop('a table tab keeps the WHERE and ORDER BY it applied', (
      tester,
    ) async {
      var container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openTable(container.read(profilesProvider).single, 'people');
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id > 1');
      await tester.enterText(
        find.widgetWithText(TextField, 'ORDER BY'),
        'name DESC',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      // Typed and never applied: not kept.
      await tester.enterText(find.widgetWithText(TextField, 'WHERE'), 'id >');
      await tester.pumpAndSettle();

      container = await restart(tester);
      expect(find.widgetWithText(TextField, 'id > 1'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'name DESC'), findsOneWidget);
      expect(
        fake.lastSql,
        'SELECT * FROM "people" WHERE id > 1 ORDER BY name DESC\nLIMIT 1001',
      );
    });

    group('the tree', () {
      Future<void> openTables(WidgetTester tester) async {
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }

      setUp(() {
        fake.objects = [
          for (var i = 0; i < 80; i++)
            SchemaObject('t${'$i'.padLeft(2, '0')}', SchemaObjectKind.table),
        ];
      });

      testDesktop('keeps its open nodes and scroll', (tester) async {
        await pumpApp(tester);
        await openTables(tester);
        treeScroll(tester).jumpTo(600);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(find.text('t30')).dy;

        await restart(tester);
        expect(treeScroll(tester).pixels, 600);
        expect(tester.getTopLeft(find.text('t30')).dy, top);
      });

      testDesktop('scrolls to the same node when rows were added above', (
        tester,
      ) async {
        await pumpApp(tester);
        await openTables(tester);
        treeScroll(tester).jumpTo(600);
        await tester.pumpAndSettle();
        final top = tester.getTopLeft(find.text('t30')).dy;

        fake.objects = [
          const SchemaObject('a_new', SchemaObjectKind.table),
          ...fake.objects,
        ];
        await restart(tester);
        expect(tester.getTopLeft(find.text('t30')).dy, top);
      });

      testDesktop('forgets the nodes of a removed data source', (tester) async {
        final container = await pumpApp(tester);
        await openTables(tester);
        container
            .read(profilesProvider.notifier)
            .remove(container.read(profilesProvider).single.id);
        await tester.pumpAndSettle();
        await restart(tester, database: '/data/shop.sqlite');
        expect(find.text('t00'), findsNothing);
      });
    });
  });
}
