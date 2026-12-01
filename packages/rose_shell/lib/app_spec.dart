import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'keymap.dart';

/// What an app gives the shell; the shell never asks which app it is in
/// (`docs/architecture/006-app-family.md#what-an-app-adds-appspec`).
class AppSpec {
  const AppSpec({required this.name, required this.commands});

  /// The product name, the same in every language.
  final String name;

  /// Every command of the app, the shell's included, in the order the
  /// keymap settings list them.
  final List<CommandSpec> commands;
}

/// The running app's [AppSpec]; its `main` overrides this provider.
final appSpecProvider = Provider<AppSpec>(
  (ref) => throw StateError('appSpecProvider must be overridden'),
);
