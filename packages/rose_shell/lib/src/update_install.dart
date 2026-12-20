import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pinenacl/ed25519.dart';
import 'package:rose_log/rose_log.dart';

import 'app_spec.dart';
import 'updates.dart';

/// What makes a downloaded release unfit to install.
enum UpdateRejection() {
  /// The checksum is not signed by the app's key, or not for this file.
  signature,

  /// The file is not the one the checksum was made of.
  checksum,
}

/// A download that is not the release's file
/// (docs/architecture/006-app-family.md#updates).
final class const UpdateRejected(final UpdateRejection reason)
    implements Exception {
  @override
  String toString() => 'UpdateRejected: ${reason.name}';
}

/// The DER prefix of an Ed25519 public key in a SubjectPublicKeyInfo, as
/// `openssl pkey -pubout` writes it; the raw key follows.
const _ed25519KeyInfo = [
  0x30, 0x2a, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x70, 0x03, 0x21, 0x00, //
];

/// The SHA-256 checksum of [fileName] that [sums] gives, once [signature]
/// proves that [signingKey] ([ReleaseFeed.signingKey]) signed [sums].
///
/// Throws [UpdateRejected] when it does not, or when [sums] is not
/// `sha256sum`'s line for [fileName].
Digest signedChecksum({
  required List<int> sums,
  required List<int> signature,
  required String signingKey,
  required String fileName,
}) {
  final info = base64.decode(signingKey);
  if (info.length != _ed25519KeyInfo.length + 32 ||
      !_ed25519KeyInfo.indexed.every((e) => info[e.$1] == e.$2)) {
    throw ArgumentError.value(signingKey, 'signingKey', 'not an Ed25519 key');
  }
  final key = VerifyKey(info.sublist(_ed25519KeyInfo.length));
  try {
    // pinenacl throws, rather than answer false, for a forged message and
    // for a signature of the wrong length.
    key.verify(
      signature: Signature(Uint8List.fromList(signature)),
      message: Uint8List.fromList(sums),
    );
  } on Exception {
    throw const UpdateRejected(.signature);
  }
  final String text;
  try {
    text = utf8.decode(sums);
  } on FormatException {
    throw const UpdateRejected(.signature);
  }
  // `sha256sum` and `shasum` write `<hex>  <name>`, a binary file's name
  // marked with `*`; the Windows build writes no line end.
  final line = RegExp(r'^([0-9a-f]{64}) [ *](.+?)\r?\n?$').firstMatch(text);
  if (line == null || line[2] != fileName) {
    throw const UpdateRejected(.signature);
  }
  final hex = line[1]!;
  return Digest([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}

/// Reports a download's progress: bytes received, and the size when the
/// server tells it.
typedef DownloadProgress = void Function(int received, int? total);

/// Downloads [asset]'s file to [to], after its checksum's signature is
/// checked with [signingKey], and checks the file against the checksum.
/// [to] is left only when it holds the release's file.
///
/// Throws [UpdateRejected], or what the network and the file system throw.
Future<void> downloadSigned(
  SignedAsset asset, {
  required String signingKey,
  required File to,
  required String userAgent,
  DownloadProgress? onProgress,
}) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..userAgent = userAgent;
  try {
    final expected = signedChecksum(
      sums: await _read(client, asset.sums.download, limit: 4096),
      signature: await _read(client, asset.signature.download, limit: 1024),
      signingKey: signingKey,
      fileName: asset.package.name,
    );
    final response = await _get(client, asset.package.download);
    final total = response.contentLength < 0 ? null : response.contentLength;
    final sink = to.openWrite();
    var received = 0;
    try {
      // A stalled transfer fails instead of waiting for ever.
      await for (final chunk in response.timeout(const Duration(minutes: 1))) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
    } finally {
      await sink.close();
    }
    if (await sha256.bind(to.openRead()).first != expected) {
      throw const UpdateRejected(.checksum);
    }
  } on Object {
    if (await to.exists()) await to.delete();
    rethrow;
  } finally {
    client.close(force: true);
  }
}

Future<HttpClientResponse> _get(HttpClient client, Uri uri) async {
  final response = await (await client.getUrl(uri))
      .close()
      .timeout(const Duration(seconds: 30));
  if (response.statusCode != HttpStatus.ok) {
    unawaited(response.drain<void>().catchError((_) {}));
    throw HttpException('status ${response.statusCode}', uri: uri);
  }
  return response;
}

/// A small file, refused when it is longer than [limit] bytes.
Future<List<int>> _read(
  HttpClient client,
  Uri uri, {
  required int limit,
}) async {
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in (await _get(
    client,
    uri,
  )).timeout(const Duration(seconds: 30))) {
    bytes.add(chunk);
    if (bytes.length > limit) {
      throw HttpException('longer than $limit bytes', uri: uri);
    }
  }
  return bytes.takeBytes();
}

/// Puts [update] in place of [target] with [target]'s permissions. The
/// rename is atomic: a program that runs from [target] keeps the old file
/// open and runs on.
Future<void> replaceFile(File update, File target) async {
  final mode = (await target.stat()).mode & 0x1ff;
  final chmod = await Process.run('chmod', [
    mode.toRadixString(8),
    update.path,
  ]);
  if (chmod.exitCode != 0) {
    throw FileSystemException('cannot set the permissions', update.path);
  }
  await update.rename(target.path);
}

/// Puts the folder [update] in place of [target], such as a macOS app
/// bundle: [target] is moved aside, [update] renamed in its place, and
/// [target] deleted. A program that runs from [target] runs on.
Future<void> replaceDirectory(Directory update, Directory target) async {
  final old = Directory(
    p.join(target.parent.path, '.${p.basename(target.path)}.old'),
  );
  if (await old.exists()) await old.delete(recursive: true);
  await target.rename(old.path);
  try {
    await update.rename(target.path);
  } on FileSystemException {
    await old.rename(target.path);
    rethrow;
  }
  await old.delete(recursive: true);
}

/// The folder the user's downloads go to: `XDG_DOWNLOAD_DIR` of
/// `user-dirs.dirs`, else `~/Downloads`, else the home folder.
Future<Directory> userDownloads(Map<String, String> environment) async {
  final home =
      environment['HOME'] ?? (throw const FileSystemException('no HOME'));
  // A Flatpak's XDG_CONFIG_HOME is the app's own; Flatpak passes the
  // user's as HOST_XDG_CONFIG_HOME when it is set.
  final config = environment['HOST_XDG_CONFIG_HOME'] ?? p.join(home, '.config');
  final dirs = File(p.join(config, 'user-dirs.dirs'));
  if (await dirs.exists()) {
    final line = RegExp(
      r'^XDG_DOWNLOAD_DIR="(.+)"\s*$',
      multiLine: true,
    ).firstMatch(await dirs.readAsString());
    // The file names a folder by $HOME/… or by an absolute path.
    final named = line?[1]?.replaceFirst(RegExp(r'^\$HOME'), home);
    if (named != null && p.isAbsolute(named)) {
      final folder = Directory(named);
      if (await folder.exists()) return folder;
    }
  }
  final downloads = Directory(p.join(home, 'Downloads'));
  return await downloads.exists() ? downloads : Directory(home);
}

/// [word] as one word of a POSIX shell's command line.
String shellQuote(String word) => RegExp(r'^[\w@%+=:,./-]+$').hasMatch(word)
    ? word
    : "'${word.replaceAll("'", r"'\''")}'";

/// The command that installs the Flatpak bundle at [path] over the running
/// app, in the installation it runs from: `--user` for one under the home
/// folder, which `flatpak install` would otherwise leave beside a second,
/// system-wide copy.
String flatpakInstallCommand(String path, {required bool user}) =>
    ['flatpak', 'install', if (user) '--user', shellQuote(path)].join(' ');

/// Installs a release in place of the running app and starts it, or
/// downloads it for the user to install.
abstract interface class UpdateInstaller() {
  /// Downloads [asset], checks it with [signingKey] and puts it in place
  /// of the running app; for an installation that
  /// [InstallKind.downloadsForUser], returns the command that installs the
  /// download instead, and null otherwise.
  Future<String?> install(
    SignedAsset asset, {
    required String signingKey,
    required DownloadProgress onProgress,
  });

  /// Closes the app, as the user would, and starts the installed release.
  Future<void> restart();
}

/// [UpdateInstaller] for an app installed as [kind].
final class SystemUpdateInstaller({
  required final InstallKind kind,

  /// The user agent of the downloads, and the name of their folder.
  required final String appName,
  required final Map<String, String> environment,

  /// Where a download that is not written beside the app goes.
  required final String temporary,

  /// The running program's resolved path.
  required final String executable,

  /// What Flatpak tells the app in its sandbox of the installation.
  final String flatpakInfo = '/.flatpak-info',
}) implements UpdateInstaller {
  /// The installer [install] downloaded, which [restart] runs.
  File? _installer;

  @override
  Future<String?> install(
    SignedAsset asset, {
    required String signingKey,
    required DownloadProgress onProgress,
  }) async {
    switch (kind) {
      case .appImage:
        final target = _appImage;
        // Beside the target: a rename within one file system is atomic.
        final update = File(
          p.join(target.parent.path, '.${p.basename(target.path)}.update'),
        );
        await downloadSigned(
          asset,
          signingKey: signingKey,
          to: update,
          userAgent: appName,
          onProgress: onProgress,
        );
        await replaceFile(update, target);
      case .windowsInstaller:
        // It cannot replace the files of a running app: restart runs it.
        _installer = await _download(asset, signingKey, onProgress);
      case .macDiskImage:
        final image = await _download(asset, signingKey, onProgress);
        await _installFromDiskImage(image);
      case .flatpak:
        return _downloadBundle(asset, signingKey, onProgress);
      case .deb || .nix || .archive || .development:
        throw UnsupportedError('${kind.name} does not install itself');
    }
    return null;
  }

  /// Downloads the Flatpak bundle into the user's downloads folder, where
  /// the host's `flatpak` reads it (the sandbox's `/tmp` is its own), and
  /// returns the command that installs it.
  Future<String> _downloadBundle(
    SignedAsset asset,
    String signingKey,
    DownloadProgress onProgress,
  ) async {
    final folder = await userDownloads(environment);
    final bundle = File(p.join(folder.path, asset.package.name));
    // A file of the release's name is only ever a whole, checked one.
    final part = File('${bundle.path}.part');
    await downloadSigned(
      asset,
      signingKey: signingKey,
      to: part,
      userAgent: appName,
      onProgress: onProgress,
    );
    await part.rename(bundle.path);
    return flatpakInstallCommand(bundle.path, user: await _userInstallation());
  }

  /// Whether the Flatpak runs from the user's installation: its files are
  /// under the home folder (`app-path` in `[Instance]`).
  Future<bool> _userInstallation() async {
    final home = environment['HOME'];
    if (home == null) return false;
    try {
      final path = RegExp(
        r'^app-path=(.+)$',
        multiLine: true,
      ).firstMatch(await File(flatpakInfo).readAsString())?[1];
      return path != null && p.isWithin(home, path);
    } on FileSystemException {
      return false;
    }
  }

  /// The app bundle the app runs from: `<bundle>/Contents/MacOS/<name>`.
  Directory get _bundle =>
      Directory(p.dirname(p.dirname(p.dirname(executable))));

  /// Copies the app in [image] beside the running bundle, then puts it in
  /// the bundle's place.
  Future<void> _installFromDiskImage(File image) async {
    final bundle = _bundle;
    final mount = p.join(image.parent.path, 'image');
    await _run('hdiutil', [
      'attach',
      '-quiet',
      '-nobrowse',
      '-readonly',
      '-noautoopen',
      '-mountpoint',
      mount,
      image.path,
    ]);
    final update = Directory(
      p.join(bundle.parent.path, '.${p.basename(bundle.path)}.update'),
    );
    try {
      // The image holds the app and a link to Applications.
      final apps = [
        await for (final e in Directory(mount).list())
          if (e is Directory && e.path.endsWith('.app')) e,
      ];
      if (apps.length != 1) {
        throw ProcessException('hdiutil', [image.path], 'not one app');
      }
      if (await update.exists()) await update.delete(recursive: true);
      // ditto keeps the bundle's links, attributes and signature; it fails
      // where the user may not write, as cp would.
      final copy = await Process.run('ditto', [apps.single.path, update.path]);
      if (copy.exitCode != 0) {
        throw FileSystemException('cannot copy the app', update.path);
      }
    } finally {
      await _run('hdiutil', ['detach', '-quiet', '-force', mount]);
    }
    await replaceDirectory(update, bundle);
  }

  static Future<void> _run(String program, List<String> arguments) async {
    final result = await Process.run(program, arguments);
    if (result.exitCode != 0) {
      throw ProcessException(
        program,
        arguments,
        '${result.stderr}',
        result.exitCode,
      );
    }
  }

  /// Downloads [asset] into a folder of its own under [temporary], emptied
  /// of what an earlier update left.
  Future<File> _download(
    SignedAsset asset,
    String signingKey,
    DownloadProgress onProgress,
  ) async {
    final folder = Directory(p.join(temporary, '$appName update'));
    if (await folder.exists()) await folder.delete(recursive: true);
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, asset.package.name));
    await downloadSigned(
      asset,
      signingKey: signingKey,
      to: file,
      userAgent: appName,
      onProgress: onProgress,
    );
    return file;
  }

  @override
  Future<void> restart() async {
    switch (kind) {
      case .appImage:
        await _startAfterExit([_appImage.path]);
      case .macDiskImage:
        await _startAfterExit(['/usr/bin/open', _bundle.path]);
      case .windowsInstaller:
        // The app's installer takes /WAITPID: it waits for this process to
        // exit, then installs and starts the app (rosebase.iss). Its
        // progress shows; a failure asks the user.
        await Process.start(
          (_installer ?? (throw StateError('no installer downloaded'))).path,
          ['/SILENT', '/NORESTART', '/WAITPID=$pid'],
          mode: .detached,
        );
      case .deb || .flatpak || .nix || .archive || .development:
        throw UnsupportedError('${kind.name} does not install itself');
    }
    // Asks as the window's close button does, so that the app saves its
    // session first.
    await ServicesBinding.instance.exitApplication(.cancelable);
  }

  /// The AppImage file the app runs from, as its runtime tells.
  File get _appImage => File(environment['APPIMAGE']!);

  /// Runs [command] once this process has exited: the next instance reads
  /// the session this one saves on exit.
  static Future<void> _startAfterExit(List<String> command) =>
      Process.start('/bin/sh', [
        '-c',
        r'while kill -0 "$0" 2>/dev/null; do sleep 0.2; done; exec "$@"',
        '$pid',
        ...command,
      ], mode: .detached);
}

/// How the app installs a release; tests replace it.
final updateInstallerProvider = Provider<UpdateInstaller>(
  (ref) => SystemUpdateInstaller(
    kind: ref.watch(installKindProvider),
    appName: ref.watch(appSpecProvider.select((s) => s.name)),
    environment: Platform.environment,
    temporary: Directory.systemTemp.path,
    executable: Platform.resolvedExecutable,
  ),
);

/// Where the installation of a release is.
sealed class const UpdateInstallState();

final class const InstallIdle() extends UpdateInstallState;

/// [received] bytes of [total], when the server tells the size.
final class const InstallDownloading(final int received, final int? total)
    extends UpdateInstallState;

/// The release is in place; the app is closing to start it.
final class const InstallRestarting() extends UpdateInstallState;

/// The release is downloaded and checked; the user installs it with
/// [command] ([InstallKind.downloadsForUser]).
final class const InstallDownloaded(final String command)
    extends UpdateInstallState;

final class const InstallFailed(final InstallFailure failure)
    extends UpdateInstallState;

/// Why a release was not installed, which decides what the user is told.
enum InstallFailure() {
  /// The files could not be downloaded.
  network,

  /// The download is not the release's file ([UpdateRejected]).
  rejected,

  /// The app cannot write where it is installed.
  unwritable,

  /// Installing the download failed otherwise.
  install,

  /// The release is installed, but the app could not start it.
  restart,
}

/// The installation of a release by the app itself
/// ([InstallKind.installsItself]), or its download for the user to install
/// ([InstallKind.downloadsForUser]).
final updateInstallProvider =
    NotifierProvider<UpdateInstallNotifier, UpdateInstallState>(
      UpdateInstallNotifier.new,
    );

class UpdateInstallNotifier() extends Notifier<UpdateInstallState> {
  @override
  UpdateInstallState build() => const InstallIdle();

  /// Downloads [asset], installs it and restarts the app, or leaves the
  /// command that installs it; does nothing while an installation runs.
  Future<void> install(SignedAsset asset) async {
    if (state case InstallDownloading() || InstallRestarting()) return;
    final signingKey = ref.read(appSpecProvider).releases?.signingKey;
    if (signingKey == null) {
      throw StateError('the app has no release feed');
    }
    final installer = ref.read(updateInstallerProvider);
    state = const InstallDownloading(0, null);
    final String? command;
    try {
      command = await installer.install(
        asset,
        signingKey: signingKey,
        onProgress: (received, total) {
          if (ref.mounted && _shows(received, total)) {
            state = InstallDownloading(received, total);
          }
        },
      );
    } on UpdateRejected catch (e, stack) {
      Log.warning(
        'update rejected',
        error: e,
        stack: stack,
        fields: {'reason': LogValue.name(e.reason)},
      );
      if (ref.mounted) state = const InstallFailed(.rejected);
      return;
    } on FileSystemException catch (e, stack) {
      Log.warning('update not written', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.unwritable);
      return;
    } on ProcessException catch (e, stack) {
      // An IOException too, but none of the network's.
      Log.warning('update not installed', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.install);
      return;
    } on IOException catch (e, stack) {
      Log.warning('update download failed', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.network);
      return;
    } on TimeoutException catch (e, stack) {
      Log.warning('update download failed', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.network);
      return;
    } on Exception catch (e, stack) {
      Log.warning('update not installed', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.install);
      return;
    }
    if (command != null) {
      Log.info('update downloaded');
      if (ref.mounted) state = InstallDownloaded(command);
      return;
    }
    Log.info('update installed');
    if (!ref.mounted) return;
    state = const InstallRestarting();
    try {
      await installer.restart();
    } on Exception catch (e, stack) {
      Log.warning('restart after update failed', error: e, stack: stack);
      if (ref.mounted) state = const InstallFailed(.restart);
    }
  }

  /// Whether the progress moved by a percent, or by a megabyte when the
  /// size is unknown: a state for every chunk would rebuild for nothing.
  bool _shows(int received, int? total) => switch (state) {
    InstallDownloading(received: final before) => switch (total) {
      null || 0 => received ~/ (1 << 20) != before ~/ (1 << 20),
      _ => received * 100 ~/ total != before * 100 ~/ total,
    },
    _ => true,
  };
}
