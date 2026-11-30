import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// How far a release is from stable, read from its version's pre-release
/// suffix (docs/development.md#releases).
enum ReleaseChannel {
  alpha(label: 'Alpha'),
  beta(label: 'Beta'),
  stable(label: null);

  const ReleaseChannel({required this.label});

  /// The stage shown beside the product name; null for a stable release.
  final String? label;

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
class AppVersion {
  const AppVersion(this.version, {this.buildNumber = ''});

  /// What a test or an unreadable bundle gets.
  static const unknown = AppVersion('0.0.0-alpha');

  /// `1.2.0` or `1.2.0-beta.1`, without the build number.
  final String version;

  final String buildNumber;

  ReleaseChannel get channel => ReleaseChannel.of(version);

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
