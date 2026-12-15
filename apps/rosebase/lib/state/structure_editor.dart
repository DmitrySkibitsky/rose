import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/database_connection.dart';
import '../drivers/structure/structure_dialect.dart';
import '../drivers/structure/table_structure.dart';
import 'profiles.dart';
import 'query_tab.dart';
import 'schema_providers.dart';
import 'workspace.dart';

/// A node of the structure tree: the table (null) or an item, by its kind
/// and its place among the items of that kind.
typedef StructureNode = ({StructureKind kind, int index});

/// Why the changes did not run.
sealed class const StructureApplyError();

final class const StructureConnectFailed(
  /// Null when the connection gave no reason.
  final Object? error,
) extends StructureApplyError;

/// A statement failed. Where DDL is not transactional, the statements
/// before it, [applied], took effect.
final class const StructureStatementFailed(
  final SqlException error, {
  final List<String> applied = const [],
}) extends StructureApplyError {}

/// The connection was lost while the statements ran
/// (`docs/architecture/005-editing.md#broken-connections`).
final class const StructureConnectionLost(
  final ConnectionLost error, {

  /// Statements that took effect: where DDL is not transactional, those
  /// that ran before the loss.
  final List<String> applied = const [],

  /// What was running when the connection was lost and may or may not
  /// have taken effect: a statement, or the COMMIT of them all. Null when
  /// the server rolled everything back.
  final String? uncertain,

  /// Statements that did not run.
  final List<String> notRun = const [],
}) extends StructureApplyError {
  /// Nothing changed in the database.
  bool get unchanged => applied.isEmpty && uncertain == null;
}

class const StructureEditorState({
  required final StructureDialect dialect,

  /// The table as read, numbered ([TableStructure.numbered]); null while
  /// it is read.
  final TableStructure? original,

  /// The table with the editor's changes.
  final TableStructure? edited,
  final Object? loadError,

  /// Null for the table.
  final StructureNode? selected,

  /// What turns [original] into [edited].
  final List<String> statements = const [],

  /// The statements are running.
  final bool applying = false,
  final StructureApplyError? applyError,

  /// The name of what is selected is to get the keyboard.
  final bool renaming = false,
}) {
  bool get hasChanges => statements.isNotEmpty;

  String get script => dialect.script(statements);

  /// The selected item; null when the table is selected.
  StructureItem? get selectedItem => switch ((selected, edited)) {
    ((:final kind, :final index)?, final table?) =>
      table.itemsOf(kind).elementAtOrNull(index),
    _ => null,
  };

  /// The item of `kind` at `index` as read, null for an added one.
  StructureItem? originalOf(StructureItem item) =>
      switch ((item.origin, original)) {
        (final origin?, final table?) => table.byOrigin(item.kind, origin),
        _ => null,
      };

  StructureEditorState copyWith({
    TableStructure? Function()? original,
    TableStructure? Function()? edited,
    Object? Function()? loadError,
    StructureNode? Function()? selected,
    List<String>? statements,
    bool? applying,
    StructureApplyError? Function()? applyError,
    bool? renaming,
  }) => StructureEditorState(
    dialect: dialect,
    original: original == null ? this.original : original(),
    edited: edited == null ? this.edited : edited(),
    loadError: loadError == null ? this.loadError : loadError(),
    selected: selected == null ? this.selected : selected(),
    statements: statements ?? this.statements,
    applying: applying ?? this.applying,
    applyError: applyError == null ? this.applyError : applyError(),
    renaming: renaming ?? this.renaming,
  );
}

/// The structure editor of a [StructureTab], by the tab's id. Lives while
/// the tab's view does.
final structureEditorProvider = NotifierProvider.autoDispose
    .family<StructureEditorNotifier, StructureEditorState, String>(
      StructureEditorNotifier.new,
    );

class StructureEditorNotifier(final String tabId)
    extends Notifier<StructureEditorState> {
  StructureTab get _tab => ref
      .read(workspaceProvider)
      .tabs
      .whereType<StructureTab>()
      .firstWhere((t) => t.id == tabId);

  @override
  StructureEditorState build() {
    final tab = _tab;
    // Keeps the schema connection open without reading the table again
    // when it changes.
    ref.listen(schemaReaderProvider(tab.profile.id), (_, _) {});
    // The workspace shows this tab again for another target
    // ([WorkspaceNotifier.openStructure]): it is chosen, the changes kept.
    ref.listen(
      workspaceProvider.select(
        (w) => w.tabs.where((t) => t.id == tabId).firstOrNull,
      ),
      (_, next) {
        if (_retargeting || next is! StructureTab) return;
        if (next.target case final target?) _choose(target);
      },
    );
    ref.listen(structureRequestsProvider(tabId), (_, _) => _takeRequests());
    unawaited(Future.microtask(() => _load(initial: true)));
    return StructureEditorState(dialect: tab.profile.driver.structure);
  }

  /// Set while [apply] renames the tab's target: that is no request to
  /// choose it.
  bool _retargeting = false;

  /// The table is being read, which replaces the edited one.
  bool _loading = false;

  /// Carries out what the workspace asked for
  /// ([WorkspaceNotifier.requestStructure]). Requests made while the table
  /// is read or changed wait until that is done.
  void _takeRequests() {
    if (_loading || state.applying || state.edited == null) return;
    final requests = ref.read(structureRequestsProvider(tabId).notifier).take();
    for (final request in requests) {
      switch (request) {
        case AddStructureItem(:final kind, :final column):
          select(null);
          if (column != null) {
            _choose((kind: .column, name: column));
          }
          add(kind);
        case RenameStructureItem(:final target):
          if (target == null) {
            select(null);
          } else if (!_choose(target)) {
            continue;
          }
          state = state.copyWith(renaming: true);
        case DropStructureItem(:final target):
          if (_choose(target)) removeSelected();
      }
    }
  }

  /// The name's field has the keyboard ([StructureEditorState.renaming]).
  void renamingStarted() => state = state.copyWith(renaming: false);

  /// The item [target] names in [table]. The index of a key is listed among
  /// the indexes by the databases, but defined by the key of its name.
  static StructureItem? _named(TableStructure table, StructureTarget target) {
    StructureItem? find(StructureKind kind) =>
        table.itemsOf(kind).where((i) => i.name == target.name).firstOrNull;
    return find(target.kind) ??
        (target.kind == .tableIndex ? find(.key) : null);
  }

  /// Chooses the item [target] names in the table as read, wherever the
  /// changes moved or renamed it, or an added item of that name. False when
  /// there is none.
  bool _choose(StructureTarget target) {
    final original = state.original;
    final edited = state.edited;
    // While the table is read, the initial load chooses the tab's target.
    if (original == null || edited == null) return false;
    final read = _named(original, target);
    final item =
        switch (read?.origin) {
          final origin? => edited.byOrigin<StructureItem>(read!.kind, origin),
          null => null,
        } ??
        _named(edited, target);
    if (item == null) return false;
    select(_nodeOf(edited, item));
    return true;
  }

  static StructureNode _nodeOf(TableStructure table, StructureItem item) =>
      (kind: item.kind, index: table.itemsOf(item.kind).indexOf(item));

  /// Reads the table; the [initial] read chooses the tab's target, later
  /// ones the item at [keep].
  Future<void> _load({bool initial = false, StructureNode? keep}) async {
    final tab = _tab;
    _loading = true;
    try {
      final reader = await ref.read(
        schemaReaderProvider(tab.profile.id).future,
      );
      final table = (await reader.tableStructure(
        tab.table,
        schema: tab.schema,
      )).numbered();
      if (!ref.mounted) return;
      // The tab may have been shown for another target while it was read.
      final target = initial ? _tab.target : null;
      final item = target == null ? null : _named(table, target);

      state = state.copyWith(
        original: () => table,
        edited: () => table,
        loadError: () => null,
        statements: const [],
        selected: () => switch ((target, keep)) {
          (_?, _) => item == null ? null : _nodeOf(table, item),
          (_, (:final kind, :final index)?)
              when index < table.itemsOf(kind).length =>
            keep,
          _ => null,
        },
      );
    } on Exception catch (e) {
      if (ref.mounted) state = state.copyWith(loadError: () => e);
    } finally {
      _loading = false;
    }
    if (ref.mounted) _takeRequests();
  }

  /// Reads the table again, dropping the changes.
  Future<void> reload() => _load(keep: state.selected);

  void _edit(TableStructure edited, {StructureNode? Function()? selected}) {
    final original = state.original;
    if (original == null) return;
    state = state.copyWith(
      edited: () => edited,
      selected: selected,
      statements: state.dialect.alter(original, edited),
      applyError: () => null,
    );
  }

  void select(StructureNode? node) =>
      state = state.copyWith(selected: () => node);

  void updateTable(TableStructure Function(TableStructure table) change) {
    final table = state.edited;
    if (table != null) _edit(change(table));
  }

  /// Replaces the item at [node]. A renamed column is renamed in the keys,
  /// foreign keys and indexes that use it.
  void updateItem(StructureNode node, StructureItem item) {
    final table = state.edited;
    if (table == null) return;
    final items = [...table.itemsOf(node.kind)];
    final old = items[node.index];
    items[node.index] = item;
    var edited = table.withItems(node.kind, items);
    if (old is ColumnDef && item is ColumnDef && old.name != item.name) {
      edited = edited.withColumnReferencesRenamed({old.name: item.name});
    }
    _edit(edited);
  }

  /// Adds a new item of [kind] after the selected one of that kind, or at
  /// the end, and selects it.
  void add(StructureKind kind) {
    final table = state.edited;
    if (table == null) return;
    final dialect = state.dialect;
    final column = switch (state.selectedItem) {
      ColumnDef(:final name) => name,
      _ => null,
    };
    final item = switch (kind) {
      .column => ColumnDef(
        name: dialect.defaultName(table, kind),
        type: dialect.dataTypes.first,
      ),
      .key when table.primaryKey == null => KeyDef(
        name: dialect.defaultName(table, kind, base: 'pk'),
        primary: true,
        columns: [?column],
      ),
      .key => KeyDef(
        name: dialect.defaultName(table, kind, base: '${column ?? 'key'}_key'),
        columns: [?column],
      ),
      .foreignKey => ForeignKeyDef(
        name: dialect.defaultName(table, kind, base: '${column ?? 'fk'}_fk'),
        columns: [?column],
      ),
      .tableIndex => IndexDef(
        name: dialect.defaultName(
          table,
          kind,
          base: '${column ?? 'index'}_index',
        ),
        columns: [?column],
      ),
      .check => CheckDef(name: dialect.defaultName(table, kind)),
      .trigger => TriggerDef(name: dialect.defaultName(table, kind)),
    };
    final items = [...table.itemsOf(kind)];
    final index = switch (state.selected) {
      (kind: final k, :final index) when k == kind => index + 1,
      _ => items.length,
    };
    items.insert(index, item);
    _edit(
      table.withItems(kind, items),
      selected: () => (kind: kind, index: index),
    );
  }

  /// Removes the selected item; its neighbour is selected.
  void removeSelected() {
    final table = state.edited;
    final node = state.selected;
    if (table == null || node == null) return;
    final items = [...table.itemsOf(node.kind)]..removeAt(node.index);
    _edit(
      table.withItems(node.kind, items),
      selected: () => items.isEmpty
          ? null
          : (kind: node.kind, index: node.index.clamp(0, items.length - 1)),
    );
  }

  /// Adds a copy of the selected item after it, under a free name.
  void duplicateSelected() {
    final table = state.edited;
    final node = state.selected;
    final item = state.selectedItem;
    if (table == null || node == null || item == null) return;
    final copy = item
        .withOrigin(null)
        .renamed(
          state.dialect.defaultName(
            table,
            node.kind,
            base: item.name.isEmpty ? null : item.name,
          ),
        );
    final items = [...table.itemsOf(node.kind)]..insert(node.index + 1, copy);
    _edit(
      table.withItems(node.kind, items),
      selected: () => (kind: node.kind, index: node.index + 1),
    );
  }

  /// Moves the selected item [offset] places among its kind.
  void moveSelected(int offset) {
    final table = state.edited;
    final node = state.selected;
    if (table == null || node == null) return;
    final items = [...table.itemsOf(node.kind)];
    final to = node.index + offset;
    if (to < 0 || to >= items.length) return;
    items.insert(to, items.removeAt(node.index));
    _edit(
      table.withItems(node.kind, items),
      selected: () => (kind: node.kind, index: to),
    );
  }

  /// Drops the changes.
  void reset() {
    final original = state.original;
    if (original == null) return;
    final selected = state.selected;
    state = state.copyWith(
      edited: () => original,
      statements: const [],
      applyError: () => null,
      selected: () =>
          selected != null &&
              selected.index < original.itemsOf(selected.kind).length
          ? selected
          : null,
    );
  }

  /// Runs the statements over the tab's own connection, then reads the
  /// table again. Where DDL is transactional they run in one transaction,
  /// which a failure rolls back; elsewhere one at a time, and a failure
  /// after some took effect reads the table again.
  Future<void> apply() async {
    final original = state.original;
    final edited = state.edited;
    if (original == null || edited == null || !state.hasChanges) return;
    if (state.applying) return;
    final tab = _tab;
    // The database would refuse it too; the view says why it is off.
    if (ref.read(profileStructureLockedProvider(tab.profile.id))) return;
    state = state.copyWith(applying: true, applyError: () => null);
    final query = ref.read(queryTabProvider(tabId).notifier);
    if (!ref.read(queryTabProvider(tabId)).connected) {
      await query.open(tab.profile, schema: tab.schema);
      if (!ref.mounted) return;
      final opened = ref.read(queryTabProvider(tabId));
      if (!opened.connected) {
        _applyFailed(StructureConnectFailed(opened.openError));
        return;
      }
    }
    final statements = state.statements;
    final dialect = state.dialect;
    final transaction = dialect.transactionalDdl;
    var ran = 0;
    var committing = false;
    try {
      if (transaction) {
        await query.execute(['BEGIN', state.script]);
        committing = true;
        await query.execute(const ['COMMIT']);
      } else {
        for (final statement in statements) {
          await query.execute([
            dialect.script([statement]),
          ]);
          ran++;
        }
      }
    } on ConnectionLost catch (e) {
      if (!ref.mounted) return;
      final failure = transaction
          ? StructureConnectionLost(
              e,
              uncertain: committing ? 'COMMIT' : null,
              notRun: committing ? const [] : statements,
            )
          : StructureConnectionLost(
              e,
              applied: statements.sublist(0, ran),
              uncertain: statements[ran],
              notRun: statements.sublist(ran + 1),
            );
      _applyFailed(failure);
      if (!failure.unchanged) await _afterPartial(tab, original, edited);
      return;
    } on SqlException catch (e) {
      if (transaction) {
        try {
          await query.execute(const ['ROLLBACK']);
        } on SqlException {
          // The transaction may not have started.
        }
      }
      if (!ref.mounted) return;
      final applied = statements.sublist(0, ran);
      _applyFailed(StructureStatementFailed(e, applied: applied));
      if (applied.isNotEmpty) await _afterPartial(tab, original, edited);
      return;
    }
    if (!ref.mounted) return;
    _refreshSchema(tab, original, edited);
    final target = _renamedTarget(tab.target, original, edited);
    if (edited.name != tab.table || target != tab.target) {
      _retargeting = true;
      try {
        ref
            .read(workspaceProvider.notifier)
            .retargetStructure(tabId, table: edited.name, target: target);
      } finally {
        _retargeting = false;
      }
    }
    state = state.copyWith(applying: false);
    await _load(keep: state.selected);
  }

  /// Some changes may have taken effect: the table is read again, so that
  /// the editor shows what it is now and writes no change twice. The
  /// failure stays shown.
  Future<void> _afterPartial(
    StructureTab tab,
    TableStructure original,
    TableStructure edited,
  ) async {
    _refreshSchema(tab, original, edited);
    final error = state.applyError;
    await _load(keep: state.selected);
    if (ref.mounted) state = state.copyWith(applyError: () => error);
  }

  void _applyFailed(StructureApplyError error) {
    state = state.copyWith(applying: false);
    // Before the error is shown: an edit clears it.
    _takeRequests();
    state = state.copyWith(applyError: () => error);
  }

  /// Tells the tree and the tabs that show the table that it changed.
  void _refreshSchema(
    StructureTab tab,
    TableStructure original,
    TableStructure edited,
  ) {
    final profileId = tab.profile.id;
    for (final name in {original.name, edited.name}) {
      final table = (profileId: profileId, schema: tab.schema, table: name);
      ref.invalidate(tableDetailsProvider(table));
      ref.invalidate(tableDdlProvider(table));
      ref.read(tableWritesProvider(table).notifier).wrote();
    }
    if (original.name != edited.name) {
      ref.invalidate(
        schemaObjectsProvider((profileId: profileId, schema: tab.schema)),
      );
    }
  }

  /// What [target] is called after the changes: the item it named may
  /// have been renamed, or removed (then the tab is the table's).
  static StructureTarget? _renamedTarget(
    StructureTarget? target,
    TableStructure original,
    TableStructure edited,
  ) {
    if (target == null) return null;
    final item = _named(original, target);
    final origin = item?.origin;
    if (item == null || origin == null) return target;
    final now = edited.byOrigin<StructureItem>(item.kind, origin);
    return now == null ? null : (kind: target.kind, name: now.name);
  }
}
