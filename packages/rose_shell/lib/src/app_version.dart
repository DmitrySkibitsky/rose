import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// How far a release is from stable, read from its version's pre-release
/// suffix (docs/development.md#releases).
enum ReleaseChannel({
  /// The stage shown beside the product name; null for a stable release.
  required final String? label,

  /// Higher is more stable; it orders the versions of one number.
  required final int stability,
}) {
  alpha(label: 'Alpha', stability: 0),
  beta(label: 'Beta', stability: 1),
  stable(label: null, stability: 2);

  /// `0.3.0-beta.2` is [beta], `1.0.0` is [stable]; an unknown suffix
  /// counts as [alpha], the least stable.
  static ReleaseChannel of(String version) {
    final dash = version.indexOf('-');
    if (dash < 0) return stable;
    final stage = version.substring(dash + 1).split('.').first;
    return values.asNameMap()[stage] ?? alpha;
  }
}

/// The app's version from `pubspec.yaml`, as the build recorded it.
final class const AppVersion(
  /// `1.2.0` or `1.2.0-beta.1`, without the build number.
  final String version, {
  final String buildNumber = '',
}) {
  /// What a test or an unreadable bundle gets.
  static const unknown = AppVersion('0.0.0-alpha');

  ReleaseChannel get channel => ReleaseChannel.of(version);

  /// [version] with the build number: `1.2.0+7`.
  String get full => buildNumber.isEmpty ? version : '$version+$buildNumber';

  /// What a problem report needs to know of [app] and the system it runs
  /// on: `Rosebase 0.2.0+4, linux Linux 6.12.1 #1 SMP, Dart 3.14.0 (stable)`.
  String describe(String app) =>
      '$app $full, ${Platform.operatingSystem} '
      '${Platform.operatingSystemVersion}, Dart ${Platform.version}';

  static Future<AppVersion> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isEmpty) return unknown;
      return AppVersion(info.version, buildNumber: info.buildNumber);
    } on Exception {
      return unknown;
    }
  }
}

/// Loaded before the app starts; tests replace it.
final appVersionProvider = Provider<AppVersion>((ref) => AppVersion.unknown);
