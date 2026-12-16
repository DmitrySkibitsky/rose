import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/table_data.dart';
import '../drivers/database_connection.dart';
import '../drivers/form_design.dart';
import '../drivers/query_all.dart';
import '../drivers/connection_profile.dart';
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

/// The form tab was closed while its connection opened.
final class const FormClosed() implements Exception;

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

  /// Whether records can be added and deleted: the form allows it and its
  /// table can be written.
  final bool canAdd = false,
  final bool canDelete = false,

  /// The values typed into a new record not yet saved, by field name in
  /// lower case; null when the form is on a saved record.
  final Map<String, String?>? newRecord,
}) {
  int get count => rows?.rowCount ?? 0;

  /// The current record's values by field name in lower case, as the grid
  /// writes them; null for a null. A new record's are those typed into it.
  Map<String, String?> get values => newRecord ?? valuesAt(current);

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
    Map<String, String?>? Function()? newRecord,
  }) => FormRecords(
    rows: rows ?? this.rows,
    current: current ?? this.current,
    loading: loading,
    error: error == null ? this.error : error(),
    table: table,
    readOnly: readOnly,
    canAdd: canAdd,
    canDelete: canDelete,
    newRecord: newRecord == null ? this.newRecord : newRecord(),
  );
}

/// The records of a [FormTab], by the tab's id, read over a connection of
/// the tab's own.
final formRecordsProvider = NotifierProvider.autoDispose
    .family<FormRecordsNotifier, FormRecords, String>(FormRecordsNotifier.new);

class FormRecordsNotifier(final String tabId)
    extends Notifier<FormRecords>
    with FormRecordsEditor {
  DatabaseConnection? _connection;

  /// Queries run one after another: a connection runs one at a time, and
  /// subforms ask while the form reads.
  Future<void> _last = Future.value();

  /// The values of the open forms the connection was last given.
  String? _forms;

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
      _source = sql;
      _filter ??= tab.filter;
      final query = _query = _filtered(sql, _filter);
      final (rows, table, reason) = await use((connection) async {
        final rows = await queryAll(connection, query);
        final (table, reason) = await _tableFor(
          connection,
          design,
          rows,
          readOnly: tab.profile.readOnly,
        );
        return (rows, table, reason);
      });
      if (!ref.mounted) return;
      state = _loaded(design, rows, table, reason);
    } on Exception catch (e) {
      if (ref.mounted) state = FormRecords(loading: false, error: e);
    }
  }

  /// Runs [work] over the form's connection, after what it runs already:
  /// subforms read and write through it.
  @override
  Future<T> use<T>(Future<T> Function(DatabaseConnection connection) work) {
    final result = _last.then((_) async {
      var connection = _connection;
      if (connection == null) {
        connection = await ref.read(connectionOpenerProvider)(_tab.profile);
        if (!ref.mounted) {
          await connection.close();
          throw const FormClosed();
        }
        _connection = connection;
      }
      final forms = openFormValues(
        ref,
        _tab.profile.id,
        own: (tabId: tabId, values: controlValues()),
      );
      if (forms != _forms) {
        await setOpenForms(connection, forms);
        _forms = forms;
      }
      return work(connection);
    });
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

/// What a form and a subform do with their records: move through them,
/// change, add and delete them, filter and read them again, over a
/// connection [use] gives.
mixin FormRecordsEditor on Notifier<FormRecords> {
  /// The form's design, once read.
  FormDesign? _design;

  /// The record source's query, before any filter.
  String? _source;

  /// The condition the records are filtered by; null for none.
  String? _filter;

  /// The query of the records shown.
  String? _query;

  /// Values a new record takes besides those typed: a subform's link to
  /// its parent's record.
  Map<String, String?> get newRecordDefaults => const {};

  /// Runs [work] over the form's connection, after what it runs already.
  Future<T> use<T>(Future<T> Function(DatabaseConnection connection) work);

  /// Rows of [sql], an Access SQL query, over the form's connection.
  Future<TableData> read(String sql) =>
      use((connection) => queryAll(connection, sql));

  Future<(FormTable?, FormReadOnlyReason?)> _tableFor(
    DatabaseConnection connection,
    FormDesign design,
    TableData rows, {
    required bool readOnly,
  }) async => readOnly
      ? (null, FormReadOnlyReason.table)
      : design.allowEdits
      ? await formTableOf(connection, design, rows)
      : (null, FormReadOnlyReason.form);

  FormRecords _loaded(
    FormDesign design,
    TableData rows,
    FormTable? table,
    FormReadOnlyReason? reason,
  ) => FormRecords(
    rows: rows,
    loading: false,
    table: table,
    readOnly: reason,
    canAdd: table != null && design.allowAdditions,
    canDelete: table != null && design.allowDeletions,
  );

  /// Goes to a new, empty record, as Access' New Record does: what is typed
  /// into it is kept until [saveRecord], or moving to another record, adds
  /// it.
  Future<void> newRecord() async {
    if (!state.canAdd) return;
    if (state.newRecord != null && !await saveRecord()) return;
    state = state.copyWith(newRecord: () => const {}, error: () => null);
  }

  /// Leaves the new record without adding it.
  void cancelNewRecord() {
    if (state.newRecord != null) {
      state = state.copyWith(newRecord: () => null, error: () => null);
    }
  }

  /// Adds the new record, if one is being typed, and goes to it; false
  /// when it could not be added, and the form stays on it with the error.
  Future<bool> saveRecord() async {
    final typed = state.newRecord;
    final table = state.table;
    final query = _query;
    if (typed == null) return true;
    if (table == null || query == null) return false;
    if (typed.isEmpty) {
      cancelNewRecord();
      return true;
    }
    final values = {...newRecordDefaults, ...typed};
    try {
      await use(
        (connection) => insertFormRecord(connection, table.name, values),
      );
      final rows = await read(query);
      if (!ref.mounted) return false;
      state = state.copyWith(
        rows: rows,
        current: _rowOf(rows, values) ?? math.max(0, rows.rowCount - 1),
        newRecord: () => null,
        error: () => null,
      );
      return true;
    } on FormClosed {
      return false;
    } on SqlException catch (e) {
      if (ref.mounted) state = state.copyWith(error: () => e);
      return false;
    }
  }

  /// Deletes the current record from its table.
  Future<void> deleteRecord() async {
    final table = state.table;
    final query = _query;
    if (!state.canDelete || table == null || query == null) return;
    if (state.newRecord != null) return cancelNewRecord();
    final record = state.values;
    try {
      await use((connection) => deleteFormRecord(connection, table, record));
      final rows = await read(query);
      if (!ref.mounted) return;
      state = state.copyWith(
        rows: rows,
        current: rows.rowCount == 0
            ? 0
            : state.current.clamp(0, rows.rowCount - 1),
        error: () => null,
      );
    } on FormClosed {
      return;
    } on SqlException catch (e) {
      if (ref.mounted) state = state.copyWith(error: () => e);
    }
  }

  /// Writes [value] (text as typed, null for Null) into [field] of record
  /// [record], the current one by default, then reads the records again.
  Future<void> setValue(String field, String? value, {int? record}) async {
    final table = state.table;
    final query = _query;
    if (table == null || query == null || !state.canEdit(field)) return;
    // The new record: the one being typed, or the empty one after the last
    // that a continuous form shows, which typing starts.
    final typed = state.newRecord;
    if ((typed != null && (record == null || record >= state.count)) ||
        (record != null && record >= state.count && state.canAdd)) {
      state = state.copyWith(
        newRecord: () => {...?typed, field.toLowerCase(): value},
        error: () => null,
      );
      return;
    }
    if (!await saveRecord()) return;
    final at = record ?? state.current;
    if (record != null && record != state.current) _go(record);
    try {
      final written = await use(
        (connection) =>
            writeFormValue(connection, table, state.valuesAt(at), field, value),
      );
      if (!written) return;
      final rows = await read(query);
      if (ref.mounted) {
        state = state.copyWith(rows: rows, error: () => null);
      }
    } on FormClosed {
      return;
    } on SqlException catch (e) {
      if (ref.mounted) state = state.copyWith(error: () => e);
    }
  }

  /// The values of the current record's controls by their names in lower
  /// case, as `[Forms]![Form]![Control]` refers to them.
  Map<String, String?> controlValues() {
    final design = _design;
    if (design == null) return const {};
    return formControlValues(design, state.values);
  }

  /// Shows the records [where] picks, all of them for null (ApplyFilter,
  /// ShowAllRecords); [forms] gives references to open forms in it.
  Future<void> applyFilter(
    String? where, {
    Map<String, Map<String, String?>> forms = const {},
  }) async {
    final source = _source;
    if (source == null) return;
    _filter = where == null ? null : withFormReferences(where, forms);
    _query = _filtered(source, _filter);
    await requery(first: true);
  }

  /// Reads the records again (Requery), on the same one unless [first].
  Future<void> requery({bool first = false}) async {
    final query = _query;
    if (query == null) return;
    try {
      final rows = await read(query);
      if (!ref.mounted) return;
      state = state.copyWith(
        rows: rows,
        current: first || rows.rowCount == 0
            ? 0
            : state.current.clamp(0, rows.rowCount - 1),
        error: () => null,
      );
    } on FormClosed {
      return;
    } on SqlException catch (e) {
      if (ref.mounted) state = state.copyWith(error: () => e);
    }
  }

  void goTo(int index) => _go(index);

  void first() => _go(0);

  void previous() => _go(state.current - 1);

  void next() => _go(state.current + 1);

  void last() => _go(state.count - 1);

  void _go(int index) {
    if (state.newRecord != null) {
      // Access saves a new record when it is left.
      unawaited(
        saveRecord().then((saved) {
          if (saved && ref.mounted) _go(index);
        }),
      );
      return;
    }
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

/// A subform's link to its parent's record: the values of its child
/// fields, by field name in lower case, which its new records take.
final class const FormLinks(final Map<String, String?> values) {
  @override
  bool operator ==(Object other) =>
      other is FormLinks &&
      other.values.length == values.length &&
      values.entries.every(
        (e) =>
            other.values.containsKey(e.key) && other.values[e.key] == e.value,
      );

  @override
  int get hashCode => Object.hashAllUnordered([
    for (final e in values.entries) Object.hash(e.key, e.value),
  ]);
}

/// Which records a subform shows: in a form tab, by its id, the records of
/// the subform's form that its query picks for the parent's record, which
/// its links name.
typedef SubformKey = ({
  String tabId,
  FormDesign form,
  String sql,
  FormLinks links,
});

/// The records of a subform, read and written over its form tab's
/// connection; a subform is on its first record until one is chosen.
final subformRecordsProvider = NotifierProvider.autoDispose
    .family<SubformRecordsNotifier, FormRecords, SubformKey>(
      SubformRecordsNotifier.new,
    );

class SubformRecordsNotifier(final SubformKey key)
    extends Notifier<FormRecords>
    with FormRecordsEditor {
  FormRecordsNotifier get _parent =>
      ref.read(formRecordsProvider(key.tabId).notifier);

  @override
  Map<String, String?> get newRecordDefaults => key.links.values;

  @override
  Future<T> use<T>(Future<T> Function(DatabaseConnection connection) work) =>
      _parent.use(work);

  @override
  FormRecords build() {
    _design = key.form;
    _source = _query = key.sql;
    unawaited(Future.microtask(_read));
    return const FormRecords();
  }

  Future<void> _read() async {
    try {
      final profile = ref
          .read(workspaceProvider)
          .tabs
          .whereType<FormTab>()
          .firstWhere((t) => t.id == key.tabId)
          .profile;
      final design = key.form;
      final (rows, table, reason) = await use((connection) async {
        final rows = await queryAll(connection, key.sql);
        final (table, reason) = await _tableFor(
          connection,
          design,
          rows,
          readOnly: profile.readOnly,
        );
        return (rows, table, reason);
      });
      if (!ref.mounted) return;
      state = _loaded(design, rows, table, reason);
    } on Exception catch (e) {
      if (ref.mounted) state = FormRecords(loading: false, error: e);
    }
  }
}

/// The rows of a subform's query, read over the form tab's connection.
final subformRowsProvider = FutureProvider.autoDispose
    .family<TableData, ({String tabId, String sql})>(
      (ref, key) =>
          ref.read(formRecordsProvider(key.tabId).notifier).read(key.sql),
    );

/// A row of a combo or list box: the value it stores, the text it shows,
/// and the other columns it shows in its list.
typedef ComboRow = ({String? value, String label, String? detail});

/// The query of [control]'s rows: its row source as a table or query name,
/// or as the SELECT it is, with references to open [forms] put in.
String? rowSourceQuery(
  FormControl control,
  Map<String, Map<String, String?>> forms,
) {
  final source = recordSourceQuery(
    FormDesign(name: control.name, recordSource: control.rowSource),
  );
  return source == null ? null : withFormReferences(source, forms);
}

/// The column a combo box shows: the first whose width is not 0.
int _shownColumn(FormControl control, int columns) {
  final widths = control.columnWidths.split(';');
  for (var i = 0; i < columns; i++) {
    final width = i < widths.length ? int.tryParse(widths[i].trim()) : null;
    if (width != 0) return i;
  }
  return 0;
}

List<ComboRow> comboRows(FormControl control, TableData rows) {
  final columns = rows.columns.length;
  if (columns == 0) return const [];
  final bound = (control.boundColumn - 1).clamp(0, columns - 1);
  final shown = _shownColumn(control, math.min(columns, control.columnCount));
  String? at(int r, int c) => rows.isNull(r, c) ? null : rows.format(r, c);
  return [
    for (var r = 0; r < rows.rowCount; r++)
      (
        value: at(r, bound),
        label: at(r, shown) ?? '',
        detail: [
          for (var c = 0; c < math.min(columns, control.columnCount); c++)
            if (c != shown && c != bound) ?at(r, c),
        ].join('  '),
      ),
  ];
}

/// The rows of a value list, `"a";1;"b";2`, by its column count.
List<ComboRow> valueListRows(FormControl control) {
  final items = [
    for (final m in RegExp(
      r'"((?:[^"]|"")*)"|([^;]+)',
    ).allMatches(control.rowSource))
      (m[1]?.replaceAll('""', '"') ?? m[2]!).trim(),
  ];
  final columns = math.max(1, control.columnCount);
  final bound = (control.boundColumn - 1).clamp(0, columns - 1);
  final shown = _shownColumn(control, columns);
  return [
    for (var at = 0; at + columns <= items.length; at += columns)
      (value: items[at + bound], label: items[at + shown], detail: null),
  ];
}

/// The query of an expression's value, in Access SQL: over the current
/// record's fields and controls ([values]), or for a header or footer that
/// sums, counts or averages ([overRecords]), over all of [form]'s records.
String expressionQuery(
  String expression, {
  required FormDesign form,
  required Map<String, String?> values,
  required bool overRecords,
  required Map<String, Map<String, String?>> forms,
}) {
  final aggregate = RegExp(
    r'\b(Sum|Count|Avg|Min|Max|First|Last|StDev|StDevP|Var|VarP)\s*\(',
    caseSensitive: false,
  ).hasMatch(expression);
  final source = recordSourceQuery(form);
  final String from;
  if (overRecords && aggregate && source != null) {
    from = '($source) AS [records]';
  } else {
    final fields = [
      for (final MapEntry(:key, :value) in values.entries)
        '${recordLiteral(value)} AS [${key.replaceAll(']', '')}]',
    ];
    from = fields.isEmpty
        ? '(SELECT 1 AS [none]) AS [record]'
        : '(SELECT ${fields.join(', ')}) AS [record]';
  }
  return withFormReferences(
    'SELECT ($expression) AS [value] FROM $from',
    forms,
  );
}

String _filtered(String source, String? where) =>
    where == null || where.trim().isEmpty
    ? source
    : 'SELECT * FROM ($source) AS [records] WHERE ($where)';

/// A record's value as a literal: a number as a number, as the record
/// holds it, so that `[Age] = 7` compares as Access does; text that only
/// looks like a number, `007`, stays text.
String recordLiteral(String? value) {
  if (value == null) return 'NULL';
  if (RegExp(r'^-?(0|[1-9]\d*)(\.\d+)?$').hasMatch(value)) return value;
  return "'${value.replaceAll("'", "''")}'";
}

/// The one table [design]'s records are rows of, with its key among
/// [rows]' fields.
Future<(FormTable?, FormReadOnlyReason?)> formTableOf(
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
        (o) => o.kind == .table && o.name.toLowerCase() == found.toLowerCase(),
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

/// Writes [value] (text as typed, null for Null) into [field] of the row
/// of [table] whose key [record] has; false when it has that value
/// already.
Future<bool> writeFormValue(
  DatabaseConnection connection,
  FormTable table,
  Map<String, String?> record,
  String field,
  String? value,
) async {
  if (record[field.toLowerCase()] == value) return false;
  final dialect = connection.dialect;
  String literal(String? v) => v == null ? 'NULL' : dialect.quoteLiteral(v);
  final where = _keyCondition(connection, table, record);
  await queryAll(
    connection,
    'UPDATE ${dialect.quoteIdentifier(table.name)} '
    'SET ${dialect.quoteIdentifier(field)} = ${literal(value)} '
    'WHERE $where',
  );
  return true;
}

/// The row of [rows] that has every one of [values], by field name in lower
/// case: the record just added.
int? _rowOf(TableData rows, Map<String, String?> values) {
  final columns = {
    for (final (i, c) in rows.columns.indexed) c.name.toLowerCase(): i,
  };
  for (var r = rows.rowCount - 1; r >= 0; r--) {
    final matches = values.entries.every((e) {
      final c = columns[e.key];
      if (c == null) return true;
      final value = rows.isNull(r, c) ? null : rows.format(r, c);
      return value == e.value;
    });
    if (matches) return r;
  }
  return null;
}

/// Adds a row with [values] (by field name, text as typed, null for Null)
/// to [table]; the fields not given take their defaults.
Future<void> insertFormRecord(
  DatabaseConnection connection,
  String table,
  Map<String, String?> values,
) {
  final dialect = connection.dialect;
  final fields = values.keys.map(dialect.quoteIdentifier).join(', ');
  final literals = values.values
      .map((v) => v == null ? 'NULL' : dialect.quoteLiteral(v))
      .join(', ');
  return queryAll(
    connection,
    'INSERT INTO ${dialect.quoteIdentifier(table)} ($fields) '
    'VALUES ($literals)',
  );
}

/// Deletes the row of [table] whose key [record] has.
Future<void> deleteFormRecord(
  DatabaseConnection connection,
  FormTable table,
  Map<String, String?> record,
) => queryAll(
  connection,
  'DELETE FROM ${connection.dialect.quoteIdentifier(table.name)} '
  'WHERE ${_keyCondition(connection, table, record)}',
);

String _keyCondition(
  DatabaseConnection connection,
  FormTable table,
  Map<String, String?> record,
) {
  final dialect = connection.dialect;
  return [
    for (final k in table.key)
      switch (record[k.toLowerCase()]) {
        null => '${dialect.quoteIdentifier(k)} IS NULL',
        final v => '${dialect.quoteIdentifier(k)} = ${dialect.quoteLiteral(v)}',
      },
  ].join(' AND ');
}

/// The values of the controls of the forms open on [profileId]'s file, as
/// JSON by form name: what `Forms!Form!Control` reads in a saved query
/// (docs/architecture/008-access.md#domain-functions-and-forms).
String openFormValues(
  Ref ref,
  ProfileId profileId, {

  /// The form that asks, by its tab id, with its own values: a provider
  /// cannot read itself.
  ({String tabId, Map<String, String?> values})? own,
}) => jsonEncode({
  for (final tab in ref.read(workspaceProvider).tabs.whereType<FormTab>())
    if (tab.profile.id == profileId)
      if (tab.id == own?.tabId)
        tab.form: own!.values
      else if (ref.read(formRecordsProvider(tab.id).exists))
        tab.form: ref
            .read(formRecordsProvider(tab.id).notifier)
            .controlValues(),
});

/// Gives [connection] the values of the open forms, [json] of
/// [openFormValues]; a source without forms has nothing to take them.
Future<void> setOpenForms(DatabaseConnection connection, String json) async {
  if (connection is! FormSource) return;
  await queryAll(
    connection,
    'SELECT acc_set_forms(${connection.dialect.quoteLiteral(json)})',
  );
}
