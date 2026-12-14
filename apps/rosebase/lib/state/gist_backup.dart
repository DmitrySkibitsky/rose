import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_log/rose_log.dart';
import 'package:rose_shell/rose_shell.dart';

import '../storage/github.dart';
import 'app_spec.dart';
import 'connection_providers.dart';
import 'profiles.dart';

export '../storage/github.dart'
    show DeviceCode, GitHubSignInFailed, GitHubUnauthorized, SignInFailure;

/// The OAuth app the user lets in to back up the settings, from
/// config/build.json (docs/development.md#build-values); empty in a build
/// made without it, which has no backup to GitHub.
const gitHubClientId = String.fromEnvironment('ROSEBASE_GITHUB_CLIENT_ID');

/// How the app talks to GitHub; tests replace it.
final gitHubClientProvider = Provider<GitHubClient>(
  (ref) => HttpGitHubClient(clientId: gitHubClientId, userAgent: appName),
);

/// The backup of the settings file to a secret gist
/// (`docs/architecture/003-state.md#settings-backup-to-a-gist`). The state
/// is the GitHub account signed in, or null.
final gistBackupProvider = NotifierProvider<GistBackupNotifier, String?>(
  GistBackupNotifier.new,
);

class GistBackupNotifier() extends Notifier<String?> {
  /// The token, in the keyring.
  static const _tokenKey = 'github:token';

  /// The account's name and the gist's id, in the settings table: neither
  /// lets anyone in.
  static const _loginKey = 'github_login';
  static const _gistKey = 'settings_gist';

  /// The name of the gist's file, by which the app finds its gist on
  /// another computer.
  static final fileName = '${appName.toLowerCase()}-settings.json';

  @override
  String? build() => ref.watch(appDatabaseProvider).setting(_loginKey);

  /// Starts signing in: the user enters the code on GitHub.
  Future<DeviceCode> startSignIn() =>
      ref.read(gitHubClientProvider).requestDeviceCode();

  /// Waits for the user to enter [code], then keeps the token. Returns the
  /// account, or null when [cancelled] stopped the wait.
  Future<String?> finishSignIn(
    DeviceCode code, {
    bool Function()? cancelled,
  }) async {
    final client = ref.read(gitHubClientProvider);
    final String? token;
    final String login;
    try {
      token = await client.waitForToken(code, cancelled: cancelled);
      if (token == null) return null;
      login = await client.login(token);
    } on Exception catch (e, stack) {
      Log.warning('github sign-in failed', error: e, stack: stack);
      rethrow;
    }
    await ref
        .read(secretStoreProvider)
        .write(_tokenKey, token, label: '$appName: GitHub');
    if (!ref.mounted) return login;
    ref.read(appDatabaseProvider).setSetting(_loginKey, login);
    state = login;
    return login;
  }

  /// Forgets the token and the gist; the gist stays on GitHub.
  Future<void> signOut() async {
    await ref.read(secretStoreProvider).delete(_tokenKey);
    if (!ref.mounted) return;
    _forget();
  }

  void _forget() {
    ref.read(appDatabaseProvider)
      ..removeSetting(_loginKey)
      ..removeSetting(_gistKey);
    state = null;
  }

  /// Saves the settings to the gist, creating it the first time.
  Future<Gist> save() => _signedIn((client, token) async {
    final content = ref
        .read(settingsTransferProvider.notifier)
        .export()
        .encode();
    final db = ref.read(appDatabaseProvider);
    // The gist this computer saved to, else the one another computer did.
    var gist = switch (db.setting(_gistKey)) {
      final id? => await client.updateGist(token, id, fileName, content),
      null => null,
    };
    if (gist == null) {
      if (await client.findGist(token, fileName) case final found?) {
        gist = await client.updateGist(token, found.id, fileName, content);
      }
    }
    gist ??= await client.createGist(
      token,
      fileName,
      content,
      description: '$appName settings',
    );
    if (ref.mounted) db.setSetting(_gistKey, gist.id);
    return gist;
  });

  /// The settings file in the gist, or null when there is none yet.
  ///
  /// Throws a [SettingsFileRefused] for a gist that holds no settings
  /// this app reads.
  Future<SettingsFile?> fetch() => _signedIn((client, token) async {
    var text = switch (ref.read(appDatabaseProvider).setting(_gistKey)) {
      final id? => await client.readGist(token, id, fileName),
      null => null,
    };
    if (text == null) {
      if (await client.findGist(token, fileName) case final found?) {
        text = await client.readGist(token, found.id, fileName);
      }
    }
    return text == null ? null : SettingsFile.decode(text, app: appName);
  });

  /// Runs [work] with the token. A token GitHub refuses, or one gone from
  /// the keyring, signs the app out: the user signs in again.
  Future<T> _signedIn<T>(
    Future<T> Function(GitHubClient client, String token) work,
  ) async {
    final token = await ref.read(secretStoreProvider).read(_tokenKey);
    if (!ref.mounted) throw const GitHubUnauthorized();
    try {
      if (token == null) throw const GitHubUnauthorized();
      return await work(ref.read(gitHubClientProvider), token);
    } on GitHubUnauthorized catch (e, stack) {
      Log.warning('github refused the token', error: e, stack: stack);
      if (ref.mounted) _forget();
      rethrow;
    } on Exception catch (e, stack) {
      Log.warning('gist backup failed', error: e, stack: stack);
      rethrow;
    }
  }
}
