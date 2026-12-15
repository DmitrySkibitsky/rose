import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

/// Room for two 48-pixel buttons and the More button, not for the next
/// button and its separator.
const _twoAndMore = 3 * 48 + 8 + 20.0;

void main() {
  late List<String> pressed;

  ToolbarAction button(String name, IconData icon, {bool group = false}) =>
      ToolbarAction(
        label: name,
        icon: icon,
        startsGroup: group,
        onPressed: () => pressed.add(name),
        child: IconButton(
          tooltip: name,
          onPressed: () => pressed.add(name),
          icon: Icon(icon),
        ),
      );

  final actions = [
    button('Reload', Icons.refresh),
    button('Stop', Icons.stop),
    button('Export', Icons.download, group: true),
    button('Import', Icons.upload),
    ToolbarAction(
      label: 'Page size',
      icon: Icons.format_list_numbered,
      startsGroup: true,
      choices: () => [
        for (final n in ['100', '500']) Choice(() => pressed.add(n), n),
      ],
      child: IconButton(
        tooltip: 'Page size',
        onPressed: () {},
        icon: const Icon(Icons.format_list_numbered),
      ),
    ),
    const ToolbarAction(
      label: 'Disabled',
      icon: Icons.block,
      child: IconButton(
        tooltip: 'Disabled',
        onPressed: null,
        icon: Icon(Icons.block),
      ),
    ),
  ];

  Future<void> pump(WidgetTester tester, double width) async {
    pressed = [];
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: ToolbarRow(actions: actions),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool shown(WidgetTester tester, String tooltip) =>
      tester.any(find.byTooltip(tooltip).hitTestable());

  testWidgets('with room for every action there is no More button', (
    tester,
  ) async {
    await pump(tester, 600);
    for (final a in actions) {
      expect(shown(tester, a.label), isTrue, reason: a.label);
    }
    expect(shown(tester, 'More'), isFalse);
  });

  testWidgets('the actions past the width go into the More menu, each with '
      'its icon and name, the groups separated', (tester) async {
    await pump(tester, _twoAndMore);
    expect(shown(tester, 'Reload'), isTrue);
    expect(shown(tester, 'Stop'), isTrue);
    expect(shown(tester, 'Export'), isFalse);
    expect(shown(tester, 'Import'), isFalse);
    expect(shown(tester, 'More'), isTrue);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    final rows = find.byType(ChoiceRow);
    expect(
      [
        for (final row in tester.widgetList<ChoiceRow>(rows))
          (row.label, (row.leading! as Icon).icon),
      ],
      [
        ('Export', Icons.download),
        ('Import', Icons.upload),
        ('Page size', Icons.format_list_numbered),
        ('Disabled', Icons.block),
      ],
    );
    // One line, between Import and Page size: none over the first item.
    expect(
      find.descendant(
        of: find.byType(ChoicePanel),
        matching: find.byType(Divider),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(pressed, ['Import']);
  });

  testWidgets('the More menu ends where its button ends', (tester) async {
    await pump(tester, 600);
    await tester.pumpWidget(
      MaterialApp(
        // As on the desktop: no touch margin around the button, which the
        // menu would align with instead of its visible edge.
        theme: ThemeData(materialTapTargetSize: .shrinkWrap),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: _twoAndMore,
              child: ToolbarRow(actions: actions),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byTooltip('More'));
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    final menu = tester.getRect(find.byType(ChoicePanel));
    expect(menu.right, moreOrLessEquals(button.right));
    expect(menu.left, lessThan(button.left));
  });

  testWidgets('a control that is a menu is a submenu of More', (tester) async {
    await pump(tester, _twoAndMore);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Page size'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('500'));
    await tester.pumpAndSettle();
    expect(pressed, ['500']);
  });

  testWidgets('a hidden action cannot take the keyboard', (tester) async {
    await pump(tester, _twoAndMore);
    final excluded = tester.widget<ExcludeFocus>(
      find
          .ancestor(
            of: find.byTooltip('Export'),
            matching: find.byType(ExcludeFocus),
          )
          .first,
    );
    expect(excluded.excluding, isTrue);
  });
}
