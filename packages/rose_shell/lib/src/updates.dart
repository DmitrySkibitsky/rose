import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_log/rose_log.dart';

import 'app_spec.dart';
import 'app_version.dart';
import 'settings.dart';

/// Where an app's releases are published: the GitHub releases of
/// [repository] whose tags start with [tagPrefix]
/// (`docs/architecture/006-app-family.md#updates`).
final class const ReleaseFeed({
  /// `owner/name`.
  required final String repository,

  /// `rosebase-v`: version `0.6.0` is tagged `rosebase-v0.6.0`.
  required final String tagPrefix,

  /// The Ed25519 key that signs the checksums of the releases: the base64
  /// body of `tool/release-signing.pub.pem` (docs/development.md#signatures).
  /// Empty in a build made without it, which installs nothing itself.
  required final String signingKey,
}) {
  /// Whether a download can be checked, and so installed by the app.
  bool get verifiesDownloads => signingKey.isNotEmpty;

  /// GitHub's list of the repository's releases, newest first. Fifty reach
  /// back past the last stable release of every app the repository holds.
  Uri get releasesApi => Uri.https(
    'api.github.com',
    '/repos/$repository/releases',
    const {'per_page': '50'},
  );
}

/// A version as releases are numbered: `1.2.0`, `1.2.0-beta.3`
/// (docs/development.md#releases).
final class const ReleaseVersion(
  final int major,
  final int minor,
  final int patch, {
  final ReleaseChannel channel = .stable,

  /// The N of `-alpha.N` or `-beta.N`; 0 for a stable release.
  final int stage = 0,
}) implements Comparable<ReleaseVersion> {
  static final _pattern = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)(?:-(alpha|beta)\.(\d+))?$',
  );

  /// Null for anything a release is not numbered as, such as
  /// [AppVersion.unknown].
  static ReleaseVersion? tryParse(String text) {
    final m = _pattern.firstMatch(text);
    if (m == null) return null;
    final stage = m[4];
    return ReleaseVersion(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
      channel: stage == null ? .stable : ReleaseChannel.values.byName(stage),
      stage: stage == null ? 0 : int.parse(m[5]!),
    );
  }

  /// Semantic Versioning's order: `1.0.0-alpha.2 < 1.0.0-alpha.10 <
  /// 1.0.0-beta.1 < 1.0.0`.
  @override
  int compareTo(ReleaseVersion other) {
    for (final c in [
      major.compareTo(other.major),
      minor.compareTo(other.minor),
      patch.compareTo(other.patch),
      channel.stability.compareTo(other.channel.stability),
      stage.compareTo(other.stage),
    ]) {
      if (c != 0) return c;
    }
    return 0;
  }

  /// Whether someone who runs [running] is offered this version: a newer
  /// one, at least as stable. An alpha goes only to those who run an
  /// alpha, a beta to those who run an alpha or a beta.
  bool isOfferedTo(ReleaseVersion running) =>
      compareTo(running) > 0 && channel.stability >= running.channel.stability;

  @override
  bool operator ==(Object other) =>
      other is ReleaseVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, channel, stage);

  @override
  String toString() => switch (channel) {
    .stable => '$major.$minor.$patch',
    .alpha || .beta => '$major.$minor.$patch-${channel.name}.$stage',
  };
}

/// A file of a release.
final class const ReleaseAsset(final String name, final Uri download);

/// A release as its feed publishes it.
final class const PublishedRelease({
  required final ReleaseVersion version,

  /// What changed, in the Markdown of the app's `CHANGELOG.md`.
  required final String notes,

  /// The release's page on the web.
  required final Uri page,
  required final List<ReleaseAsset> assets,
}) {
  /// The file the app is installed from as [kind], or null when it comes
  /// from elsewhere.
  ReleaseAsset? assetFor(InstallKind kind) => switch (kind.assetSuffix) {
    final suffix? => assets.where((a) => a.name.endsWith(suffix)).firstOrNull,
    null => null,
  };

  /// The file for [kind] with its signed checksum, or null when the
  /// release has no file for [kind] or did not sign it.
  SignedAsset? signedAssetFor(InstallKind kind) {
    final package = assetFor(kind);
    if (package == null) return null;
    ReleaseAsset? named(String name) =>
        assets.where((a) => a.name == name).firstOrNull;
    return switch ((
      named('${package.name}.sha256'),
      named('${package.name}.sha256.sig'),
    )) {
      (final sums?, final signature?) => SignedAsset(
        package: package,
        sums: sums,
        signature: signature,
      ),
      _ => null,
    };
  }
}

/// A release's file with what proves it is the release's: its SHA-256
/// checksum, as `sha256sum` writes it, and the checksum's Ed25519
/// signature (docs/development.md#signatures).
final class const SignedAsset({
  required final ReleaseAsset package,
  required final ReleaseAsset sums,
  required final ReleaseAsset signature,
});

/// The releases of [feed] in [json], GitHub's answer to
/// [ReleaseFeed.releasesApi]. Drafts, the tags of other apps and tags that
/// name no release version are left out.
///
/// Throws a [FormatException] when [json] is not a list of releases.
List<PublishedRelease> parseReleases(Object? json, ReleaseFeed feed) {
  if (json is! List<Object?>) {
    throw const FormatException('not a list of releases');
  }
  return [
    for (final item in json)
      if (item
          case {
            'tag_name': final String tag,
            'html_url': final String page,
            'draft': false,
          }
          when tag.startsWith(feed.tagPrefix))
        if (ReleaseVersion.tryParse(tag.substring(feed.tagPrefix.length))
            case final version?)
          PublishedRelease(
            version: version,
            notes: switch (item['body']) {
              final String body => body.replaceAll('\r\n', '\n'),
              _ => '',
            },
            page: Uri.parse(page),
            assets: [
              if (item['assets'] case final List<Object?> assets)
                for (final asset in assets)
                  if (asset case {
                    'name': final String name,
                    'browser_download_url': final String url,
                  })
                    ReleaseAsset(name, Uri.parse(url)),
            ],
          ),
  ];
}

/// The releases offered to someone who runs [running]
/// ([ReleaseVersion.isOfferedTo]), newest first.
List<PublishedRelease> releasesOffered(
  Iterable<PublishedRelease> releases,
  ReleaseVersion running,
) => [
  for (final r in releases)
    if (r.version.isOfferedTo(running)) r,
]..sort((a, b) => b.version.compareTo(a.version));

/// How the running app was installed, which decides how it is updated.
enum InstallKind({
  /// The end of the name of the release file this kind is installed from;
  /// null when the app comes from elsewhere.
  required final String? assetSuffix,

  /// Whether the app checks for updates.
  final bool checks = true,

  /// Whether the app installs a release itself
  /// (`updateInstallProvider`); otherwise it says how.
  final bool installsItself = false,

  /// Whether the app downloads and checks a release that the user then
  /// installs with the command it gives: the package cannot be replaced
  /// from inside the app.
  final bool downloadsForUser = false,
}) {
  appImage(assetSuffix: '.AppImage', installsItself: true),
  deb(assetSuffix: '.deb'),

  /// The sandbox cannot run `flatpak install` on the host without a
  /// permission that would open it entirely.
  flatpak(assetSuffix: '.flatpak', downloadsForUser: true),

  /// Built by the repository's flake (docs/development.md#nix-package).
  nix(assetSuffix: null),

  /// The `.tar.gz` unpacked anywhere.
  archive(assetSuffix: '.tar.gz'),
  macDiskImage(assetSuffix: '.dmg', installsItself: true),
  windowsInstaller(assetSuffix: '.exe', installsItself: true),

  /// A debug or profile build: nothing to update.
  development(assetSuffix: null, checks: false);

  /// Whether the app downloads a release's signed file itself.
  bool get downloads => installsItself || downloadsForUser;

  /// [executable] is the running program's resolved path; [environment]
  /// the process's; [release] whether this is a release build.
  static InstallKind detect({
    required String operatingSystem,
    required String executable,
    required Map<String, String> environment,
    required bool release,
  }) {
    if (!release) return development;
    return switch (operatingSystem) {
      // Set by the AppImage's runtime and by Flatpak.
      'linux' when environment.containsKey('APPIMAGE') => appImage,
      'linux' when environment.containsKey('FLATPAK_ID') => flatpak,
      'linux' when executable.startsWith('/nix/store/') => nix,
      // The deb installs under /usr/lib/<app>/ (tool/package.sh).
      'linux' when executable.startsWith('/usr/') => deb,
      'linux' => archive,
      'macos' => macDiskImage,
      'windows' => windowsInstaller,
      _ => development,
    };
  }
}

/// How this app was installed; tests replace it.
final installKindProvider = Provider<InstallKind>(
  (ref) => InstallKind.detect(
    operatingSystem: Platform.operatingSystem,
    executable: Platform.resolvedExecutable,
    environment: Platform.environment,
    release: kReleaseMode,
  ),
);

/// Reads the releases of [feed] from GitHub. The request carries the
/// app's name as its user agent, which GitHub requires, and nothing else
/// of the app or the user.
Future<List<PublishedRelease>> fetchReleases(
  ReleaseFeed feed, {
  required String userAgent,
}) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..userAgent = userAgent;
  try {
    final request = await client.getUrl(feed.releasesApi);
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/vnd.github+json',
    );
    final response = await request.close().timeout(const Duration(seconds: 30));
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'status ${response.statusCode}',
        uri: feed.releasesApi,
      );
    }
    return parseReleases(jsonDecode(body), feed);
  } finally {
    client.close(force: true);
  }
}

/// How the app reads its releases; tests replace it.
final releaseFetcherProvider =
    Provider<Future<List<PublishedRelease>> Function(ReleaseFeed feed)>((ref) {
      final userAgent = ref.watch(appSpecProvider.select((s) => s.name));
      return (feed) => fetchReleases(feed, userAgent: userAgent);
    });

/// What the checks for updates found.
final class const UpdateStatus({
  /// Whether the app checks: it has a feed, it is a release installed in a
  /// way that checks, and the setting is on.
  final bool enabled = false,
  final bool checking = false,

  /// Whether a check has finished.
  final bool checked = false,

  /// The last check could not read the releases.
  final bool failed = false,

  /// The releases newer than the running one that it is offered, newest
  /// first; empty when it is up to date.
  final List<PublishedRelease> offered = const [],
}) {
  PublishedRelease? get latest => offered.firstOrNull;
}

/// The checks for updates: one when the app starts, then one a day.
final updatesProvider = NotifierProvider<UpdatesNotifier, UpdateStatus>(
  UpdatesNotifier.new,
);

class UpdatesNotifier() extends Notifier<UpdateStatus> {
  /// How often a running app checks again.
  static const interval = Duration(days: 1);

  late ReleaseFeed _feed;
  late ReleaseVersion _running;

  @override
  UpdateStatus build() {
    final feed = ref.watch(appSpecProvider.select((s) => s.releases));
    final on = ref.watch(
      shellSettingsProvider.select((s) => s.checkForUpdates),
    );
    final running = ReleaseVersion.tryParse(
      ref.watch(appVersionProvider).version,
    );
    if (feed == null ||
        !on ||
        running == null ||
        !ref.watch(installKindProvider).checks) {
      return const UpdateStatus();
    }
    _feed = feed;
    _running = running;
    final timer = Timer.periodic(interval, (_) => unawaited(check()));
    ref.onDispose(timer.cancel);
    // The state cannot change while the provider builds.
    scheduleMicrotask(() => unawaited(check()));
    return const UpdateStatus(enabled: true);
  }

  /// Reads the releases now, unless a check is already running.
  Future<void> check() async {
    if (!state.enabled || state.checking) return;
    final before = state;
    state = UpdateStatus(
      enabled: true,
      checking: true,
      checked: before.checked,
      failed: before.failed,
      offered: before.offered,
    );
    try {
      final releases = await ref.read(releaseFetcherProvider)(_feed);
      if (!ref.mounted) return;
      state = UpdateStatus(
        enabled: true,
        checked: true,
        offered: releasesOffered(releases, _running),
      );
    } on Exception catch (e, stack) {
      Log.warning('update check failed', error: e, stack: stack);
      if (!ref.mounted) return;
      // What an earlier check found stays offered.
      state = UpdateStatus(
        enabled: true,
        checked: true,
        failed: true,
        offered: before.offered,
      );
    }
  }
}
