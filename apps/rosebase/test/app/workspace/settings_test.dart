import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rose_log/rose_log.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/app/branding.dart';
import 'package:rosebase/app/workspace_page.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/features/settings/font_choice.dart';
import 'package:rosebase/features/settings/report_problem.dart';
import 'package:rosebase/features/settings/settings_catalog.dart';
import 'package:rosebase/features/settings/settings_page.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/main.dart' show RosebaseApp;
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/privacy_policy.dart';
import 'package:rosebase/state/problem_report.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/fake_connection.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('settings', () {
    // The hint stays in the tree under typed text.
    Finder settingsSearch() => find.ancestor(
      of: find.text('Search settings'),
      matching: find.byType(TextField),
    );

    Future<void> openSettings(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testDesktop('Ctrl+Alt+S opens the settings in a tab of their own', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      container
          .read(workspaceProvider.notifier)
          .openConsole(db.profiles().single);
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());
      expect(find.text('Settings'), findsOneWidget, reason: 'the tab');
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(db.setting('theme'), 'dark');

      container.read(workspaceProvider.notifier).cycle(1);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings (Ctrl+Alt+S)'));
      await tester.pumpAndSettle();
      final tabs = container.read(workspaceProvider).tabs;
      expect(tabs.whereType<SettingsTab>(), hasLength(1));
      expect(container.read(workspaceProvider).active, isA<SettingsTab>());
    });

    testDesktop(
      'the categories are on the left, and the divider resizes them',
      (tester) async {
        await pumpApp(tester);
        await openSettings(tester);
        final handle = find.descendant(
          of: find.byType(SettingsPage),
          matching: find.byWidgetPredicate(
            (w) =>
                w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
          ),
        );
        double categories() =>
            tester.getSize(find.widgetWithText(NavItem, 'Appearance')).width;
        final before = categories();
        final drag = await tester.startGesture(
          tester.getCenter(handle),
          kind: .mouse,
        );
        await drag.moveBy(const Offset(80, 0));
        await drag.up();
        await tester.pumpAndSettle();
        expect(categories(), before + 80);
        expect(
          tester.getRect(find.widgetWithText(NavItem, 'Appearance')).right,
          lessThan(tester.getRect(find.text('Theme')).left),
          reason: 'the categories are left of their settings',
        );
      },
    );

    testDesktop('the header names the release stage beside the app name', (
      tester,
    ) async {
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(
            const AppVersion('0.4.0-beta.2', buildNumber: '7'),
          ),
        ],
      );
      expect(find.text('Beta'), findsOneWidget);
      expect(
        tester.getRect(find.text('Beta')).left,
        greaterThan(tester.getRect(find.text(appName)).right),
      );
      expect(find.byTooltip('$appName 0.4.0-beta.2'), findsOneWidget);
    });

    testDesktop('a stable release shows no stage', (tester) async {
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(const AppVersion('1.0.0')),
        ],
      );
      expect(find.text(appName), findsOneWidget);
      for (final channel in ReleaseChannel.values) {
        if (channel.label case final label?) {
          expect(find.text(label), findsNothing);
        }
      }
    });

    testDesktop('a category\'s page has its title, what it holds and its '
        'settings in one frame', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      final page = find.descendant(
        of: find.byType(SettingsPage),
        matching: find.text('Appearance'),
      );
      // The category in the list and the page's title.
      expect(page, findsNWidgets(2));
      expect(
        find.text(
          'Theme, colours, fonts and the size of the interface. Changes apply '
          'at once.',
        ),
        findsOneWidget,
      );
      Rect card(Finder content) => tester.getRect(
        find
            .ancestor(
              of: content,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    (w.decoration as BoxDecoration?)?.border != null,
              ),
            )
            .first,
      );
      expect(card(find.text('Theme')), card(find.text('Language')));
    });

    testDesktop('a changed setting says so, and goes back to its default '
        'from there or with every other one', (tester) async {
      final container = await pumpApp(tester);
      await openSettings(tester);
      Finder chips() => find.text('changed');
      expect(chips(), findsNothing);
      container
          .read(shellSettingsProvider.notifier)
          .update(
            container
                .read(shellSettingsProvider)
                .copyWith(themeMode: ThemeMode.dark),
          );
      await tester.pumpAndSettle();
      expect(chips(), findsOneWidget);
      await tester.tap(chips());
      await tester.pumpAndSettle();
      expect(container.read(shellSettingsProvider).themeMode, ThemeMode.system);
      expect(chips(), findsNothing);

      container
          .read(shellSettingsProvider.notifier)
          .update(
            container
                .read(shellSettingsProvider)
                .copyWith(highContrast: false, uiScale: 1.25),
          );
      await tester.pumpAndSettle();
      expect(chips(), findsNWidgets(2));
      await tester.tap(find.text('Reset all'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reset all'));
      await tester.pumpAndSettle();
      final settings = container.read(shellSettingsProvider);
      expect((settings.highContrast, settings.uiScale), (true, 1.0));
    });

    testDesktop('a setting that does not apply is shown off, with why', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.widgetWithText(NavItem, 'Tabs'));
      await tester.pumpAndSettle();
      const why =
          'Only for tabs in a column on the right: set Tab placement to Right.';
      // The test's tabs are on top.
      expect(find.text(why), findsOneWidget);
      final toggle = find.ancestor(
        of: find.byType(Switch),
        matching: find.byType(IgnorePointer),
      );
      expect(
        tester.widgetList<IgnorePointer>(toggle).any((w) => w.ignoring),
        isTrue,
      );
      await tester.tap(find.text('Right'));
      await tester.pumpAndSettle();
      expect(find.text(why), findsNothing);
    });

    testDesktop('a narrow page puts the controls under their text', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      Rect rect(String text) => tester.getRect(find.text(text));
      final description =
          'Light or dark colours, or whichever the system '
          'uses.';
      expect(
        rect('System').center.dy,
        lessThan(rect(description).bottom),
        reason: 'beside the text',
      );

      final drag = await tester.startGesture(
        tester.getCenter(
          find.descendant(
            of: find.byType(SettingsPage),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is MouseRegion &&
                  w.cursor == SystemMouseCursors.resizeColumn,
            ),
          ),
        ),
        kind: .mouse,
      );
      // The categories, on the left, take what the page leaves.
      await drag.moveBy(const Offset(2000, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(rect('System').top, greaterThan(rect(description).bottom));
      final card = find.ancestor(
        of: find.text('Theme'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              (w.decoration as BoxDecoration?)?.border != null,
        ),
      );
      expect(
        tester.getSize(card).width,
        greaterThanOrEqualTo(420),
        reason: 'the card keeps its smallest width',
      );
    });

    testDesktop('the settings show one category at a time', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Page size'), findsNothing);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      expect(find.text('Theme'), findsNothing);
      expect(find.text('Page size'), findsOneWidget);
    });

    Future<void> openPrivacyPolicy(
      WidgetTester tester,
      ProviderContainer container,
    ) async {
      // The bundle is read for real, which the test's fake time does not
      // wait for.
      await tester.runAsync(() => container.read(privacyPolicyProvider.future));
      await openSettings(tester);
      await tester.tap(find.text('Privacy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
    }

    testDesktop('the privacy category shows the policy the repository has', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await openPrivacyPolicy(tester, container);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('What is sent over the network'), findsOneWidget);
      // The setting's title and the dialog's; the file's own heading is
      // left out.
      expect(find.text('Privacy policy'), findsNWidgets(2));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testDesktop('a link of the policy opens in the browser, or says it did '
        'not', (tester) async {
      final opened = <Uri>[];
      var works = true;
      final container = await pumpApp(
        tester,
        overrides: [
          linkOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return works;
          }),
        ],
      );
      await openPrivacyPolicy(tester, container);
      const issues = 'https://github.com/DmitrySkibitsky/rose/issues';
      // At the end of the policy, below what the dialog shows at first.
      await tester.ensureVisible(
        find.textContaining(issues, findRichText: true),
      );
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring(issues));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(issues)]);
      expect(find.byType(Alert), findsNothing);

      works = false;
      await tester.tapOnText(find.textRange.ofSubstring(issues));
      await tester.pumpAndSettle();
      expect(find.text('The desktop could not open $issues.'), findsOneWidget);
    });

    testDesktop('About shows the version and copies it with the system', (
      tester,
    ) async {
      String? clipboard;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(
            const AppVersion('0.3.0-alpha.1', buildNumber: '5'),
          ),
        ],
      );
      await openSettings(tester);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('0.3.0-alpha.1, build 5'), findsOneWidget);
      await tester.tap(find.byTooltip('Copy the version and the system'));
      await tester.pumpAndSettle();
      expect(clipboard, startsWith('Rosebase 0.3.0-alpha.1+5, '));
      expect(find.text('Copied the version and the system'), findsOneWidget);
    });

    testDesktop('About opens the changelog and the issues in the browser', (
      tester,
    ) async {
      final opened = <Uri>[];
      var works = true;
      await pumpApp(
        tester,
        overrides: [
          linkOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return works;
          }),
        ],
      );
      await openSettings(tester);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open').first);
      await tester.tap(find.text('Open').last);
      await tester.pumpAndSettle();
      expect(opened, [AppLink.changelog.uri, AppLink.issues.uri]);
      expect(find.byType(Alert), findsNothing);

      works = false;
      await tester.tap(find.text('Open').last);
      await tester.pumpAndSettle();
      expect(
        find.text('The desktop could not open ${AppLink.issues.address}.'),
        findsOneWidget,
      );
    });

    testDesktop('About shows the licences of the app and its packages', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });

    testDesktop('a problem report holds the log only once it is ticked', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('rosebase_report_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final log = LogFile.open(dir, 'rosebase');
      addTearDown(log.close);
      final opened = <Uri>[];
      final folders = <String>[];
      await pumpApp(
        tester,
        overrides: [
          appVersionProvider.overrideWithValue(
            const AppVersion('0.3.0-alpha.1', buildNumber: '5'),
          ),
          systemDescriptionProvider.overrideWith((ref) async => 'TestOS 1'),
          appLogProvider.overrideWithValue(log),
          logTextProvider.overrideWith((ref) async => 'first\nlast\n'),
          linkOpenerProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
          folderOpenerProvider.overrideWithValue((dir) async {
            folders.add(dir.path);
            return true;
          }),
        ],
      );
      await openSettings(tester);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();

      Future<void> openReport() async {
        await tester.tap(find.text('Report…'));
        await tester.pumpAndSettle();
      }

      await openReport();
      expect(find.text('0.3.0-alpha.1+5'), findsOneWidget);
      expect(find.text('TestOS 1'), findsOneWidget);
      expect(find.text('first\nlast'), findsOneWidget, reason: 'seen first');
      await tester.tap(find.text('Open on GitHub'));
      await tester.pumpAndSettle();
      expect(opened.single.queryParameters, {
        'template': 'bug_report.yml',
        'app': 'Rosebase (database client)',
        'version': '0.3.0-alpha.1+5',
        'system': 'TestOS 1',
      });
      expect(find.byType(ReportProblemDialog), findsNothing);

      await openReport();
      await tester.tap(find.text('Add the log as shown'));
      await tester.tap(find.text('Open the log folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open on GitHub'));
      await tester.pumpAndSettle();
      expect(folders, [dir.path]);
      expect(opened.last.queryParameters['logs'], 'first\nlast');
    });

    testDesktop('a search keeps the categories and settings that match', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSettings(tester);
      // A hidden keyword: nothing shown says "zoom".
      await tester.enterText(settingsSearch(), 'zoom');
      await tester.pumpAndSettle();
      expect(find.text('Tabs'), findsNothing);
      expect(
        find.textContaining('Interface scale', findRichText: true),
        findsOneWidget,
      );
      // The setting, not the category's description.
      expect(find.text('Theme', findRichText: true), findsNothing);

      // An option of a setting in another category than the chosen one.
      await tester.enterText(settingsSearch(), 'Right');
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsNothing);
      expect(
        find.textContaining('Tab placement', findRichText: true),
        findsOneWidget,
      );

      await tester.enterText(settingsSearch(), 'nothing like it');
      await tester.pumpAndSettle();
      expect(find.text('No settings match "nothing like it"'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Theme', findRichText: true), findsOneWidget);
    });

    testDesktop('a table tab starts at the page size from the settings and '
        'can pick its own', (tester) async {
      final container = await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1,000'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('500').last);
      await tester.pumpAndSettle();
      expect(db.setting('page_size'), '500');

      container
          .read(workspaceProvider.notifier)
          .openTable(db.profiles().single, 'people');
      await tester.pumpAndSettle();
      expect(fake.lastSql, endsWith('\nLIMIT 501'));

      Finder item(String size) =>
          find.ancestor(of: find.text(size), matching: find.byType(InkWell));
      bool checked(String size) => find
          .descendant(of: item(size).first, matching: find.byIcon(Icons.check))
          .evaluate()
          .isNotEmpty;
      await tester.tap(find.byTooltip('Page size'));
      await tester.pumpAndSettle();
      expect(checked('500'), isTrue);
      expect(checked('100'), isFalse);
      await tester.tap(find.text('10,000'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Page size'));
      await tester.pumpAndSettle();
      expect(checked('10,000'), isTrue);
      expect(db.setting('page_size'), '500');
    });

    testDesktop('Ctrl+= and Ctrl+- zoom the interface, Ctrl+0 resets', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      double scale() => container.read(shellSettingsProvider).uiScale;
      Future<void> ctrl(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await ctrl(LogicalKeyboardKey.equal);
      await ctrl(LogicalKeyboardKey.equal);
      expect(scale(), 1.25);
      expect(db.setting('ui_scale'), '1.25');
      await ctrl(LogicalKeyboardKey.minus);
      expect(scale(), 1.1);
      await ctrl(LogicalKeyboardKey.digit0);
      expect(scale(), 1);
    });

    testDesktop('zooming keeps the console and its keyboard focus', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            connectionOpenerProvider.overrideWithValue(
              (_, {password, sshSecret}) async => fake,
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) => MaterialApp(
              builder: (context, child) => UiScale(
                scale: ref.watch(
                  shellSettingsProvider.select((s) => s.uiScale),
                ),
                child: child!,
              ),
              home: const WorkspacePage(initialDatabase: '/data/shop.sqlite'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await typeSql(tester, 'SELECT 42');
      tester.widget<CodeEditor>(editor()).focusNode!.requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      final field = tester.widget<CodeEditor>(editor());
      expect(field.controller!.text, 'SELECT 42');
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testDesktop('font size and row height reach the grid', (tester) async {
      final container = await pumpApp(tester);
      await typeSql(tester, 'SELECT * FROM people');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();

      container
          .read(dbSettingsProvider.notifier)
          .update(const DbSettings(fontSize: 16, rowHeight: 36));
      await tester.pumpAndSettle();
      final grid = tester.widget<DataGrid>(find.byType(DataGrid));
      expect((grid.fontSize, grid.rowHeight), (16.0, 36.0));
      final editorStyle = tester.widget<CodeEditor>(editor()).style!;
      expect(editorStyle.fontSize, 17);
    });

    testDesktop('a typed font size is saved, at most the largest one', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await openSettings(tester);
      await tester.tap(find.text('Data views'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(NumberBox),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, '24');
      await tester.testTextInput.receiveAction(.done);
      await tester.pumpAndSettle();
      expect(container.read(dbSettingsProvider).fontSize, 24);
      expect(db.setting('font_size'), '24.0');

      await tester.enterText(field, '99');
      await tester.testTextInput.receiveAction(.done);
      await tester.pumpAndSettle();
      expect(
        container.read(dbSettingsProvider).fontSize,
        ShellSettings.maxFontSize,
      );
    });

    testDesktop('the interface font size leaves the data views alone', (
      tester,
    ) async {
      db.setSetting('ui_font_size', '21');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password, sshSecret}) async => fake,
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.element(find.byType(WorkspacePage));
      expect(Theme.of(page).textTheme.bodyMedium!.fontSize, 21);
      expect(
        tester.widget<CodeEditor>(editor()).style!.fontSize,
        DbSettings.defaultFontSize + 1,
      );
    });

    testDesktop('the bundled fonts and the chosen ones reach the '
        'interface, the grid and the editor', (tester) async {
      db.setSetting('grid_font', 'Iosevka');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password, sshSecret}) async => fake,
            ),
            systemFontsProvider.overrideWithValue(
              const SystemFonts(interface: 'Inter', monospace: 'Fira Code'),
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      await typeSql(tester, 'SELECT * FROM people');
      await pressCtrl(tester, LogicalKeyboardKey.enter);
      fake
        ..emit(const QueryColumns(['id', 'name']))
        ..emit(QueryRows(people([(1, 'Ann')])));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();

      final page = tester.element(find.byType(WorkspacePage));
      // The desktop's families are offered by name, never the default.
      expect(Theme.of(page).textTheme.bodyMedium!.fontFamily, AppFonts.inter);
      expect(
        tester.widget<DataGrid>(find.byType(DataGrid)).fontFamily,
        'Iosevka',
      );
      expect(
        tester.widget<CodeEditor>(editor()).style!.fontFamily,
        AppFonts.jetBrainsMono,
      );
    });

    testDesktop('the interface follows the system language until the '
        'settings pick one', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('uk', 'UA')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
            connectionOpenerProvider.overrideWithValue(
              (_, {password, sshSecret}) async => fake,
            ),
          ],
          child: const RosebaseApp(initialDatabase: '/data/shop.sqlite'),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WorkspacePage)),
      );
      final ukrainian = lookupAppLocalizations(const Locale('uk'));
      final russian = lookupAppLocalizations(const Locale('ru'));
      expect(
        container.read(shellSettingsProvider).language,
        AppLanguage.system,
      );
      expect(find.byTooltip(ukrainian.addDataSourceTooltip), findsOneWidget);

      container
          .read(shellSettingsProvider.notifier)
          .update(
            container.read(shellSettingsProvider).copyWith(language: .russian),
          );
      await tester.pumpAndSettle();
      expect(find.byTooltip(russian.addDataSourceTooltip), findsOneWidget);
      expect(
        Localizations.localeOf(tester.element(find.byType(WorkspacePage))),
        const Locale('ru'),
      );
      expect(db.setting('language'), 'russian');
    });

    testDesktop('a font picked in the settings is saved', (tester) async {
      final container = await pumpApp(
        tester,
        overrides: [
          fontFamiliesProvider.overrideWith(
            (ref) async => const [
              FontFamily('DejaVu Sans Mono', monospace: true),
              FontFamily('Fira Code', monospace: true),
            ],
          ),
        ],
      );
      await openSettings(tester);
      await tester.tap(find.text('SQL editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FontChoice));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fira Code'));
      await tester.pumpAndSettle();
      expect(container.read(dbSettingsProvider).editorFont, 'Fira Code');
      expect(db.setting('editor_font'), 'Fira Code');
      expect(
        container.read(dbSettingsProvider).gridFont,
        isNull,
        reason: 'the other fonts stay the system\'s',
      );
    });

    testDesktop('a colour scheme picker offers the schemes of its theme '
        'only and saves the choice', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      Finder schemesOf(String chosen) =>
          find.ancestor(of: find.text(chosen), matching: find.byType(Wrap));
      Finder inLight(String name) => find.descendant(
        of: schemesOf('Everforest Light'),
        matching: find.text(name),
      );
      expect(inLight('Catppuccin Latte'), findsOneWidget);
      expect(inLight('Dracula'), findsNothing, reason: 'no dark scheme');

      await tester.tap(inLight('Catppuccin Latte'));
      await tester.pumpAndSettle();
      expect(db.setting('light_color_theme'), 'catppuccinLatte');
      expect(db.setting('dark_color_theme'), 'everforestDark');
    });

    testDesktop('the app takes the colour scheme of the theme in use', (
      tester,
    ) async {
      db
        ..setSetting('theme', 'dark')
        ..setSetting('dark_color_theme', 'dracula')
        ..setSetting('light_color_theme', 'solarizedLight');
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
          ],
          child: const RosebaseApp(),
        ),
      );
      await tester.pumpAndSettle();
      BuildContext page() => tester.element(find.byType(WorkspacePage));
      Color surface() => Theme.of(page()).colorScheme.surface;
      expect(surface(), ColorTheme.dracula.palette.background);

      final settings = ProviderScope.containerOf(page())
          .read(shellSettingsProvider);
      ProviderScope.containerOf(page())
          .read(shellSettingsProvider.notifier)
          .update(settings.copyWith(themeMode: .light));
      await tester.pumpAndSettle();
      expect(surface(), ColorTheme.solarizedLight.palette.background);
    });

    group('keymap', () {
      Future<void> openKeymap(WidgetTester tester) async {
        await openSettings(tester);
        await tester.tap(find.widgetWithText(NavItem, 'Keymap'));
        await tester.pumpAndSettle();
      }

      Finder row(String command) =>
          find.byKey(ValueKey((SettingsCategory.keymap, command)));

      Future<void> press(
        WidgetTester tester,
        LogicalKeyboardKey key, {
        bool shift = false,
        PhysicalKeyboardKey? physicalKey,
      }) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyDownEvent(key, physicalKey: physicalKey);
        await tester.sendKeyUpEvent(key, physicalKey: physicalKey);
        if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      Future<void> record(WidgetTester tester, String command) async {
        final add = find.descendant(
          of: row(command),
          matching: find.byTooltip('Add a shortcut'),
        );
        await tester.ensureVisible(add);
        await tester.pumpAndSettle();
        await tester.tap(add);
        await tester.pumpAndSettle();
      }

      testDesktop('a recorded shortcut runs its command and is saved', (
        tester,
      ) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        await record(tester, 'Query history');
        expect(find.text('Press a shortcut…'), findsOneWidget);
        await press(tester, LogicalKeyboardKey.keyK, shift: true);
        expect(
          find.descendant(
            of: row('Query history'),
            matching: find.text('Ctrl+Shift+K'),
          ),
          findsOneWidget,
        );
        expect(db.setting('keymap'), contains('control+shift+k'));
        expect(
          container
              .read(keymapProvider)
              .commandOf(const KeyCombo(.k, control: true, shift: true)),
          DbCommand.openHistory,
        );

        await tester.ensureVisible(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Remove Ctrl+H'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Remove Ctrl+H'),
          ),
        );
        await tester.pumpAndSettle();
        expect(container.read(keymapProvider).of(DbCommand.openHistory), [
          const KeyCombo(.k, control: true, shift: true),
        ]);
        await tester.ensureVisible(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Restore the default shortcuts'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: row('Query history'),
            matching: find.byTooltip('Restore the default shortcuts'),
          ),
        );
        await tester.pumpAndSettle();
        expect(container.read(keymapProvider), defaultKeymap);
        expect(db.setting('keymap'), '{}');
      });

      testDesktop('a shortcut of another command is refused until it is '
          'reassigned, under any keyboard layout', (tester) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        final tabs = container.read(workspaceProvider).tabs.length;
        await record(tester, 'New console');
        // Ctrl with the key at W, which types a comma on a Dvorak layout.
        await press(
          tester,
          LogicalKeyboardKey.comma,
          physicalKey: PhysicalKeyboardKey.keyW,
        );
        expect(
          container.read(workspaceProvider).active,
          isA<SettingsTab>(),
          reason: 'recording keeps Ctrl+W from closing the tab',
        );
        expect(
          find.text('Ctrl+W is already bound to “Close tab”.'),
          findsOneWidget,
        );
        expect(container.read(keymapProvider), defaultKeymap);

        await tester.tap(find.text('Reassign'));
        await tester.pumpAndSettle();
        final keymap = container.read(keymapProvider);
        expect(keymap.of(CommonCommand.closeTab), [
          const KeyCombo(.f4, control: true),
        ]);
        expect(
          keymap.commandOf(const KeyCombo(.w, control: true)),
          DbCommand.newConsole,
        );

        await press(tester, LogicalKeyboardKey.keyW);
        expect(container.read(workspaceProvider).tabs, hasLength(tabs + 1));
        expect(container.read(workspaceProvider).active, isA<ConsoleTab>());
      });

      testDesktop('a key that would type is refused', (tester) async {
        final container = await pumpApp(tester);
        await openKeymap(tester);
        await record(tester, 'Run');
        await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
        await tester.pumpAndSettle();
        expect(find.text('Q needs Ctrl, Alt or Super'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Press a shortcut…'), findsNothing);
        expect(container.read(keymapProvider), defaultKeymap);
      });

      testDesktop('a pressed shortcut finds the command bound to it', (
        tester,
      ) async {
        await pumpApp(tester);
        await openSettings(tester);
        await tester.tap(find.byTooltip('Find an action by its shortcut'));
        await tester.pumpAndSettle();
        expect(find.text('Press a shortcut…'), findsOneWidget);
        await press(tester, LogicalKeyboardKey.keyW);
        expect(find.text('Ctrl+W'), findsWidgets);
        final shown = [
          for (final title in ['Close tab', 'New console', 'Theme'])
            if (row(title).evaluate().isNotEmpty ||
                find.text(title).evaluate().isNotEmpty)
              title,
        ];
        expect(shown, ['Close tab']);

        await press(tester, LogicalKeyboardKey.keyQ);
        expect(find.text('No action is bound to Ctrl+Q'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(settingsSearch(), findsOneWidget);
        expect(find.text('Theme'), findsOneWidget);
      });
    });
  });
}
