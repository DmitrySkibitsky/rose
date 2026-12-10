import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';

void main() {
  test('on Linux, the distribution, desktop, session and kernel', () {
    expect(
      describeSystem(
        operatingSystem: 'linux',
        operatingSystemVersion: 'Linux 6.12.1 #1-NixOS SMP PREEMPT_DYNAMIC',
        osRelease: 'NAME=NixOS\nPRETTY_NAME="NixOS 26.05 (Yarara)"\n',
        environment: {
          'XDG_CURRENT_DESKTOP': 'KDE',
          'XDG_SESSION_TYPE': 'wayland',
          'HOME': '/home/someone',
        },
      ),
      'NixOS 26.05 (Yarara), KDE, wayland, Linux 6.12.1',
    );
  });

  test('without os-release or a desktop, what is known', () {
    expect(
      describeSystem(
        operatingSystem: 'linux',
        operatingSystemVersion: 'Linux 6.1.0',
        environment: {'GDK_BACKEND': 'wayland'},
      ),
      'Linux, GDK_BACKEND=wayland, Linux 6.1.0',
    );
  });

  test('elsewhere, the platform and its version', () {
    expect(
      describeSystem(
        operatingSystem: 'macos',
        operatingSystemVersion: 'Version 15.1 (Build 24B83)',
      ),
      'macos Version 15.1 (Build 24B83)',
    );
  });
}
