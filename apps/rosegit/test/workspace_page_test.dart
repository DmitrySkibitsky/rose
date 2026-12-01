import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/app_spec.dart';
import 'package:rose_shell/settings.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:rose_ui/panel.dart';
import 'package:rosegit/app_spec.dart';
import 'package:rosegit/main.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late ShellDatabase db;
  setUp(() => db = ShellDatabase(sqlite3.openInMemory()));
  tearDown(() => db.close());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shellDatabaseProvider.overrideWithValue(db),
          appSpecProvider.overrideWithValue(rosegitSpec),
        ],
        child: const RosegitApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(RosegitApp)));
  }

  testWidgets('the zoom shortcuts of the shell work in rosegit', (
    tester,
  ) async {
    final container = await pump(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.equal);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).uiScale, greaterThan(1));
    expect(db.setting('ui_scale'), isNotNull);
  });

  testWidgets('the sidebar keeps the width saved for it', (tester) async {
    db.setSetting('pane_size.${GitPane.sidebar.name}', '400.0');
    await pump(tester);
    expect(tester.getSize(find.byType(Panel).first).width, 400);
  });
}
