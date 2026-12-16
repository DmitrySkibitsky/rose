import 'dart:convert';
import 'dart:typed_data';

import 'jet_file.dart';
import 'jet_format.dart';
import 'jet_properties.dart';
import 'jet_values.dart';

/// The type of a column, by the code in its definition. [sqlType] is the
/// name Access SQL gives it, chosen so that SQLite's affinity rules keep
/// the values the reader produces as they are.
enum JetColumnType(
  final int code,
  final String sqlType, {

  /// Bytes in the row of a fixed-length column; 0 for one that varies.
  final int fixedSize = 0,
}) {
  boolean(0x01, 'BIT'),
  byte(0x02, 'BYTE', fixedSize: 1),
  integer(0x03, 'SHORT', fixedSize: 2),
  long(0x04, 'LONG', fixedSize: 4),
  money(0x05, 'CURRENCY', fixedSize: 8),
  float(0x06, 'SINGLE', fixedSize: 4),
  double(0x07, 'DOUBLE', fixedSize: 8),
  dateTime(0x08, 'DATETIME', fixedSize: 8),
  binary(0x09, 'BINARY'),
  text(0x0A, 'TEXT'),
  ole(0x0B, 'LONGBINARY'),
  memo(0x0C, 'LONGTEXT'),
  guid(0x0F, 'GUID', fixedSize: 16),
  numeric(0x10, 'DECIMAL', fixedSize: 17),
  bigBinary(0x11, 'BINARY'),
  complex(0x12, 'TEXT', fixedSize: 4),
  bigInt(0x13, 'BIGINT', fixedSize: 8),
  extDateTime(0x14, 'DATETIME2', fixedSize: 42);

  static JetColumnType? fromCode(int code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }

  /// Whether the value lives in an LVAL structure.
  bool get isLong => this == ole || this == memo;
}

/// A column of a table, as its definition describes it.
final class const JetColumn({
  required final String name,
  required final JetColumnType type,

  /// The column's place in the row's null mask, counting deleted columns.
  required final int number,

  /// Its place among the row's variable-length columns.
  required final int varIndex,

  /// Its offset among the row's fixed-length columns.
  required final int fixedOffset,
  required final bool isFixed,

  /// The declared length in bytes (text: bytes in the file, two per
  /// character in Jet 4).
  required final int length,
  required final int precision,
  required final int scale,
  required final bool autoNumber,

  /// Holds a calculated value inside a wrapper (Access 2010); [type] is
  /// then its result's type, [expression] what Access computes it from.
  required final bool calculated,
  final String? expression,

  /// Access refuses a row without a value (the `Required` property).
  required final bool required,

  /// What a new row gets when it gives no value: the `DefaultValue`
  /// property, an Access expression; null for none.
  final String? defaultValue,

  /// Text may be stored one byte per character (`FF FE`).
  final bool compressed = false,

  /// The text sort order: Windows locale ID, 0 for the file's default,
  /// and its version (Jet 4 and ACE).
  final int sortLocale = 0,
  final int sortVersion = 0,
}) {
  /// The column's type as Access SQL writes it, with its size.
  String sqlType(JetVersion version) => switch (type) {
    .text => 'TEXT(${version.layout == .jet3 ? length : length ~/ 2})',
    // A calculated Decimal carries its scale in each value.
    .numeric => calculated ? 'DECIMAL' : 'DECIMAL($precision, $scale)',
    .binary => 'BINARY($length)',
    _ => type.sqlType,
  };
}

/// An index of a table: a primary key, a unique or a plain index; foreign
/// key indexes are not listed.
final class const JetIndex({
  required final String name,
  required final List<String> columns,
  required final bool primary,
  required final bool unique,
}) {}

/// A column of a physical index, in key order.
final class const JetIndexColumn(final JetColumn column, final bool ascending);

/// An index as the file keeps it: a B-tree of keys from its columns. Several
/// logical indexes (a primary key and a relationship's, say) may share one
/// (docs/architecture/008-access.md#indexes).
final class const JetPhysicalIndex({
  /// Its place among the table's physical indexes, which places its unique
  /// entry count in the definition.
  required final int number,
  required final List<JetIndexColumn> columns,
  required final int rootPage,

  /// The map of the pages it owns.
  required final ({int row, int page}) usageMap,
  required final int flags,

  /// A primary key uses it.
  required final bool primary,
}) {
  bool get unique => primary || flags & 0x01 != 0;
  bool get ignoresNulls => flags & 0x02 != 0;
  bool get required => primary || flags & 0x08 != 0;
}

/// A row where the file keeps it: [page] and [row] name its first place,
/// which index entries point to, also when it moved.
final class const JetStoredRow({
  required final int page,
  required final int row,

  /// As [JetTable.rows] gives them.
  required final List<Object?> values,

  /// Each column's bytes in the row; null for a null and for Yes/No.
  required final List<Uint8List?> raw,
});

/// A table definition, read from its TDEF pages.
final class JetTable._(
  final String name,
  final int definitionPage,

  /// In the order the table shows them.
  final List<JetColumn> columns,
  final List<JetIndex> indexes,
  final ({int row, int page}) _usageMap,
  final int _varColumnCount,

  /// The row count the definition records.
  final int rowCount, {

  /// Jet 4 and ACE only: Jet 3's are not read.
  final List<JetPhysicalIndex> physicalIndexes = const [],

  /// Jet 4 and ACE, for writing: the column count every row records, the
  /// map of pages with room for a row, the pages of memo and OLE values of
  /// a column (by its number), and the last AutoNumber given.
  final int maxColumns = 0,
  final ({int row, int page})? freeSpaceMap,
  final Map<int, ({({int row, int page}) owned, ({int row, int page}) free})>
      longValueMaps =
      const {},
  final int lastAutoNumber = 0,
}) {
  /// The map of the pages the table owns.
  ({int row, int page}) get ownedPagesMap => _usageMap;

  int get varColumnCount => _varColumnCount;

  /// Reads the definition that starts on page [definitionPage];
  /// [properties] are the table's from its catalog row.
  static JetTable read(
    JetFile file,
    String name,
    int definitionPage, [
    JetProperties? properties,
  ]) {
    final layout = file.layout;
    final buffer = _definitionBytes(file, definitionPage);
    final data = ByteData.sublistView(buffer);
    int u8(int at) => buffer[at];
    int u16(int at) => data.getUint16(at, .little);
    int u32(int at) => data.getUint32(at, .little);

    final columnCount = u16(layout.tableColumnsOffset);
    final logicalCount = u32(layout.tableLogicalIndexesOffset);
    final realCount = u32(layout.tableRealIndexesOffset);
    final usage = layout.tableUsageMapOffset;
    final usageMap = (row: u8(usage), page: u32(usage) >> 8);

    var at = layout.tableColumnsStart + realCount * layout.realIndexEntrySize;
    final blocks = <({int at, JetColumnType? type})>[];
    for (var c = 0; c < columnCount; c++) {
      blocks.add((at: at, type: JetColumnType.fromCode(u8(at))));
      at += layout.columnEntrySize;
    }
    String readName() {
      final String result;
      if (layout.nameLengthSize == 1) {
        final length = u8(at);
        result = decodeJet3Text(buffer, at + 1, at + 1 + length, file.codePage);
        at += 1 + length;
      } else {
        final length = u16(at);
        result = decodeUcs2(buffer, at + 2, at + 2 + length);
        at += 2 + length;
      }
      return result;
    }

    final columns = <JetColumn>[];
    for (final block in blocks) {
      final name = readName();
      final type = block.type;
      if (type == null) {
        throw JetFormatException(
          'Column $name has a type the reader does not know '
          '(0x${u8(block.at).toRadixString(16)})',
        );
      }
      final b = block.at;
      final flags = u8(b + layout.columnFlagsOffset);
      final extFlags = layout == .jet4 ? u8(b + 16) : 0;
      final textual = type == .text || type == .memo;
      final calculated = extFlags & 0xC0 == 0xC0;
      final own = properties?.columns[name] ?? const {};
      columns.add(
        JetColumn(
          name: name,
          // The definition's code does not say what a calculated column
          // holds; its ResultType property does.
          type: calculated
              ? calculatedResultType(own['ResultType']) ?? type
              : type,
          number: u16(b + layout.columnNumberOffset),
          varIndex: u16(b + layout.columnVarOffset),
          fixedOffset: u16(b + layout.columnFixedOffset),
          isFixed: flags & 0x01 != 0,
          length: u16(b + layout.columnSizeOffset),
          precision: u8(b + layout.columnPrecisionOffset),
          scale: u8(b + layout.columnPrecisionOffset + 1),
          autoNumber: flags & 0x04 != 0 || flags & 0x40 != 0,
          calculated: calculated,
          expression: calculated ? own['Expression'] as String? : null,
          required: own['Required'] == 1,
          defaultValue: switch (own['DefaultValue']) {
            final String value when value.trim().isNotEmpty => value,
            _ => null,
          },
          compressed: extFlags & 0x01 != 0,
          sortLocale: textual && layout == .jet4 ? u16(b + 11) : 0,
          sortVersion: textual && layout == .jet4 ? u8(b + 14) : 0,
        ),
      );
    }

    final realIndexes =
        <
          ({
            List<(int, bool)> columns,
            bool unique,
            int flags,
            int root,
            ({int row, int page}) map,
          })
        >[];
    for (var i = 0; i < realCount; i++) {
      final block = at;
      final indexColumns = <(int, bool)>[];
      for (var c = 0; c < 10; c++) {
        final column = block + layout.realIndexColumnsOffset + c * 3;
        final number = u16(column);
        if (number != 0xFFFF) {
          indexColumns.add((number, u8(column + 2) & 0x01 != 0));
        }
      }
      final flags = u8(block + layout.realIndexFlagsOffset);
      realIndexes.add((
        columns: indexColumns,
        unique: flags & 0x01 != 0,
        flags: flags,
        // Jet 4: the map reference at 34, the root page at 38.
        root: layout == .jet4 ? u32(block + 38) : 0,
        map: layout == .jet4
            ? (row: u8(block + 34), page: u32(block + 34) >> 8)
            : (row: 0, page: 0),
      ));
      at += layout.realIndexBlockSize;
    }
    final logical = <({int real, int type})>[];
    for (var i = 0; i < logicalCount; i++) {
      logical.add((
        real: u32(at + layout.logicalIndexRealOffset),
        type: u8(at + layout.logicalIndexTypeOffset),
      ));
      at += layout.logicalIndexBlockSize;
    }
    final byNumber = {for (final c in columns) c.number: c.name};
    final indexes = <JetIndex>[];
    for (final index in logical) {
      final name = readName();
      // A foreign key's index is a relationship's, not the table's own.
      if (index.type == 2 || index.real >= realIndexes.length) continue;
      final real = realIndexes[index.real];
      indexes.add(
        JetIndex(
          name: name,
          columns: [for (final (n, _) in real.columns) byNumber[n] ?? '#$n'],
          primary: index.type == 1,
          unique: index.type == 1 || real.unique,
        ),
      );
    }

    final columnByNumber = {for (final c in columns) c.number: c};
    // After the index names: the maps of each long-value column's pages,
    // up to an 0xFFFF column number.
    final longValueMaps =
        <int, ({({int row, int page}) owned, ({int row, int page}) free})>{};
    if (layout == .jet4) {
      while (at + 10 <= buffer.length) {
        final number = u16(at);
        if (number == 0xFFFF || !columnByNumber.containsKey(number)) break;
        longValueMaps[number] = (
          owned: (row: u8(at + 2), page: u32(at + 2) >> 8),
          free: (row: u8(at + 6), page: u32(at + 6) >> 8),
        );
        at += 10;
      }
    }
    final physical = layout == .jet3
        ? const <JetPhysicalIndex>[]
        : [
            for (final (i, real) in realIndexes.indexed)
              JetPhysicalIndex(
                number: i,
                columns: [
                  for (final (n, ascending) in real.columns)
                    if (columnByNumber[n] case final column?)
                      JetIndexColumn(column, ascending),
                ],
                rootPage: real.root,
                usageMap: real.map,
                flags: real.flags,
                primary: logical.any((l) => l.real == i && l.type == 1),
              ),
          ];
    return JetTable._(
      name,
      definitionPage,
      columns..sort((a, b) => a.number.compareTo(b.number)),
      indexes,
      usageMap,
      u16(layout.tableVarColumnsOffset),
      u32(layout.tableRowsOffset),
      physicalIndexes: physical,
      maxColumns: layout == .jet4 ? u16(41) : 0,
      freeSpaceMap: layout == .jet4 ? (row: u8(59), page: u32(59) >> 8) : null,
      longValueMaps: longValueMaps,
      lastAutoNumber: layout == .jet4 ? u32(20) : 0,
    );
  }

  /// The pages of the table's rows, in file order.
  Iterable<int> dataPages(JetFile file) sync* {
    final map = file.row(_usageMap.page, _usageMap.row);
    if (map == null) {
      throw JetFormatException('The page map of table $name is missing');
    }
    yield* usageMapPages(file, map.page, map.start, map.end);
  }

  /// Every row of the table, as values in the order of [columns]:
  /// null, int, double, String or Uint8List.
  Iterable<List<Object?>> rows(JetFile file) =>
      storedRows(file).map((r) => r.values);

  /// Every row of the table with where it is and its columns' bytes.
  Iterable<JetStoredRow> storedRows(JetFile file) sync* {
    final layout = file.layout;
    for (final number in dataPages(file)) {
      final page = file.page(number);
      final data = ByteData.sublistView(page);
      if (page[0] != 0x01 || data.getUint32(4, .little) != definitionPage) {
        continue;
      }
      final count = data.getUint16(layout.rowCountOffset, .little);
      for (var r = 0; r < count; r++) {
        final row = storedRowAt(file, number, r);
        if (row != null) yield row;
      }
    }
  }

  /// The row whose first place is row [row] of page [page]; null for a
  /// deleted one.
  JetStoredRow? storedRowAt(JetFile file, int page, int row) {
    final place = finalPlaceOf(file, page, row);
    if (place == null) return null;
    final slices = _slices(file, place.page, place.start, place.end);
    return JetStoredRow(
      page: page,
      row: row,
      values: [
        for (final (i, slice) in slices.indexed)
          switch (slice) {
            bool present => present ? 1 : 0,
            (int from, int to) => decodeValue(
              file,
              columns[i],
              place.page,
              from,
              to,
            ),
            _ => null,
          },
      ],
      raw: [
        for (final slice in slices)
          switch (slice) {
            (int from, int to) => Uint8List.fromList(
              place.page.sublist(from, to),
            ),
            _ => null,
          },
      ],
    );
  }

  /// Where the row first placed at [page]:[row] is now: the same place, or
  /// the one its overflow pointer names; null for a deleted row.
  ({Uint8List page, int number, int row, int start, int end, int flags})?
  finalPlaceOf(JetFile file, int page, int row) {
    final first = file.row(page, row);
    if (first == null || first.flags & 0x8000 != 0) return null;
    if (first.flags & 0x4000 == 0) {
      return (
        page: first.page,
        number: page,
        row: row,
        start: first.start,
        end: first.end,
        flags: first.flags,
      );
    }
    // The row moved to another page; its old place keeps a pointer.
    final pointer = ByteData.sublistView(first.page, first.start);
    final targetPage = pointer.getUint32(0, .little) >> 8;
    final targetRow = first.page[first.start];
    final target = file.row(targetPage, targetRow);
    if (target == null) return null;
    return (
      page: target.page,
      number: targetPage,
      row: targetRow,
      start: target.start,
      end: target.end,
      flags: target.flags,
    );
  }

  /// Where each column's value is in the row `[start, end)` of [page]: a
  /// bool for a Yes/No column (the null mask holds it), `(from, to)` for a
  /// value, null for a null.
  List<Object?> _slices(JetFile file, Uint8List page, int start, int end) {
    final layout = file.layout;
    final data = ByteData.sublistView(page);
    final jet3 = layout == .jet3;
    final rowColumns = jet3 ? page[start] : data.getUint16(start, .little);
    final maskSize = (rowColumns + 7) ~/ 8;
    final maskStart = end - maskSize;

    bool present(JetColumn c) =>
        c.number < rowColumns &&
        page[maskStart + c.number ~/ 8] & (1 << (c.number % 8)) != 0;

    // Offsets of the variable-length values; the last entry is where they end.
    var varOffsets = const <int>[];
    if (_varColumnCount > 0) {
      varOffsets = jet3
          ? _jet3VarOffsets(page, start, end, maskSize)
          : _jet4VarOffsets(data, end, maskSize);
    }

    final slices = List<Object?>.filled(columns.length, null);
    for (var i = 0; i < columns.length; i++) {
      final column = columns[i];
      if (column.type == .boolean && !column.calculated) {
        slices[i] = present(column);
        continue;
      }
      if (!present(column)) continue;
      int from;
      int to;
      if (column.isFixed) {
        from = start + layout.rowCountSize + column.fixedOffset;
        // A calculated value's wrapper makes it longer than its type.
        to =
            from +
            (column.type.fixedSize > 0 && !column.calculated
                ? column.type.fixedSize
                : column.length);
      } else {
        if (column.varIndex + 1 >= varOffsets.length) continue;
        from = start + varOffsets[column.varIndex];
        to = start + varOffsets[column.varIndex + 1];
      }
      if (from > to || to > end) {
        throw JetFormatException('A row of table $name is damaged');
      }
      // A long value's wrapper is inside the LVAL data (decodeValue).
      if (column.calculated && !column.type.isLong) {
        final inner = calculatedValue(page, from, to);
        if (inner == null) continue;
        (from, to) = inner;
      }
      slices[i] = (from, to);
    }
    return slices;
  }

  /// Jet 4 keeps a two-byte offset for each variable-length value, in
  /// reverse order before the null mask, then the end of the values.
  List<int> _jet4VarOffsets(ByteData data, int end, int maskSize) {
    final count = data.getUint16(end - maskSize - 2, .little);
    return [
      for (var i = 0; i <= count; i++)
        data.getUint16(end - maskSize - 4 - i * 2, .little),
    ];
  }

  /// Jet 3 keeps one byte per offset, with a jump table that adds 256 for
  /// each jump the value is past (mdbtools' mdb_crack_row3).
  List<int> _jet3VarOffsets(Uint8List page, int start, int end, int maskSize) {
    final last = end - 1;
    final count = page[last - maskSize];
    final rowLength = end - start;
    var jumps = (rowLength - 1) ~/ 256;
    final columnPointer = last - maskSize - jumps - 1;
    // A last jump that is not needed is a dummy entry.
    if ((columnPointer - start - count) ~/ 256 < jumps) jumps--;
    var jumpsUsed = 0;
    return [
      for (var i = 0; i <= count; i++)
        () {
          while (jumpsUsed < jumps &&
              i == page[last - maskSize - jumpsUsed - 1]) {
            jumpsUsed++;
          }
          return page[columnPointer - i] + jumpsUsed * 256;
        }(),
    ];
  }
}

/// The bytes of a table definition, its continuation pages appended
/// without their headers.
Uint8List _definitionBytes(JetFile file, int first) {
  final out = BytesBuilder(copy: false);
  var number = first;
  var pages = 0;
  while (number != 0) {
    final page = file.page(number);
    if (page[0] != 0x02) {
      throw JetFormatException('Page $number is not a table definition');
    }
    out.add(pages == 0 ? page : Uint8List.sublistView(page, 8));
    number = ByteData.sublistView(page).getUint32(4, .little);
    if (++pages > file.pageCount) {
      throw const JetFormatException('A table definition loops');
    }
  }
  return out.takeBytes();
}

/// The pages a usage map marks, from the map's bytes `[start, end)` of
/// [page].
Iterable<int> usageMapPages(
  JetFile file,
  Uint8List page,
  int start,
  int end,
) sync* {
  final data = ByteData.sublistView(page);
  switch (page[start]) {
    case 0x00:
      final first = data.getUint32(start + 1, .little);
      yield* _bitmapPages(page, start + 5, end, first);
    case 0x01:
      // Pointers to pages that are bitmaps themselves.
      final perPage = (file.pageSize - 4) * 8;
      for (var i = 0; start + 1 + i * 4 + 4 <= end; i++) {
        final number = data.getUint32(start + 1 + i * 4, .little);
        if (number == 0) continue;
        final map = file.page(number);
        if (map[0] != 0x05) continue;
        yield* _bitmapPages(map, 4, file.pageSize, i * perPage);
      }
    default:
      throw const JetFormatException('A page map has an unknown type');
  }
}

Iterable<int> _bitmapPages(
  Uint8List bytes,
  int start,
  int end,
  int first,
) sync* {
  for (var i = start; i < end; i++) {
    final b = bytes[i];
    if (b == 0) continue;
    for (var bit = 0; bit < 8; bit++) {
      if (b & (1 << bit) != 0) yield first + (i - start) * 8 + bit;
    }
  }
}

/// UCS-2 text of `[start, end)`, or its compressed form, which starts
/// with FF FE and switches between one and two bytes per character at
/// each zero byte.
String decodeUcs2(Uint8List bytes, int start, int end) {
  if (end - start >= 2 && bytes[start] == 0xFF && bytes[start + 1] == 0xFE) {
    final codes = <int>[];
    var compressed = true;
    var i = start + 2;
    while (i < end) {
      if (bytes[i] == 0) {
        compressed = !compressed;
        i++;
      } else if (compressed) {
        codes.add(bytes[i++]);
      } else {
        if (i + 1 >= end) break;
        codes.add(bytes[i] | bytes[i + 1] << 8);
        i += 2;
      }
    }
    return String.fromCharCodes(codes);
  }
  final length = (end - start) ~/ 2;
  final codes = Uint16List(length);
  for (var i = 0; i < length; i++) {
    codes[i] = bytes[start + i * 2] | bytes[start + i * 2 + 1] << 8;
  }
  return String.fromCharCodes(codes);
}

/// Jet 3 text in the file's Windows code page.
String decodeJet3Text(Uint8List bytes, int start, int end, int codePage) {
  final upper = jetUpperHalf(codePage);
  final out = StringBuffer();
  for (var i = start; i < end; i++) {
    final b = bytes[i];
    out.write(b < 0x80 ? String.fromCharCode(b) : upper[b - 0x80]);
  }
  return out.toString();
}

/// Latin-1 text, for bytes that are ASCII by definition.
String asciiText(Uint8List bytes, int start, int end) =>
    latin1.decode(Uint8List.sublistView(bytes, start, end));
