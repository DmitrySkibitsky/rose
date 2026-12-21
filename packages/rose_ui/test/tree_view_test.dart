import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

/// A node of the test tree: [children] null for a leaf.
class const _Item(
  final String label, [
  final List<_Item>? children,

  /// Has an action of its own for a double click or Enter.
  final bool openable = false,
]) {}

const _items = [
  _Item('db', [
    _Item('schemas', [_Item('users'), _Item('orders')]),
    _Item('views', [_Item('report')]),
  ]),
  _Item('other', []),
  _Item('log', null, true),
];

final _big = [
  _Item('big', [
    _Item('tables', [for (var i = 0; i < 40; i++) _Item('t$i')]),
  ]),
];

void main() {
  late Set<String> open;
  late Set<String> loading;
  late String? selected;
  late List<String> selections;
  late List<String> opened;
  late List<(String, Offset)> menus;
  late StateSetter rebuild;

  List<TreeLine> flatten(List<_Item> items, int level) => [
    for (final item in items) ...[
      TreeNode(
        nodeKey: item.label,
        level: level,
        icon: Icons.folder,
        label: item.label,
        expanded: item.children == null ? null : open.contains(item.label),
        onToggle: () => rebuild(
          () => open.contains(item.label)
              ? open.remove(item.label)
              : open.add(item.label),
        ),
        onOpen: item.openable ? () => opened.add(item.label) : null,
        onSecondaryTap: (at) => menus.add((item.label, at)),
      ),
      if (open.contains(item.label))
        if (loading.contains(item.label))
          TreeMessage('Loading', level: level + 1, isLoading: true)
        else
          ...flatten(item.children!, level + 1),
    ],
  ];

  Future<void> pump(
    WidgetTester tester, {
    List<_Item> items = _items,
    Set<String> initiallyOpen = const {},
    ScrollController? controller,
    Key? key,
    double height = 400,
    Set<String> alsoSelected = const {},
    ValueChanged<String>? onToggleSelected,
  }) async {
    open = {...initiallyOpen};
    loading = {};
    selected = null;
    selections = [];
    opened = [];
    menus = [];
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        // What the app's keymap binds to the intent.
        shortcuts: {
          ...WidgetsApp.defaultShortcuts,
          const SingleActivator(LogicalKeyboardKey.f10, shift: true):
              const ShowContextMenuIntent(),
        },
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                width: 300,
                height: height,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    rebuild = setState;
                    return TreeView(
                      key: key,
                      rows: flatten(items, 0),
                      selected: selected,
                      alsoSelected: alsoSelected,
                      onToggleSelected: onToggleSelected,
                      onSelected: (k) => setState(() {
                        selected = k;
                        selections.add(k);
                      }),
                      searchHint: 'Search',
                      background: Colors.white,
                      controller: controller,
                    );
                  },
                ),
              ),
              const TextField(key: Key('elsewhere')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    for (final c in text.split('')) {
      final key = LogicalKeyboardKey(c.codeUnitAt(0));
      await tester.sendKeyDownEvent(key, character: c);
      await tester.sendKeyUpEvent(key);
    }
    await tester.pumpAndSettle();
  }

  /// A primary click on [target] at [millis] on the pointer's clock, which
  /// tells a double click from two clicks.
  Future<void> clickAt(WidgetTester tester, Finder target, int millis) async {
    final time = Duration(milliseconds: millis);
    final gesture = await tester.createGesture();
    await gesture.down(tester.getCenter(target), timeStamp: time);
    await gesture.up(timeStamp: time);
    await tester.pumpAndSettle();
  }

  Future<void> click(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// The labels of the rows shown, top to bottom.
  List<String> shown(WidgetTester tester) {
    final nodes = tester.widgetList<TreeNode>(find.byType(TreeNode)).toList();
    return [for (final n in nodes) n.label];
  }

  Finder inList(String label) =>
      find.descendant(of: find.byType(ListView), matching: find.text(label));

  group('rows', () {
    testWidgets('each level is indented one step further', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas'});
      double x(String label) => tester.getTopLeft(find.text(label)).dx;
      expect(x('schemas') - x('db'), 16);
      expect(x('users') - x('schemas'), 16);
      expect(x('orders'), x('users'));
      expect(x('views'), x('schemas'));
    });

    testWidgets('shows the rows in the order given', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      expect(shown(tester), [
        'db',
        'schemas',
        'users',
        'orders',
        'views',
        'report',
        'other',
        'log',
      ]);
      double y(String label) => tester.getTopLeft(find.text(label)).dy;
      expect(y('schemas') - y('db'), 24);
      expect(y('log') - y('other'), 24);
    });

    testWidgets('a message row shows its text in place of the rows', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db'});
      rebuild(() => loading.add('db'));
      await tester.pump();
      expect(find.text('Loading'), findsOneWidget);
      expect(find.text('schemas'), findsNothing);
    });

    testWidgets('the arrow of a node opens and closes it', (tester) async {
      await pump(tester);
      await clickAt(tester, find.byIcon(Icons.chevron_right).first, 0);
      expect(open, {'db'});
      expect(find.text('schemas'), findsOneWidget);
      await clickAt(tester, find.byIcon(Icons.expand_more), 1000);
      expect(open, isEmpty);
      expect(find.text('schemas'), findsNothing);
    });
  });

  group('mouse', () {
    testWidgets('a click selects the row', (tester) async {
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'views');
      expect(selections, ['views']);
      expect(selected, 'views');
    });

    testWidgets('a double click opens a node or runs its action', (
      tester,
    ) async {
      await pump(tester);
      await clickAt(tester, find.text('db'), 0);
      await clickAt(tester, find.text('db'), 100);
      expect(open, {'db'});

      await clickAt(tester, find.text('log'), 1000);
      await clickAt(tester, find.text('log'), 1100);
      expect(opened, ['log']);
    });

    testWidgets('two quick clicks on the arrow open and close the node', (
      tester,
    ) async {
      await pump(tester);
      final arrow = find.byIcon(Icons.chevron_right).first;
      await clickAt(tester, arrow, 0);
      expect(open, {'db'});
      await clickAt(tester, find.byIcon(Icons.expand_more).first, 100);
      expect(open, isEmpty);
    });

    testWidgets('a row tells a screen reader its label and state', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'schemas');
      expect(
        tester.getSemantics(find.text('db')),
        isSemantics(
          label: 'db',
          isButton: true,
          isExpanded: true,
          isSelected: false,
        ),
      );
      expect(
        tester.getSemantics(find.text('schemas')),
        isSemantics(label: 'schemas', isExpanded: false, isSelected: true),
      );
      semantics.dispose();
    });

    testWidgets("the menu key opens the selected row's menu under it", (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'views');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(menus, hasLength(1));
      final (label, at) = menus.single;
      expect(label, 'views');
      final row = tester.getRect(find.text('views'));
      expect(at.dy, closeTo(row.bottom, 8));
      expect(at.dx, lessThan(row.left));
    });

    testWidgets('two clicks far apart only select', (tester) async {
      await pump(tester);
      await clickAt(tester, find.text('db'), 0);
      await clickAt(tester, find.text('db'), 2000);
      expect(open, isEmpty);
      expect(selections, ['db', 'db']);
    });

    testWidgets('a secondary click selects the row without opening it', (
      tester,
    ) async {
      await pump(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('db'), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
      }
      expect(selections, ['db', 'db']);
      expect(open, isEmpty);
    });
  });

  group('keyboard', () {
    testWidgets('Down and Up move from node to node', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas'});
      await click(tester, 'db');
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(selections, ['db', 'schemas', 'users', 'orders', 'users']);
    });

    testWidgets('Down past the last row and Up past the first stay put', (
      tester,
    ) async {
      await pump(tester);
      await click(tester, 'log');
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(selected, 'log');
      await click(tester, 'db');
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(selected, 'db');
    });

    testWidgets('Down with nothing selected selects the first row', (
      tester,
    ) async {
      await pump(tester);
      // Below the rows: the click gives the tree the keyboard only.
      await tester.tapAt(
        tester.getBottomLeft(find.byType(TreeView)) + const Offset(20, -10),
      );
      await tester.pumpAndSettle();
      expect(selections, isEmpty);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(selections, ['db']);
    });

    testWidgets('Right opens a closed node and stays on it; a second Right '
        'goes to its first row', (tester) async {
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'views');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(open, {'db', 'views'});
      expect(selected, 'views');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(selected, 'report');
    });

    testWidgets('Right on a node still loading stays on it once its rows '
        'arrive', (tester) async {
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'views');
      loading.add('views');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(find.text('Loading'), findsOneWidget);
      rebuild(() => loading.clear());
      await tester.pumpAndSettle();
      expect(find.text('report'), findsOneWidget);
      expect(selected, 'views');
    });

    testWidgets('Right on a node that opens empty keeps the selection', (
      tester,
    ) async {
      await pump(tester);
      await click(tester, 'other');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(open, {'other'});
      expect(selected, 'other');
    });

    testWidgets('Right on an open node goes into it, on a leaf to the next '
        'row', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas'});
      await click(tester, 'schemas');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(selected, 'users');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(selected, 'orders');
      expect(open, {'db', 'schemas'});
    });

    testWidgets('Left closes an open node, or else goes to its parent', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db', 'schemas'});
      await click(tester, 'orders');
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(selected, 'schemas');
      expect(open, {'db', 'schemas'});
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(open, {'db'});
      expect(selected, 'schemas');
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(selected, 'db');
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect(open, isEmpty);
    });

    testWidgets('Enter runs a node\'s action, or else opens or closes it', (
      tester,
    ) async {
      await pump(tester);
      await click(tester, 'log');
      await press(tester, LogicalKeyboardKey.enter);
      expect(opened, ['log']);
      await click(tester, 'db');
      await press(tester, LogicalKeyboardKey.enter);
      expect(open, {'db'});
      await press(tester, LogicalKeyboardKey.enter);
      expect(open, isEmpty);
    });

    testWidgets('keys with Control belong to the window, not the tree', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db'});
      await click(tester, 'db');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(selections, ['db']);
    });

    testWidgets('moving down scrolls the selected row into sight', (
      tester,
    ) async {
      final scroll = GlidingScrollController();
      addTearDown(scroll.dispose);
      await pump(
        tester,
        items: _big,
        initiallyOpen: {'big', 'tables'},
        controller: scroll,
      );
      await click(tester, 'big');
      for (var i = 0; i < 25; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
      expect(selected, 't23');
      expect(scroll.offset, greaterThan(0));
      final list = tester.getRect(find.byType(ListView));
      final row = tester.getRect(inList('t23'));
      expect(row.bottom, lessThanOrEqualTo(list.bottom));
      expect(row.top, greaterThanOrEqualTo(list.top));
    });
  });

  group('search', () {
    testWidgets('typing shows the matches with the nodes they are in and '
        'selects the first', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      await click(tester, 'db');
      await type(tester, 'ord');
      expect(shown(tester), ['db', 'schemas', 'orders']);
      expect(selected, 'orders');
      expect(find.text('ord'), findsOneWidget);
    });

    testWidgets('Up and Down go from match to match', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      await click(tester, 'db');
      await type(tester, 'rs');
      expect(shown(tester), ['db', 'schemas', 'users', 'orders']);
      expect(selected, 'users');
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(selected, 'orders');
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(selected, 'orders');
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(selected, 'users');
    });

    testWidgets('Backspace shortens the search and Escape ends it', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      await click(tester, 'db');
      await type(tester, 'ordx');
      expect(shown(tester), isEmpty);
      await press(tester, LogicalKeyboardKey.backspace);
      expect(shown(tester), ['db', 'schemas', 'orders']);
      await press(tester, LogicalKeyboardKey.escape);
      expect(shown(tester), hasLength(8));
      expect(selected, 'orders');
    });

    testWidgets('text typed into the field searches too', (tester) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      await tester.enterText(find.byType(TextField).first, 'report');
      await tester.pumpAndSettle();
      expect(shown(tester), ['db', 'views', 'report']);
      expect(selected, 'report');
    });

    testWidgets('the search ends when the tree loses the keyboard', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db', 'schemas', 'views'});
      await click(tester, 'db');
      await type(tester, 'ord');
      expect(shown(tester), hasLength(3));
      await tester.tap(find.byKey(const Key('elsewhere')));
      await tester.pumpAndSettle();
      expect(shown(tester), hasLength(8));
      expect(find.text('ord'), findsNothing);
    });

    testWidgets('a node opened during the search shows all its rows', (
      tester,
    ) async {
      await pump(tester, initiallyOpen: {'db', 'schemas'});
      await click(tester, 'db');
      await type(tester, 'views');
      expect(shown(tester), ['db', 'views']);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(shown(tester), ['db', 'views', 'report']);
      expect(selected, 'views');
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(selected, 'report');
    });
  });

  group('sticky nodes', () {
    late GlidingScrollController scroll;

    Future<void> pumpBig(WidgetTester tester, {Key? key}) async {
      scroll = GlidingScrollController();
      addTearDown(scroll.dispose);
      await pump(
        tester,
        items: _big,
        initiallyOpen: {'big', 'tables'},
        controller: scroll,
        key: key,
      );
    }

    testWidgets('the open nodes of the rows at the top stick over the list', (
      tester,
    ) async {
      await pumpBig(tester);
      expect(find.text('big'), findsOneWidget);
      scroll.jumpTo(240);
      await tester.pump();

      final top = tester.getTopLeft(find.byType(ListView)).dy;
      expect(inList('big'), findsNothing);
      expect(inList('tables'), findsNothing);
      expect(find.text('big'), findsOneWidget);
      expect(find.text('tables'), findsOneWidget);
      double y(String label) => tester
          .getRect(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(TreeNode),
            ),
          )
          .top;
      expect(y('big'), top);
      expect(y('tables'), top + 24);
    });

    testWidgets('clicking a stuck node scrolls the list back to it', (
      tester,
    ) async {
      await pumpBig(tester);
      scroll.jumpTo(240);
      await tester.pump();
      final at = tester.getTopLeft(find.text('tables'));

      await click(tester, 'tables');
      expect(selected, 'tables');
      expect(scroll.offset, lessThan(240));
      expect(inList('tables'), findsOneWidget);
      expect(find.text('tables'), findsOneWidget);
      expect(tester.getTopLeft(find.text('tables')), at);
    });

    testWidgets('topNode and topOf locate the nodes in the list', (
      tester,
    ) async {
      final key = GlobalKey<TreeViewState>();
      await pumpBig(tester, key: key);
      final tree = key.currentState!;
      expect(tree.topNode(), (key: 'big', offset: 0.0));
      final t5 = tree.topOf('t5')!;
      expect(tree.topOf('t6')! - t5, 24);
      expect(tree.topOf('nothing'), isNull);

      scroll.jumpTo(t5 + 10);
      await tester.pump();
      expect(tree.topNode(), (key: 't5', offset: 10.0));
    });
  });

  testWidgets('Ctrl+click is the owner\'s to add a row to the selection', (
    tester,
  ) async {
    final toggled = <String>[];
    await pump(tester, initiallyOpen: {'db'}, onToggleSelected: toggled.add);
    await click(tester, 'db');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await click(tester, 'other');
    // Twice is no double click.
    await click(tester, 'log');
    await click(tester, 'log');
    // On the arrow it opens the node, the selection as it is.
    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(toggled, ['other', 'log', 'log']);
    expect(opened, isEmpty);
    expect(selections, ['db']);
    expect(open, {'db', 'schemas'});

    await click(tester, 'other');
    expect(selections, ['db', 'other']);
  });

  testWidgets('without an owner for it, Ctrl+click is a click', (tester) async {
    await pump(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await click(tester, 'other');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(selections, ['other']);
  });

  testWidgets('a context menu leaves the selection it is opened on', (
    tester,
  ) async {
    await pump(tester, alsoSelected: {'other'}, onToggleSelected: (_) {});
    await click(tester, 'db');
    for (final label in ['other', 'db']) {
      await tester.tap(find.text(label), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }
    expect(selections, ['db']);
    expect([for (final (label, _) in menus) label], ['other', 'db']);
    await tester.tap(find.text('log'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(selections, ['db', 'log']);
  });
}
