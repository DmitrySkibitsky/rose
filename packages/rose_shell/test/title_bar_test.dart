import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_shell/src/messages.g.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  const prefix = 'dev.flutter.pigeon.rose_shell.WindowApi';
  const methods = [
    'startMove',
    'startResize',
    'doubleClickTitleBar',
    'setTitleBarHeight',
    'setMinimumSize',
  ];
  late ShellDatabase db;
  late List<(String, List<Object?>?)> calls;

  setUp(() {
    db = ShellDatabase(sqlite3.openInMemory());
    calls = [];
    WindowControls.maximized.value = false;
  });
  tearDown(() => db.close());

  /// The app's title bar alone, in the app's frame; the runner answers
  /// [methods], recording them.
  Future<void> pump(WidgetTester tester, {required bool own}) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final method in methods) {
      final channel = BasicMessageChannel<Object?>(
        '$prefix.$method',
        WindowApi.pigeonChannelCodec,
      );
      messenger.setMockDecodedMessageHandler(channel, (message) async {
        calls.add((method, message as List<Object?>?));
        return <Object?>[];
      });
      addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
    }
    tester.view.physicalSize = const Size(1000, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shellDatabaseProvider.overrideWithValue(db),
          appSpecProvider.overrideWithValue(
            const AppSpec(name: 'Test', commands: CommonCommand.values),
          ),
          ownTitleBarProvider.overrideWithValue(own),
        ],
        child: ShellApp(
          supportedLocales: const [Locale('en')],
          home: const Column(children: [ShellTitleBar(), Spacer()]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> called(String method) => [
    for (final (m, _) in calls)
      if (m == method) m,
  ];

  Finder edge(MouseCursor cursor) =>
      find.byWidgetPredicate((w) => w is MouseRegion && w.cursor == cursor);

  testWidgets('with the desktop\'s title bar the app\'s only shows its '
      'name', (tester) async {
    await pump(tester, own: false);
    expect(find.byType(WindowButtons), findsNothing);
    await tester.tap(find.text('Test'));
    await tester.tap(find.text('Test'));
    await tester.pumpAndSettle();
    expect(called('doubleClickTitleBar'), isEmpty);
  });

  testWidgets('on Linux the bar has the window\'s buttons and a double '
      'click does what the desktop does', (tester) async {
    await pump(tester, own: true);
    expect(find.byType(WindowButtons), findsOneWidget);
    expect(edge(SystemMouseCursors.resizeUp), findsNothing);
    final free = tester.getCenter(find.byType(TitleBar));
    await tester.tapAt(free);
    await tester.pump(kDoubleTapMinTime);
    await tester.tapAt(free);
    await tester.pumpAndSettle();
    expect(called('doubleClickTitleBar'), hasLength(1));
    expect(called('setTitleBarHeight'), isEmpty);
  }, variant: TargetPlatformVariant.only(.linux));

  testWidgets('on macOS the desktop\'s buttons stay over the bar\'s start, '
      'centred in it', (tester) async {
    db.setSetting('ui_scale', '1.25');
    await pump(tester, own: true);
    expect(find.byType(WindowButtons), findsNothing);
    final barLeft = tester.getTopLeft(find.byType(TitleBar)).dx;
    // In points: the interface scale magnifies the bar, not the buttons.
    expect(
      (tester.getTopLeft(find.text('Test')).dx - barLeft) * 1.25,
      greaterThanOrEqualTo(ShellTitleBar.macButtonsWidth),
    );
    final heights = [
      for (final (m, args) in calls)
        if (m == 'setTitleBarHeight') args!.single! as double,
    ];
    expect(heights, [(TitleBar.height + 1) * 1.25]);
  }, variant: TargetPlatformVariant.only(.macOS));

  testWidgets('on Windows the bar\'s top edge resizes the window while it is '
      'not maximized', (tester) async {
    await pump(tester, own: true);
    expect(find.byType(WindowButtons), findsOneWidget);
    for (final (cursor, edgeOf) in [
      (SystemMouseCursors.resizeUp, WindowEdge.top),
      (SystemMouseCursors.resizeUpLeft, WindowEdge.topLeft),
      (SystemMouseCursors.resizeUpRight, WindowEdge.topRight),
    ]) {
      calls.clear();
      await tester.drag(
        edge(cursor),
        const Offset(0, -20),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(
        [
          for (final (m, args) in calls)
            if (m == 'startResize') args!.single,
        ],
        [edgeOf],
      );
      expect(called('startMove'), isEmpty, reason: 'not a move');
    }
    // Over the edge the window moves, as anywhere on the bar's free space.
    calls.clear();
    await tester.dragFrom(
      tester.getCenter(find.byType(TitleBar)),
      const Offset(40, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(called('startMove'), hasLength(1));

    WindowControls.maximized.value = true;
    await tester.pumpAndSettle();
    expect(edge(SystemMouseCursors.resizeUp), findsNothing);
  }, variant: TargetPlatformVariant.only(.windows));

  testWidgets('the bar shows only the window buttons the settings keep', (
    tester,
  ) async {
    db.setSetting('window_buttons', 'close');
    await pump(tester, own: true);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(find.byTooltip('Minimize'), findsNothing);
    expect(find.byTooltip('Maximize'), findsNothing);
  }, variant: TargetPlatformVariant.only(.linux));

  testWidgets('with no window button kept the bar has none', (tester) async {
    db.setSetting('window_buttons', '');
    await pump(tester, own: true);
    expect(find.byType(WindowButtons), findsNothing);
  }, variant: TargetPlatformVariant.only(.linux));
}
