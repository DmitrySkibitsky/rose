import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/table_data.dart';
import '../drivers/database_connection.dart';
import '../drivers/form_design.dart';
import '../drivers/query_all.dart';
import 'connection_providers.dart';
import 'schema_providers.dart';
import 'tab_lifetime.dart';
import 'workspace.dart';

/// The records a form tab shows and the one it is on.
final class const FormRecords({
  /// Null until read, and for a form with no record source.
  final TableData? rows,
  final int current = 0,
  final bool loading = true,
  final Object? error,
}) {
  int get count => rows?.rowCount ?? 0;

  /// The current record's values by field name in lower case, as the grid
  /// writes them; null for a null.
  Map<String, String?> get values {
    final rows = this.rows;
    if (rows == null || current >= rows.rowCount) return const {};
    return {
      for (final (c, column) in rows.columns.indexed)
        column.name.toLowerCase(): rows.isNull(current, c)
            ? null
            : rows.format(current, c),
    };
  }

  FormRecords copyWith({int? current}) => FormRecords(
    rows: rows,
    current: current ?? this.current,
    loading: loading,
    error: error,
  );
}

/// The records of a [FormTab], by the tab's id, read over a connection of
/// the tab's own.
final formRecordsProvider = NotifierProvider.autoDispose
    .family<FormRecordsNotifier, FormRecords, String>(FormRecordsNotifier.new);

class FormRecordsNotifier(final String tabId) extends Notifier<FormRecords> {
  DatabaseConnection? _connection;

  FormTab get _tab => ref
      .read(workspaceProvider)
      .tabs
      .whereType<FormTab>()
      .firstWhere((t) => t.id == tabId);

  @override
  FormRecords build() {
    ref.keepWhileTabOpen(tabId);
    ref.onDispose(() => unawaited(_connection?.close()));
    // Not while building: the read changes this provider's state.
    unawaited(Future.microtask(_read));
    return const FormRecords();
  }

  Future<void> _read() async {
    final tab = _tab;
    try {
      final design = await ref.read(
        formDesignProvider((profileId: tab.profile.id, form: tab.form)).future,
      );
      if (!ref.mounted) return;
      final sql = recordSourceQuery(design);
      if (sql == null) {
        state = const FormRecords(loading: false);
        return;
      }
      final connection = _connection ??= await ref.read(
        connectionOpenerProvider,
      )(tab.profile);
      if (!ref.mounted) {
        await connection.close();
        return;
      }
      final rows = await queryAll(connection, sql);
      if (!ref.mounted) return;
      state = FormRecords(rows: rows, loading: false);
    } on Exception catch (e) {
      if (ref.mounted) state = FormRecords(loading: false, error: e);
    }
  }

  void first() => _go(0);

  void previous() => _go(state.current - 1);

  void next() => _go(state.current + 1);

  void last() => _go(state.count - 1);

  void _go(int index) {
    if (state.count == 0) return;
    state = state.copyWith(current: index.clamp(0, state.count - 1));
  }
}

/// The query of [design]'s records, in Access SQL: its record source as a
/// table or query name, or as the SELECT it is; null for an unbound form.
String? recordSourceQuery(FormDesign design) {
  final source = design.recordSource.trim();
  if (source.isEmpty) return null;
  final select = RegExp(
    r'^\s*(SELECT|TRANSFORM|PARAMETERS)\b',
    caseSensitive: false,
  );
  if (select.hasMatch(source)) return source.replaceFirst(RegExp(r';\s*$'), '');
  final name = source.startsWith('[') ? source : '[$source]';
  return 'SELECT * FROM $name';
}
