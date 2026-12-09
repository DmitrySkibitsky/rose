import 'package:rose_shell/app_spec.dart';
import 'package:rose_shell/commands.dart';
import 'package:rose_shell/keymap.dart';
import 'package:rose_shell/pane_sizes.dart';

/// The product name: not translated.
const appName = 'Rosegit';

/// Rosegit's commands, in the order the keymap settings list them.
const rosegitCommands = <CommandSpec>[...CommonCommand.values];

const rosegitSpec = AppSpec(name: appName, commands: rosegitCommands);

/// Rosegit's panes ([PaneSpec]).
enum GitPane() implements PaneSpec {
  /// The width of the repository list left of the main view.
  sidebar;

  @override
  double? get foldsBelow => null;
}
