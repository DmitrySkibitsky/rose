import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/features/settings/updates.dart';
import 'package:rosebase/state/workspace.dart';

import '../../support/workspace.dart';

PublishedRelease _release(String version, String notes, {bool signed = true}) =>
    PublishedRelease(
      version: ReleaseVersion.tryParse(version)!,
      notes: notes,
      page: Uri.parse('https://example.com/releases/$version'),
      assets: [
        for (final suffix in [
          'linux-x64.deb',
          'linux-x64.AppImage',
          'linux-x64.flatpak',
          if (signed)
            for (final package in ['AppImage', 'flatpak']) ...[
              'linux-x64.$package.sha256',
              'linux-x64.$package.sha256.sig',
            ],
        ])
          ReleaseAsset(
            'rosebase-$version-$suffix',
            Uri.parse('https://example.com/rosebase-$version-$suffix'),
          ),
      ],
    );

class _FakeInstaller() implements UpdateInstaller {
  final installs = <SignedAsset>[];
  DownloadProgress? progress;
  var restarts = 0;
  final installed = Completer<String?>();

  @override
  Future<String?> install(
    SignedAsset asset, {
    required String signingKey,
    required DownloadProgress onProgress,
  }) {
    installs.add(asset);
    progress = onProgress;
    return installed.future;
  }

  @override
  Future<void> restart() async => restarts++;
}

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
    UpdateInstaller? installer,
  }) => pumpApp(
    tester,
    overrides: [
      if (installer != null)
        updateInstallerProvider.overrideWithValue(installer),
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
    of: find.byType(TitleBar),
    matching: find.byTooltip('Update to 0.6.0-alpha.2'),
  );

  testWidgets('a newer release shows in the title bar and opens its notes and '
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

  testWidgets('an AppImage installs a signed release itself and restarts', (
    tester,
  ) async {
    final installer = _FakeInstaller();
    await pumpReleased(tester, kind: .appImage, installer: installer);
    await tester.tap(updateButton());
    await tester.pumpAndSettle();
    expect(
      find.textContaining('checks that it is the release', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Download'), findsNothing);

    await tester.tap(find.text('Install and restart'));
    await tester.pump();
    expect(
      installer.installs.single.package.name,
      'rosebase-0.6.0-alpha.2-linux-x64.AppImage',
    );
    expect(
      installer.installs.single.signature.name,
      'rosebase-0.6.0-alpha.2-linux-x64.AppImage.sha256.sig',
    );
    installer.progress!(25, 100);
    await tester.pump();
    expect(find.text('Downloading the new version…'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.25,
    );
    // A second press while it downloads does nothing.
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Install and restart'),
          )
          .onPressed,
      isNull,
    );

    installer.installed.complete(null);
    await tester.pump();
    expect(installer.restarts, 1);
    expect(find.text('Restarting…'), findsOneWidget);
  });

  testWidgets('an install that fails says why and leaves the download', (
    tester,
  ) async {
    final installer = _FakeInstaller();
    final opened = <Uri>[];
    await pumpReleased(
      tester,
      kind: .appImage,
      installer: installer,
      opened: opened,
    );
    await tester.tap(updateButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install and restart'));
    await tester.pump();
    installer.installed.completeError(
      const FileSystemException('denied', '/opt/Rosebase.AppImage'),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Rosebase cannot write to the folder it is installed in. '
        'Download the new version yourself.',
      ),
      findsOneWidget,
    );
    expect(installer.restarts, 0);
    await tester.tap(find.text('Download in browser'));
    await tester.pumpAndSettle();
    expect(opened, [
      Uri.parse(
        'https://example.com/rosebase-0.6.0-alpha.2-linux-x64.AppImage',
      ),
    ]);
  });

  testWidgets('a Flatpak downloads a signed release with progress and gives '
      'the command that installs it, to copy', (tester) async {
    final installer = _FakeInstaller();
    await pumpReleased(tester, kind: .flatpak, installer: installer);
    await tester.tap(updateButton());
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'gives the command that installs it',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Install and restart'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Download'));
    await tester.pump();
    expect(
      installer.installs.single.package.name,
      'rosebase-0.6.0-alpha.2-linux-x64.flatpak',
    );
    installer.progress!(50, 100);
    await tester.pump();
    expect(find.text('Downloading the new version…'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.5,
    );

    const command =
        'flatpak install /home/me/Downloads/rosebase-0.6.0-alpha.2-linux-x64.flatpak';
    installer.installed.complete(command);
    await tester.pumpAndSettle();
    expect(installer.restarts, 0);
    expect(find.textContaining('Install it with this command'), findsOneWidget);
    expect(find.text(command), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Download'), findsNothing);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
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
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, command);
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('a release without signatures is only downloaded', (
    tester,
  ) async {
    await pumpReleased(
      tester,
      kind: .appImage,
      releases: [_release('0.6.0-alpha.2', '', signed: false), _releases.last],
    );
    await tester.tap(updateButton());
    await tester.pumpAndSettle();
    expect(find.text('Install and restart'), findsNothing);
    expect(find.text('Download'), findsOneWidget);
    expect(
      find.textContaining('start it in place of this one', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('the title bar has an icon for a newer release, named by its '
      'tooltip', (tester) async {
    await pumpReleased(tester);
    expect(updateButton(), findsOneWidget);
    expect(tester.getSize(updateButton()), const Size.square(28));
    expect(find.textContaining('Update to'), findsNothing);
    final mouse = await tester.createGesture(kind: .mouse);
    await mouse.addPointer(location: tester.getCenter(updateButton()));
    addTearDown(mouse.removePointer);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Update to 0.6.0-alpha.2'), findsOneWidget);
  });

  testWidgets('an app that is up to date shows nothing in the title bar', (
    tester,
  ) async {
    await pumpReleased(tester, releases: [_releases.last]);
    expect(find.byTooltip(RegExp('Update to')), findsNothing);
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
    // The setting's text keeps its width whatever the check says.
    Size control() => tester.getSize(find.byType(UpdateSetting));
    final width = control().width;

    releases = _releases;
    await tester.tap(find.text('Check now'));
    await tester.pumpAndSettle();
    expect(updateButton(), findsOneWidget);
    expect(control().width, width);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).checkForUpdates, isFalse);
    expect(find.textContaining('Update to'), findsNothing);
    expect(updateButton(), findsNothing);
    expect(
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text('Check now'),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed,
      isNull,
    );
    expect(control().width, width);
  });
}
