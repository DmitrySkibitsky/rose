import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/app_version.dart';
import 'package:rose_shell/commands.dart';
import 'package:rose_shell/keymap.dart';
import 'package:rose_shell/settings.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/panel.dart';

import 'app_spec.dart';

/// The main window: a sidebar beside the main view, both empty until the
/// app has repositories to show.
class WorkspacePage extends ConsumerWidget {
  const WorkspacePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider);
    final title = Theme.of(context).textTheme.titleSmall;
    return Shortcuts(
      shortcuts: ref.watch(keymapProvider).shortcutsOf(ShellScope.workspace),
      child: Actions(
        actions: {
          ZoomIntent: CallbackAction<ZoomIntent>(
            onInvoke: (intent) =>
                ref.read(shellSettingsProvider.notifier).zoom(intent.direction),
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: WindowFrame(
              child: SplitView(
                pane: GitPane.sidebar,
                axis: Axis.horizontal,
                initialSize: 280,
                first: Panel(
                  header: Text('$appName ${version.version}', style: title),
                  body: const SizedBox.expand(),
                ),
                second: const Panel(
                  header: SizedBox.shrink(),
                  body: SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
