import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../drivers/connection_profile.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/profiles.dart';
import '../state/query_tab.dart';
import '../state/table_editor.dart';
import '../state/workspace.dart';

/// The window's status bar: the active tab's data source and how its
/// connection stands, the table it shows, what its last query returned, and
/// how to reach every command.
class const WorkspaceStatusBar({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final tab = ref.watch(workspaceProvider.select((w) => w.active));
    final keys = ref.watch(
      keymapProvider.select((k) => k.primary(DbCommand.globalSearch)?.label),
    );
    return StatusBar(
      start: [
        if (tab case final ConnectionTab tab) ..._tabStatus(context, ref, tab),
      ],
      end: [
        if (tab is ConnectionTab && _profile(ref, tab).readOnly)
          Text(l.readOnlySource),
        if (keys != null)
          Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [KeyHint(keys), Text(l.statusCommands)],
          ),
      ],
    );
  }

  List<Widget> _tabStatus(
    BuildContext context,
    WidgetRef ref,
    ConnectionTab tab,
  ) {
    final l = context.l10n;
    final shades = Shades.of(context);
    final query = switch (tab) {
      ConsoleTab() || TableTab() => ref.watch(queryTabProvider(tab.id)),
      _ => null,
    };
    final dot = switch (query) {
      null => shades.muted,
      QueryTabState(lost: _?) || QueryTabState(openError: _?) => shades.danger,
      QueryTabState(opening: true) => shades.warning,
      QueryTabState(connected: true) => StatusColors.from(context).success,
      _ => shades.muted,
    };
    final transaction = switch (tab) {
      TableTab() => ref.watch(
        tableEditorProvider(tableEditorKeyOf(tab))
            .select((e) => e.inTransaction),
      ),
      _ => false,
    };
    return [
      Flexible(
        child: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            StatusDot(dot),
            Flexible(child: Text(_source(_profile(ref, tab)))),
          ],
        ),
      ),
      if (tab is TableTab)
        Flexible(
          child: Text(
            tab.title,
            style: TextStyle(fontFamily: AppFonts.of(context).code),
          ),
        ),
      if (query?.finished case final finished?)
        Text(
          '${l.rowCount(finished.rows, '${finished.rows}')} · '
          '${l.milliseconds(finished.elapsed.inMilliseconds)}',
        ),
      if (transaction)
        DecoratedBox(
          decoration: BoxDecoration(
            color: shades.warningSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            child: Text(
              l.statusTransactionOpen,
              style: TextStyle(color: shades.text, fontWeight: .w600),
            ),
          ),
        ),
    ];
  }

  /// The tab's data source as it is saved now: the tab keeps the one it
  /// opened with.
  static ConnectionProfile _profile(WidgetRef ref, ConnectionTab tab) =>
      ref.watch(
        profilesProvider.select(
          (all) => all.where((p) => p.id == tab.profile.id).firstOrNull,
        ),
      ) ??
      tab.profile;

  static String _source(ConnectionProfile profile) => switch (profile.driver) {
    .sqlite || .access => profile.name,
    .postgres || .mariadb => profile.description ?? profile.name,
  };
}
