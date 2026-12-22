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
sealed class const WorkspaceTab({required final String id}) {}

/// A tab that works on one data source.
sealed class const ConnectionTab({
  required super.id,
  required final ConnectionProfile profile,
}) extends WorkspaceTab {
  /// What the tab is called, in any interface language.
  String get title;
}

/// What a console opened for a table holds. The DDL and the changes are
/// panels of the table tab ([panelQueryTabId]); the queries a tab of their
/// own.
enum TableConsole({
  /// A query the console runs is taken to change the table's rows, so its
  /// table tab reads them again ([tableWritesProvider]).
  required final bool writesTable,
}) {
  /// The statements that create the table.
  ddl(writesTable: false),

  /// The statements that write the table tab's pending changes.
  changes(writesTable: true),

  /// Queries on the table, taken from its history.
  queries(writesTable: false),
}

/// The table a console was opened for, and what it holds.
typedef ConsoleTarget = ({TableConsole kind, String table, String? schema});

final class const ConsoleTab({
  required super.id,
  required super.profile,

  /// Consoles of their own on the same profile are numbered from 1.
  final int number = 1,

  /// Null for a console of its own.
  final ConsoleTarget? target,

  /// The SQL file the console edits, as an absolute path; null for a
  /// console whose text lives only in the session. Never with [target].
  final String? file,
}) extends ConnectionTab {
  /// A console opened for a table is named after the table here; the tabs
  /// add what it holds, in the interface language.
  @override
  String get title => switch ((target, file)) {
    ((:final table, :final schema, kind: _), _) =>
      schema == null ? table : '$schema.$table',
    (null, final file?) => fileName(file),
    (null, null) => number == 1 ? profile.name : '${profile.name} ($number)',
  };
}

/// The last part of [path].
String fileName(String path) => path.split(RegExp(r'[/\\]')).last;

final class const TableTab({
  required super.id,
  required super.profile,
  required final String table,
  final String? schema,
}) extends ConnectionTab {
  @override
  String get title => schema == null ? table : '$schema.$table';
}

/// A form of a data source's file, shown with its records.
final class const FormTab({
  required super.id,
  required super.profile,
  required final String form,

  /// A condition its records were opened with, in Access SQL (OpenForm's
  /// WhereCondition); null for all of them.
  final String? filter,
}) extends ConnectionTab {
  @override
  String get title => form;
}

/// A report of a data source's file, shown as the pages it prints.
final class const ReportTab({
  required super.id,
  required super.profile,
  required final String report,
}) extends ConnectionTab {
  @override
  String get title => report;
}

/// A VBA module of a data source's file, shown as its source; VBA is never
/// run.
final class const ModuleTab({
  required super.id,
  required super.profile,
  required final String module,

  /// The procedure to show first; null for the top.
  final String? procedure,
}) extends ConnectionTab {
  @override
  String get title => module;
}

/// The item of a table a structure tab was opened for.
typedef StructureTarget = ({StructureKind kind, String name});

/// A table's structure editor, opened for the table or for one of its
/// items, which it shows first. The tab's query tab ([queryTabProvider])
/// runs its changes.
final class const StructureTab({
  required super.id,
  required super.profile,
  required final String table,
  final String? schema,

  /// The item shown first; null for the table itself.
  final StructureTarget? target,
}) extends ConnectionTab {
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
sealed class const StructureRequest();

/// Adds an item of [kind], for [column] when given.
final class const AddStructureItem(
  final StructureKind kind, {
  final String? column,
}) extends StructureRequest {}

/// Puts the keyboard into the name of [target], or of the table when null.
final class const RenameStructureItem(final StructureTarget? target)
    extends StructureRequest;

/// Removes [target].
final class const DropStructureItem(final StructureTarget target)
    extends StructureRequest;

/// The requests to the structure tab of an id, until its editor has read
/// the table and takes them. Apart from the tab, which the session saves:
/// each is carried out once, not on every start.
final structureRequestsProvider = NotifierProvider.autoDispose
    .family<StructureRequestsNotifier, List<StructureRequest>, String>(
      StructureRequestsNotifier.new,
    );

class StructureRequestsNotifier(final String tabId)
    extends Notifier<List<StructureRequest>> {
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
final class const SettingsTab({required super.id}) extends WorkspaceTab;

/// Text for a console's editor: added at its end, or put in place of its
/// text.
typedef ConsoleEdit = ({String sql, bool replace});

/// Edits for a console's editor, by console id: they reach the console
/// that reads them at once, and wait for one while none does (a tab not
/// shown yet has no editor).
final consoleInboxProvider = Provider.autoDispose.family<ConsoleInbox, String>((
  ref,
  tabId,
) {
  ref.keepWhileTabOpen(tabId);
  return ConsoleInbox();
});

final class ConsoleInbox() {
  final _waiting = <ConsoleEdit>[];
  void Function(ConsoleEdit edit)? _reader;

  /// The edits no console has read yet.
  List<ConsoleEdit> get waiting => List.unmodifiable(_waiting);

  void append(String sql) => _send((sql: sql, replace: false));

  void replace(String sql) => _send((sql: sql, replace: true));

  void _send(ConsoleEdit edit) {
    if (_reader case final reader?) {
      reader(edit);
    } else {
      _waiting.add(edit);
    }
  }

  /// Hands [reader] the waiting edits, then every later one until
  /// [detach].
  void attach(void Function(ConsoleEdit edit) reader) {
    _reader = reader;
    final waiting = [..._waiting];
    _waiting.clear();
    waiting.forEach(reader);
  }

  void detach(void Function(ConsoleEdit edit) reader) {
    if (_reader == reader) _reader = null;
  }
}

/// A table of a data source.
typedef TableRef = ({ProfileId profileId, String? schema, String table});

/// Grows each time a console writes to a table: a tab showing the table
/// reads its rows again. A table no tab shows needs no count.
final tableWritesProvider = NotifierProvider.autoDispose
    .family<TableWrites, int, TableRef>(TableWrites.new);

class TableWrites(final TableRef table) extends Notifier<int> {
  @override
  int build() => 0;

  void wrote() => state++;
}

class const Workspace({
  /// The pinned tabs come first.
  final List<WorkspaceTab> tabs = const [],
  final String? activeId,

  /// The ids of the pinned tabs: a pinned tab has no close button, and
  /// closing several tabs at once leaves it open.
  final Set<String> pinned = const {},

  /// A closed tab can be opened again.
  final bool canReopen = false,
}) {
  WorkspaceTab? get active => tabs.where((t) => t.id == activeId).firstOrNull;

  bool isPinned(String id) => pinned.contains(id);

  /// The tabs [how] closes, from tab [id].
  Set<String> closedBy(TabClosing how, String id) {
    final index = tabs.indexWhere((t) => t.id == id);
    return switch (how) {
      .tab => {id},
      .others => {
        for (final t in tabs)
          if (t.id != id && !isPinned(t.id)) t.id,
      },
      .all => {
        for (final t in tabs)
          if (!isPinned(t.id)) t.id,
      },
      .after => {
        if (index >= 0)
          for (final t in tabs.skip(index + 1))
            if (!isPinned(t.id)) t.id,
      },
    };
  }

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

/// Which tabs a close command closes, from a given tab; pinned tabs stay
/// open but for the given one.
enum TabClosing() {
  tab,
  others,
  all,

  /// Those after it: below it in the column, to its right in the row.
  after,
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
class WorkspaceNotifier() extends Notifier<Workspace> {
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
      .console when profile != null => ConsoleTab(
        id: saved.id,
        profile: profile,
        number: saved.number ?? 1,
      ),
      .sqlFile when profile != null && saved.table != null => ConsoleTab(
        id: saved.id,
        profile: profile,
        file: saved.table,
      ),
      .queryConsole when profile != null && saved.table != null => ConsoleTab(
        id: saved.id,
        profile: profile,
        target: (kind: .queries, table: saved.table!, schema: saved.schema),
      ),
      .table when profile != null && saved.table != null => TableTab(
        id: saved.id,
        profile: profile,
        table: saved.table!,
        schema: saved.schema,
      ),
      .structure when profile != null && saved.table != null => StructureTab(
        id: saved.id,
        profile: profile,
        table: saved.table!,
        schema: saved.schema,
        target: decodeStructureTarget(saved.target),
      ),
      .form when profile != null && saved.table != null => FormTab(
        id: saved.id,
        profile: profile,
        form: saved.table!,
        filter: saved.target,
      ),
      .report when profile != null && saved.table != null => ReportTab(
        id: saved.id,
        profile: profile,
        report: saved.table!,
      ),
      .module when profile != null && saved.table != null => ModuleTab(
        id: saved.id,
        profile: profile,
        module: saved.table!,
        procedure: saved.target,
      ),
      .settings => SettingsTab(id: saved.id),
      .console ||
      .sqlFile ||
      .table ||
      .queryConsole ||
      .structure ||
      .form ||
      .report ||
      .module => null,
    };
  }

  void _save(Workspace workspace) {
    _db.saveSessionTabs([
      for (final tab in workspace.tabs)
        ?_sessionTab(tab, pinned: workspace.isPinned(tab.id)),
    ]);
    _db.setSetting(_activeKey, workspace.activeId ?? '');
  }

  SessionTab? _sessionTab(
    WorkspaceTab tab, {
    required bool pinned,
  }) => switch (tab) {
    ConsoleTab(:final profile, target: null, file: final file?) => SessionTab(
      id: tab.id,
      kind: .sqlFile,
      profileId: profile.id,
      table: file,
      pinned: pinned,
    ),
    ConsoleTab(:final profile, :final number, target: null) => SessionTab(
      id: tab.id,
      kind: .console,
      profileId: profile.id,
      number: number,
      pinned: pinned,
    ),
    ConsoleTab(
      :final profile,
      target: (:final kind, :final table, :final schema)?,
    ) =>
      switch (kind) {
        .queries => SessionTab(
          id: tab.id,
          kind: .queryConsole,
          profileId: profile.id,
          table: table,
          schema: schema,
          pinned: pinned,
        ),
        // Panels of a table tab, never tabs.
        .ddl || .changes => null,
      },
    TableTab(:final profile, :final table, :final schema) => SessionTab(
      id: tab.id,
      kind: .table,
      profileId: profile.id,
      table: table,
      schema: schema,
      pinned: pinned,
    ),
    StructureTab(:final profile, :final table, :final schema) => SessionTab(
      id: tab.id,
      kind: .structure,
      profileId: profile.id,
      table: table,
      schema: schema,
      target: encodeStructureTarget(tab.target),
      pinned: pinned,
    ),
    ReportTab(:final profile, :final report) => SessionTab(
      id: tab.id,
      kind: .report,
      profileId: profile.id,
      table: report,
      pinned: pinned,
    ),
    ModuleTab(:final profile, :final module, :final procedure) => SessionTab(
      id: tab.id,
      kind: .module,
      profileId: profile.id,
      table: module,
      target: procedure,
      pinned: pinned,
    ),
    FormTab(:final profile, :final form, :final filter) => SessionTab(
      id: tab.id,
      kind: .form,
      profileId: profile.id,
      table: form,
      target: filter,
      pinned: pinned,
    ),
    SettingsTab() => SessionTab(id: tab.id, kind: .settings, pinned: pinned),
  };

  /// Opens a console on [profile]; its queries run in [schema], or in the
  /// profile's own one when null.
  /// Opens a new console of [profile], on [schema], with [sql] as its text.
  ConsoleTab openConsole(
    ConnectionProfile profile, {
    String? schema,
    String? sql,
  }) {
    final tab = ConsoleTab(
      id: _nextId(),
      profile: profile,
      number: _nextConsoleNumber(profile),
    );
    final workspace = state._copyWith(
      tabs: [...state.tabs, tab],
      activeId: tab.id,
    );
    if (schema != null || sql != null) {
      // The row first: the tab's view reads its schema and text when it is
      // built.
      _save(workspace);
      if (schema != null) _db.saveConsoleSchema(tab.id, schema);
      if (sql != null) {
        _db.saveConsoleDraft(tab.id, (
          sql: sql,
          selectionStart: 0,
          selectionEnd: 0,
        ));
      }
    }
    state = workspace;
    return tab;
  }

  /// Shows report [report] of [profile]'s file, reusing its tab if it is
  /// open.
  ReportTab openReport(ConnectionProfile profile, String report) {
    final existing = state.tabs
        .whereType<ReportTab>()
        .where((t) => t.profile.id == profile.id && t.report == report)
        .firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = ReportTab(id: _nextId(), profile: profile, report: report);
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Shows VBA module [module] of [profile]'s file at [procedure], reusing
  /// its tab if it is open.
  ModuleTab openModule(
    ConnectionProfile profile,
    String module, {
    String? procedure,
  }) {
    final existing = state.tabs
        .whereType<ModuleTab>()
        .where((t) => t.profile.id == profile.id && t.module == module)
        .firstOrNull;
    final tab = ModuleTab(
      id: existing?.id ?? _nextId(),
      profile: profile,
      module: module,
      procedure: procedure ?? existing?.procedure,
    );
    state = state._copyWith(
      tabs: [
        for (final t in state.tabs) t.id == tab.id ? tab : t,
        if (existing == null) tab,
      ],
      activeId: tab.id,
    );
    return tab;
  }

  /// Shows form [form] of [profile]'s file, reusing its tab if it is open;
  /// a new tab shows the records [filter] picks.
  FormTab openForm(ConnectionProfile profile, String form, {String? filter}) {
    final existing = state.tabs
        .whereType<FormTab>()
        .where((t) => t.profile.id == profile.id && t.form == form)
        .firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = FormTab(
      id: _nextId(),
      profile: profile,
      form: form,
      filter: filter,
    );
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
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
    ref.read(consoleInboxProvider(tab.id)).append(sql);
    return tab;
  }

  /// Moves console [id] to [profile]: a console of its own becomes a new tab
  /// in its place, with its text and its file. A new tab, since its connection, schema
  /// and result belong to the data source; nothing else of it carries over.
  ConsoleTab? changeConsoleSource(String id, ConnectionProfile profile) {
    final index = state.tabs.indexWhere((t) => t.id == id);
    if (index < 0) return null;
    final old = state.tabs[index];
    if (old is! ConsoleTab || old.target != null) return null;
    if (old.profile.id == profile.id) return old;
    // The last keystrokes may still wait to be written to the old row.
    ref.read(sessionWriterProvider).flush();
    final draft = _db.consoleDraft(id);
    final tab = ConsoleTab(
      id: _nextId(),
      profile: profile,
      number: _nextConsoleNumber(profile),
      file: old.file,
    );
    final workspace = state._copyWith(
      tabs: [...state.tabs]..[index] = tab,
      activeId: state.activeId == id ? tab.id : null,
      pinned: state.isPinned(id)
          ? {...state.pinned.where((p) => p != id), tab.id}
          : null,
    );
    // The row first, which the draft is written into.
    _save(workspace);
    if (draft != null) _db.saveConsoleDraft(tab.id, draft);
    state = workspace;
    return tab;
  }

  /// Shows SQL file [path] in a console on [profile], reusing its tab if it
  /// is open on any data source. The console reads the file when it is
  /// built.
  ConsoleTab openSqlFile(ConnectionProfile profile, String path) {
    final existing = state.tabs
        .whereType<ConsoleTab>()
        .where((t) => t.file == path)
        .firstOrNull;
    if (existing != null) {
      activate(existing.id);
      return existing;
    }
    final tab = ConsoleTab(id: _nextId(), profile: profile, file: path);
    state = state._copyWith(tabs: [...state.tabs, tab], activeId: tab.id);
    return tab;
  }

  /// Has console [id] edit file [path] from now on, keeping the tab and its
  /// text, which was saved there. Another tab on the same file closes: the
  /// two would save over each other.
  void setConsoleFile(String id, String path) {
    final index = state.tabs.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final old = state.tabs[index];
    if (old is! ConsoleTab || old.target != null || old.file == path) return;
    _close({
      for (final t in state.tabs)
        if (t is ConsoleTab && t.file == path) t.id,
    });
    state = state._copyWith(
      tabs: [
        for (final t in state.tabs)
          t.id == id ? ConsoleTab(id: id, profile: old.profile, file: path) : t,
      ],
    );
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

  /// Closes the tabs [how] closes from tab [id] ([Workspace.closedBy]).
  void closeBy(TabClosing how, String id) => _close(
    state.closedBy(how, id),
    activeId: switch (how) {
      .others || .after => id,
      .tab || .all => null,
    },
  );

  /// Closes every tab but [id] and the pinned ones.
  void closeOthers(String id) => closeBy(.others, id);

  /// Closes every tab but the pinned ones.
  void closeAll() => _close({
    for (final t in state.tabs)
      if (!state.isPinned(t.id)) t.id,
  });

  /// Closes the tabs after [id] (below it in the column, to its right in
  /// the row), but the pinned ones.
  void closeAfter(String id) => closeBy(.after, id);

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
  void closeTable(TableRef table) => _closeTables((t) => t == table);

  /// [closeTable] for every table of [schema], which is gone.
  void closeSchema(ProfileId profileId, String schema) =>
      _closeTables((t) => t.profileId == profileId && t.schema == schema);

  void _closeTables(bool Function(TableRef table) gone) {
    bool shows(WorkspaceTab tab) => switch (tab) {
      TableTab(:final profile, table: final name, :final schema) ||
      StructureTab(
        :final profile,
        table: final name,
        :final schema,
      ) => gone((profileId: profile.id, schema: schema, table: name)),
      ConsoleTab() ||
      FormTab() ||
      ReportTab() ||
      ModuleTab() ||
      SettingsTab() => false,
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
        ConsoleTab(:final profile, target: null, file: null)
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
      (a.file != null && a.file == b.file) ||
          (a.target != null &&
              a.profile.id == b.profile.id &&
              a.target == b.target),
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

  /// Moves tabs [ids], which are not pinned, so that they start at [index]
  /// of the tab order without them, in their order.
  void moveAll(List<String> ids, int index) {
    final moved = [
      for (final t in state.tabs)
        if (ids.contains(t.id) && !state.isPinned(t.id)) t,
    ];
    if (moved.isEmpty) return;
    final tabs = [
      for (final t in state.tabs)
        if (!moved.contains(t)) t,
    ];
    tabs.insertAll(index.clamp(state.pinned.length, tabs.length), moved);
    if (tabs.indexed.every((e) => identical(e.$2, state.tabs[e.$1]))) return;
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
          .where(
            (t) =>
                t.profile.id == profile.id &&
                t.target == null &&
                t.file == null,
          )
          .fold(0, (max, t) => t.number > max ? t.number : max) +
      1;

  static const _idPrefix = 'tab-';

  String _nextId() => '$_idPrefix${++_lastId}';
}
