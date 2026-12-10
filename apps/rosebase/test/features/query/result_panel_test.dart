import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/core/transposed_table.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/features/query/result_panel.dart';
import 'package:rosebase/features/results/result_side_panel.dart';
import 'package:rosebase/grid/cell_editor.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/state/table_editor.dart';

import '../../support/fake_connection.dart';
import '../../support/grid.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  const tabId = 't';
  final peopleEditor = (
    tabId: tabId,
    profileId: shop.id,
    schema: null,
    table: 'people',
  );

  late ResultPanelControls controls;
  late List<(String, bool, SortDirection?)> sorts;
  late List<String> modified;

  /// Opens the tab's connection with the opener: it may wait or fail.
  late Future<DatabaseConnection> Function() opener;

  setUp(() {
    sorts = [];
    modified = [];
    opener = () async => fake;
  });

  /// A result panel of tab [tabId] over the whole test window, its rows
  /// editable when [editable].
  Future<ProviderContainer> pumpPanel(
    WidgetTester tester, {
    bool editable = false,
    bool sortable = false,
    bool modifiable = false,
    TableFilter? filter,
    ValueListenable<({int offset, int? size})?>? window,
    String sql = '',
  }) async {
    db.saveProfile(shop);
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final windows = window ?? ValueNotifier(null);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(db),
          connectionOpenerProvider.overrideWithValue(
            (_, {password, sshSecret}) => opener(),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<({int offset, int? size})?>(
              valueListenable: windows,
              builder: (context, window, _) => ResultPanel(
                tabId: tabId,
                toolbar: (c) {
                  controls = c;
                  return const SizedBox(height: 32);
                },
                sql: () => sql,
                editor: editable ? peopleEditor : null,
                filter: filter,
                window: window,
                onSort: sortable
                    ? (column, {required add, direction}) =>
                          sorts.add((column, add, direction))
                    : null,
                onModifyColumn: modifiable ? modified.add : null,
              ),
            ),
          ),
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(ResultPanel)));
  }

  QueryTabNotifier query(ProviderContainer container) =>
      container.read(queryTabProvider(tabId).notifier);

  Future<void> connect(WidgetTester tester, ProviderContainer container) async {
    await query(container).open(shop);
    await tester.pumpAndSettle();
  }

  /// Runs a query whose rows are [rows] of `people`.
  Future<void> showPeople(
    WidgetTester tester,
    ProviderContainer container, [
    List<(int, String)> rows = const [(1, 'Ann'), (2, 'Bo')],
  ]) async {
    unawaited(query(container).run('SELECT * FROM people'));
    await tester.pump();
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people(rows)))
      ..finish(rows: rows.length);
    await tester.pumpAndSettle();
  }

  DataGrid grid(WidgetTester tester) =>
      tester.widget<DataGrid>(find.byType(DataGrid));

  Finder message(String text) =>
      find.descendant(of: find.byType(ResultPanel), matching: find.text(text));

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool control = false,
    bool alt = false,
  }) async {
    if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (alt) await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(key);
    if (alt) await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('without rows it says what the last query did', (tester) async {
    final gate = Completer<void>();
    opener = () async {
      await gate.future;
      return fake;
    };
    final container = await pumpPanel(tester);
    expect(message('Run a query with Ctrl+Enter'), findsOneWidget);

    final opening = query(container).open(shop);
    await tester.pump();
    expect(message('Connecting…'), findsOneWidget);
    gate.complete();
    await opening;
    await tester.pump();
    expect(message('Run a query with Ctrl+Enter'), findsOneWidget);

    unawaited(query(container).run('DELETE FROM people'));
    await tester.pump();
    expect(message('Running…'), findsOneWidget);
    fake.finish(affected: 1234);
    await tester.pumpAndSettle();
    expect(message('1,234 rows affected'), findsOneWidget);

    unawaited(query(container).run('CREATE TABLE t (a)'));
    await tester.pump();
    fake.finish();
    await tester.pumpAndSettle();
    expect(message('The query returned no result set'), findsOneWidget);
    expect(find.byType(DataGrid), findsNothing);
  });

  testWidgets('a connection that cannot open is an error alert', (
    tester,
  ) async {
    opener = () async => throw const SqlException('unable to open database');
    final container = await pumpPanel(tester);
    await connect(tester, container);
    final alert = tester.widget<Alert>(find.byType(Alert));
    expect(alert.kind, AlertKind.error);
    expect(alert.message, 'Cannot open shop.sqlite: unable to open database');
  });

  testWidgets('a failed query names its line and column in the executed text', (
    tester,
  ) async {
    final container = await pumpPanel(tester, sql: 'SELECT 1;\n  SELEC 2');
    await connect(tester, container);
    unawaited(query(container).run('SELECT 1;\n  SELEC 2'));
    await tester.pump();
    fake.fail(const SqlException('syntax error', offset: 12));
    await tester.pumpAndSettle();
    final alert = tester.widget<Alert>(find.byType(Alert));
    expect(alert.kind, AlertKind.error);
    expect(alert.title, 'Error at line 2, column 3');
    expect(alert.message, 'syntax error');
  });

  testWidgets('an error past the end of the executed text has no position', (
    tester,
  ) async {
    final container = await pumpPanel(tester, sql: 'SELEC');
    await connect(tester, container);
    unawaited(query(container).run('SELEC'));
    await tester.pump();
    fake.fail(const SqlException('syntax error', offset: 40));
    await tester.pumpAndSettle();
    expect(tester.widget<Alert>(find.byType(Alert)).title, 'Error');
  });

  testWidgets('the toolbar shows and hides the value panel, which closes '
      'itself too', (tester) async {
    final container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    expect(controls.showValue, isFalse);
    expect(find.byType(ResultSidePanel), findsNothing);

    controls.toggleValue();
    await tester.pumpAndSettle();
    expect(controls.showValue, isTrue);
    final side = tester.widget<ResultSidePanel>(find.byType(ResultSidePanel));
    expect(side.tab, SidePanelTab.record);
    expect(side.editing, isNull, reason: 'the rows are not editable');

    side.onClose!();
    await tester.pumpAndSettle();
    expect(controls.showValue, isFalse);
    expect(find.byType(ResultSidePanel), findsNothing);
  });

  testWidgets('opening the value shows its tab, and again hides the panel', (
    tester,
  ) async {
    final container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    controls.toggleValue();
    await tester.pumpAndSettle();

    grid(tester).onOpenValue!();
    await tester.pumpAndSettle();
    expect(
      tester.widget<ResultSidePanel>(find.byType(ResultSidePanel)).tab,
      SidePanelTab.value,
      reason: 'the record turns to the value',
    );
    grid(tester).onOpenValue!();
    await tester.pumpAndSettle();
    expect(find.byType(ResultSidePanel), findsNothing);
    grid(tester).onOpenValue!();
    await tester.pumpAndSettle();
    expect(
      tester.widget<ResultSidePanel>(find.byType(ResultSidePanel)).tab,
      SidePanelTab.value,
    );
  });

  testWidgets('a window shows its rows numbered from their place, turned too', (
    tester,
  ) async {
    final window = ValueNotifier<({int offset, int? size})?>((
      offset: 1,
      size: 2,
    ));
    addTearDown(window.dispose);
    final container = await pumpPanel(tester, window: window);
    await connect(tester, container);
    await showPeople(tester, container, [(1, 'Ann'), (2, 'Bo'), (3, 'Cy')]);
    expect(grid(tester).data.rowCount, 2);
    expect(grid(tester).data.format(0, 1), 'Bo');
    expect(grid(tester).firstRowNumber, 2);

    controls.toggleTransposed();
    await tester.pumpAndSettle();
    expect(controls.transposed, isTrue);
    expect(grid(tester).data, isA<TransposedTable>());
    expect([for (final c in grid(tester).data.columns) c.name], ['2', '3']);
  });

  testWidgets('a result without rows is not turned, and says whether a '
      'filter left none', (tester) async {
    final container = await pumpPanel(
      tester,
      filter: (where: 'id > 5', orderBy: ''),
    );
    await connect(tester, container);
    await showPeople(tester, container, const []);
    controls.toggleTransposed();
    await tester.pumpAndSettle();
    expect(controls.transposed, isTrue);
    expect(grid(tester).data, isNot(isA<TransposedTable>()));
    expect(grid(tester).rowHeaders, isNull);
    expect(grid(tester).emptyMessage, 'No rows match the filter');
  });

  testWidgets('sort icons follow the given ORDER BY and report the column, '
      'turned or not', (tester) async {
    final container = await pumpPanel(
      tester,
      sortable: true,
      filter: (where: '', orderBy: 'name DESC'),
    );
    await connect(tester, container);
    await showPeople(tester, container);
    expect(grid(tester).columnSorts, [
      null,
      (direction: SortDirection.descending, order: null),
    ]);
    grid(tester).onSort!(0, add: true);
    expect(sorts, [('id', true, null)]);

    controls.toggleTransposed();
    await tester.pumpAndSettle();
    expect(grid(tester).columnSorts, isNull);
    expect(grid(tester).onSort, isNull);
    expect(grid(tester).rowSorts, [
      null,
      (direction: SortDirection.descending, order: null),
    ]);
    grid(tester).onRowSort!(1, add: false);
    expect(sorts.last, ('name', false, null));
  });

  testWidgets('the header menu sorts and modifies a column only when the '
      'panel is given how', (tester) async {
    Future<List<String>> menuOf(int column) async {
      grid(tester).onColumnMenu!(column, const Offset(200, 100));
      await tester.pumpAndSettle();
      return [
        for (final row in tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)))
          row.label,
      ];
    }

    var container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    expect(grid(tester).columnSorts, isNull);
    expect(grid(tester).onSort, isNull);
    final plain = await menuOf(1);
    expect(plain, isNot(contains('ORDER BY Descending')));
    expect(plain, isNot(contains('Modify Column…')));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    container = await pumpPanel(tester, sortable: true, modifiable: true);
    await connect(tester, container);
    await showPeople(tester, container);
    expect(
      await menuOf(1),
      containsAll(['ORDER BY Descending', 'Modify Column…']),
    );
    await tester.tap(find.widgetWithText(ChoiceRow, 'ORDER BY Descending'));
    await tester.pumpAndSettle();
    expect(sorts, [('name', false, SortDirection.descending)]);
    await menuOf(1);
    await tester.tap(find.widgetWithText(ChoiceRow, 'Modify Column…'));
    await tester.pumpAndSettle();
    expect(modified, ['name']);
  });

  testWidgets('the table editing shortcuts are there only for editable rows', (
    tester,
  ) async {
    bool hasEditingShortcuts() => tester
        .widgetList<Shortcuts>(find.byType(Shortcuts))
        .any((s) => s.shortcuts.values.any((i) => i is AddRowIntent));

    var container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    expect(hasEditingShortcuts(), isFalse);
    expect(grid(tester).onEditCell, isNull);

    await tester.pumpWidget(const SizedBox());
    container = await pumpPanel(tester, editable: true);
    await connect(tester, container);
    await showPeople(tester, container);
    expect(hasEditingShortcuts(), isTrue);
    expect(grid(tester).onEditCell, isNotNull);
  });

  testWidgets('shortcuts set a cell to NULL, delete its row and revert the '
      'changes', (tester) async {
    final container = await pumpPanel(tester, editable: true);
    await connect(tester, container);
    await showPeople(tester, container);
    EditedTable edited() =>
        container.read(tableEditorProvider(peopleEditor)).table!;

    await tester.tapAt(cellCenter(tester, 0, 1));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.keyN, control: true, alt: true);
    expect(edited().isNull(0, 1), isTrue);
    expect(edited().changeAt(0, 1), CellChange.modified);

    await tester.tapAt(cellCenter(tester, 1, 0));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.keyY, control: true);
    expect(edited().changeAt(1, 0), CellChange.deleted);

    await press(tester, LogicalKeyboardKey.keyZ, control: true, alt: true);
    expect(
      container.read(tableEditorProvider(peopleEditor)).hasChanges,
      isFalse,
    );
    expect(edited().format(0, 1), 'Ann');
  });

  testWidgets('a row added from the keyboard opens its first cell\'s editor', (
    tester,
  ) async {
    final container = await pumpPanel(tester, editable: true);
    await connect(tester, container);
    await showPeople(tester, container);
    controls.focusGrid();
    await tester.pump();
    await press(tester, LogicalKeyboardKey.insert, alt: true);
    final edited = container.read(tableEditorProvider(peopleEditor)).table!;
    expect(edited.rowCount, 3);
    expect(edited.changeAt(2, 0), CellChange.inserted);
    expect(find.byType(CellEditor), findsOneWidget);
  });

  testWidgets('the toolbar deletes the rows of the selection, which are '
      'columns when turned', (tester) async {
    final container = await pumpPanel(tester, editable: true);
    await connect(tester, container);
    await showPeople(tester, container, [(1, 'Ann'), (2, 'Bo'), (3, 'Cy')]);
    EditedTable edited() =>
        container.read(tableEditorProvider(peopleEditor)).table!;

    await tester.tapAt(cellCenter(tester, 0, 0));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(cellCenter(tester, 1, 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    controls.deleteSelectedRows();
    await tester.pumpAndSettle();
    expect(
      [for (var r = 0; r < 3; r++) edited().changeAt(r, 0)],
      [CellChange.deleted, CellChange.deleted, CellChange.none],
    );

    controls.toggleTransposed();
    await tester.pumpAndSettle();
    await tester.tapAt(cellCenter(tester, 0, 2));
    await tester.pumpAndSettle();
    controls.deleteSelectedRows();
    await tester.pumpAndSettle();
    expect(edited().changeAt(2, 0), CellChange.deleted);
    expect(edited().changeAt(0, 0), CellChange.deleted);
  });

  testWidgets('the toolbar gives the grid the keyboard', (tester) async {
    final container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    controls.focusGrid();
    await tester.pump();
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(focused.findAncestorWidgetOfExactType<DataGrid>(), isNotNull);
  });

  testWidgets('a copy says how many cells it copied', (tester) async {
    final container = await pumpPanel(tester);
    await connect(tester, container);
    await showPeople(tester, container);
    await tester.tapAt(cellCenter(tester, 0, 0));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(cellCenter(tester, 1, 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.keyC, control: true);
    final alert = tester.widget<Alert>(find.byType(Alert));
    expect(alert.kind, AlertKind.info);
    expect(alert.message, 'Copied 2 × 2 cells');
  });

  testWidgets('another page of the window starts at its top', (tester) async {
    final window = ValueNotifier<({int offset, int? size})?>((
      offset: 0,
      size: 50,
    ));
    addTearDown(window.dispose);
    final container = await pumpPanel(tester, window: window);
    await connect(tester, container);
    await showPeople(tester, container, [
      for (var i = 0; i < 100; i++) (i, 'p$i'),
    ]);
    final vertical = grid(tester).verticalController!;
    vertical.jumpTo(300);
    await tester.pumpAndSettle();

    window.value = (offset: 0, size: 60);
    await tester.pumpAndSettle();
    expect(vertical.offset, 300, reason: 'the same page, longer');

    window.value = (offset: 50, size: 50);
    await tester.pumpAndSettle();
    expect(vertical.offset, 0);
    expect(grid(tester).firstRowNumber, 51);
  });

  test('counts group their digits by thousands', () {
    expect(groupDigits(0), '0');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000), '1,000');
    expect(groupDigits(1234567), '1,234,567');
  });
}
