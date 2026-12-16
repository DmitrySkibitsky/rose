// Attachment, multi-valued and version-history columns: a row keeps a
// number, its values are rows of a hidden table with that number
// (docs/architecture/008-access.md#complex-columns).

import 'dart:io';
import 'dart:typed_data';

import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_table.dart';
import 'jet_table_writer.dart';

enum JetComplexKind() {
  multiValue,
  attachment,

  /// The earlier texts of an append-only Memo column, with their times.
  versionHistory,
}

/// A complex column of a table and the hidden table holding its values.
final class const JetComplexColumn({
  required final JetColumn column,
  required final JetComplexKind kind,

  /// The hidden table: one row per value.
  required final JetTable values,

  /// In [values]: the row's number, the value's own AutoNumber, and the
  /// columns of the value itself.
  required final int foreignKey,
  required final int id,
  required final List<int> valueColumns,
}) {
  /// The Memo column whose versions a history keeps: the hidden table's
  /// text column carries its name.
  String? get historyOf => kind == .versionHistory
      ? [
          for (final i in valueColumns)
            if (values.columns[i].type == .memo) values.columns[i].name,
        ].firstOrNull
      : null;

  /// The values of each row number, in the order Access shows them, as the
  /// text of one cell: multi-valued values and attachments' file names
  /// joined by commas, a history's versions one per line, oldest first.
  Map<int, String> texts(JetDatabase db) {
    final rows = <int, List<List<Object?>>>{};
    for (final row in values.rows(db.file)) {
      if (row[foreignKey] case final int key) {
        (rows[key] ??= []).add(row);
      }
    }
    return {
      for (final MapEntry(:key, value: list) in rows.entries) key: _text(list),
    };
  }

  String _text(List<List<Object?>> rows) {
    String columnText(List<Object?> row, String name) {
      final i = valueColumns.firstWhere(
        (i) => values.columns[i].name.toLowerCase() == name.toLowerCase(),
        orElse: () => valueColumns.first,
      );
      return '${row[i] ?? ''}';
    }

    switch (kind) {
      case .multiValue:
        return [for (final r in rows) '${r[valueColumns.first] ?? ''}']
            .join(', ');
      case .attachment:
        return [for (final r in rows) columnText(r, 'FileName')].join(', ');
      case .versionHistory:
        final memo = historyOf;
        final time = valueColumns.firstWhere(
          (i) => values.columns[i].type == .dateTime,
          orElse: () => valueColumns.first,
        );
        final sorted = [...rows]
          ..sort((a, b) => '${a[time]}'.compareTo('${b[time]}'));
        return [
          for (final r in sorted)
            '${r[time] ?? ''} ${memo == null ? '' : columnText(r, memo)}',
        ].join('\n');
    }
  }
}

/// The complex columns of [table], by column; empty when it has none.
Map<JetColumn, JetComplexColumn> jetComplexColumns(
  JetDatabase db,
  JetTable table,
) {
  if (!table.columns.any((c) => c.type == .complex)) return const {};
  final catalog = db.table('MSysComplexColumns');
  if (catalog == null) return const {};
  int at(String name) =>
      catalog.columns.indexWhere((c) => c.name.toLowerCase() == name);
  final (columnName, typeId, flatId, tableId) = (
    at('columnname'),
    at('complextypeobjectid'),
    at('flattableid'),
    at('conceptualtableid'),
  );
  final byPage = {
    for (final o in db.objects)
      if (o.type == .table) o.id: o.name,
  };
  final out = <JetColumn, JetComplexColumn>{};
  for (final row in catalog.rows(db.file)) {
    if (row[tableId] != table.definitionPage) continue;
    final name = '${row[columnName]}'.toLowerCase();
    final column = table.columns
        .where((c) => c.type == .complex && c.name.toLowerCase() == name)
        .firstOrNull;
    final typeName = byPage[row[typeId]];
    final flat = switch (byPage[row[flatId]]) {
      final n? => db.table(n),
      null => null,
    };
    final type = typeName == null ? null : db.table(typeName);
    if (column == null || type == null || flat == null) continue;
    final JetComplexKind kind = switch (typeName!.toLowerCase()) {
      'msyscomplextype_attachment' => .attachment,
      final n when n.startsWith('msyscomplextypevh_') => .versionHistory,
      _ => .multiValue,
    };
    final typeColumns = {for (final c in type.columns) c.name.toLowerCase()};
    final valueColumns = <int>[];
    int? id;
    int? foreignKey;
    for (final (i, c) in flat.columns.indexed) {
      if (typeColumns.contains(c.name.toLowerCase())) {
        valueColumns.add(i);
      } else if (c.autoNumber) {
        id = i;
      } else if (c.type == .long) {
        foreignKey = i;
      }
    }
    if (id == null || foreignKey == null || valueColumns.isEmpty) continue;
    out[column] = JetComplexColumn(
      column: column,
      kind: kind,
      values: flat,
      foreignKey: foreignKey,
      id: id,
      valueColumns: valueColumns,
    );
  }
  return out;
}

/// What a change to a table does to its complex values: a deleted row's
/// go, an append-only Memo's new text is added to its history. [write]
/// puts them into the hidden tables, after the table's own change.
final class JetComplexChanges(final JetDatabase db) {
  final _removed = <JetComplexColumn, Set<int>>{};
  final _versions = <JetComplexColumn, List<(int, String, String)>>{};

  /// Removes the values numbered [number] of [column].
  void removeAll(JetComplexColumn column, int number) =>
      (_removed[column] ??= {}).add(number);

  /// Adds [text] to the history numbered [number], as of [at] (the copy's
  /// form of a date and time).
  void addVersion(
    JetComplexColumn column,
    int number,
    String text,
    String at,
  ) => (_versions[column] ??= []).add((number, text, at));

  void write() {
    for (final column in {..._removed.keys, ..._versions.keys}) {
      final table = column.values;
      final writer = JetTableWriter(db.file, table);
      if (_removed[column] case final numbers?) {
        for (final row in table.storedRows(db.file)) {
          if (numbers.contains(row.values[column.foreignKey])) {
            writer.delete((page: row.page, row: row.row));
          }
        }
      }
      final memo = column.historyOf?.toLowerCase();
      for (final (number, text, at) in _versions[column] ?? const []) {
        final values = List<Object?>.filled(table.columns.length, null);
        values[column.foreignKey] = number;
        values[column.id] = writer.nextAutoNumber();
        for (final i in column.valueColumns) {
          final c = table.columns[i];
          if (c.name.toLowerCase() == memo) values[i] = text;
          if (c.type == .dateTime) values[i] = at;
        }
        writer.insert(values);
      }
      writer.finish();
      // Its counters moved: the next change reads them again.
      db.forget(table.name);
    }
  }
}

/// The file an attachment's `FileData` holds (Jackcess'
/// AttachmentColumnInfoImpl): a type (0 raw, 1 deflated) and the length of
/// what follows, then, raw or inflated, a header whose first four bytes
/// are its own length and the file.
Uint8List jetAttachmentFile(Uint8List data) {
  if (data.length < 8) {
    throw const JetFormatException('An attachment is damaged');
  }
  final header = ByteData.sublistView(data);
  final type = header.getUint32(0, .little);
  final length = header.getUint32(4, .little);
  final body = Uint8List.sublistView(data, 8);
  final content = switch (type) {
    0 => body,
    1 => Uint8List.fromList(ZLibCodec().decode(body)),
    _ => throw const JetFormatException(
      'An attachment is stored in a way not read here',
    ),
  };
  if (content.length < 4) {
    throw const JetFormatException('An attachment is damaged');
  }
  final headerLength = ByteData.sublistView(content).getUint32(0, .little);
  if (headerLength > content.length || length > content.length) {
    throw const JetFormatException('An attachment is damaged');
  }
  return Uint8List.sublistView(content, headerLength, length);
}

/// The pictures a file's forms share (`MSysResources` rows of type `img`),
/// by name in lower case, each the image file it was added as.
Map<String, Uint8List> jetSharedImages(JetDatabase db) {
  final table = db.table('MSysResources');
  if (table == null) return const {};
  int at(String name) => table.columns.indexWhere((c) => c.name == name);
  final (name, type, data) = (at('Name'), at('Type'), at('Data'));
  if (name < 0 || type < 0 || data < 0) return const {};
  final complex = jetComplexColumns(db, table)[table.columns[data]];
  if (complex == null) return const {};
  final fileData = complex.values.columns.indexWhere(
    (c) => c.name == 'FileData',
  );
  if (fileData < 0) return const {};
  final files = <int, Uint8List>{};
  for (final row in complex.values.rows(db.file)) {
    if ((row[complex.foreignKey], row[fileData]) case (
      final int key,
      final Uint8List bytes,
    )) {
      files[key] ??= bytes;
    }
  }
  final out = <String, Uint8List>{};
  for (final row in table.rows(db.file)) {
    if ('${row[type]}'.toLowerCase() != 'img') continue;
    final encoded = files[row[data]];
    if (encoded == null) continue;
    try {
      out['${row[name]}'.toLowerCase()] = jetAttachmentFile(encoded);
    } on JetFormatException {
      // A picture that cannot be read is left out: the form shows none.
    }
  }
  return out;
}
