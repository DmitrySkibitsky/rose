import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/table_data.dart';
import '../core/table_edits.dart';
import '../core/temporal.dart';
import '../drivers/database_connection.dart';
import '../drivers/edit_statements.dart';
import '../drivers/schema.dart';
import 'query_tab.dart';
import 'schema_providers.dart';

/// A table tab whose rows can be edited.
typedef TableEditorKey = ({
  String tabId,
  String profileId,
  String? schema,
  String table,
});

/// How submitted changes reach the database.
enum TransactionMode {
  /// Every submit is its own transaction, committed at once.
  auto,

  /// Submits go into one open transaction until Commit or Rollback.
  manual,
}

class TableEditorState {
  const TableEditorState({
    this.table,
    this.keyColumns = const [],
    this.blocked,
    this.revision = 0,
    this.mode = TransactionMode.auto,
    this.inTransaction = false,
    this.busy = false,
    this.error,
  });

  /// The tab's rows with the pending changes applied; null before rows
  /// arrive.
  final EditedTable? table;

  /// The primary key, in key order.
  final List<String> keyColumns;

  /// Why the rows cannot be edited; null if they can.
  final EditingBlocked? blocked;

  /// Grows with every change to [table]'s values.
  final int revision;
  final TransactionMode mode;

  /// A manual transaction is open with changes written but not committed.
  final bool inTransaction;

  /// Statements are being written.
  final bool busy;

  /// Why the last submit, commit or rollback failed.
  final EditFailure? error;

  bool get canEdit => table != null && blocked == null && !busy;

  bool get hasChanges => !(table?.edits.isEmpty ?? true);

  TableEditorState copyWith({
    EditedTable? Function()? table,
    List<String>? keyColumns,
    EditingBlocked? Function()? blocked,
    int? revision,
    TransactionMode? mode,
    bool? inTransaction,
    bool? busy,
    EditFailure? Function()? error,
  }) => TableEditorState(
    table: table == null ? this.table : table(),
    keyColumns: keyColumns ?? this.keyColumns,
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
final tableEditorProvider =
    NotifierProvider.family<
      TableEditorNotifier,
      TableEditorState,
      TableEditorKey
    >(TableEditorNotifier.new);

class TableEditorNotifier extends Notifier<TableEditorState> {
  TableEditorNotifier(this.key);

  final TableEditorKey key;

  static const _savepoint = 'wingbase_edits';

  TableData? _base;
  AsyncValue<TableDetails> _details = const AsyncLoading();

  QueryTabNotifier get _query => ref.read(queryTabProvider(key.tabId).notifier);

  @override
  TableEditorState build() {
    final tableProvider = queryTabProvider(key.tabId).select((s) => s.table);
    final detailsProvider = tableDetailsProvider((
      profileId: key.profileId,
      schema: key.schema,
      table: key.table,
    ));
    ref.listen(tableProvider, (_, table) => _update(base: table));
    ref.listen(detailsProvider, (_, details) => _update(details: details));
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
    final keyColumns = switch (details) {
      AsyncData(:final value) => [
        for (final c
            in value.columns.where((c) => c.isPrimaryKey).toList()..sort(
              (a, b) => a.primaryKeyPosition.compareTo(b.primaryKeyPosition),
            ))
          c.name,
      ],
      _ => const <String>[],
    };
    final blocked = switch (details) {
      AsyncError(:final error) => DefinitionUnreadable(error),
      AsyncLoading() => const DefinitionLoading(),
      _ when base == null => null,
      _ => editingBlockedReason(keyColumns: keyColumns, columns: base.columns),
    };
    return from.copyWith(
      table: () => table,
      keyColumns: keyColumns,
      blocked: () => blocked,
      revision: from.revision + 1,
    );
  }

  void _changed() =>
      state = state.copyWith(revision: state.revision + 1, error: () => null);

  bool canEditColumn(int column) =>
      state.table?.columns[column].kind != ColumnKind.blob;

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
      dialect: _query.dialect!,
      table: key.table,
      schema: key.schema,
      original: table.base,
      keyColumns: state.keyColumns,
      edits: table.edits,
    );
  }

  /// Writes the pending changes, all or nothing: each statement must
  /// change exactly one row, else everything is undone. On success the
  /// rows are read again.
  Future<bool> submit() async {
    final statements = this.statements();
    if (statements.isEmpty || state.busy) return statements.isEmpty;
    final manual = state.mode == TransactionMode.manual;
    state = state.copyWith(busy: true, error: () => null);
    var opened = false;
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
      await _query.execute([
        manual ? 'RELEASE SAVEPOINT $_savepoint' : 'COMMIT',
      ]);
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
    } on SqlError {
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
    } on SqlError catch (e) {
      state = state.copyWith(busy: false, error: () => EditFailure._of(e));
      return;
    }
    if (!commit) await _reload();
  }

  Future<void> _reload() => _query.showTable(key.table, schema: key.schema);
}

/// Why writing a table's changes, or ending its transaction, failed.
sealed class EditFailure {
  const EditFailure();

  /// [e] as a failure; null for an error that is not one.
  static EditFailure? _of(Object e) => switch (e) {
    final EditFailure f => f,
    ExecuteRefused(:final reason) => EditRefused(reason),
    SqlError(:final message) => EditRejected(message),
    _ => null,
  };
}

/// The database refused a statement with [message].
final class EditRejected extends EditFailure {
  const EditRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A statement meant for one row changed [changed] rows, so nothing was
/// written: the row may have changed since it was read.
final class RowCountMismatch extends EditFailure {
  const RowCountMismatch(this.statement, this.changed);

  final String statement;
  final int changed;

  @override
  String toString() => '$statement\nchanged $changed rows';
}

/// The tab ran nothing: it is not connected, or runs a query.
final class EditRefused extends EditFailure {
  const EditRefused(this.reason);

  final ExecuteRefusal reason;

  @override
  String toString() => reason.name;
}
