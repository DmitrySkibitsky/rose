import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/app_spec.dart';
import 'package:rose_shell/commands.dart';
import 'package:rose_shell/settings.dart';
import 'package:rose_shell/shell_app.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:rose_shell/window_geometry.dart';
import 'package:rose_ui/color_themes.dart';
import 'package:rose_ui/ui_scale.dart';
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
    const channel = MethodChannel('rose/window');
    final messenger = tester.binding.defaultBinaryMessenger;
    final sizes = <Object?>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setMinimumSize') sizes.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Map<String, int> at(double scale) => {
      'width': (WindowGeometry.minimumSize.width * scale).ceil(),
      'height': (WindowGeometry.minimumSize.height * scale).ceil(),
    };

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
