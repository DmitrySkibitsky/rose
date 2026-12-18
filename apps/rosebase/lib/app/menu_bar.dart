import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../features/settings/keymap_settings.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';

/// The menus of the title bar, each listing commands with their keys.
enum AppMenu() {
  file,
  edit,
  view,
  query,
  window;

  String label(AppLocalizations l) => switch (this) {
    file => l.menuFile,
    edit => l.menuEdit,
    view => l.menuView,
    query => l.menuQuery,
    window => l.menuWindow,
  };
}

/// The menu [command] shows in and its icon; null for a command no menu
/// lists (one that only makes sense from its keys).
({AppMenu menu, IconData icon})? menuItemOf(CommandSpec command) =>
    switch (command) {
      CommonCommand() => switch (command) {
        .closeTab => (menu: .file, icon: Icons.close),
        .openSettings => (menu: .file, icon: Icons.settings_outlined),
        .reopenClosedTab => (menu: .window, icon: Icons.restore_page_outlined),
        .nextTab => (menu: .window, icon: Icons.arrow_forward),
        .previousTab => (menu: .window, icon: Icons.arrow_back),
        .nextBlock => (menu: .window, icon: Icons.east),
        .previousBlock => (menu: .window, icon: Icons.west),
        .zoomIn => (menu: .view, icon: Icons.zoom_in),
        .zoomOut => (menu: .view, icon: Icons.zoom_out),
        .zoomReset => (menu: .view, icon: Icons.fit_screen_outlined),
        .showContextMenu => null,
      },
      DbCommand() => switch (command) {
        .globalSearch => (menu: .file, icon: Icons.search),
        .openFile => (menu: .file, icon: Icons.folder_open_outlined),
        .newConsole => (menu: .file, icon: Icons.terminal),
        .saveFile => (menu: .file, icon: Icons.save_outlined),
        .saveFileAs => (menu: .file, icon: Icons.save_as_outlined),
        .runQuery => (menu: .query, icon: Icons.play_arrow),
        .runScript => (menu: .query, icon: Icons.fast_forward),
        .stopQuery => (menu: .query, icon: Icons.stop),
        .openHistory => (menu: .query, icon: Icons.history),
        .refreshSchema => (menu: .query, icon: Icons.refresh),
        .toggleSoftWrap => (menu: .view, icon: Icons.wrap_text),
        .toggleOutput => (menu: .view, icon: Icons.call_to_action_outlined),
        .formatSql => (menu: .query, icon: Icons.format_align_left),
        .compactSql => (menu: .query, icon: Icons.compress),
        .explainPlan => (menu: .query, icon: Icons.query_stats),
        .goToExplorer => (menu: .window, icon: Icons.account_tree_outlined),
        .goToTabs => (menu: .window, icon: Icons.tab_outlined),
        .goToToolbar => (menu: .window, icon: Icons.build_outlined),
        .goToEditor => (menu: .window, icon: Icons.code),
        .goToGrid => (menu: .window, icon: Icons.grid_on_outlined),
        .copyCells => (menu: .edit, icon: Icons.copy),
        .selectAllCells => (menu: .edit, icon: Icons.select_all),
        .editCell => (menu: .edit, icon: Icons.edit_outlined),
        .addRow => (menu: .edit, icon: Icons.add),
        .deleteRows => (menu: .edit, icon: Icons.remove),
        .setNull => (menu: .edit, icon: Icons.block),
        .revertChanges => (menu: .edit, icon: Icons.undo),
      },
      _ => null,
    };

/// The title bar's menus, left out where the window is too narrow for
/// them and the search field.
class const AppMenuBar({super.key}) extends ConsumerWidget {
  /// The narrowest window that shows the menus, in logical pixels.
  static const minWindowWidth = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (MediaQuery.sizeOf(context).width < minWindowWidth) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final keymap = ref.watch(keymapProvider);
    final shades = Shades.of(context);
    return Row(
      mainAxisSize: .min,
      children: [
        for (final menu in AppMenu.values)
          MenuButton<CommandSpec>(
            choices: () => [
              for (final command in keymap.commands)
                if (menuItemOf(command) case (menu: final at, :final icon)
                    when at == menu)
                  Choice(
                    command,
                    commandTitle(l, command),
                    leading: Icon(icon, size: 16),
                    detail: keymap.primary(command)?.label,
                    enabled: _canRun(context, command),
                  ),
            ],
            onSelected: (command) => _run(context, command),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Text(
                menu.label(l),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: UiFont.of(context).text(12.5),
                  color: shades.text,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Where a command runs from: the widget that has the keyboard, as for
  /// its keys, or the title bar when nothing has it.
  static BuildContext _from(BuildContext context) {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused != null && focused.mounted ? focused : context;
  }

  /// Whether something there would act on [command] now: a grid's command
  /// does nothing in the settings, a query's nothing in the tree.
  static bool _canRun(BuildContext context, CommandSpec command) =>
      Actions.maybeFind<Intent>(
        _from(context),
        intent: command.intent,
      )?.isEnabled(command.intent) ??
      false;

  /// Runs [command] where its keys would: from the widget that has the
  /// keyboard, once the menu, which held it in the overlay above the
  /// workspace's actions, has closed and given it back.
  static void _run(BuildContext context, CommandSpec command) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final from = _from(context);
        if (from.mounted) Actions.maybeInvoke(from, command.intent);
      });
}
