import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_shell/src/messages.g.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late ShellDatabase db;
  setUp(() => db = ShellDatabase(sqlite3.openInMemory()));
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester, {bool fixedLook = false}) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            shellDatabaseProvider.overrideWithValue(db),
            appSpecProvider.overrideWithValue(
              const AppSpec(name: 'Test', commands: CommonCommand.values),
            ),
          ],
          child: ShellApp(
            fixedLook: fixedLook,
            supportedLocales: const [Locale('en')],
            home: const SizedBox.expand(key: Key('home')),
          ),
        ),
      );

  ThemeData theme(WidgetTester tester) =>
      Theme.of(tester.element(find.byKey(const Key('home'))));

  testWidgets("the app shows the settings' scheme, scale and title", (
    tester,
  ) async {
    db
      ..setSetting('theme', ThemeMode.dark.name)
      ..setSetting('dark_color_theme', ColorTheme.dracula.name)
      ..setSetting('ui_scale', '1.25');
    await pump(tester);
    expect(
      theme(tester).colorScheme.surface,
      ColorTheme.dracula.palette.background,
    );
    expect(tester.widget<UiScale>(find.byType(UiScale)).scale, 1.25);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Test');
  });

  testWidgets('a fixed look ignores the settings', (tester) async {
    db.setSetting('ui_scale', '1.25');
    await pump(tester, fixedLook: true);
    expect(tester.widget<UiScale>(find.byType(UiScale)).scale, 1);
  });

  testWidgets('zooming steps the interface scale and saves it', (tester) async {
    await pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('home'))),
    );
    container.read(shellSettingsProvider.notifier).zoom(1);
    container.read(shellSettingsProvider.notifier).zoom(1);
    expect(db.setting('ui_scale'), '${UiScale.step(UiScale.step(1, 1), 1)}');
    container.read(shellSettingsProvider.notifier).zoom(0);
    expect(container.read(shellSettingsProvider).uiScale, 1);
  });

  testWidgets("the window's minimum size follows the interface scale", (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.rose_shell.WindowApi.setMinimumSize',
      WindowApi.pigeonChannelCodec,
    );
    final sizes = <List<Object?>>[];
    messenger.setMockDecodedMessageHandler(channel, (message) async {
      sizes.add(message! as List<Object?>);
      return <Object?>[];
    });
    addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
    List<int> at(double scale) => [
      (WindowGeometry.minimumSize.width * scale).ceil(),
      (WindowGeometry.minimumSize.height * scale).ceil(),
    ];

    db.setSetting('ui_scale', '1.5');
    await pump(tester);
    expect(sizes, [at(1.5)]);

    ProviderScope.containerOf(tester.element(find.byKey(const Key('home'))))
        .read(shellSettingsProvider.notifier)
        .zoom(0);
    await tester.pumpAndSettle();
    expect(sizes, [at(1.5), at(1)]);
  });
}
