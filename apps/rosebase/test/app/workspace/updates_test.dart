import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

PublishedRelease _release(String version, String notes) => PublishedRelease(
  version: ReleaseVersion.tryParse(version)!,
  notes: notes,
  page: Uri.parse('https://example.com/releases/$version'),
  assets: [
    for (final suffix in ['linux-x64.deb', 'linux-x64.AppImage'])
      ReleaseAsset(
        'rosebase-$version-$suffix',
        Uri.parse('https://example.com/rosebase-$version-$suffix'),
      ),
  ],
);

final _releases = [
  _release('0.6.0-alpha.2', '### Fixed\n\n- The chip fits a narrow tree.'),
  _release('0.6.0-alpha.1', '### Added\n\n- Updates in the header.'),
  _release('0.5.0-alpha.1', '### Added\n\n- Windows.'),
];

void main() {
  setUpWorkspace();

  /// The app running 0.5.0-alpha.1, installed as [kind], whose check
  /// finds [releases]; links it opens go to [opened].
  Future<ProviderContainer> pumpReleased(
    WidgetTester tester, {
    InstallKind kind = .deb,
    List<PublishedRelease>? releases,
    List<Uri>? opened,
  }) => pumpApp(
    tester,
    overrides: [
      appVersionProvider.overrideWithValue(const AppVersion('0.5.0-alpha.1')),
      installKindProvider.overrideWithValue(kind),
      releaseFetcherProvider.overrideWithValue(
        (_) async => releases ?? _releases,
      ),
      linkOpenerProvider.overrideWithValue((uri) async {
        opened?.add(uri);
        return true;
      }),
    ],
  );

  Finder updateButton() => find.descendant(
    of: find.byType(ExplorerPanel),
    matching: find.widgetWithText(FilledButton, 'Update to 0.6.0-alpha.2'),
  );

  testWidgets('a newer release shows in the header and opens its notes and '
      'how to install it', (tester) async {
    final opened = <Uri>[];
    await pumpReleased(tester, opened: opened);
    await tester.tap(updateButton());
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    Finder text(String s) => find.descendant(
      of: dialog,
      matching: find.textContaining(s, findRichText: true),
    );
    // Every release since the running one, newest first.
    expect(text('The chip fits a narrow tree.'), findsOneWidget);
    expect(text('Updates in the header.'), findsOneWidget);
    expect(text('Windows.'), findsNothing);
    expect(
      tester.getTopLeft(text('The chip fits')).dy,
      lessThan(tester.getTopLeft(text('Updates in the header')).dy),
    );
    expect(text('You have 0.5.0-alpha.1.'), findsOneWidget);
    expect(
      text('sudo apt install ./rosebase-0.6.0-alpha.2-linux-x64.deb'),
      findsOneWidget,
    );

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Release page'));
    await tester.pumpAndSettle();
    expect(opened, [
      Uri.parse('https://example.com/rosebase-0.6.0-alpha.2-linux-x64.deb'),
      Uri.parse('https://example.com/releases/0.6.0-alpha.2'),
    ]);
  });

  testWidgets('an installation without a file of its own is told how to '
      'update, with nothing to download', (tester) async {
    await pumpReleased(tester, kind: .nix);
    await tester.tap(updateButton());
    await tester.pumpAndSettle();
    expect(
      find.textContaining('nix flake update', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Download'), findsNothing);
  });

  testWidgets('an app that is up to date shows nothing in the header', (
    tester,
  ) async {
    await pumpReleased(tester, releases: [_releases.last]);
    expect(find.textContaining('Update to'), findsNothing);
  });

  testDesktop('the settings turn the checks off, and check at once', (
    tester,
  ) async {
    var releases = [_releases.last];
    final container = await pumpApp(
      tester,
      overrides: [
        appVersionProvider.overrideWithValue(const AppVersion('0.5.0-alpha.1')),
        installKindProvider.overrideWithValue(InstallKind.appImage),
        releaseFetcherProvider.overrideWithValue((_) async => releases),
      ],
    );
    container.read(workspaceProvider.notifier).openSettings();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.ancestor(
        of: find.text('Search settings'),
        matching: find.byType(TextField),
      ),
      'check for updates',
    );
    await tester.pumpAndSettle();
    expect(find.text('This is the latest version.'), findsOneWidget);

    releases = _releases;
    await tester.tap(find.text('Check now'));
    await tester.pumpAndSettle();
    expect(updateButton(), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).checkForUpdates, isFalse);
    expect(find.textContaining('Update to'), findsNothing);
    expect(find.text('Check now'), findsNothing);
  });
}
