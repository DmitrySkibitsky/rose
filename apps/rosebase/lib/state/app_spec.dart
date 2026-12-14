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
    // config/build.json (docs/development.md#build-values).
    signingKey: String.fromEnvironment('ROSEBASE_SIGNING_KEY'),
  ),
  settings: DbPortableSettings(),
);
