import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:sqlite3/sqlite3.dart';

const _feed = ReleaseFeed(
  repository: 'owner/rose',
  tagPrefix: 'rosebase-v',
  signingKey: 'MCowBQYDK2VwAyEAJDT+b6aX7V66LOYj1T79t6EPCNbKpLTBkrU4YRoivOU=',
);

ReleaseVersion _v(String text) => ReleaseVersion.tryParse(text)!;

PublishedRelease _release(String version, {String notes = ''}) =>
    PublishedRelease(
      version: _v(version),
      notes: notes,
      page: Uri.parse('https://example.com/$version'),
      assets: const [],
    );

/// A release as GitHub lists it.
Map<String, Object?> _json(
  String tag, {
  bool draft = false,
  String? body = '',
  List<String> assets = const [],
}) => {
  'tag_name': tag,
  'html_url': 'https://github.com/owner/rose/releases/tag/$tag',
  'draft': draft,
  'prerelease': tag.contains('-'),
  'body': body,
  'assets': [
    for (final name in assets)
      {'name': name, 'browser_download_url': 'https://dl.example/$name'},
  ],
};

void main() {
  group('ReleaseVersion', () {
    test('reads the numbers and the stage of a release', () {
      expect(_v('1.2.3'), const ReleaseVersion(1, 2, 3));
      expect(
        _v('0.6.0-beta.12'),
        const ReleaseVersion(0, 6, 0, channel: .beta, stage: 12),
      );
      expect('${_v('0.6.0-alpha.2')}', '0.6.0-alpha.2');
      expect('${_v('2.0.0')}', '2.0.0');
    });

    test('anything a release is not numbered as is no version', () {
      for (final text in [
        AppVersion.unknown.version,
        '1.0',
        '1.0.0-rc.1',
        '1.0.0-alpha',
        'v1.0.0',
        '1.0.0+3',
      ]) {
        expect(ReleaseVersion.tryParse(text), isNull, reason: text);
      }
    });

    test('orders numbers, then alpha before beta before stable', () {
      final sorted = [
        '1.0.0',
        '0.10.0',
        '1.0.0-alpha.10',
        '0.9.1',
        '1.0.0-beta.1',
        '1.0.0-alpha.2',
      ].map(_v).toList()..sort();
      expect(sorted.map((v) => '$v'), [
        '0.9.1',
        '0.10.0',
        '1.0.0-alpha.2',
        '1.0.0-alpha.10',
        '1.0.0-beta.1',
        '1.0.0',
      ]);
    });

    test('an alpha or beta is offered only to those who run one', () {
      final alpha = _v('0.5.0-alpha.1');
      final beta = _v('0.7.0-beta.1');
      final stable = _v('1.0.0');
      expect(_v('0.6.0-alpha.1').isOfferedTo(alpha), isTrue);
      expect(_v('0.7.0-beta.2').isOfferedTo(alpha), isTrue);
      expect(_v('0.7.0-beta.2').isOfferedTo(beta), isTrue);
      expect(_v('0.8.0-alpha.1').isOfferedTo(beta), isFalse);
      expect(_v('1.0.0').isOfferedTo(beta), isTrue);
      expect(_v('1.1.0-beta.1').isOfferedTo(stable), isFalse);
      expect(_v('1.0.1').isOfferedTo(stable), isTrue);
    });

    test('the running version and older ones are not offered', () {
      final running = _v('0.5.0-alpha.2');
      expect(_v('0.5.0-alpha.2').isOfferedTo(running), isFalse);
      expect(_v('0.5.0-alpha.1').isOfferedTo(running), isFalse);
      expect(_v('0.4.0').isOfferedTo(running), isFalse);
    });
  });

  group('parseReleases', () {
    test("keeps the app's published releases with their notes and files", () {
      final releases = parseReleases([
        _json(
          'rosebase-v0.6.0-alpha.1',
          body: '### Added\r\n\r\n- Updates',
          assets: ['rosebase-0.6.0-alpha.1-linux-x64.deb'],
        ),
        _json('rosebase-v0.7.0-alpha.1', draft: true),
        _json('rosegit-v0.9.0'),
        _json('rosebase-vnext'),
        _json('v0.1.0-alpha.1'),
        _json('rosebase-v0.5.0', body: null),
      ], _feed);
      expect(releases.map((r) => '${r.version}'), ['0.6.0-alpha.1', '0.5.0']);
      final first = releases.first;
      expect(first.notes, '### Added\n\n- Updates');
      expect(
        first.page,
        Uri.parse(
          'https://github.com/owner/rose/releases/tag/rosebase-v0.6.0-alpha.1',
        ),
      );
      expect(
        first.assetFor(.deb)?.download,
        Uri.parse('https://dl.example/rosebase-0.6.0-alpha.1-linux-x64.deb'),
      );
      expect(first.assetFor(.appImage), isNull);
      expect(first.assetFor(.nix), isNull);
      expect(releases.last.notes, isEmpty);
    });

    test('an answer that is no list of releases is a format error', () {
      expect(
        () => parseReleases({'message': 'API rate limit exceeded'}, _feed),
        throwsFormatException,
      );
    });

    test('the file of each installation is found by its name', () {
      final release = parseReleases([
        _json(
          'rosebase-v0.6.0',
          assets: [
            for (final suffix in [
              'linux-x64.tar.gz',
              'linux-x64.tar.gz.sha256',
              'linux-x64.deb',
              'linux-x64.AppImage',
              'linux-x64.flatpak',
              'windows-x64.exe',
              'windows-x64.exe.sha256',
              'macos.dmg',
            ])
              'rosebase-0.6.0-$suffix',
          ],
        ),
      ], _feed).single;
      expect(
        {
          for (final kind in InstallKind.values)
            kind: release.assetFor(kind)?.name,
        },
        {
          InstallKind.appImage: 'rosebase-0.6.0-linux-x64.AppImage',
          InstallKind.deb: 'rosebase-0.6.0-linux-x64.deb',
          InstallKind.flatpak: 'rosebase-0.6.0-linux-x64.flatpak',
          InstallKind.nix: null,
          InstallKind.archive: 'rosebase-0.6.0-linux-x64.tar.gz',
          InstallKind.macDiskImage: 'rosebase-0.6.0-macos.dmg',
          InstallKind.windowsInstaller: 'rosebase-0.6.0-windows-x64.exe',
          InstallKind.development: null,
        },
      );
    });
  });

  test('the releases offered are the newer ones, newest first', () {
    final offered = releasesOffered([
      _release('0.5.0-alpha.1'),
      _release('0.6.0-alpha.1'),
      _release('0.7.0-alpha.1'),
      _release('0.6.0-alpha.2'),
      _release('0.4.0'),
    ], _v('0.5.0-alpha.1'));
    expect(offered.map((r) => '${r.version}'), [
      '0.7.0-alpha.1',
      '0.6.0-alpha.2',
      '0.6.0-alpha.1',
    ]);
  });

  group('InstallKind.detect', () {
    InstallKind detect(
      String operatingSystem,
      String executable, {
      Map<String, String> environment = const {},
      bool release = true,
    }) => InstallKind.detect(
      operatingSystem: operatingSystem,
      executable: executable,
      environment: environment,
      release: release,
    );

    test('on Linux, by the environment and the place of the program', () {
      expect(
        detect(
          'linux',
          '/tmp/.mount_rosebaXYZ/usr/lib/rosebase/rosebase',
          environment: {'APPIMAGE': '/home/u/Rosebase.AppImage'},
        ),
        InstallKind.appImage,
      );
      expect(
        detect(
          'linux',
          '/app/lib/rosebase/rosebase',
          environment: {'FLATPAK_ID': 'dev.rosebase.rosebase'},
        ),
        InstallKind.flatpak,
      );
      expect(
        detect('linux', '/nix/store/abc-rosebase-0.5.0/lib/rosebase'),
        InstallKind.nix,
      );
      expect(detect('linux', '/usr/lib/rosebase/rosebase'), InstallKind.deb);
      expect(
        detect('linux', '/home/u/rosebase-0.5.0-linux-x64/rosebase'),
        InstallKind.archive,
      );
    });

    test('on Windows and macOS, by their one package', () {
      expect(
        detect('windows', r'C:\Users\u\AppData\Local\Programs\Rosebase\x.exe'),
        InstallKind.windowsInstaller,
      );
      expect(
        detect('macos', '/Applications/Rosebase.app/Contents/MacOS/Rosebase'),
        InstallKind.macDiskImage,
      );
    });

    test('a build that is no release does not check', () {
      final kind = detect(
        'linux',
        '/usr/lib/rosebase/rosebase',
        release: false,
      );
      expect(kind, InstallKind.development);
      expect(kind.checks, isFalse);
    });
  });

  group('updatesProvider', () {
    late ShellDatabase db;
    late List<Completer<List<PublishedRelease>>> fetches;

    setUp(() {
      db = ShellDatabase(sqlite3.openInMemory());
      fetches = [];
    });
    tearDown(() => db.close());

    ProviderContainer start({
      String running = '0.5.0-alpha.1',
      InstallKind kind = .appImage,
      ReleaseFeed? feed = _feed,
    }) {
      final c = ProviderContainer(
        overrides: [
          shellDatabaseProvider.overrideWithValue(db),
          appSpecProvider.overrideWithValue(
            AppSpec(
              name: 'Test',
              commands: CommonCommand.values,
              releases: feed,
            ),
          ),
          appVersionProvider.overrideWithValue(AppVersion(running)),
          installKindProvider.overrideWithValue(kind),
          releaseFetcherProvider.overrideWithValue((requested) {
            expect(requested, same(feed));
            final fetch = Completer<List<PublishedRelease>>();
            fetches.add(fetch);
            return fetch.future;
          }),
        ],
      );
      addTearDown(c.dispose);
      c.listen(updatesProvider, (_, _) {});
      return c;
    }

    test('checks when it starts and offers what is newer', () async {
      final c = start();
      expect(c.read(updatesProvider).enabled, isTrue);
      await pumpEventQueue();
      expect(c.read(updatesProvider).checking, isTrue);
      fetches.single.complete([
        _release('0.5.0-alpha.1'),
        _release('0.6.0-alpha.1', notes: '- New'),
      ]);
      await pumpEventQueue();
      final status = c.read(updatesProvider);
      expect(
        (status.checking, status.checked, status.failed),
        (false, true, false),
      );
      expect('${status.latest?.version}', '0.6.0-alpha.1');
    });

    test('is up to date when nothing newer is offered', () async {
      final c = start(running: '1.0.0');
      await pumpEventQueue();
      fetches.single.complete([_release('1.1.0-beta.1'), _release('1.0.0')]);
      await pumpEventQueue();
      expect(c.read(updatesProvider).checked, isTrue);
      expect(c.read(updatesProvider).latest, isNull);
    });

    test('a failed check keeps what an earlier one found', () async {
      final c = start();
      await pumpEventQueue();
      fetches.single.complete([_release('0.6.0-alpha.1')]);
      await pumpEventQueue();
      final check = c.read(updatesProvider.notifier).check();
      fetches.last.completeError(const FormatException('rate limited'));
      await check;
      final status = c.read(updatesProvider);
      expect(status.failed, isTrue);
      expect('${status.latest?.version}', '0.6.0-alpha.1');
    });

    test('a check asked for while one runs is not doubled', () async {
      final c = start();
      await pumpEventQueue();
      unawaited(c.read(updatesProvider.notifier).check());
      expect(fetches, hasLength(1));
    });

    test('nothing is asked with the setting off, for a development build, '
        'an app without releases or an unknown version', () async {
      db.setSetting('check_for_updates', 'false');
      final off = start();
      db.setSetting('check_for_updates', 'true');
      final development = start(kind: .development);
      final unreleased = start(feed: null);
      final unknown = start(running: AppVersion.unknown.version);
      await pumpEventQueue();
      for (final c in [off, development, unreleased, unknown]) {
        await c.read(updatesProvider.notifier).check();
        expect(c.read(updatesProvider).enabled, isFalse);
      }
      expect(fetches, isEmpty);
    });

    test('turning the setting off forgets what was found', () async {
      final c = start();
      await pumpEventQueue();
      fetches.single.complete([_release('0.6.0-alpha.1')]);
      await pumpEventQueue();
      final settings = c.read(shellSettingsProvider.notifier);
      settings.update(
        c.read(shellSettingsProvider).copyWith(checkForUpdates: false),
      );
      expect(c.read(updatesProvider).latest, isNull);
      expect(c.read(updatesProvider).enabled, isFalse);
    });
  });
}
