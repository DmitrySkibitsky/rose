import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/empty_workspace.dart';
import 'package:rosebase/app/global_search.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('empty workspace', () {
    testDesktop('without tabs shows hints with the current shortcuts, the '
        'global search first', (tester) async {
      await pumpApp(tester, database: null);
      expect(find.byType(EmptyWorkspace), findsOneWidget);
      final hints = tester
          .widgetList<TextButton>(
            find.descendant(
              of: find.byType(EmptyWorkspace),
              matching: find.byType(TextButton),
            ),
          )
          .toList();
      expect(hints, hasLength(EmptyWorkspace.commands.length));
      expect(
        find.descendant(
          of: find.byWidget(hints.first),
          matching: find.text('Search everywhere'),
        ),
        findsOneWidget,
      );
      expect(find.text('Shift, Shift'), findsOneWidget);
      expect(find.text('Ctrl+T'), findsOneWidget);
    });

    testDesktop('a hint runs its command', (tester) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.text('Search everywhere'));
      await tester.pumpAndSettle();
      expect(find.byType(GlobalSearch), findsOneWidget);
    });

    testDesktop('a shortcut changed in the keymap shows at once', (
      tester,
    ) async {
      final container = await pumpApp(tester, database: null);
      final settings = container.read(shellSettingsProvider);
      container
          .read(shellSettingsProvider.notifier)
          .update(
            settings.copyWith(
              keymap: settings.keymap.bind(DbCommand.globalSearch, const [
                ModifierTwice(.control),
              ]),
            ),
          );
      await tester.pumpAndSettle();
      expect(find.text('Ctrl, Ctrl'), findsOneWidget);
    });

    testDesktop('the last tab closed brings the hints back', (tester) async {
      final container = await pumpApp(tester);
      expect(find.byType(EmptyWorkspace), findsNothing);
      container.read(workspaceProvider.notifier).closeAll();
      await tester.pumpAndSettle();
      expect(find.byType(EmptyWorkspace), findsOneWidget);
    });
  });
}
