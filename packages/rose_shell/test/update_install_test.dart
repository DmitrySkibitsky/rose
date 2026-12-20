import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinenacl/ed25519.dart';
import 'package:rose_shell/rose_shell.dart';

const _name = 'rosebase-0.6.0-linux-x64.AppImage';

/// The AppImage and the macOS bundle are replaced on Linux and macOS only:
/// Windows has no `chmod` and renames nothing over an open file. A Flatpak's
/// paths are POSIX ones.
const _posix = '!windows';

/// A key pair as the release job's, made from a fixed seed.
final _signer = SigningKey(seed: Uint8List.fromList(List.filled(32, 7)));

/// [_signer]'s public key as `tool/release-signing.pub.pem` holds one.
final _publicKey = base64.encode([
  ...[0x30, 0x2a, 0x30, 0x05, 0x06, 0x03, 0x2b, 0x65, 0x70, 0x03, 0x21, 0x00],
  ..._signer.verifyKey,
]);

List<int> _sumsOf(List<int> package, {String name = _name}) =>
    utf8.encode('${sha256.convert(package)}  $name\n');

List<int> _sign(List<int> sums) =>
    _signer.sign(Uint8List.fromList(sums)).signature.asTypedList;

ReleaseAsset _asset(String name, Uri base) =>
    ReleaseAsset(name, base.resolve(name));

SignedAsset _signedAsset(Uri base) => SignedAsset(
  package: _asset(_name, base),
  sums: _asset('$_name.sha256', base),
  signature: _asset('$_name.sha256.sig', base),
);

/// Serves [files] by name on the loopback.
Future<Uri> _serve(Map<String, List<int>> files) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) {
    final body = files[request.uri.pathSegments.last];
    request.response.statusCode = body == null ? 404 : 200;
    if (body != null) {
      request.response
        ..contentLength = body.length
        ..add(body);
    }
    unawaited(request.response.close());
  });
  return Uri.parse('http://127.0.0.1:${server.port}/dl/');
}

class _FakeInstaller() implements UpdateInstaller {
  final installs = <SignedAsset>[];
  var restarts = 0;
  Completer<String?> installing = Completer();
  Exception? restartError;

  @override
  Future<String?> install(
    SignedAsset asset, {
    required String signingKey,
    required DownloadProgress onProgress,
  }) {
    expect(signingKey, _publicKey);
    installs.add(asset);
    return installing.future;
  }

  @override
  Future<void> restart() async {
    restarts++;
    if (restartError case final e?) throw e;
  }
}

void main() {
  group('signedChecksum', () {
    final package = utf8.encode('the new version');
    final sums = _sumsOf(package);

    Digest check(List<int> sums, List<int> signature, {String name = _name}) =>
        signedChecksum(
          sums: sums,
          signature: signature,
          signingKey: _publicKey,
          fileName: name,
        );

    Matcher rejected(UpdateRejection reason) => throwsA(
      isA<UpdateRejected>().having((e) => e.reason, 'reason', reason),
    );

    test('gives the checksum that the key signed', () {
      expect(check(sums, _sign(sums)), sha256.convert(package));
    });

    test('reads sha256sum, shasum and the Windows line alike', () {
      for (final line in [
        '${sha256.convert(package)} *$_name\n',
        '${sha256.convert(package)}  $_name',
        '${sha256.convert(package)}  $_name\r\n',
      ]) {
        final sums = utf8.encode(line);
        expect(check(sums, _sign(sums)), sha256.convert(package), reason: line);
      }
    });

    test('refuses a checksum the key did not sign', () {
      final other = _sumsOf(utf8.encode('another file'));
      expect(() => check(other, _sign(sums)), rejected(.signature));
      final forged = [..._sign(sums)]..[0] ^= 1;
      expect(() => check(sums, forged), rejected(.signature));
      expect(() => check(sums, _sign(sums).sublist(1)), rejected(.signature));
      expect(() => check(sums, const []), rejected(.signature));
    });

    test('refuses a signed checksum of another file', () {
      final sums = _sumsOf(package, name: 'rosebase-0.4.0-linux-x64.AppImage');
      expect(() => check(sums, _sign(sums)), rejected(.signature));
      final odd = utf8.encode('not a checksum\n');
      expect(() => check(odd, _sign(odd)), rejected(.signature));
    });

    test('a key that is not Ed25519 is a bug', () {
      expect(
        () => signedChecksum(
          sums: sums,
          signature: _sign(sums),
          signingKey: base64.encode(List.filled(44, 1)),
          fileName: _name,
        ),
        throwsArgumentError,
      );
    });
  });

  group('downloadSigned', () {
    late Directory dir;
    late File to;
    final package = List.generate(300000, (i) => i % 251);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('rose_update_');
      to = File('${dir.path}/download');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<void> download(
      Map<String, List<int>> files, {
      DownloadProgress? onProgress,
    }) async => downloadSigned(
      _signedAsset(await _serve(files)),
      signingKey: _publicKey,
      to: to,
      userAgent: 'Test',
      onProgress: onProgress,
    );

    Map<String, List<int>> release(List<int> served) {
      final sums = _sumsOf(package);
      return {
        _name: served,
        '$_name.sha256': sums,
        '$_name.sha256.sig': _sign(sums),
      };
    }

    test('writes the file the signed checksum is of', () async {
      final progress = <(int, int?)>[];
      await download(
        release(package),
        onProgress: (received, total) => progress.add((received, total)),
      );
      expect(to.readAsBytesSync(), package);
      expect(progress.last, (package.length, package.length));
    });

    test('leaves no file that differs from the checksum', () async {
      final tampered = [...package]..[1000] ^= 1;
      await expectLater(
        download(release(tampered)),
        throwsA(
          isA<UpdateRejected>().having(
            (e) => e.reason,
            'reason',
            UpdateRejection.checksum,
          ),
        ),
      );
      expect(to.existsSync(), isFalse);
    });

    test('downloads nothing the key did not sign', () async {
      final files = release(package);
      files['$_name.sha256.sig'] = List.filled(64, 0);
      await expectLater(download(files), throwsA(isA<UpdateRejected>()));
      expect(to.existsSync(), isFalse);
    });

    test('fails on a missing file and an overlong checksum', () async {
      await expectLater(
        download(release(package)..remove(_name)),
        throwsA(isA<HttpException>()),
      );
      expect(to.existsSync(), isFalse);
      await expectLater(
        download(release(package)..['$_name.sha256'] = List.filled(5000, 48)),
        throwsA(isA<HttpException>()),
      );
    });
  });

  test('an AppImage is replaced where its runtime says it is', () async {
    final dir = Directory.systemTemp.createTempSync('rose_update_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final appImage = File('${dir.path}/My Rosebase.AppImage')
      ..writeAsStringSync('old');
    expect((await Process.run('chmod', ['755', appImage.path])).exitCode, 0);
    final package = utf8.encode('new');
    final sums = _sumsOf(package);
    final base = await _serve({
      _name: package,
      '$_name.sha256': sums,
      '$_name.sha256.sig': _sign(sums),
    });

    await SystemUpdateInstaller(
      kind: .appImage,
      appName: 'Test',
      environment: {'APPIMAGE': appImage.path},
      temporary: '/nonexistent',
      executable: '/nonexistent',
    ).install(
      _signedAsset(base),
      signingKey: _publicKey,
      onProgress: (_, _) {},
    );

    expect(appImage.readAsStringSync(), 'new');
    expect(appImage.statSync().mode & 0x1ff, 0x1ed); // 0755
    expect(dir.listSync(), hasLength(1));
  }, testOn: _posix);

  group('a Flatpak bundle', () {
    const name = 'rosebase-0.6.0-linux-x64.flatpak';
    late Directory home;
    late Uri base;
    final package = utf8.encode('bundle');

    setUp(() async {
      home = Directory.systemTemp.createTempSync('rose_update_');
      addTearDown(() => home.deleteSync(recursive: true));
      final sums = _sumsOf(package, name: name);
      base = await _serve({
        name: package,
        '$name.sha256': sums,
        '$name.sha256.sig': _sign(sums),
      });
    });

    Future<String?> download({String appPath = '/var/lib/flatpak/app/x'}) {
      final info = File('${home.path}/.flatpak-info')
        ..writeAsStringSync(
          '[Application]\nname=dev.rosebase.rosebase\n\n'
          '[Instance]\napp-path=$appPath\n',
        );
      return SystemUpdateInstaller(
        kind: .flatpak,
        appName: 'Test',
        environment: {'HOME': home.path},
        temporary: '/nonexistent',
        executable: '/app/bin/rosebase',
        flatpakInfo: info.path,
      ).install(
        SignedAsset(
          package: _asset(name, base),
          sums: _asset('$name.sha256', base),
          signature: _asset('$name.sha256.sig', base),
        ),
        signingKey: _publicKey,
        onProgress: (_, _) {},
      );
    }

    test('goes into the downloads folder that user-dirs.dirs names, with '
        'the command that installs it', () async {
      Directory('${home.path}/Загрузки').createSync();
      File('${home.path}/.config/user-dirs.dirs')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          '# written by xdg-user-dirs-update\n'
          'XDG_DESKTOP_DIR="\$HOME/Desktop"\n'
          'XDG_DOWNLOAD_DIR="\$HOME/Загрузки"\n',
        );

      final command = await download();

      final bundle = File('${home.path}/Загрузки/$name');
      expect(bundle.readAsBytesSync(), package);
      expect(File('${bundle.path}.part').existsSync(), isFalse);
      expect(command, "flatpak install '${bundle.path}'");
    }, testOn: _posix);

    test('goes into ~/Downloads, or the home folder, without user-dirs.dirs, '
        'and installs for the user what the user installed', () async {
      expect(
        await download(appPath: '${home.path}/.local/share/flatpak/app/x'),
        'flatpak install --user ${shellQuote('${home.path}/$name')}',
      );
      Directory('${home.path}/Downloads').createSync();
      await download();
      expect(File('${home.path}/Downloads/$name').readAsBytesSync(), package);
    }, testOn: _posix);
  });

  test('shellQuote quotes what a shell would split or expand', () {
    expect(
      shellQuote('/home/me/Downloads/r-0.6.0.flatpak'),
      isNot(contains("'")),
    );
    expect(shellQuote('/home/me/My files'), "'/home/me/My files'");
    expect(shellQuote(r"/home/me/it's $HOME"), r"'/home/me/it'\''s $HOME'");
  });

  test('a Windows installer is downloaded into a folder of its own', () async {
    final temporary = Directory.systemTemp.createTempSync('rose_update_');
    addTearDown(() => temporary.deleteSync(recursive: true));
    final left = File('${temporary.path}/Test update/rosebase-0.5.0.exe')
      ..createSync(recursive: true);
    const name = 'rosebase-0.6.0-windows-x64.exe';
    final package = utf8.encode('installer');
    final sums = _sumsOf(package, name: name);
    final base = await _serve({
      name: package,
      '$name.sha256': sums,
      '$name.sha256.sig': _sign(sums),
    });

    await SystemUpdateInstaller(
      kind: .windowsInstaller,
      appName: 'Test',
      environment: const {},
      temporary: temporary.path,
      executable: '/nonexistent',
    ).install(
      SignedAsset(
        package: _asset(name, base),
        sums: _asset('$name.sha256', base),
        signature: _asset('$name.sha256.sig', base),
      ),
      signingKey: _publicKey,
      onProgress: (_, _) {},
    );

    expect(left.existsSync(), isFalse);
    expect(
      File('${temporary.path}/Test update/$name').readAsBytesSync(),
      package,
    );
  });

  test(
    'replaceDirectory swaps a bundle, or leaves it when it cannot',
    () async {
      final dir = Directory.systemTemp.createTempSync('rose_update_');
      addTearDown(() => dir.deleteSync(recursive: true));
      Directory bundle(String name, String version) =>
          Directory('${dir.path}/$name')..createSync();
      final target = bundle('Rosebase.app', 'old');
      File('${target.path}/version').writeAsStringSync('old');
      final update = bundle('.Rosebase.app.update', 'new');
      File('${update.path}/version').writeAsStringSync('new');

      await replaceDirectory(update, target);
      expect(File('${target.path}/version').readAsStringSync(), 'new');
      expect(dir.listSync().map((e) => e.path.split('/').last), [
        'Rosebase.app',
      ]);

      await expectLater(
        replaceDirectory(Directory('${dir.path}/missing'), target),
        throwsA(isA<FileSystemException>()),
      );
      expect(File('${target.path}/version').readAsStringSync(), 'new');
    },
    testOn: _posix,
  );

  test('replaceFile keeps the permissions and the open file', () async {
    final dir = Directory.systemTemp.createTempSync('rose_update_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final target = File('${dir.path}/Rosebase.AppImage')
      ..writeAsStringSync('old');
    expect((await Process.run('chmod', ['750', target.path])).exitCode, 0);
    final running = target.openSync();
    addTearDown(running.closeSync);
    final update = File('${dir.path}/.update')..writeAsStringSync('new');

    await replaceFile(update, target);

    expect(target.readAsStringSync(), 'new');
    expect(target.statSync().mode & 0x1ff, 0x1e8); // 0750
    expect(update.existsSync(), isFalse);
    expect(utf8.decode(running.readSync(3)), 'old');
  }, testOn: _posix);

  test('signedAssetFor needs the checksum and its signature', () {
    final base = Uri.parse('https://dl.example/');
    PublishedRelease release(List<String> names) => PublishedRelease(
      version: const ReleaseVersion(0, 6, 0),
      notes: '',
      page: base,
      assets: [for (final n in names) _asset(n, base)],
    );
    final signed = release([
      '$_name.sha256.sig',
      _name,
      '$_name.sha256',
      'rosebase-0.6.0-linux-x64.deb',
    ]).signedAssetFor(.appImage)!;
    expect(signed.package.name, _name);
    expect(signed.sums.name, '$_name.sha256');
    expect(signed.signature.name, '$_name.sha256.sig');
    expect(release([_name, '$_name.sha256']).signedAssetFor(.appImage), isNull);
    expect(release([_name]).signedAssetFor(.deb), isNull);
    expect(release([_name]).signedAssetFor(.nix), isNull);
  });

  group('updateInstallProvider', () {
    late _FakeInstaller installer;
    late ProviderContainer c;
    final asset = _signedAsset(Uri.parse('https://dl.example/'));

    setUp(() {
      installer = _FakeInstaller();
      c = ProviderContainer(
        overrides: [
          appSpecProvider.overrideWithValue(
            AppSpec(
              name: 'Test',
              commands: CommonCommand.values,
              releases: ReleaseFeed(
                repository: 'owner/rose',
                tagPrefix: 'rosebase-v',
                signingKey: _publicKey,
              ),
            ),
          ),
          updateInstallerProvider.overrideWithValue(installer),
        ],
      );
      addTearDown(c.dispose);
      c.listen(updateInstallProvider, (_, _) {});
    });

    UpdateInstallState state() => c.read(updateInstallProvider);

    test('installs once and restarts', () async {
      final install = c.read(updateInstallProvider.notifier).install(asset);
      expect(state(), isA<InstallDownloading>());
      await c.read(updateInstallProvider.notifier).install(asset);
      installer.installing.complete();
      await install;
      expect(installer.installs, [asset]);
      expect(installer.restarts, 1);
      expect(state(), isA<InstallRestarting>());
    });

    test('leaves the command of a download the user installs, and does not '
        'restart', () async {
      installer.installing.complete('flatpak install /home/me/r.flatpak');
      await c.read(updateInstallProvider.notifier).install(asset);
      expect(
        state(),
        isA<InstallDownloaded>().having(
          (s) => s.command,
          'command',
          'flatpak install /home/me/r.flatpak',
        ),
      );
      expect(installer.restarts, 0);
    });

    test('tells why a release was not installed', () async {
      for (final (error, failure) in [
        (const UpdateRejected(.checksum), InstallFailure.rejected),
        (
          const FileSystemException('denied', '/opt'),
          InstallFailure.unwritable,
        ),
        (const SocketException('offline'), InstallFailure.network),
        (TimeoutException('stalled'), InstallFailure.network),
        (const ProcessException('hdiutil', []), InstallFailure.install),
      ]) {
        installer.installing = Completer()..completeError(error);
        await c.read(updateInstallProvider.notifier).install(asset);
        expect(
          state(),
          isA<InstallFailed>().having((s) => s.failure, 'failure', failure),
        );
      }
      expect(installer.restarts, 0);
      expect(installer.installs, hasLength(5));
    });

    test('says when the release is in place but did not start', () async {
      installer
        ..installing.complete()
        ..restartError = const ProcessException('sh', []);
      await c.read(updateInstallProvider.notifier).install(asset);
      expect(
        state(),
        isA<InstallFailed>().having(
          (s) => s.failure,
          'failure',
          InstallFailure.restart,
        ),
      );
    });
  });
}
