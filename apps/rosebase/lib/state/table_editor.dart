import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/table_data.dart';
import '../core/table_edits.dart';
import '../core/temporal.dart';
import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/edit_statements.dart';
import '../drivers/schema.dart';
import 'profiles.dart';
import 'query_tab.dart';
import 'schema_providers.dart';
import 'tab_lifetime.dart';
import 'workspace.dart';

/// A table tab whose rows can be edited.
typedef TableEditorKey = ({
  String tabId,
  ProfileId profileId,
  String? schema,
  String table,
});

/// The editor of [tab]'s rows.
TableEditorKey tableEditorKeyOf(TableTab tab) => (
  tabId: tab.id,
  profileId: tab.profile.id,
  schema: tab.schema,
  table: tab.table,
);

/// How submitted changes reach the database.
enum TransactionMode() {
  /// Every submit is its own transaction, committed at once.
  auto,

  /// Submits go into one open transaction until Commit or Rollback.
  manual,
}

class const TableEditorState({
  /// The tab's rows with the pending changes applied; null before rows
  /// arrive.
  final EditedTable? table,

  /// What finds a row again when it is written; null before the table's
  /// definition and rows arrive.
  final RowKey? key,

  /// Why the rows cannot be edited; null if they can.
  final EditingBlocked? blocked,

  /// Grows with every change to [table]'s values.
  final int revision = 0,
  final TransactionMode mode = .auto,

  /// A manual transaction is open with changes written but not committed.
  final bool inTransaction = false,

  /// Statements are being written.
  final bool busy = false,

  /// Why the last submit, commit or rollback failed.
  final EditFailure? error,
}) {
  bool get canEdit => table != null && blocked == null && !busy;

  bool get hasChanges => !(table?.edits.isEmpty ?? true);

  TableEditorState copyWith({
    EditedTable? Function()? table,
    RowKey? Function()? key,
    EditingBlocked? Function()? blocked,
    int? revision,
    TransactionMode? mode,
    bool? inTransaction,
    bool? busy,
    EditFailure? Function()? error,
  }) => TableEditorState(
    table: table == null ? this.table : table(),
    key: key == null ? this.key : key(),
    blocked: blocked == null ? this.blocked : blocked(),
    revision: revision ?? this.revision,
    mode: mode ?? this.mode,
    inTransaction: inTransaction ?? this.inTransaction,
    busy: busy ?? this.busy,
    error: error == null ? this.error : error(),
  );
}

/// Pending changes of a table tab and writing them to the database
/// through the tab's connection.
final tableEditorProvider = NotifierProvider.autoDispose
    .family<TableEditorNotifier, TableEditorState, TableEditorKey>(
      TableEditorNotifier.new,
    );

class TableEditorNotifier(final TableEditorKey key)
    extends Notifier<TableEditorState> {
  static const _savepoint = 'rosebase_edits';

  TableData? _base;
  AsyncValue<TableDetails> _details = const AsyncLoading();
  bool _readOnly = false;

  QueryTabNotifier get _query => ref.read(queryTabProvider(key.tabId).notifier);

  @override
  TableEditorState build() {
    ref.keepWhileTabOpen(key.tabId);
    final tableProvider = queryTabProvider(key.tabId).select((s) => s.table);
    final detailsProvider = tableDetailsProvider((
      profileId: key.profileId,
      schema: key.schema,
      table: key.table,
    ));
    ref.listen(tableProvider, (_, table) => _update(base: table));
    ref.listen(detailsProvider, (_, details) => _update(details: details));
    // A loss between submits takes the open transaction; one during a
    // submit or its end is told by it.
    ref.listen(queryTabProvider(key.tabId).select((s) => s.lost), (_, lost) {
      if (lost != null && state.inTransaction && !state.busy) {
        state = state.copyWith(
          inTransaction: false,
          error: () => TransactionLost(lost),
        );
      }
    });
    final readOnly = profileReadOnlyProvider(key.profileId);
    ref.listen(readOnly, (_, now) {
      _readOnly = now;
      state = _derive(state);
    });
    _readOnly = ref.read(readOnly);
    _base = ref.read(tableProvider);
    _details = ref.read(detailsProvider);
    return _derive(const TableEditorState());
  }

  /// New rows (a reload) start without changes.
  void _update({TableData? base, AsyncValue<TableDetails>? details}) {
    if (details != null) _details = details;
    if (base != null || details == null) _base = base;
    state = _derive(state);
  }

  TableEditorState _derive(TableEditorState from) {
    final base = _base;
    final current = from.table;
    final table = base == null
        ? null
        : identical(current?.base, base)
        ? current
        : EditedTable(base, TableEdits());
    final details = _details;
    final key = switch (details) {
      AsyncData(:final value) when base != null => rowKey(
        details: value,
        columns: base.columns,
      ),
      _ => null,
    };
    final blocked = switch (details) {
      _ when _readOnly => const ReadOnlySource(),
      AsyncError(:final error) => DefinitionUnreadable(error),
      AsyncData(value: TableDetails(writeBlock: final reason?)) =>
        TableNotWritable(reason),
      AsyncLoading() => const DefinitionLoading(),
      _ when key == null => null,
      _ => editingBlockedReason(key: key, columns: base!.columns),
    };
    return from.copyWith(
      table: () => table,
      key: () => key,
      blocked: () => blocked,
      revision: from.revision + 1,
    );
  }

  void _changed() =>
      state = state.copyWith(revision: state.revision + 1, error: () => null);

  bool canEditColumn(int column) => state.table?.columns[column].kind != .blob;

  /// Whether [column] holds dates or times, from its declared type: SQLite
  /// results carry no types, and other drivers' match the declaration.
  TemporalKind? temporalKind(int column) {
    final name = state.table?.columns[column].name;
    final declared = _details.value?.columns
        .where((c) => c.name == name)
        .firstOrNull
        ?.declaredType;
    return declared == null ? null : TemporalKind.ofDeclaredType(declared);
  }

  /// The files attached in [column] to row [row], one read before any
  /// change ([ColumnInfo.attachments]): its key finds it, and the Access
  /// driver's `acc_attachments` gives them.
  Future<List<({String name, Uint8List data})>> attachments(
    int row,
    int column,
  ) async {
    final table = state.table;
    final rowKey = state.key;
    final dialect = ref.read(queryTabProvider(key.tabId)).dialect;
    if (table == null ||
        rowKey == null ||
        dialect == null ||
        row >= table.base.rowCount) {
      return const [];
    }
    final condition = rowCondition(
      dialect: dialect,
      original: table.base,
      keyColumns: rowKey.columns,
      row: row,
    );
    final rows = await _query.read(
      'SELECT acc_attachments(${dialect.quoteLiteral(key.table)}, rowid, '
      '${dialect.quoteLiteral(table.columns[column].name)}) '
      'FROM ${dialect.qualifiedName(key.table, schema: key.schema)} '
      'WHERE $condition',
    );
    if (rows.rowCount != 1) return const [];
    return [
      for (final file in jsonDecode(rows.format(0, 0)) as List<Object?>)
        if (file case {'name': final String name, 'data': final String data})
          (name: name, data: base64.decode(data)),
    ];
  }

  /// Whether [column] holds attached files ([ColumnInfo.attachments]).
  bool attachesFiles(int column) {
    final name = state.table?.columns[column].name;
    return _details.value?.columns
            .where((c) => c.name == name)
            .firstOrNull
            ?.attachments ??
        false;
  }

  void setValue(int row, int column, String? value) {
    final table = state.table;
    if (!state.canEdit || table == null || !canEditColumn(column)) return;
    if (table.edits.deleted.contains(row)) return;
    table.setValue(row, column, value);
    _changed();
  }

  /// Adds an empty row at the end; returns its index, or null if the
  /// table cannot be edited.
  int? addRow() {
    final table = state.table;
    if (!state.canEdit || table == null) return null;
    final row = table.insertRow();
    _changed();
    return row;
  }

  /// Adds [rows] as new rows: column index → value, a column without an
  /// entry left to its default. Returns how many were added, or null if
  /// the table cannot be edited.
  int? importRows(List<Map<int, String?>> rows) {
    final table = state.table;
    if (!state.canEdit || table == null) return null;
    for (final values in rows) {
      final row = table.insertRow();
      values.forEach((column, value) => table.setValue(row, column, value));
    }
    _changed();
    return rows.length;
  }

  /// Gives a cell the database's value back.
  void revertValue(int row, int column) {
    final table = state.table;
    if (!state.canEdit || table == null) return;
    table.revertValue(row, column);
    _changed();
  }

  /// Adds a copy of each of [rows] at the end, its blobs left to their
  /// defaults (the grid has only a preview of them); returns the first new
  /// row, or null if the table cannot be edited.
  int? duplicateRows(Iterable<int> rows) {
    final table = state.table;
    if (!state.canEdit || table == null) return null;
    int? first;
    for (final row in rows.toList()) {
      final copy = table.insertRow();
      first ??= copy;
      for (var c = 0; c < table.columns.length; c++) {
        if (canEditColumn(c)) table.setValue(copy, c, table.valueAt(row, c));
      }
    }
    _changed();
    return first;
  }

  /// Marks [rows] for deletion, or restores them if they already are.
  void toggleDeleted(Iterable<int> rows) {
    final table = state.table;
    if (!state.canEdit || table == null) return;
    table.toggleDeleted(rows.toSet());
    _changed();
  }

  /// Drops every pending change.
  void revert() {
    final table = state.table;
    if (table == null || table.edits.isEmpty) return;
    table.edits.clear();
    _changed();
  }

  void setMode(TransactionMode mode) {
    if (state.inTransaction || state.busy) return;
    state = state.copyWith(mode: mode);
  }

  /// The statements that write the pending changes.
  List<String> statements() {
    final table = state.table;
    if (table == null || state.blocked != null) return const [];
    return editStatements(
      dialect: ref.read(queryTabProvider(key.tabId)).dialect!,
      table: key.table,
      schema: key.schema,
      original: table.base,
      keyColumns: state.key!.columns,
      edits: table.edits,
    );
  }

  /// Writes the pending changes, all or nothing: each statement must
  /// change exactly one row, else everything is undone. On success the
  /// rows are read again. A lost connection leaves the changes pending and
  /// says what became of them
  /// (`docs/architecture/005-editing.md#broken-connections`).
  Future<bool> submit() async {
    final statements = this.statements();
    if (statements.isEmpty || state.busy) return statements.isEmpty;
    final manual = state.mode == .manual;
    // Changes submitted before into the open transaction.
    final earlier = manual && state.inTransaction;
    state = state.copyWith(busy: true, error: () => null);
    // Only a new transaction may start on a new connection; an open one
    // was told lost when the connection went.
    if (!state.inTransaction) {
      await _query.reconnect();
      if (!ref.mounted) return false;
    }
    var opened = false;
    var committing = false;
    try {
      if (!manual) {
        await _query.execute(const ['BEGIN']);
      } else {
        if (!state.inTransaction) {
          await _query.execute(const ['BEGIN']);
          opened = true;
        }
        await _query.execute(const ['SAVEPOINT $_savepoint']);
      }
      final changed = await _query.execute(statements);
      for (var i = 0; i < statements.length; i++) {
        if (changed[i] != 1) throw RowCountMismatch(statements[i], changed[i]);
      }
      committing = !manual;
      await _query.execute([
        manual ? 'RELEASE SAVEPOINT $_savepoint' : 'COMMIT',
      ]);
    } on ConnectionLost catch (e) {
      // The server rolls back what a lost session left uncommitted.
      state = state.copyWith(
        busy: false,
        inTransaction: false,
        error: () => committing
            ? CommitUnknown(e)
            : earlier
            ? TransactionLost(e)
            : NothingWritten(e),
      );
      return false;
    } on Object catch (e) {
      final failure = EditFailure._of(e);
      if (failure == null) rethrow;
      await _undo(manual: manual, opened: opened);
      state = state.copyWith(
        busy: false,
        inTransaction: manual && !opened ? state.inTransaction : false,
        error: () => failure,
      );
      return false;
    }
    state = state.copyWith(busy: false, inTransaction: manual);
    await _reload();
    return true;
  }

  Future<void> _undo({required bool manual, required bool opened}) async {
    final undo = !manual || opened
        ? const ['ROLLBACK']
        : const [
            'ROLLBACK TO SAVEPOINT $_savepoint',
            'RELEASE SAVEPOINT $_savepoint',
          ];
    try {
      await _query.execute(undo);
    } on SqlException {
      // The statement that failed already ended the transaction.
    }
  }

  /// Ends the manual transaction: [commit] it or roll it back.
  Future<void> finishTransaction({required bool commit}) async {
    if (!state.inTransaction || state.busy) return;
    state = state.copyWith(busy: true, error: () => null);
    try {
      await _query.execute([commit ? 'COMMIT' : 'ROLLBACK']);
      state = state.copyWith(busy: false, inTransaction: false);
    } on ConnectionLost catch (e) {
      // A rollback is what the server does with a lost session anyway.
      state = state.copyWith(
        busy: false,
        inTransaction: false,
        error: () => commit ? CommitUnknown(e) : null,
      );
      if (commit) return;
    } on SqlException catch (e) {
      state = state.copyWith(busy: false, error: () => EditFailure._of(e));
      return;
    }
    if (!commit) await _reload();
  }

  Future<void> _reload() => _query.showTable(key.table, schema: key.schema);
}

/// Why writing a table's changes, or ending its transaction, failed.
sealed class const EditFailure() implements Exception {
  /// [e] as a failure; null for an error that is not one.
  static EditFailure? _of(Object e) => switch (e) {
    final EditFailure f => f,
    ExecuteRefused(:final reason) => EditRefused(reason),
    SqlException(:final message) => EditRejected(message),
    _ => null,
  };
}

/// The database refused a statement with [message].
final class const EditRejected(final String message) extends EditFailure {
  @override
  String toString() => message;
}

/// A statement meant for one row changed [changed] rows, so nothing was
/// written: the row may have changed since it was read.
final class const RowCountMismatch(final String statement, final int changed)
    extends EditFailure {
  @override
  String toString() => '$statement\nchanged $changed rows';
}

/// The connection was lost before the changes were committed: the server
/// rolled them back, and they are still pending.
final class const NothingWritten(final ConnectionLost error)
    extends EditFailure {
  @override
  String toString() => error.message;
}

/// The connection was lost while the changes were committed: they may or
/// may not be in the database. Submitting them again could write them
/// twice; the rows read again tell.
final class const CommitUnknown(final ConnectionLost error)
    extends EditFailure {
  @override
  String toString() => error.message;
}

/// The connection was lost with a manual transaction open: the server
/// rolled it back, with every change submitted into it.
final class const TransactionLost(final ConnectionLost error)
    extends EditFailure {
  @override
  String toString() => error.message;
}

/// The tab ran nothing: it is not connected, or runs a query.
final class const EditRefused(final ExecuteRefusal reason) extends EditFailure {
  @override
  String toString() => reason.name;
}
