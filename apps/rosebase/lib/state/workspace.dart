import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/structure/table_structure.dart';
import '../storage/app_database.dart';
import 'profiles.dart';
import 'query_tab.dart';
import 'session.dart';
import 'tab_lifetime.dart';

/// An open tab: a query console, a table's data, a table's structure or
/// the settings.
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

/// The item of a table a structure tab was opened for.
typedef StructureTarget = ({StructureKind kind, String name});

/// A table's structure editor, opened for the table or for one of its
/// items, which it shows first. The tab's query tab ([queryTabProvider])
/// runs its changes.
final class StructureTab extends ConnectionTab {
  const StructureTab({
    required super.id,
    required super.profile,
    required this.table,
    this.schema,
    this.target,
  });

  final String table;
  final String? schema;

  /// The item shown first; null for the table itself.
  final StructureTarget? target;

  @override
  String get title => schema == null ? table : '$schema.$table';

  StructureTab copyWith({String? table, StructureTarget? Function()? target}) =>
      StructureTab(
        id: id,
        profile: profile,
        table: table ?? this.table,
        schema: schema,
        target: target == null ? this.target : target(),
      );
}

/// What a structure tab is asked to do with its table once it is read. Only
/// the tab's pending changes are affected, never the database.
sealed class StructureRequest {
  const StructureRequest();
}

/// Adds an item of [kind], for [column] when given.
final class AddStructureItem extends StructureRequest {
  const AddStructureItem(this.kind, {this.column});

  final StructureKind kind;
  final String? column;
}

/// Puts the keyboard into the name of [target], or of the table when null.
final class RenameStructureItem extends StructureRequest {
  const RenameStructureItem(this.target);

  final StructureTarget? target;
}

/// Removes [target].
final class DropStructureItem extends StructureRequest {
  const DropStructureItem(this.target);

  final StructureTarget target;
}

/// The requests to the structure tab of an id, until its editor has read
/// the table and takes them. Apart from the tab, which the session saves:
/// each is carried out once, not on every start.
final structureRequestsProvider = NotifierProvider.autoDispose
    .family<StructureRequestsNotifier, List<StructureRequest>, String>(
      StructureRequestsNotifier.new,
    );

class StructureRequestsNotifier extends Notifier<List<StructureRequest>> {
  StructureRequestsNotifier(this.tabId);

  final String tabId;

  @override
  List<StructureRequest> build() {
    ref.keepWhileTabOpen(tabId);
    return const [];
  }

  void add(StructureRequest request) => state = [...state, request];

  /// The requests, which are then gone.
  List<StructureRequest> take() {
    final taken = state;
    if (taken.isNotEmpty) state = const [];
    return taken;
  }
}

/// [target] as the session saves it.
String? encodeStructureTarget(StructureTarget? target) =>
    target == null ? null : '${target.kind.name}:${target.name}';

StructureTarget? decodeStructureTarget(String? text) {
  if (text == null) return null;
  final colon = text.indexOf(':');
  if (colon < 0) return null;
  final kind = StructureKind.values.asNameMap()[text.substring(0, colon)];
  return kind == null ? null : (kind: kind, name: text.substring(colon + 1));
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
final consoleAppendsProvider = NotifierProvider.autoDispose
    .family<ConsoleAppends, List<ConsoleEdit>, String>(ConsoleAppends.new);

class ConsoleAppends extends Notifier<List<ConsoleEdit>> {
  ConsoleAppends(this.tabId);

  final String tabId;

  @override
  List<ConsoleEdit> build() {
    ref.keepWhileTabOpen(tabId);
    return const [];
  }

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
/// reads its rows again. A table no tab shows needs no count.
final tableWritesProvider = NotifierProvider.autoDispose
    .family<TableWrites, int, TableRef>(TableWrites.new);

class TableWrites extends Notifier<int> {
  TableWrites(this.table);

  final TableRef table;

  @override
  int build() => 0;

  void wrote() => state++;
}

class Workspace {
  const Workspace({
    this.tabs = const [],
    this.activeId,
    this.pinned = const {},
    this.canReopen = false,
  });

  /// The pinned tabs come first.
  final List<WorkspaceTab> tabs;
  final String? activeId;

  /// The ids of the pinned tabs: a pinned tab has no close button, and
  /// closing several tabs at once leaves it open.
  final Set<String> pinned;

  /// A closed tab can be opened again.
  final bool canReopen;

  WorkspaceTab? get active => tabs.where((t) => t.id == activeId).firstOrNull;

  bool isPinned(String id) => pinned.contains(id);

  Workspace _copyWith({
    List<WorkspaceTab>? tabs,
    String? activeId,
    Set<String>? pinned,
    bool? canReopen,
  }) => Workspace(
    tabs: tabs ?? this.tabs,
    activeId: activeId ?? this.activeId,
    pinned: pinned ?? this.pinned,
    canReopen: canReopen ?? this.canReopen,
  );

  /// The data source of the active tab, if it has one.
  ConnectionProfile? get activeProfile => switch (active) {
    ConnectionTab(:final profile) => profile,
    SettingsTab() || null => null,
  };
}

final workspaceProvider = NotifierProvider<WorkspaceNotifier, Workspace>(
  WorkspaceNotifier.new,
);

/// A closed tab, kept to open it again where it was, with what its
/// session row held: the row goes when the tab closes.
typedef _ClosedTab = ({
  WorkspaceTab tab,
  int index,
  bool pinned,
  ConsoleDraft? draft,
  String? consoleSchema,
  ({String where, String orderBy})? filter,
});

/// The open tabs are saved on every change and opened again in the next
/// session (`docs/architecture/003-state.md#session`).
class WorkspaceNotifier extends Notifier<Workspace> {
  int _lastId = 0;

  /// The closed tabs of this session, the last closed at the end.
  final _closed = <_ClosedTab>[];

  /// The most closed tabs kept to open again.
  static const closedLimit = 30;

  static const _activeKey = 'session.active_tab';

  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Workspace build() {
    final profiles = {for (final p in ref.read(profilesProvider)) p.id: p};
    final saved = _db.sessionTabs();
    final pinned = {
      for (final s in saved)
        if (s.pinned) s.id,
    };
    final restored = [for (final s in saved) ?_restore(s, profiles)];
    // Pinned first, whatever order the rows were in.
    final tabs = [
      ...restored.where((t) => pinned.contains(t.id)),
      ...restored.where((t) => !pinned.contains(t.id)),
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
      pinned: {
        for (final t in tabs)
          if (pinned.contains(t.id)) t.id,
      },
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
      SessionTabKind.structure when profile != null && saved.table != null =>
        StructureTab(
          id: saved.id,
          profile: profile,
          table: saved.table!,
          schema: saved.schema,
          target: decodeStructureTarget(saved.target),
        ),
      SessionTabKind.settings => SettingsTab(id: saved.id),
      SessionTabKind.console ||
      SessionTabKind.table ||
      SessionTabKind.queryConsole ||
      SessionTabKind.structure => null,
    };
  }

  void _save(Workspace workspace) {
    _db.saveSessionTabs([
      for (final tab in workspace.tabs)
        ?_sessionTab(tab, pinned: workspace.isPinned(tab.id)),
    ]);
    _db.setSetting(_activeKey, workspace.activeId ?? '');
  }

  SessionTab? _sessionTab(WorkspaceTab tab, {required bool pinned}) =>
      switch (tab) {
        ConsoleTab(:final profile, :final number, target: null) => SessionTab(
          id: tab.id,
          kind: SessionTabKind.console,
          profileId: profile.id,
          number: number,
          pinned: pinned,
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
              pinned: pinned,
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
          pinned: pinned,
        ),
        StructureTab(:final profile, :final table, :final schema) => SessionTab(
          id: tab.id,
          kind: SessionTabKind.structure,
          profileId: profile.id,
          table: table,
          schema: schema,
          target: encodeStructureTarget(tab.target),
          pinned: pinned,
        ),
        SettingsTab() => SessionTab(
          id: tab.id,
          kind: SessionTabKind.settings,
          pinned: pinned,
        ),
      };

  /// Opens a console on [profile]; its queries run in [schema], or in the
  /// profile's own one when null.
  ConsoleTab openConsole(ConnectionProfile profile, {String? schema}) {
    final tab = ConsoleTab(
      id: _nextId(),
      profile: profile,
      number: _nextConsoleNumber(profile),
    );
    final workspace = state._copyWith(
      tabs: [...state.tabs, tab],
      activeId: tab.id,
    );
    if (schema != null) {
      // The row first: the tab's view reads its schema when it is built.
      _save(workspace);
      _db.saveConsoleSchema(tab.id, schema);
    }
    state = workspace;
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
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Shows the structure of [table], with [target] chosen in it. A table
  /// has one structure tab: one already open is shown, its changes kept,
  /// and [target] is chosen in it.
  StructureTab openStructure(
    ConnectionProfile profile,
    String table, {
    String? schema,
    StructureTarget? target,
  }) {
    final existing = state.tabs
        .whereType<StructureTab>()
        .where(
          (t) =>
              t.profile.id == profile.id &&
              t.table == table &&
              t.schema == schema,
        )
        .firstOrNull;
    if (existing != null) {
      // A new tab object even for the same target: its editor chooses the
      // target again on every request.
      final shown = target == null
          ? existing
          : existing.copyWith(target: () => target);
      state = state._copyWith(
        tabs: [for (final t in state.tabs) identical(t, existing) ? shown : t],
        activeId: existing.id,
      );
      return shown;
    }
    final tab = StructureTab(
      id: _nextId(),
      profile: profile,
      table: table,
      schema: schema,
      target: target,
    );
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Shows the structure of [table] and carries out [request] in it.
  StructureTab requestStructure(
    ConnectionProfile profile,
    String table,
    StructureRequest request, {
    String? schema,
  }) {
    final tab = openStructure(profile, table, schema: schema);
    ref.read(structureRequestsProvider(tab.id).notifier).add(request);
    return tab;
  }

  /// Points structure tab [id] at what its table and target are called
  /// after its changes ran.
  void retargetStructure(
    String id, {
    required String table,
    required StructureTarget? target,
  }) {
    state = state._copyWith(
      tabs: [
        for (final t in state.tabs)
          if (t is StructureTab && t.id == id)
            t.copyWith(table: table, target: () => target)
          else
            t,
      ],
    );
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
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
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
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  void activate(String id) {
    if (state.tabs.any((t) => t.id == id)) {
      state = state._copyWith(activeId: id);
    }
  }

  /// Closes a tab and its connection; the neighbour on the left (or the
  /// new first tab) becomes active.
  void close(String id) => _close({id});

  /// Closes every tab but [id] and the pinned ones.
  void closeOthers(String id) => _close({
    for (final t in state.tabs)
      if (t.id != id && !state.isPinned(t.id)) t.id,
  }, activeId: id);

  /// Closes every tab but the pinned ones.
  void closeAll() => _close({
    for (final t in state.tabs)
      if (!state.isPinned(t.id)) t.id,
  });

  /// Closes the tabs after [id] (below it in the column, to its right in
  /// the row), but the pinned ones.
  void closeAfter(String id) {
    final index = state.tabs.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _close({
      for (final t in state.tabs.skip(index + 1))
        if (!state.isPinned(t.id)) t.id,
    }, activeId: id);
  }

  /// Closes [ids]; [activeId] becomes active if the active tab closes, or
  /// else the closest open tab on the left of it.
  void _close(Set<String> ids, {String? activeId}) {
    final old = state.tabs;
    if (!old.any((t) => ids.contains(t.id))) return;
    // A console's last keystrokes may still wait to be written to the row
    // that closing deletes.
    ref.read(sessionWriterProvider).flush();
    for (final (index, tab) in old.indexed) {
      if (!ids.contains(tab.id)) continue;
      _closed.add((
        tab: tab,
        index: index,
        pinned: state.isPinned(tab.id),
        draft: _db.consoleDraft(tab.id),
        consoleSchema: _db.consoleSchema(tab.id),
        filter: _db.tableFilter(tab.id),
      ));
    }
    if (_closed.length > closedLimit) {
      _closed.removeRange(0, _closed.length - closedLimit);
    }
    final tabs = [
      for (final t in old)
        if (!ids.contains(t.id)) t,
    ];
    var active = state.activeId;
    if (ids.contains(active)) {
      final index = old.indexWhere((t) => t.id == active);
      active =
          activeId ??
          old
              .take(index)
              .lastWhere(
                (t) => !ids.contains(t.id),
                orElse: () => tabs.isEmpty ? old[index] : tabs.first,
              )
              .id;
    }
    state = Workspace(
      tabs: tabs,
      activeId: tabs.isEmpty ? null : active,
      pinned: state.pinned.difference(ids),
      canReopen: true,
    );
    final lifetimes = ref.read(tabLifetimesProvider);
    ids.forEach(lifetimes.release);
  }

  /// Closes the tabs of [table], which is gone, pinned ones included, and
  /// forgets those closed before. Its consoles stay: they hold what the
  /// user wrote.
  void closeTable(TableRef table) {
    bool shows(WorkspaceTab tab) => switch (tab) {
      TableTab(:final profile, table: final name, :final schema) ||
      StructureTab(
        :final profile,
        table: final name,
        :final schema,
      ) => (profileId: profile.id, schema: schema, table: name) == table,
      ConsoleTab() || SettingsTab() => false,
    };
    _close({
      for (final t in state.tabs)
        if (shows(t)) t.id,
    });
    _closed.removeWhere((c) => shows(c.tab));
    state = state._copyWith(canReopen: _closed.isNotEmpty);
  }

  /// Opens the last closed tab again where it was, with a console's text
  /// and a table's filter. A tab whose data source is gone is skipped; one
  /// that is open again (its table, the settings) comes to the front.
  void reopenClosed() {
    final profiles = {for (final p in ref.read(profilesProvider)) p.id};
    while (_closed.isNotEmpty) {
      final closed = _closed.removeLast();
      final tab = closed.tab;
      if (tab is ConnectionTab && !profiles.contains(tab.profile.id)) {
        continue;
      }
      final open = state.tabs.where((t) => _sameContent(t, tab)).firstOrNull;
      if (open != null) {
        state = state._copyWith(
          activeId: open.id,
          canReopen: _closed.isNotEmpty,
        );
        return;
      }
      final reopened = switch (tab) {
        // Its number may have gone to a new console meanwhile.
        ConsoleTab(:final profile, target: null)
            when state.tabs.whereType<ConsoleTab>().any(
              (t) =>
                  t.profile.id == profile.id &&
                  t.target == null &&
                  t.number == tab.number,
            ) =>
          ConsoleTab(
            id: tab.id,
            profile: profile,
            number: _nextConsoleNumber(profile),
          ),
        _ => tab,
      };
      final pinnedCount = state.pinned.length;
      final index = closed.pinned
          ? closed.index.clamp(0, pinnedCount)
          : closed.index.clamp(pinnedCount, state.tabs.length);
      final workspace = Workspace(
        tabs: [...state.tabs]..insert(index, reopened),
        activeId: reopened.id,
        pinned: closed.pinned ? {...state.pinned, tab.id} : state.pinned,
        canReopen: _closed.isNotEmpty,
      );
      // The row first: the tab's view reads its text when it is built.
      _save(workspace);
      if (closed.draft case final draft?) _db.saveConsoleDraft(tab.id, draft);
      if (closed.consoleSchema case final schema?) {
        _db.saveConsoleSchema(tab.id, schema);
      }
      if (closed.filter case final filter?) {
        _db.saveTableFilter(tab.id, filter);
      }
      state = workspace;
      return;
    }
    state = state._copyWith(canReopen: false);
  }

  /// [a] and [b] show the same thing, which is open in one tab only.
  static bool _sameContent(WorkspaceTab a, WorkspaceTab b) => switch ((a, b)) {
    (TableTab a, TableTab b) =>
      a.profile.id == b.profile.id &&
          a.table == b.table &&
          a.schema == b.schema,
    (ConsoleTab a, ConsoleTab b) =>
      a.target != null && a.profile.id == b.profile.id && a.target == b.target,
    (StructureTab a, StructureTab b) =>
      a.profile.id == b.profile.id &&
          a.table == b.table &&
          a.schema == b.schema &&
          a.target == b.target,
    (SettingsTab(), SettingsTab()) => true,
    _ => false,
  };

  /// Pins [id]: it goes after the other pinned tabs.
  void pin(String id) {
    if (state.isPinned(id)) return;
    final pinnedCount = state.pinned.length;
    state = state._copyWith(pinned: {...state.pinned, id});
    move(id, pinnedCount);
  }

  /// Unpins [id]: it goes right after the tabs that stay pinned, which is
  /// where it is when it was the last of them.
  void unpin(String id) {
    if (!state.isPinned(id)) return;
    state = state._copyWith(pinned: {...state.pinned}..remove(id));
    move(id, state.pinned.length);
  }

  /// Unpins every tab; they stay where they are, first.
  void unpinAll() {
    if (state.pinned.isNotEmpty) state = state._copyWith(pinned: const {});
  }

  /// Moves a tab so that it ends at [index] in the tab order, within its
  /// group: the pinned tabs or the others.
  void move(String id, int index) {
    final from = state.tabs.indexWhere((t) => t.id == id);
    if (from < 0) return;
    final tabs = [...state.tabs];
    final tab = tabs.removeAt(from);
    final pinnedCount = state.pinned.length;
    final to = state.isPinned(id)
        ? index.clamp(0, pinnedCount - 1)
        : index.clamp(pinnedCount, tabs.length);
    if (to == from) return;
    tabs.insert(to, tab);
    state = state._copyWith(tabs: tabs);
  }

  /// Activates the tab [offset] positions away, wrapping around.
  void cycle(int offset) {
    final tabs = state.tabs;
    if (tabs.isEmpty) return;
    final index = tabs.indexWhere((t) => t.id == state.activeId);
    final next = (index + offset) % tabs.length;
    activate(tabs[next < 0 ? next + tabs.length : next].id);
  }

  int _nextConsoleNumber(ConnectionProfile profile) =>
      state.tabs
          .whereType<ConsoleTab>()
          .where((t) => t.profile.id == profile.id && t.target == null)
          .fold(0, (max, t) => t.number > max ? t.number : max) +
      1;

  static const _idPrefix = 'tab-';

  String _nextId() => '$_idPrefix${++_lastId}';
}
