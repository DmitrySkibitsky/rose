import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/features/query/table_data_view.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

/// The data source's title over its tabs in the column; a table tab's
/// heading names it too.
Finder groupTitle(String name) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is FocusBlock && w.kind == WorkspaceBlock.tabs,
  ),
  matching: find.text(name),
);

void main() {
  // In the list of tabs: the status bar and a table's heading name the
  // active table as well.
  Finder tabText(String text) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is FocusBlock && w.kind == WorkspaceBlock.tabs,
    ),
    matching: find.text(text),
  );

  setUpWorkspace();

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
        strip.contains(tester.getCenter(tabText('table_39'))),
        isTrue,
        reason: 'the active tab is scrolled into view',
      );
      expect(tabText('table_0').hitTestable(), findsNothing);

      final list = find
          .ancestor(
            of: tabText('table_39'),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)),
      );
      final before = scrollable.position.pixels;
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: tester.getCenter(tabText('table_39')),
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
      expect(strip.contains(tester.getCenter(tabText('table_0'))), isTrue);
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

        expect(tabText('table_59').hitTestable(), findsOneWidget);
        expect(
          tabText('table_2').hitTestable(),
          findsNothing,
          reason: 'the unpinned tabs scrolled',
        );
        for (final name in ['table_0', 'table_1']) {
          expect(tabText(name).hitTestable(), findsOneWidget);
        }
        await tester.tap(tabText('table_1'));
        await tester.pumpAndSettle();
        expect(container.read(workspaceProvider).activeId, idOf('table_1'));
        expect(
          tabText('table_59').hitTestable(),
          findsOneWidget,
          reason: 'a pinned tab is shown without scrolling the others',
        );

        final pinnedEnd = tester.getRect(tabText('table_1'));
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
                of: tabText('table_59'),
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
                of: tabText('table_59'),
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
      // Cut in its middle, it is told whole in its tooltip.
      expect(
        find.byTooltip('a_table_with_a_name_much_longer_than_the_first_one'),
        findsOneWidget,
      );
    });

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

    testDesktop('the settings open from the title bar; tabs on the right '
        'have a search field over them, level with the tree\'s', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      await openTables(tester, ['orders']);
      expect(
        find.descendant(of: find.byType(TitleBar), matching: settingsButton()),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(WorkspaceTabs),
          matching: settingsButton(),
        ),
        findsNothing,
      );
      final column = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is FocusBlock && w.kind == WorkspaceBlock.tabs,
        ),
      );
      final field = tester.getRect(tabSearch());
      final treeField = tester.getRect(
        find.widgetWithText(TextField, 'Search database'),
      );
      expect(field.top, treeField.top);
      expect(field.left, column.left + Panel.inset);
      expect(field.right, column.right - Panel.inset);
      final tab = tester.getRect(
        find
            .ancestor(
              of: tabText('shop.sqlite'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(
        tab.left,
        column.left,
        reason:
            'the tiles start at the column\'s edge, where the active one '
            'joins the content',
      );
      final title = tester.getRect(groupTitle('SHOP.SQLITE'));
      expect(title.top, greaterThan(field.bottom));
      expect(
        tab.top,
        greaterThanOrEqualTo(title.bottom),
        reason:
            'under its '
            'data source\'s title',
      );
      final text = tester.getRect(
        find.descendant(of: tabSearch(), matching: find.byType(EditableText)),
      );
      expect(
        text.center.dy,
        moreOrLessEquals(field.center.dy, epsilon: 1),
        reason: 'the frame is as high as the field, the text in its middle',
      );
    });

    testDesktop('the column titles each data source over its tabs, and cuts '
        'a long title in its middle', (tester) async {
      db.setSetting('tab_placement', 'right');
      const long = 'a_table_with_a_name_far_too_long_for_the_column_to_hold';
      await openTables(tester, [long]);
      expect(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is FocusBlock && w.kind == WorkspaceBlock.tabs,
          ),
          matching: find.text('SHOP.SQLITE'),
        ),
        findsOneWidget,
      );
      final cut = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byTooltip(long),
              matching: find.byType(Text),
            ),
          )
          .single
          .data!;
      expect(cut, contains('…'));
      expect(long, startsWith(cut.split('…').first));
      expect(long, endsWith(cut.split('…').last));
    });

    testDesktop('a data source\'s title stands outside its first tab, '
        'which is as high as the others and dragged alone', (tester) async {
      db.setSetting('tab_placement', 'right');
      await openTables(tester, ['orders', 'people']);
      double height(String title) => tester
          .getSize(
            find
                .ancestor(of: tabText(title), matching: find.byType(Material))
                .first,
          )
          .height;
      // The console is the first tab, under the data source's title.
      expect(height('shop.sqlite'), height('orders'));
    });

    testDesktop('dragging a data source\'s title moves its tabs together, '
        'between the runs of others', (tester) async {
      db.setSetting('tab_placement', 'right');
      final container = await openTables(tester, ['orders']);
      final crm = ConnectionProfile.file('/data/crm.sqlite');
      db.saveProfile(crm);
      final workspace = container.read(workspaceProvider.notifier);
      workspace
        ..openTable(crm, 'leads')
        ..openTable(crm, 'deals');
      await tester.pumpAndSettle();
      final active = container.read(workspaceProvider).activeId;
      List<String> order() => [
        for (final tab in container.read(workspaceProvider).tabs) tab.title,
      ];
      expect(order(), ['shop.sqlite', 'orders', 'leads', 'deals']);

      Future<void> dragTitle(String name, Offset to) async {
        final gesture = await tester.startGesture(
          tester.getCenter(groupTitle(name)),
          kind: .mouse,
        );
        await gesture.moveBy(const Offset(0, -10));
        await tester.pump();
        await gesture.moveTo(to);
        await tester.pump();
        expect(
          tabText('leads'),
          findsNWidgets(2),
          reason: 'a copy of the run follows the pointer',
        );
        await gesture.up();
        await tester.pumpAndSettle();
      }

      // Dropped on the middle of the other run, it goes before it whole.
      await dragTitle(
        'CRM.SQLITE',
        tester.getCenter(tabText('orders')) + const Offset(0, -10),
      );
      expect(order(), ['leads', 'deals', 'shop.sqlite', 'orders']);
      expect(
        container.read(workspaceProvider).activeId,
        active,
        reason: 'the active tab stays',
      );
      await dragTitle(
        'CRM.SQLITE',
        tester.getCenter(tabText('orders')) + const Offset(0, 40),
      );
      expect(order(), ['shop.sqlite', 'orders', 'leads', 'deals']);
    });

    testDesktop('a data source\'s title shows the hand', (tester) async {
      db.setSetting('tab_placement', 'right');
      await openTables(tester, ['orders']);
      final mouse = await tester.createGesture(kind: .mouse);
      await mouse.addPointer(
        location: tester.getCenter(groupTitle('SHOP.SQLITE')),
      );
      addTearDown(mouse.removePointer);
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
      );
    });

    testDesktop('the settings can leave the tabs untitled by data source', (
      tester,
    ) async {
      db
        ..setSetting('tab_placement', 'right')
        ..setSetting('group_tabs', 'false');
      await openTables(tester, ['orders']);
      expect(groupTitle('SHOP.SQLITE'), findsNothing);
    });

    testDesktop('a data source\'s title over its tabs opens its menu', (
      tester,
    ) async {
      db.setSetting('tab_placement', 'right');
      final container = await openTables(tester, ['orders']);
      final before = container.read(workspaceProvider).tabs.length;
      await tester.tapAt(
        tester.getCenter(groupTitle('SHOP.SQLITE')),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      // The tree's menu of the data source.
      expect(find.text('Make read-only'), findsOneWidget);
      await tester.tap(find.text('Open console'));
      await tester.pumpAndSettle();
      expect(container.read(workspaceProvider).tabs.length, before + 1);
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
        kind: .mouse,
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
        final horizontal = placement == .top;
        Offset along(double distance) =>
            horizontal ? Offset(distance, 0) : Offset(0, distance);
        List<String> order() => [
          for (final tab in container.read(workspaceProvider).tabs) tab.title,
        ];

        // A click that shakes a little is still a click.
        final click = await tester.startGesture(
          tester.getCenter(tabText('orders')),
          kind: .mouse,
        );
        await click.moveBy(along(3));
        await click.up();
        await tester.pumpAndSettle();
        expect(activeTable(container), 'orders');
        expect(order(), ['shop.sqlite', 'orders', 'people']);

        final drag = await tester.startGesture(
          tester.getCenter(tabText('people')),
          kind: .mouse,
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
            kind: .mouse,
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
        container.read(shellSettingsProvider).copyWith(tabPlacement: .right),
      );
      await tester.pumpAndSettle();
      expect(code(tester).text, 'SELECT 42');
      expect(db.setting('tab_placement'), 'right');
    });

    testDesktop('the tab column starts as wide as the explorer, then keeps '
        'the width the user gives it, whatever tabs open', (tester) async {
      db.setSetting('tab_placement', TabPlacement.right.name);
      final container = await pumpApp(tester);
      final workspace = container.read(workspaceProvider.notifier);
      final sizes = container.read(paneSizeProvider(Pane.tabColumn).notifier);
      double? saved() => container.read(paneSizeProvider(Pane.tabColumn));
      // From the window's right edge to the search field's left.
      double column() =>
          1600 -
          tester.getTopLeft(find.widgetWithText(TextField, 'Search tabs')).dx;
      final initial = column();

      workspace.close(container.read(workspaceProvider).tabs.single.id);
      await tester.pumpAndSettle();
      workspace.openTable(
        db.profiles().single,
        'a_table_with_a_rather_long_name',
      );
      await tester.pumpAndSettle();
      expect(saved(), isNull);
      expect(column(), initial, reason: 'not from the title');

      // The explorer's width, given by hand, changes nothing.
      sizes.resize(Pane.explorerWidth);
      await tester.pumpAndSettle();
      expect(column(), initial);

      sizes.resize(400);
      await tester.pumpAndSettle();
      final resized = column();
      expect(resized, greaterThan(initial));
      for (final tab in container.read(workspaceProvider).tabs) {
        workspace.close(tab.id);
      }
      await tester.pumpAndSettle();
      workspace.openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      expect(saved(), 400);
      expect(column(), resized);
    });

    testDesktop('a screen reader hears which tab is shown', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      final tabs = container.read(workspaceProvider).tabs;
      Finder tile(WorkspaceTab tab) => find
          .descendant(
            of: find.byType(WorkspaceTabs),
            matching: find.text(tab.title),
          )
          .first;
      expect(
        tester.getSemantics(tile(tabs.first)),
        isSemantics(label: tabs.first.title, isButton: true, isSelected: false),
      );
      expect(
        tester.getSemantics(tile(tabs.last)),
        isSemantics(label: tabs.last.title, isSelected: true),
      );
      semantics.dispose();
    });
  });
}
