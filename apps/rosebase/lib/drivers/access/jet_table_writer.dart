// Rows inserted, updated and deleted in a table's pages, its definition's
// counters and its indexes, within one change of the file
// (docs/architecture/008-access.md#writing-rows).

import 'dart:math';
import 'dart:typed_data';

import '../schema.dart';
import 'jet_file.dart';
import 'jet_index.dart';
import 'jet_index_writer.dart';
import 'jet_row_writer.dart';
import 'jet_table.dart';
import 'jet_usage_map.dart';

/// Where a row is: the place index entries point to.
typedef JetRowId = ({int page, int row});

/// Why a table's rows cannot be written, before any change is tried; null
/// when they can. An index whose keys cannot be made is no reason: its
/// entries are kept as Access wrote them, and only a change that needs a
/// new key is refused ([JetTableWriter.update]).
TableWriteBlock? jetTableWriteSupport(JetTable table) {
  for (final c in table.columns) {
    // A fixed-length calculated value's place has not been seen in a file.
    if (c.calculated && (c.isFixed || c.expression == null)) {
      return .calculatedColumns;
    }
    if (c.type == .bigBinary) return .columnType;
  }
  return null;
}

/// Writes the changes to one table; [finish] completes them, then the
/// file's [JetFile.commit] writes them.
class JetTableWriter(final JetFile file, final JetTable table) {
  late final _rows = JetRowWriter(file, table);
  late var _lastAutoNumber = table.lastAutoNumber;

  /// Where an ACCDB keeps the last number given to a row's complex values;
  /// older files have no complex columns.
  static const _lastComplexAt = 28;
  late var _lastComplexNumber = file.version.isAce
      ? ByteData.sublistView(file.page(table.definitionPage))
            .getUint32(_lastComplexAt, .little)
      : 0;
  var _rowCountChange = 0;
  int? _dataPage;

  /// Per physical index: the rows whose entries go, and the entries that
  /// come.
  late final _removed = [for (final _ in table.physicalIndexes) <JetRowId>{}];
  late final _added = [
    for (final _ in table.physicalIndexes) <JetIndexEntry>[],
  ];

  /// The next AutoNumber of a new row, as Access counts them.
  int nextAutoNumber() => ++_lastAutoNumber;

  /// The number of a new row's complex values, one for all its complex
  /// columns (jet_complex.dart).
  int nextComplexNumber() => ++_lastComplexNumber;

  /// A new random GUID for a GUID AutoNumber, as Access shows it.
  static String newGuid() {
    final random = Random.secure();
    final b = [for (var i = 0; i < 16; i++) random.nextInt(256)];
    b[6] = b[6] & 0x0F | 0x40;
    b[8] = b[8] & 0x3F | 0x80;
    String hex(int from, int to) =>
        [for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0')]
            .join();
    return '{${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-'
            '${hex(10, 16)}}'
        .toUpperCase();
  }

  /// An AutoNumber given in a new row raises the counter past it.
  void noteAutoNumber(int value) {
    if (value > _lastAutoNumber) _lastAutoNumber = value;
  }

  /// Adds a row of [values], one per column as the copy holds them; where
  /// it went.
  JetRowId insert(List<Object?> values) {
    final (bytes, booleans) = _bytesOf(values, null);
    final row = _rows.makeRow(bytes, booleans);
    final page = _pageWithRoom(row.length);
    final number = jetAddRow(file, page, row);
    final id = (page: page, row: number);
    _addEntries(id, values, bytes);
    _rowCountChange++;
    return id;
  }

  /// Replaces the row first placed at [id], which held [old], with
  /// [values]. An index none of whose columns change keeps the row's entry
  /// as it is: entries point to a row's first place, which stays, so a key
  /// this writer could not make is never needed for it.
  void update(JetRowId id, JetStoredRow old, List<Object?> values) {
    final place = table.finalPlaceOf(file, id.page, id.row);
    if (place == null) {
      throw JetValueException('Row ${id.page}:${id.row} is gone from the file');
    }
    final (bytes, booleans) = _bytesOf(values, old);
    final oldSize = place.end - place.start;
    final row = _rows.makeRow(bytes, booleans, minSize: oldSize);
    if (row.length <= oldSize) {
      file.edit(place.number).setAll(place.start, row);
    } else {
      // The row moves; its first place keeps a pointer to where it went,
      // and the moved row is marked deleted so that scans skip it.
      final page = _pageWithRoom(row.length);
      final moved = jetAddRow(file, page, row, flags: 0x8000);
      final first = file.row(id.page, id.row)!;
      final header = file.edit(id.page);
      header.fillRange(first.start, first.end, 0);
      ByteData.sublistView(header)
          .setUint32(first.start, moved | page << 8, .little);
      _orFlags(id, 0x4000);
    }
    final changed = {
      for (final (i, index) in table.physicalIndexes.indexed)
        if (index.columns.any((c) {
          final at = table.columns.indexOf(c.column);
          return c.column.type == .boolean
              ? _truthy(old.values[at]) != _truthy(values[at])
              : !_same(old.values[at], values[at]);
        }))
          i,
    };
    for (final i in changed) {
      _removed[i].add(id);
    }
    _addEntries(id, values, bytes, only: changed);
  }

  /// Deletes the row first placed at [id].
  void delete(JetRowId id) {
    if (table.finalPlaceOf(file, id.page, id.row) == null) return;
    // As Jackcess marks it: deleted, and its place an overflow.
    _orFlags(id, 0xC000);
    for (final set in _removed) {
      set.add(id);
    }
    _rowCountChange--;
  }

  /// Puts every row of the table into physical index [number], one just
  /// added whose tree is empty; [finish] writes it.
  void indexAllRows(int number) {
    for (final row in table.storedRows(file)) {
      final (bytes, _) = _bytesOf(row.values, row);
      _addEntries(
        (page: row.page, row: row.row),
        row.values,
        bytes,
        only: {number},
      );
    }
  }

  /// Writes the definition's counters and the changed indexes.
  void finish() {
    final definition = file.edit(table.definitionPage);
    final data = ByteData.sublistView(definition);
    data.setUint32(16, table.rowCount + _rowCountChange, .little);
    data.setUint32(20, _lastAutoNumber, .little);
    if (file.version.isAce) {
      data.setUint32(_lastComplexAt, _lastComplexNumber, .little);
    }
    for (final (i, index) in table.physicalIndexes.indexed) {
      if (_removed[i].isEmpty && _added[i].isEmpty) continue;
      final kept = [
        for (final e in readIndexEntries(file, index.rootPage))
          if (!_removed[i].contains((page: e.page, row: e.row))) e,
      ];
      final known = {for (final e in kept) String.fromCharCodes(e.key)};
      var newKeys = 0;
      for (final e in _added[i]) {
        if (known.add(String.fromCharCodes(e.key))) newKeys++;
      }
      final entries = [...kept, ..._added[i]]..sort(compareIndexEntries);
      if (index.unique) _checkUnique(index, entries);
      writeIndexPages(file, table, index, entries);
      // The unique entry count only grows, as Access keeps it.
      final at = 63 + 12 * index.number + 4;
      data.setUint32(at, data.getUint32(at, .little) + newKeys, .little);
    }
  }

  void _checkUnique(JetPhysicalIndex index, List<JetIndexEntry> entries) {
    for (var i = 1; i < entries.length; i++) {
      final a = entries[i - 1].key;
      final b = entries[i].key;
      if (a.length != b.length) continue;
      var same = true;
      for (var j = 0; j < a.length && same; j++) {
        same = a[j] == b[j];
      }
      if (same) {
        throw JetValueException(
          'The change would put the same value twice into unique index '
          '${index.number} of table ${table.name}',
        );
      }
    }
  }

  void _orFlags(JetRowId id, int flags) {
    final data = ByteData.sublistView(file.edit(id.page));
    final at = 14 + id.row * 2;
    data.setUint16(at, data.getUint16(at, .little) | flags, .little);
  }

  /// The bytes of each column, unchanged values as stored, and the set
  /// Yes/No columns.
  (List<JetColumnBytes?>, Set<int>) _bytesOf(
    List<Object?> values,
    JetStoredRow? old,
  ) {
    final bytes = <JetColumnBytes?>[];
    final booleans = <int>{};
    for (final (i, c) in table.columns.indexed) {
      final value = values[i];
      if (c.type == .boolean && !c.calculated) {
        if (_truthy(value)) booleans.add(c.number);
        bytes.add(null);
        continue;
      }
      final stored = old?.raw[i];
      if (old != null && stored != null && _same(old.values[i], value)) {
        bytes.add(_rows.kept(c, stored));
      } else {
        bytes.add(_rows.bytesOf(c, value));
      }
    }
    return (bytes, booleans);
  }

  void _addEntries(
    JetRowId id,
    List<Object?> values,
    List<JetColumnBytes?> bytes, {
    Set<int>? only,
  }) {
    for (final (i, index) in table.physicalIndexes.indexed) {
      if (only != null && !only.contains(i)) continue;
      final keyValues = <JetKeyValue>[];
      var nulls = 0;
      for (final c in index.columns) {
        final at = table.columns.indexOf(c.column);
        final value = switch (c.column.type) {
          .boolean => _truthy(values[at]),
          .text || .memo => values[at] == null ? null : '${values[at]}',
          _ => switch (bytes[at]) {
            null => null,
            final b => _rows.rawBytes(b),
          },
        };
        if (value == null) nulls++;
        keyValues.add(value);
      }
      if (nulls == index.columns.length && index.ignoresNulls) continue;
      if (nulls > 0 && index.required) {
        throw JetValueException(
          'Index ${index.number} of table ${table.name} needs a value in '
          'each of its columns',
        );
      }
      final Uint8List key;
      try {
        key = jetIndexKey(index, keyValues, file.version);
      } on JetUnsupported catch (e) {
        final columns = [for (final c in index.columns) c.column.name];
        throw JetValueException(
          'The value of ${columns.join(', ')} in table ${table.name} cannot '
          'be put into its index as Access would: ${e.reason.description}. '
          'Rows can still be deleted, and their other columns changed',
        );
      }
      _added[i].add(JetIndexEntry(key, id.page, id.row));
    }
  }

  /// A data page of the table with room for [size] bytes: the one being
  /// filled, the last one the free-space map lists, or a new one.
  int _pageWithRoom(int size) {
    final freeMap = table.freeSpaceMap!;
    final free = JetUsageMap(file, freeMap.page, freeMap.row);
    var page = _dataPage;
    if (page == null) {
      final owned = table.dataPages(file).toList();
      for (final candidate in owned.reversed) {
        if (!free.contains(candidate)) continue;
        final bytes = file.page(candidate);
        if (bytes[0] != 0x01 ||
            ByteData.sublistView(bytes).getUint32(4, .little) !=
                table.definitionPage) {
          continue;
        }
        page = candidate;
        break;
      }
    }
    if (page != null && jetRowFits(file.page(page), size)) {
      return _dataPage = page;
    }
    if (page != null) free.remove(page);
    final number = allocatePage(file);
    final bytes = file.edit(number);
    final data = ByteData.sublistView(bytes);
    bytes[0] = 0x01;
    bytes[1] = 0x01;
    data.setUint16(2, jetEmptyPageSpace, .little);
    data.setUint32(4, table.definitionPage, .little);
    final ownedMap = table.ownedPagesMap;
    JetUsageMap(file, ownedMap.page, ownedMap.row).add(number);
    free.add(number);
    return _dataPage = number;
  }
}

bool _truthy(Object? value) => switch (value) {
  num n => n != 0,
  String s => s != '0' && s.toLowerCase() != 'false' && s.isNotEmpty,
  _ => false,
};

bool _same(Object? a, Object? b) {
  if (a is Uint8List && b is Uint8List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  if (a is num && b is num) return a == b;
  return a == b;
}
