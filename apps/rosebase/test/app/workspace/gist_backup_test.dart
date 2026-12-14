import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rosebase/state/gist_backup.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/github.dart';

import '../../support/workspace.dart';

const _file = 'rosebase-settings.json';

/// GitHub with the gists of one account, in memory.
class _FakeGitHub() implements GitHubClient {
  final gists = <String, Map<String, String>>{};

  /// Made in the test's fake time on first use: one made outside it would
  /// complete in real time.
  late final tokens = Completer<String?>();
  var refused = false;

  @override
  Future<DeviceCode> requestDeviceCode() async => DeviceCode(
    deviceCode: 'device',
    userCode: 'WDJB-MJHT',
    verificationUri: Uri.parse('https://github.com/login/device'),
    interval: const Duration(seconds: 5),
    expiresIn: const Duration(minutes: 15),
  );

  @override
  Future<String?> waitForToken(DeviceCode code, {bool Function()? cancelled}) =>
      tokens.future;

  @override
  Future<String> login(String token) async => 'octocat';

  void _check(String token) {
    if (refused || token != 'token') throw const GitHubUnauthorized();
  }

  @override
  Future<Gist?> findGist(String token, String fileName) async {
    _check(token);
    for (final MapEntry(key: id, value: files) in gists.entries) {
      if (files.containsKey(fileName)) return _gist(id);
    }
    return null;
  }

  @override
  Future<String?> readGist(String token, String id, String fileName) async {
    _check(token);
    return gists[id]?[fileName];
  }

  @override
  Future<Gist?> updateGist(
    String token,
    String id,
    String fileName,
    String content,
  ) async {
    _check(token);
    final files = gists[id];
    if (files == null) return null;
    files[fileName] = content;
    return _gist(id);
  }

  @override
  Future<Gist> createGist(
    String token,
    String fileName,
    String content, {
    required String description,
  }) async {
    _check(token);
    final id = 'g${gists.length + 1}';
    gists[id] = {fileName: content};
    return _gist(id);
  }

  static Gist _gist(String id) =>
      Gist(id, Uri.parse('https://gist.github.com/$id'));
}

void main() {
  setUpWorkspace();

  late _FakeGitHub gitHub;
  setUp(() => gitHub = _FakeGitHub());

  /// The settings page, searched for the gist backup; [signedIn] as
  /// octocat, with a token in the keyring.
  Future<ProviderContainer> openGistBackup(
    WidgetTester tester, {
    bool signedIn = false,
    List<Uri>? opened,
  }) async {
    final container = await pumpApp(
      tester,
      overrides: [
        gitHubClientProvider.overrideWithValue(gitHub),
        linkOpenerProvider.overrideWithValue((uri) async {
          opened?.add(uri);
          return true;
        }),
      ],
    );
    if (signedIn) {
      db.setSetting('github_login', 'octocat');
      await secrets.write('github:token', 'token', label: 'test');
    }
    container.read(workspaceProvider.notifier).openSettings();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.ancestor(
        of: find.text('Search settings'),
        matching: find.byType(TextField),
      ),
      'gist',
    );
    await tester.pumpAndSettle();
    return container;
  }

  testDesktop('signing in shows the code, opens GitHub and keeps the token', (
    tester,
  ) async {
    final opened = <Uri>[];
    await openGistBackup(tester, opened: opened);
    await tester.tap(find.text('Sign in to GitHub…'));
    // The dialog's spinner never settles: a frame for the dialog, one for
    // the code.
    await tester.pump();
    await tester.pump();
    expect(find.text('WDJB-MJHT'), findsOneWidget);
    await tester.tap(find.text('Open GitHub'));
    await tester.pump();
    expect(opened, [Uri.parse('https://github.com/login/device')]);

    gitHub.tokens.complete('token');
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Signed in to GitHub as octocat'), findsWidgets);
    expect(await secrets.read('github:token'), 'token');
    expect(db.setting('github_login'), 'octocat');
    // The token is in the keyring only.
    expect(db.setting('github:token'), isNull);
  });

  testDesktop('the settings are saved to one gist and restored from it', (
    tester,
  ) async {
    final container = await openGistBackup(tester, signedIn: true);
    container
        .read(shellSettingsProvider.notifier)
        .update(
          container.read(shellSettingsProvider).copyWith(themeMode: .dark),
        );
    await tester.tap(find.text('Save to the gist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save to the gist'));
    await tester.pumpAndSettle();
    expect(gitHub.gists.keys, ['g1']);
    final saved =
        jsonDecode(gitHub.gists['g1']![_file]!) as Map<String, Object?>;
    expect(saved['settings'], containsPair('theme', 'dark'));
    expect(find.text('Settings saved to your secret gist.'), findsOneWidget);

    container
        .read(shellSettingsProvider.notifier)
        .update(
          container.read(shellSettingsProvider).copyWith(themeMode: .light),
        );
    await tester.tap(find.text('Restore from the gist…'));
    await tester.pumpAndSettle();
    expect(find.text('Import settings?'), findsOneWidget);
    expect(find.text('•  Theme'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();
    expect(container.read(shellSettingsProvider).themeMode, ThemeMode.dark);
  });

  testDesktop('another computer finds the gist by its file', (tester) async {
    gitHub.gists['g7'] = {
      'notes.md': '',
      _file: jsonEncode({
        'format': 1,
        'app': 'Rosebase',
        'appVersion': '0.6.0',
        'settings': {'row_height': '36.0'},
      }),
    };
    await openGistBackup(tester, signedIn: true);
    await tester.tap(find.text('Restore from the gist…'));
    await tester.pumpAndSettle();
    expect(find.text('•  Row height'), findsOneWidget);
  });

  testDesktop('a token GitHub refuses signs the app out', (tester) async {
    gitHub.refused = true;
    await openGistBackup(tester, signedIn: true);
    await tester.tap(find.text('Save to the gist'));
    await tester.pumpAndSettle();
    expect(
      find.text('GitHub no longer accepts this sign-in: sign in again.'),
      findsOneWidget,
    );
    expect(find.text('Sign in to GitHub…'), findsOneWidget);
    expect(db.setting('github_login'), isNull);
  });
}
