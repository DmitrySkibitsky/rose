import 'package:rose_shell/rose_shell.dart';

import 'keymap.dart';
import 'settings.dart';

export 'package:rose_shell/rose_shell.dart' show AppSpec, appSpecProvider;

/// The product name: not translated.
const appName = 'Rosebase';

const rosebaseSpec = AppSpec(
  name: appName,
  commands: rosebaseCommands,
  releases: ReleaseFeed(
    repository: 'DmitrySkibitsky/rose',
    tagPrefix: 'rosebase-v',
    // tool/release-signing.pub.pem; test/state/app_spec_test.dart keeps
    // them the same.
    signingKey: 'MCowBQYDK2VwAyEAJDT+b6aX7V66LOYj1T79t6EPCNbKpLTBkrU4YRoivOU=',
  ),
  settings: DbPortableSettings(),
);
