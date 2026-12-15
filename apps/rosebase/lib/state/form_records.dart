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

/// Why a form's records cannot be changed in it.
enum FormReadOnlyReason() {
  /// The form's own AllowEdits says so.
  form,

  /// The record source joins tables, groups or is not a table of the file.
  source,

  /// Its table has no primary key among the form's fields.
  noKey,

  /// The table cannot be written, or the data source is read-only.
  table,
}

/// The table a form's records are rows of, the fields that find a row, and
/// its fields the form shows, in lower case.
typedef FormTable = ({String name, List<String> key, Set<String> fields});

/// The records a form tab shows and the one it is on.
final class const FormRecords({
  /// Null until read, and for a form with no record source.
  final TableData? rows,
  final int current = 0,
  final bool loading = true,
  final Object? error,

  /// The table edits go to; null while the form is read-only, with
  /// [readOnly] saying why.
  final FormTable? table,
  final FormReadOnlyReason? readOnly,
}) {
  int get count => rows?.rowCount ?? 0;

  /// The current record's values by field name in lower case, as the grid
  /// writes them; null for a null.
  Map<String, String?> get values => valuesAt(current);

  Map<String, String?> valuesAt(int record) {
    final rows = this.rows;
    if (rows == null || record >= rows.rowCount) return const {};
    return {
      for (final (c, column) in rows.columns.indexed)
        column.name.toLowerCase(): rows.isNull(record, c)
            ? null
            : rows.format(record, c),
    };
  }

  /// Whether [field] can be changed in the form.
  bool canEdit(String field) =>
      table?.fields.contains(field.toLowerCase()) ?? false;

  FormRecords copyWith({
    TableData? rows,
    int? current,
    Object? Function()? error,
  }) => FormRecords(
    rows: rows ?? this.rows,
    current: current ?? this.current,
    loading: loading,
    error: error == null ? this.error : error(),
    table: table,
    readOnly: readOnly,
  );
}

/// The records of a [FormTab], by the tab's id, read over a connection of
/// the tab's own.
final formRecordsProvider = NotifierProvider.autoDispose
    .family<FormRecordsNotifier, FormRecords, String>(FormRecordsNotifier.new);

class FormRecordsNotifier(final String tabId) extends Notifier<FormRecords> {
  DatabaseConnection? _connection;
  String? _query;
  FormDesign? _design;

  /// Queries run one after another: a connection runs one at a time, and
  /// subforms ask while the form reads.
  Future<void> _last = Future.value();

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
      _design = design;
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
      _query = sql;
      final rows = await queryAll(connection, sql);
      final (table, reason) = tab.profile.readOnly
          ? (null, FormReadOnlyReason.table)
          : design.allowEdits
          ? await _tableOf(connection, design, rows)
          : (null, FormReadOnlyReason.form);
      if (!ref.mounted) return;
      state = FormRecords(
        rows: rows,
        loading: false,
        table: table,
        readOnly: reason,
      );
    } on Exception catch (e) {
      if (ref.mounted) state = FormRecords(loading: false, error: e);
    }
  }

  /// The one table [design]'s records are rows of, with its key among
  /// [rows]' fields.
  Future<(FormTable?, FormReadOnlyReason?)> _tableOf(
    DatabaseConnection connection,
    FormDesign design,
    TableData rows,
  ) async {
    final objects = await connection.listObjects();
    var table = singleTableOf(design.recordSource);
    if (table == null) {
      final source = design.recordSource.trim();
      final name = source.startsWith('[')
          ? source.substring(1, source.length - 1)
          : source;
      final object = objects
          .where((o) => o.name.toLowerCase() == name.toLowerCase())
          .firstOrNull;
      switch (object?.kind) {
        case .table:
          table = object!.name;
        case .view:
          // A saved query: editable when it selects from one table.
          table = singleTableOf(await connection.tableDdl(object!.name));
        default:
          break;
      }
    }
    final found = table;
    if (found == null ||
        !objects.any(
          (o) =>
              o.kind == .table && o.name.toLowerCase() == found.toLowerCase(),
        )) {
      return (null, FormReadOnlyReason.source);
    }
    final details = await connection.describeTable(found);
    if (details.writeBlock != null) return (null, FormReadOnlyReason.table);
    final columns = {for (final c in rows.columns) c.name.toLowerCase()};
    final key = [
      for (final c in details.columns)
        if (c.isPrimaryKey) c.name,
    ];
    if (key.isEmpty || !key.every((k) => columns.contains(k.toLowerCase()))) {
      return (null, FormReadOnlyReason.noKey);
    }
    final FormTable result = (
      name: found,
      key: key,
      fields: {
        for (final c in details.columns)
          if (columns.contains(c.name.toLowerCase())) c.name.toLowerCase(),
      },
    );
    return (result, null);
  }

  /// Writes [value] (text as typed, null for Null) into [field] of the
  /// current record, then reads the records again.
  Future<void> setValue(String field, String? value) async {
    final table = state.table;
    final connection = _connection;
    final query = _query;
    if (table == null || connection == null || query == null) return;
    if (!state.canEdit(field)) return;
    final current = state.values;
    if (current[field.toLowerCase()] == value) return;
    final dialect = connection.dialect;
    String literal(String? v) => v == null ? 'NULL' : dialect.quoteLiteral(v);
    final where = [
      for (final k in table.key)
        switch (current[k.toLowerCase()]) {
          null => '${dialect.quoteIdentifier(k)} IS NULL',
          final v => '${dialect.quoteIdentifier(k)} = ${literal(v)}',
        },
    ].join(' AND ');
    try {
      await queryAll(
        connection,
        'UPDATE ${dialect.quoteIdentifier(table.name)} '
        'SET ${dialect.quoteIdentifier(field)} = ${literal(value)} '
        'WHERE $where',
      );
      final rows = await queryAll(connection, query);
      if (ref.mounted) {
        state = state.copyWith(rows: rows, error: () => null);
      }
    } on SqlException catch (e) {
      if (ref.mounted) state = state.copyWith(error: () => e);
    }
  }

  /// Rows of [sql], an Access SQL query, over the form's connection: a
  /// subform's records.
  Future<TableData> read(String sql) {
    final result = _last.then((_) async {
      final connection = _connection ??= await ref.read(
        connectionOpenerProvider,
      )(_tab.profile);
      return queryAll(connection, sql);
    });
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// The values of the current record's controls by their names in lower
  /// case, as `[Forms]![Form]![Control]` refers to them.
  Map<String, String?> controlValues() {
    final design = _design;
    if (design == null) return const {};
    return formControlValues(design, state.values);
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

/// The table a SELECT reads when it reads one table as it is: no join,
/// grouping, union or DISTINCT. Null for anything else, a bare name too.
String? singleTableOf(String sql) {
  final plain = sql.replaceAll(
    RegExp(r'\bDISTINCTROW\b', caseSensitive: false),
    '',
  );
  if (RegExp(
    r'\b(JOIN|GROUP\s+BY|UNION|DISTINCT|HAVING|TRANSFORM)\b',
    caseSensitive: false,
  ).hasMatch(plain)) {
    return null;
  }
  final match = RegExp(
    r'^\s*SELECT\b.*?\bFROM\s+(\[[^\]]+\]|[\w$]+)\s*'
    r'(?:AS\s+\S+\s*)?(?:(?:WHERE|ORDER\s+BY)\b.*)?;?\s*$',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(plain);
  if (match == null) return null;
  final table = match[1]!;
  return table.startsWith('[') ? table.substring(1, table.length - 1) : table;
}

/// The values [values] (by field, lower case) give the controls of
/// [design], by control name in lower case: a bound control's field, and
/// a field of the record by its own name.
Map<String, String?> formControlValues(
  FormDesign design,
  Map<String, String?> values,
) {
  final out = <String, String?>{...values};
  void add(FormControl c) {
    if (c.field case final field?) {
      out[c.name.toLowerCase()] = values[field.toLowerCase()];
    }
    c.children.forEach(add);
  }

  for (final s in design.sections) {
    s.controls.forEach(add);
  }
  return out;
}

/// [sql] with each reference to a control of an open form,
/// `[Forms]![Form]![Control]` or `Forms!Form!Control`, put as a literal of
/// its value from [forms] (by form name, then control name, both in lower
/// case). A reference to a form that is not open stays.
String withFormReferences(
  String sql,
  Map<String, Map<String, String?>> forms,
) => sql.replaceAllMapped(
  RegExp(
    r'\[?Forms\]?\s*!\s*(\[[^\]]+\]|\w+)\s*[!.]\s*(\[[^\]]+\]|\w+)',
    caseSensitive: false,
  ),
  (m) {
    String name(String part) =>
        (part.startsWith('[') ? part.substring(1, part.length - 1) : part)
            .toLowerCase();
    final form = forms[name(m[1]!)];
    final control = name(m[2]!);
    if (form == null || !form.containsKey(control)) return m[0]!;
    final value = form[control];
    return value == null ? 'NULL' : "'${value.replaceAll("'", "''")}'";
  },
);

/// The query of a subform's records: [child]'s record source, with the
/// references to open forms put in, of the rows whose [childFields] equal
/// [masterValues] (both `;`-separated lists, as Access keeps them).
String? subformQuery(
  FormDesign child, {
  required String childFields,
  required List<String?> masterValues,
  required Map<String, Map<String, String?>> forms,
}) {
  final source = recordSourceQuery(child);
  if (source == null) return null;
  final fields = [
    for (final f in childFields.split(';'))
      if (f.trim().isNotEmpty) f.trim(),
  ];
  final query = withFormReferences(source, forms);
  if (fields.isEmpty) return query;
  final where = [
    for (final (i, f) in fields.indexed)
      switch (i < masterValues.length ? masterValues[i] : null) {
        null => '${_bracketed(f)} IS NULL',
        final v => "${_bracketed(f)} = '${v.replaceAll("'", "''")}'",
      },
  ].join(' AND ');
  return 'SELECT * FROM ($query) AS [subform] WHERE $where';
}

String _bracketed(String name) => name.startsWith('[') ? name : '[$name]';

/// The rows of a subform's query, read over the form tab's connection.
final subformRowsProvider = FutureProvider.autoDispose
    .family<TableData, ({String tabId, String sql})>(
      (ref, key) =>
          ref.read(formRecordsProvider(key.tabId).notifier).read(key.sql),
    );
