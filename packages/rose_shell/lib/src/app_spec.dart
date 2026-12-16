import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'keymap.dart';
import 'settings_transfer.dart';
import 'updates.dart';
import 'window_geometry.dart';

/// What an app gives the shell; the shell never asks which app it is in
/// (`docs/architecture/006-app-family.md#what-an-app-adds-appspec`).
final class const AppSpec({
  /// The product name, the same in every language.
  required final String name,

  /// Every command of the app, the shell's included, in the order the
  /// keymap settings list them.
  required final List<CommandSpec> commands,

  /// Where the app's releases are published; null for an app that is not
  /// released yet, which does not check for updates.
  final ReleaseFeed? releases,

  /// The app's own settings that a settings file carries, beside the
  /// shell's ([ShellSetting]).
  final PortableSettings? settings,

  /// The smallest window the app's layout is made for, in logical pixels of
  /// the interface at scale 1.
  final Size minimumWindowSize = WindowGeometry.minimumSize,
}) {}

/// The running app's [AppSpec]; its `main` overrides this provider.
final appSpecProvider = Provider<AppSpec>(
  (ref) => throw StateError('appSpecProvider must be overridden'),
);
