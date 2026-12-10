import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The system as a problem report names it: on Linux the distribution, the
/// desktop, the session type and the kernel (`NixOS 26.05, niri, wayland,
/// Linux 6.12.1`); elsewhere the platform's name and version.
///
/// [osRelease] is the text of `/etc/os-release`; [environment] the
/// process's.
String describeSystem({
  required String operatingSystem,
  required String operatingSystemVersion,
  String? osRelease,
  Map<String, String> environment = const {},
}) {
  if (operatingSystem != 'linux') {
    return '$operatingSystem $operatingSystemVersion';
  }
  String? release(String key) {
    for (final line in (osRelease ?? '').split('\n')) {
      if (line.startsWith('$key=')) {
        final value = line.substring(key.length + 1).trim();
        return value.length >= 2 && value.startsWith('"') && value.endsWith('"')
            ? value.substring(1, value.length - 1)
            : value;
      }
    }
    return null;
  }

  // `Linux 6.12.1 #1 SMP PREEMPT_DYNAMIC …`: the build line tells nothing.
  final kernel = operatingSystemVersion.split(' ').take(2).join(' ');
  return [
    release('PRETTY_NAME') ?? release('NAME') ?? 'Linux',
    ?environment['XDG_CURRENT_DESKTOP'],
    ?environment['XDG_SESSION_TYPE'],
    if (environment['GDK_BACKEND'] case final backend?) 'GDK_BACKEND=$backend',
    kernel,
  ].where((part) => part.isNotEmpty).join(', ');
}

/// This system, described by [describeSystem].
final systemDescriptionProvider = FutureProvider<String>((ref) async {
  String? osRelease;
  if (Platform.isLinux) {
    try {
      osRelease = await File('/etc/os-release').readAsString();
    } on FileSystemException {
      osRelease = null;
    }
  }
  return describeSystem(
    operatingSystem: Platform.operatingSystem,
    operatingSystemVersion: Platform.operatingSystemVersion,
    osRelease: osRelease,
    environment: Platform.environment,
  );
});
