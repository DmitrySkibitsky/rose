import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../features/settings/keymap_settings.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import 'branding.dart';

/// The place of the tabs while none is open: the logo, then the commands to
/// start with, the global search first, each with its shortcut as the
/// keymap has it now. A hint is a button that runs its command.
class const EmptyWorkspace({super.key}) extends ConsumerWidget {
  static const commands = <CommandSpec>[
    DbCommand.globalSearch,
    DbCommand.newConsole,
    DbCommand.openFile,
    DbCommand.goToExplorer,
    CommonCommand.nextBlock,
    CommonCommand.openSettings,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final keymap = ref.watch(keymapProvider);
    return GlidingScroll(
      builder: (context, scroll) => Center(
        child: SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Center(
                  child: Image.asset(
                    appIconAsset,
                    height: UiFont.of(context).scale(96),
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 20),
                // A card like the data sources' in the tree beside it.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(Corners.card),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        for (final command in commands)
                          _Hint(
                            title: commandTitle(l, command),
                            shortcut: keymap.primary(command)?.label,
                            onPressed: () =>
                                Actions.maybeInvoke(context, command.intent),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l.noTabsHint,
                  textAlign: .center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A command's title and its shortcut, the shortcut set apart as keys.
class const _Hint({
  required final String title,
  required final String? shortcut,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shortcut = this.shortcut;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: colors.onSurface,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.bodyMedium)),
          if (shortcut != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(Corners.item),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  shortcut,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
