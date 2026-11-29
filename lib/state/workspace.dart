import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../storage/app_database.dart';
import 'profiles.dart';
import 'query_tab.dart';

/// An open tab: a query console, a table's data or the settings.
sealed class WorkspaceTab {
  const WorkspaceTab({required this.id});

  final String id;
}

/// A tab that works on one data source.
sealed class ConnectionTab extends WorkspaceTab {
  const ConnectionTab({required super.id, required this.profile});

  /// What the tab is called, in any interface language.
  String get title;

  final ConnectionProfile profile;
}

/// What a console opened for a table holds. The DDL and the changes are
/// panels of the table tab ([panelQueryTabId]); the queries a tab of their
/// own.
enum TableConsole {
  /// The statements that create the table.
  ddl(writesTable: false),

  /// The statements that write the table tab's pending changes.
  changes(writesTable: true),

  /// Queries on the table, taken from its history.
  queries(writesTable: false);

  const TableConsole({required this.writesTable});

  /// A query the console runs is taken to change the table's rows, so its
  /// table tab reads them again ([tableWritesProvider]).
  final bool writesTable;
}

/// The table a console was opened for, and what it holds.
typedef ConsoleTarget = ({TableConsole kind, String table, String? schema});

final class ConsoleTab extends ConnectionTab {
  const ConsoleTab({
    required super.id,
    required super.profile,
    this.number = 1,
    this.target,
  });

  /// Consoles of their own on the same profile are numbered from 1.
  final int number;

  /// Null for a console of its own.
  final ConsoleTarget? target;

  /// A console opened for a table is named after the table here; the tabs
  /// add what it holds, in the interface language.
  @override
  String get title => switch (target) {
    (:final table, :final schema, kind: _) =>
      schema == null ? table : '$schema.$table',
    null => number == 1 ? profile.name : '${profile.name} ($number)',
  };
}

final class TableTab extends ConnectionTab {
  const TableTab({
    required super.id,
    required super.profile,
    required this.table,
    this.schema,
  });

  final String table;
  final String? schema;

  @override
  String get title => schema == null ? table : '$schema.$table';
}

/// The id of the query tab ([queryTabProvider]) of a console that is a
/// panel of tab [tabId]: its queries go into that tab's history
/// ([historyTabOf]), and closing the tab closes its connection.
String panelQueryTabId(String tabId, TableConsole kind) =>
    '$tabId$panelSeparator${kind.name}';

/// The app's settings; at most one is open.
final class SettingsTab extends WorkspaceTab {
  const SettingsTab({required super.id});
}

/// Text for a console's editor: added at its end, or put in place of its
/// text.
typedef ConsoleEdit = ({String sql, bool replace});

/// Edits waiting for a console's editor, by console id; the console takes
/// them as soon as it is built.
final consoleAppendsProvider =
    NotifierProvider.family<ConsoleAppends, List<ConsoleEdit>, String>(
      ConsoleAppends.new,
    );

class ConsoleAppends extends Notifier<List<ConsoleEdit>> {
  ConsoleAppends(this.tabId);

  final String tabId;

  @override
  List<ConsoleEdit> build() => const [];

  void append(String sql) => state = [...state, (sql: sql, replace: false)];

  void replace(String sql) => state = [...state, (sql: sql, replace: true)];

  /// The waiting edits, which are no longer waiting.
  List<ConsoleEdit> take() {
    final taken = state;
    state = const [];
    return taken;
  }
}

/// A table of a data source.
typedef TableRef = ({String profileId, String? schema, String table});

/// Grows each time a console writes to a table: a tab showing the table
/// reads its rows again.
final tableWritesProvider = NotifierProvider.family<TableWrites, int, TableRef>(
  TableWrites.new,
);

class TableWrites extends Notifier<int> {
  TableWrites(this.table);

  final TableRef table;

  @override
  int build() => 0;

  void wrote() => state++;
}

class Workspace {
  const Workspace({this.tabs = const [], this.activeId});

  final List<WorkspaceTab> tabs;
  final String? activeId;

  WorkspaceTab? get active => tabs.where((t) => t.id == activeId).firstOrNull;

  /// The data source of the active tab, if it has one.
  ConnectionProfile? get activeProfile => switch (active) {
    ConnectionTab(:final profile) => profile,
    SettingsTab() || null => null,
  };
}

final workspaceProvider = NotifierProvider<WorkspaceNotifier, Workspace>(
  WorkspaceNotifier.new,
);

/// The open tabs are saved on every change and opened again in the next
/// session (`docs/architecture/003-state.md#session`).
class WorkspaceNotifier extends Notifier<Workspace> {
  int _lastId = 0;

  static const _activeKey = 'session.active_tab';

  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Workspace build() {
    final profiles = {for (final p in ref.read(profilesProvider)) p.id: p};
    final tabs = [
      for (final saved in _db.sessionTabs()) ?_restore(saved, profiles),
    ];
    for (final tab in tabs) {
      final n = int.tryParse(tab.id.substring(_idPrefix.length)) ?? 0;
      if (n > _lastId) _lastId = n;
    }
    final active = _db.setting(_activeKey);
    listenSelf((_, workspace) => _save(workspace));
    return Workspace(
      tabs: tabs,
      activeId: tabs.any((t) => t.id == active) ? active : tabs.firstOrNull?.id,
    );
  }

  /// [saved] as a tab, or null when its data source was removed.
  WorkspaceTab? _restore(
    SessionTab saved,
    Map<String, ConnectionProfile> profiles,
  ) {
    if (!saved.id.startsWith(_idPrefix)) return null;
    final profile = profiles[saved.profileId];
    return switch (saved.kind) {
      SessionTabKind.console when profile != null => ConsoleTab(
        id: saved.id,
        profile: profile,
        number: saved.number ?? 1,
      ),
      SessionTabKind.queryConsole when profile != null && saved.table != null =>
        ConsoleTab(
          id: saved.id,
          profile: profile,
          target: (
            kind: TableConsole.queries,
            table: saved.table!,
            schema: saved.schema,
          ),
        ),
      SessionTabKind.table when profile != null && saved.table != null =>
        TableTab(
          id: saved.id,
          profile: profile,
          table: saved.table!,
          schema: saved.schema,
        ),
      SessionTabKind.settings => SettingsTab(id: saved.id),
      SessionTabKind.console ||
      SessionTabKind.table ||
      SessionTabKind.queryConsole => null,
    };
  }

  void _save(Workspace workspace) {
    _db.saveSessionTabs([
      for (final tab in workspace.tabs)
        ?switch (tab) {
          ConsoleTab(:final profile, :final number, target: null) => SessionTab(
            id: tab.id,
            kind: SessionTabKind.console,
            profileId: profile.id,
            number: number,
          ),
          ConsoleTab(
            :final profile,
            target: (:final kind, :final table, :final schema)?,
          ) =>
            switch (kind) {
              TableConsole.queries => SessionTab(
                id: tab.id,
                kind: SessionTabKind.queryConsole,
                profileId: profile.id,
                table: table,
                schema: schema,
              ),
              // Panels of a table tab, never tabs.
              TableConsole.ddl || TableConsole.changes => null,
            },
          TableTab(:final profile, :final table, :final schema) => SessionTab(
            id: tab.id,
            kind: SessionTabKind.table,
            profileId: profile.id,
            table: table,
            schema: schema,
          ),
          SettingsTab() => SessionTab(
            id: tab.id,
            kind: SessionTabKind.settings,
          ),
        },
    ]);
    _db.setSetting(_activeKey, workspace.activeId ?? '');
  }

  ConsoleTab openConsole(ConnectionProfile profile) {
    final number =
        state.tabs
            .whereType<ConsoleTab>()
            .where((t) => t.profile.id == profile.id && t.target == null)
            .fold(0, (max, t) => t.number > max ? t.number : max) +
        1;
    final tab = ConsoleTab(id: _nextId(), profile: profile, number: number);
    state = Workspace(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Shows [table]'s data, reusing its tab if it is already open.
  TableTab openTable(
    ConnectionProfile profile,
    String table, {
    String? schema,
  }) {
    final existing = state.tabs
        .whereType<TableTab>()
        .where(
          (t) =>
              t.profile.id == profile.id &&
              t.table == table &&
              t.schema == schema,
        )
        .firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = TableTab(
      id: _nextId(),
      profile: profile,
      table: table,
      schema: schema,
    );
    state = Workspace(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Shows the query console of [table], opening it if it is not.
  ConsoleTab openTableConsole(
    ConnectionProfile profile,
    String table, {
    String? schema,
  }) {
    final target = (kind: TableConsole.queries, table: table, schema: schema);
    final existing = state.tabs
        .whereType<ConsoleTab>()
        .where((t) => t.profile.id == profile.id && t.target == target)
        .firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = ConsoleTab(id: _nextId(), profile: profile, target: target);
    state = Workspace(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Puts [sql] at the end of the query console of [table], opening the
  /// console if it is not; the console comes to the front.
  ConsoleTab appendToTableConsole(
    ConnectionProfile profile,
    String table,
    String sql, {
    String? schema,
  }) {
    final tab = openTableConsole(profile, table, schema: schema);
    ref.read(consoleAppendsProvider(tab.id).notifier).append(sql);
    return tab;
  }

  /// Shows the settings, reusing their tab if it is already open.
  SettingsTab openSettings() {
    final existing = state.tabs.whereType<SettingsTab>().firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = SettingsTab(id: _nextId());
    state = Workspace(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  void activate(String id) {
    if (state.tabs.any((t) => t.id == id)) {
      state = Workspace(tabs: state.tabs, activeId: id);
    }
  }

  /// Closes a tab and its connection; the neighbour on the left (or the
  /// new first tab) becomes active.
  void close(String id) {
    final index = state.tabs.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final tabs = [...state.tabs]..removeAt(index);
    final activeId = state.activeId != id
        ? state.activeId
        : tabs.isEmpty
        ? null
        : tabs[index == 0 ? 0 : index - 1].id;
    state = Workspace(tabs: tabs, activeId: activeId);
    ref.invalidate(queryTabProvider(id));
    for (final kind in TableConsole.values) {
      ref.invalidate(queryTabProvider(panelQueryTabId(id, kind)));
    }
  }

  /// Moves a tab so that it ends at [index] in the tab order.
  void move(String id, int index) {
    final from = state.tabs.indexWhere((t) => t.id == id);
    if (from < 0) return;
    final tabs = [...state.tabs];
    final tab = tabs.removeAt(from);
    final to = index.clamp(0, tabs.length);
    if (to == from) return;
    tabs.insert(to, tab);
    state = Workspace(tabs: tabs, activeId: state.activeId);
  }

  /// Activates the tab [offset] positions away, wrapping around.
  void cycle(int offset) {
    final tabs = state.tabs;
    if (tabs.isEmpty) return;
    final index = tabs.indexWhere((t) => t.id == state.activeId);
    final next = (index + offset) % tabs.length;
    activate(tabs[next < 0 ? next + tabs.length : next].id);
  }

  static const _idPrefix = 'tab-';

  String _nextId() => '$_idPrefix${++_lastId}';
}
