import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/features/query/rows_toolbar.dart';
import 'package:rosebase/grid/render_data_grid.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/settings.dart';

import '../../support/fake_connection.dart';
import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool control = false,
    bool alt = false,
    bool shift = false,
  }) async {
    final modifiers = [
      if (control) LogicalKeyboardKey.controlLeft,
      if (alt) LogicalKeyboardKey.altLeft,
      if (shift) LogicalKeyboardKey.shiftLeft,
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

  /// Ctrl+Alt with a digit: the command that goes to a block.
  Future<void> goTo(WidgetTester tester, LogicalKeyboardKey digit) =>
      press(tester, digit, control: true, alt: true);

  /// Whether the keyboard is in [area].
  bool focusIn(Finder area) {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context is! Element) return false;
    final areas = area.evaluate().toSet();
    if (areas.contains(context)) return true;
    var found = false;
    context.visitAncestorElements((element) {
      found = areas.contains(element);
      return !found;
    });
    return found;
  }

  bool editorFocused(WidgetTester tester) =>
      tester.widget<CodeEditor>(editor()).focusNode!.hasFocus;

  String? focusLabel() => FocusManager.instance.primaryFocus?.debugLabel;

  /// Runs a query in the console and shows two rows.
  Future<void> showRows(WidgetTester tester) async {
    await typeSql(tester, 'SELECT * FROM people');
    await pressCtrl(tester, LogicalKeyboardKey.enter);
    fake
      ..emit(const QueryColumns(['id', 'name']))
      ..emit(QueryRows(people([(1, 'Ann'), (2, 'Bo')])));
    fake.finish(rows: 2);
    await tester.pumpAndSettle();
  }

  group('blocks', () {
    testDesktop('a command goes to each block of a console', (tester) async {
      await pumpApp(tester);
      await showRows(tester);

      await goTo(tester, LogicalKeyboardKey.digit1);
      expect(focusLabel(), 'tree');
      await goTo(tester, LogicalKeyboardKey.digit2);
      expect(focusLabel(), 'workspace tabs');
      await goTo(tester, LogicalKeyboardKey.digit3);
      expect(
        focusIn(find.widgetWithIcon(IconButton, Icons.play_arrow)),
        isTrue,
      );
      await goTo(tester, LogicalKeyboardKey.digit4);
      expect(editorFocused(tester), isTrue);
      await goTo(tester, LogicalKeyboardKey.digit5);
      expect(focusLabel(), 'DataGrid');
    });

    testDesktop('F6 and Shift+F6 go round the blocks in order', (tester) async {
      await pumpApp(tester);
      await showRows(tester);
      await goTo(tester, LogicalKeyboardKey.digit1);

      final seen = <String>[];
      String where() => switch (focusLabel()) {
        'tree' => 'tree',
        'workspace tabs' => 'tabs',
        'DataGrid' => 'grid',
        _ when editorFocused(tester) => 'editor',
        _ when focusIn(find.widgetWithIcon(IconButton, Icons.play_arrow)) =>
          'console toolbar',
        _ when focusIn(find.byType(FilterBar)) => 'filter',
        _ => 'rows toolbar',
      };
      for (var i = 0; i < 7; i++) {
        seen.add(where());
        await press(tester, LogicalKeyboardKey.f6);
      }
      seen.add(where());
      expect(seen, [
        'tree',
        'tabs',
        'console toolbar',
        'editor',
        'rows toolbar',
        'filter',
        'grid',
        'tree',
      ]);

      await press(tester, LogicalKeyboardKey.f6, shift: true);
      expect(where(), 'grid');
    });

    testDesktop('a hidden tree shows to take the keyboard, and hiding it '
        'gives the keyboard back', (tester) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.digit1, alt: true);
      expect(container.read(paneHiddenProvider(Pane.explorer)), isTrue);
      expect(editorFocused(tester), isTrue);

      await goTo(tester, LogicalKeyboardKey.digit1);
      expect(container.read(paneHiddenProvider(Pane.explorer)), isFalse);
      expect(focusLabel(), 'tree');

      await press(tester, LogicalKeyboardKey.digit1, alt: true);
      expect(container.read(paneHiddenProvider(Pane.explorer)), isTrue);
      expect(editorFocused(tester), isTrue);

      // Alt+1 that shows the tree gives it the keyboard too.
      await press(tester, LogicalKeyboardKey.digit1, alt: true);
      expect(focusLabel(), 'tree');
    });

    testDesktop('the tree over the tabs gives the keyboard back as it '
        'closes', (tester) async {
      final container = await pumpApp(tester);
      tester.view.physicalSize = const Size(800, 700);
      await tester.pumpAndSettle();
      expect(editorFocused(tester), isTrue);

      await goTo(tester, LogicalKeyboardKey.digit1);
      expect(container.read(floatingPaneProvider), Pane.explorer);
      expect(focusLabel(), 'tree');

      await press(tester, LogicalKeyboardKey.escape);
      expect(container.read(floatingPaneProvider), isNull);
      expect(editorFocused(tester), isTrue);
    });

    testDesktop('with the tabs on the right, their column comes last and '
        'shows, its search field taking the keyboard', (tester) async {
      db.setSetting('tab_placement', TabPlacement.right.name);
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.digit2, alt: true);
      expect(container.read(paneHiddenProvider(Pane.tabColumn)), isTrue);

      await goTo(tester, LogicalKeyboardKey.digit2);
      expect(container.read(paneHiddenProvider(Pane.tabColumn)), isFalse);
      // The search field over the tabs, which names these keys.
      expect(focusLabel(), 'tab search');
      await press(tester, LogicalKeyboardKey.f6);
      expect(focusLabel(), 'tree');
      await press(tester, LogicalKeyboardKey.f6, shift: true);
      expect(focusLabel(), 'tab search');
    });

    testDesktop('the tree selects a row as a command gives it the keyboard', (
      tester,
    ) async {
      await pumpApp(tester);
      TreeView tree() => tester.widget<TreeView>(
        find.descendant(
          of: find.byType(ExplorerPanel),
          matching: find.byType(TreeView),
        ),
      );
      expect(tree().selected, isNull);
      await goTo(tester, LogicalKeyboardKey.digit1);
      expect(focusLabel(), 'tree');
      expect(tree().selected, isNotNull);
    });

    testDesktop('the grid frames its current cell in the accent only while '
        'it has the keyboard', (tester) async {
      await pumpApp(tester);
      await showRows(tester);
      final render = tester.allRenderObjects.whereType<RenderDataGrid>().single;
      expect(render.focused, isFalse);

      await goTo(tester, LogicalKeyboardKey.digit5);
      expect(render.focused, isTrue);
      // A grid without a current cell makes the first one in view current.
      expect(render.selection.value?.focus, (row: 0, column: 0));

      await goTo(tester, LogicalKeyboardKey.digit4);
      expect(render.focused, isFalse);
    });

    testDesktop('closing a menu gives the keyboard back to the grid', (
      tester,
    ) async {
      await pumpApp(tester);
      await showRows(tester);
      await goTo(tester, LogicalKeyboardKey.digit5);
      await press(tester, LogicalKeyboardKey.f10, shift: true);
      expect(focusLabel(), isNot('DataGrid'));
      await press(tester, LogicalKeyboardKey.escape);
      expect(focusLabel(), 'DataGrid');
    });
  });
}
