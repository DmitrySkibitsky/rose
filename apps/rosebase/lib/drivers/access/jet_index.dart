// Index keys and pages of Jet 4 and ACE files, as Jackcess writes and
// reads them (docs/architecture/008-access.md#indexes).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'jet_file.dart';
import 'jet_format.dart';
import 'jet_index_codes.g.dart';
import 'jet_table.dart';

/// An index key cannot be written as Access would write it: the table
/// stays read-only, or the change is refused, with [reason].
final class const JetUnsupported(final JetUnsupportedReason reason)
    implements Exception {
  @override
  String toString() => 'JetUnsupported(${reason.name})';
}

/// Why rows of a table, or a change to them, cannot be written.
enum JetUnsupportedReason() {
  /// An index over text sorted in an order other than General.
  sortOrder,

  /// An index over a type whose keys are not known (OLE, binary over 255
  /// bytes and such).
  indexType,

  /// A Decimal in a descending index of an ACCDB file, whose encoding
  /// sources disagree on.
  descendingDecimal,

  /// A key over 510 bytes, which Access shortens with a checksum whose
  /// exact form is not known.
  longKey,

  /// Text whose key would depend on how Access weighs letters such as ß
  /// and Æ before accented or unprintable characters.
  textWeights,

  /// A relationship Access enforces involves the table: its checks and
  /// cascades are not run.
  relationships,

  /// A calculated column, whose value Access computes.
  calculatedColumns,

  /// Attachments, multi-valued or version-history columns, whose values
  /// live in hidden tables.
  complexColumns,
}

/// An entry of an index page: the key and the row it points to; a node's
/// also the page below it.
final class const JetIndexEntry(
  final Uint8List key,
  final int page,
  final int row, {
  final int child = 0,
});

/// The leaf entries of the index whose root is [root], in key order.
List<JetIndexEntry> readIndexEntries(JetFile file, int root) {
  final out = <JetIndexEntry>[];
  final seen = <int>{};
  void walk(int number) {
    if (!seen.add(number)) {
      throw const JetFormatException('An index loops');
    }
    final page = JetIndexPage.read(file, number);
    if (page.leaf) {
      out.addAll(page.entries);
      return;
    }
    for (final e in page.entries) {
      walk(e.child);
    }
    if (page.childTail != 0) walk(page.childTail);
  }

  walk(root);
  return out;
}

/// An index page, its entries in full (the shared prefix put back).
final class JetIndexPage(
  final int number, {
  required final bool leaf,
  required final int level,
  required final int previous,
  required final int next,

  /// The last child of a node, when it is a leaf: its entry is not stored.
  required final int childTail,
  required final List<JetIndexEntry> entries,
}) {
  /// Where entries start, and the bytes their end bits take before it.
  static const entriesStart = 480;
  static const maskStart = 27;
  static const maskLength = 453;

  static JetIndexPage read(JetFile file, int number) {
    final page = file.page(number);
    final data = ByteData.sublistView(page);
    final type = page[0];
    if (type != 0x03 && type != 0x04) {
      throw JetFormatException('Page $number is not an index page');
    }
    final leaf = type == 0x04;
    final prefixLength = data.getUint16(24, .little);
    final prefix = Uint8List.sublistView(
      page,
      entriesStart,
      entriesStart + prefixLength,
    );
    final entries = <JetIndexEntry>[];
    var start = prefixLength;
    for (var bit = 0; bit < maskLength * 8; bit++) {
      if (page[maskStart + bit ~/ 8] & (1 << (bit % 8)) == 0) continue;
      final end = bit;
      if (end < start || entriesStart + end > file.pageSize) {
        throw JetFormatException('Index page $number is damaged');
      }
      final bytes = Uint8List(prefixLength + end - start)
        ..setAll(0, prefix)
        ..setAll(
          prefixLength,
          Uint8List.sublistView(page, entriesStart + start, entriesStart + end),
        );
      entries.add(_entry(bytes, leaf: leaf, number: number));
      start = end;
    }
    return JetIndexPage(
      number,
      leaf: leaf,
      level: page[26],
      previous: data.getUint32(12, .little),
      next: data.getUint32(16, .little),
      childTail: leaf ? 0 : data.getUint32(20, .little),
      entries: entries,
    );
  }

  static JetIndexEntry _entry(
    Uint8List bytes, {
    required bool leaf,
    required int number,
  }) {
    final pointer = leaf ? 4 : 8;
    if (bytes.length < pointer) {
      throw JetFormatException('Index page $number is damaged');
    }
    final at = bytes.length - pointer;
    final data = ByteData.sublistView(bytes);
    return JetIndexEntry(
      Uint8List.sublistView(bytes, 0, at),
      bytes[at] << 16 | bytes[at + 1] << 8 | bytes[at + 2],
      bytes[at + 3],
      child: leaf ? 0 : data.getUint32(at + 4),
    );
  }
}

/// A column's value as the key encoder takes it: a bool for Yes/No, a
/// String for text and memo, the bytes the row holds for any other type,
/// null for a null.
typedef JetKeyValue = Object?;

/// The key of [values] (one per column of [index]) in the file of
/// [version]. Throws [JetUnsupported] for what cannot be encoded as Access
/// would.
Uint8List jetIndexKey(
  JetPhysicalIndex index,
  List<JetKeyValue> values,
  JetVersion version,
) {
  final out = BytesBuilder();
  for (final (i, c) in index.columns.indexed) {
    _writeKeyColumn(out, c, values[i], version);
  }
  final key = out.takeBytes();
  if (key.length > 510) {
    throw const JetUnsupported(.longKey);
  }
  return key;
}

/// Whether every column of [index] can be encoded in a file of [version];
/// the reason when one cannot.
JetUnsupportedReason? jetIndexSupport(
  JetPhysicalIndex index,
  JetVersion version,
) {
  for (final c in index.columns) {
    final column = c.column;
    switch (column.type) {
      case .text || .memo:
        if (_sortOrderOf(column, version) == null) return .sortOrder;
      case .numeric when version.isAce && !c.ascending:
        return .descendingDecimal;
      case .ole || .bigBinary:
        return .indexType;
      default:
        break;
    }
    if (column.calculated) return .indexType;
  }
  return null;
}

void _writeKeyColumn(
  BytesBuilder out,
  JetIndexColumn indexColumn,
  JetKeyValue value,
  JetVersion version,
) {
  final JetIndexColumn(:column, :ascending) = indexColumn;
  final start = ascending ? 0x7F : 0x80;
  if (column.type == .boolean) {
    final on = value == true;
    out.addByte(start);
    out.addByte(ascending ? (on ? 0x00 : 0xFF) : (on ? 0xFF : 0x00));
    return;
  }
  if (value == null) {
    out.addByte(ascending ? 0x00 : 0xFF);
    return;
  }
  out.addByte(start);
  switch (column.type) {
    case .byte:
      final v = (value as Uint8List)[0];
      out.addByte(ascending ? v : v ^ 0xFF);
    case .integer || .long || .money || .complex || .bigInt:
      final v = _bigEndian(value as Uint8List);
      v[0] ^= 0x80;
      out.add(ascending ? v : _flipped(v));
    case .float || .double || .dateTime:
      final v = _bigEndian(value as Uint8List);
      final negative = v[0] & 0x80 != 0;
      if (ascending) {
        out.add(negative ? _flipped(v) : (v..[0] ^= 0x80));
      } else {
        out.add(negative ? v : _flipped(v..[0] ^= 0x80));
      }
    case .numeric:
      out.add(_numericKey(value as Uint8List, ascending, version));
    case .guid:
      final v = value as Uint8List;
      // The row holds the first three groups little-endian; keys are in
      // text order.
      final text = Uint8List.fromList([
        v[3], v[2], v[1], v[0], v[5], v[4], v[7], v[6], //
        ...v.sublist(8, 16),
      ]);
      _writeGeneralBinary(out, text, ascending);
    case .binary:
      _writeGeneralBinary(out, value as Uint8List, ascending);
    case .extDateTime:
      final v = value as Uint8List;
      for (var block = 0; block < 5; block++) {
        for (var i = block * 8; i < block * 8 + 8; i++) {
          out.addByte(ascending ? v[i] : v[i] ^ 0xFF);
        }
        out.addByte(0x09);
      }
      for (var i = 40; i < 42; i++) {
        out.addByte(ascending ? v[i] : v[i] ^ 0xFF);
      }
      out.add(
        ascending
            ? const [0, 0, 0, 0, 0, 0, 0x02]
            : const [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFD],
      );
    case .text || .memo:
      final order = _sortOrderOf(column, version);
      if (order == null) throw const JetUnsupported(.sortOrder);
      _writeText(out, value as String, ascending, order);
    case .boolean || .ole || .bigBinary:
      throw const JetUnsupported(.indexType);
  }
}

Uint8List _bigEndian(Uint8List littleEndian) =>
    Uint8List.fromList(littleEndian.reversed.toList());

Uint8List _flipped(Uint8List bytes) {
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] ^= 0xFF;
  }
  return bytes;
}

/// A Decimal as the row holds it (sign byte, then four 32-bit words, most
/// significant first, each little-endian) as a key.
Uint8List _numericKey(Uint8List row, bool ascending, JetVersion version) {
  final negative = row[0] != 0;
  final v = Uint8List(17);
  for (var word = 0; word < 4; word++) {
    for (var b = 0; b < 4; b++) {
      v[1 + word * 4 + b] = row[1 + word * 4 + 3 - b];
    }
  }
  if (version.isAce) {
    v[0] = 0xFF;
    if (negative == ascending) _flipped(v);
  } else {
    v[0] = negative ? 0x80 : 0x00;
    if (negative == ascending) _flipped(v);
    v[0] = negative ? 0x00 : 0xFF;
  }
  return v;
}

/// Bytes in segments of 8, each followed by 0x09 when more follow, the
/// last padded and followed by its length.
void _writeGeneralBinary(BytesBuilder out, Uint8List value, bool ascending) {
  for (var at = 0; at < value.length; at += 8) {
    final last = at + 8 >= value.length;
    final segment = Uint8List(8)
      ..setAll(0, value.sublist(at, last ? value.length : at + 8));
    if (!last) {
      out.add(ascending ? segment : _flipped(segment));
      out.addByte(0x09);
    } else {
      final length = value.length - at;
      final bytes = Uint8List(9)
        ..setAll(0, segment)
        ..[8] = length;
      out.add(ascending ? bytes : _flipped(bytes));
    }
  }
}

// Text.

/// How a character weighs in a text key, from the sort order's tables.
final class const _CharCodes({
  required final String type,
  final Uint8List? inline,
  final Uint8List? extra,
  final Uint8List? unprintable,
  final int modifier = 0,
  final int crazy = 0,
}) {
  bool get simple => type == 'S';
}

/// The General (2010 and later) and General Legacy sort orders.
enum _SortOrder() {
  generalLegacy,
  general,
}

_SortOrder? _sortOrderOf(JetColumn column, JetVersion version) => switch ((
  column.sortLocale,
  column.sortVersion,
)) {
  (0, _) => version.code >= JetVersion.ace14.code ? .general : .generalLegacy,
  (1033, 0) => .generalLegacy,
  (1033, 1) => .general,
  _ => null,
};

/// Each order's codes for U+0000 to U+FFFF; surrogates have none.
final Map<_SortOrder, List<_CharCodes?>> _codes = _loadCodes();

/// Characters whose weight is that of two or more others, such as ß and
/// Æ, by sort order.
final Map<_SortOrder, Set<int>> _expansions = {
  for (final MapEntry(:key, :value) in _codes.entries)
    key: _findExpansions(value),
};

Map<_SortOrder, List<_CharCodes?>> _loadCodes() {
  final lines = const LineSplitter().convert(
    utf8.decode(ZLibCodec().decode(base64.decode(jetIndexCodes))),
  );
  var at = 0;
  List<String> file() {
    final count = int.parse(lines[at++]);
    final out = lines.sublist(at, at + count);
    at += count;
    return out;
  }

  List<_CharCodes?> order() {
    final low = file();
    final high = file();
    final codes = List<_CharCodes?>.filled(0x10000, null);
    for (var c = 0; c < 0x100; c++) {
      codes[c] = _parseCodes(low[c]);
    }
    var line = 0;
    for (var c = 0x100; c < 0x10000; c++) {
      if (c >= 0xD800 && c <= 0xDFFF) continue;
      codes[c] = _parseCodes(high[line++]);
    }
    return codes;
  }

  return {_SortOrder.generalLegacy: order(), _SortOrder.general: order()};
}

_CharCodes _parseCodes(String line) {
  final type = line[0];
  final fields = line.length > 1 ? line.substring(1).split(',') : <String>[];
  Uint8List? bytes(int i) {
    if (i >= fields.length || fields[i].isEmpty) return null;
    final hex = fields[i].length.isOdd ? '0${fields[i]}' : fields[i];
    return Uint8List.fromList([
      for (var j = 0; j < hex.length; j += 2)
        int.parse(hex.substring(j, j + 2), radix: 16),
    ]);
  }

  return switch (type) {
    'S' || 'G' => _CharCodes(type: type, inline: bytes(0)),
    'I' => _CharCodes(type: type, inline: bytes(0), extra: bytes(1)),
    'U' => _CharCodes(type: type, unprintable: bytes(0)),
    'P' => _CharCodes(type: type, modifier: bytes(0)![0]),
    'Z' => _CharCodes(
      type: type,
      inline: bytes(0),
      extra: bytes(1),
      crazy: fields[2] == '1' ? 0x02 : 0x03,
    ),
    _ => const _CharCodes(type: 'X'),
  };
}

/// A character is an expansion when its inline weight is the weights of
/// two or more other characters one after another.
Set<int> _findExpansions(List<_CharCodes?> codes) {
  final weights = <String>{};
  for (final c in codes) {
    final inline = c?.inline;
    if (inline != null) weights.add(String.fromCharCodes(inline));
  }
  final shortest = weights.fold(1 << 30, (m, w) => w.length < m ? w.length : m);
  final out = <int>{};
  for (var ch = 0; ch < codes.length; ch++) {
    final inline = codes[ch]?.inline;
    if (inline == null || inline.length < 2 * shortest) continue;
    final w = String.fromCharCodes(inline);
    // splits[i]: the least pieces that make w[0, i).
    final splits = List<int?>.filled(w.length + 1, null)..[0] = 0;
    for (var i = 0; i < w.length; i++) {
      final done = splits[i];
      if (done == null) continue;
      for (var j = i + shortest; j <= w.length; j++) {
        if (i == 0 && j == w.length) continue;
        if (!weights.contains(w.substring(i, j))) continue;
        final pieces = done + 1;
        if (splits[j] == null || pieces < splits[j]!) splits[j] = pieces;
      }
    }
    if ((splits[w.length] ?? 0) >= 2) out.add(ch);
  }
  return out;
}

/// The text part of a key (Jackcess' writeNonNullIndexTextValue).
void _writeText(
  BytesBuilder out,
  String value,
  bool ascending,
  _SortOrder order,
) {
  var text = value.length > 255 ? value.substring(0, 255) : value;
  var length = text.length;
  while (length > 0 && text.codeUnitAt(length - 1) == 0x20) {
    length--;
  }
  text = text.substring(0, length);

  final codes = _codes[order]!;
  final expansions = _expansions[order]!;
  final key = BytesBuilder();
  BytesBuilder? extra;
  var extraChars = 0;
  var extraPrefix = 0;
  final unprintable = BytesBuilder();
  final crazy = <int>[];
  var charOffset = 0;
  var expanded = false;

  for (final c in text.codeUnits) {
    if (c >= 0xD800 && c <= 0xDFFF) {
      // General weighs the halves of a pair; General Legacy ignores them.
      if (order == .general) throw const JetUnsupported(.textWeights);
      continue;
    }
    final h = codes[c]!;
    final offset = charOffset;
    if (h.inline case final inline?) {
      key.add(inline);
      charOffset++;
    }
    // An expansion shifts the offsets of the characters after it only.
    final expandsNext = expansions.contains(c);
    if (h.simple) {
      if (expandsNext) expanded = true;
      continue;
    }
    final special =
        h.extra != null ||
        h.modifier != 0 ||
        h.unprintable != null ||
        h.crazy != 0;
    // Access counts an expansion as several characters here; Jackcess,
    // and so this encoder, as one.
    if (special && expanded) throw const JetUnsupported(.textWeights);

    if (h.extra != null || h.modifier != 0) {
      final x = extra ??= BytesBuilder();
      if (extraChars < offset) {
        for (var i = extraChars; i < offset; i++) {
          x.addByte(0x02);
        }
        extraChars = offset;
      }
      if (h.extra case final bytes?) {
        x.add(bytes);
        extraChars++;
      } else if (x.length > 0) {
        final bytes = x.takeBytes();
        bytes[bytes.length - 1] = (bytes.last + h.modifier) & 0xFF;
        x.add(bytes);
      } else {
        x.addByte(h.modifier);
        extraPrefix = 1;
      }
    }
    if (h.unprintable case final bytes?) {
      final x = extra;
      final at = x == null
          ? offset
          : x.length + offset - extraChars - extraPrefix;
      final code = (7 + 4 * at) | 0x8000;
      unprintable
        ..addByte(code >> 8 & 0xFF)
        ..addByte(code & 0xFF)
        ..addByte(0x06)
        ..add(bytes);
    }
    if (h.crazy != 0) crazy.add(h.crazy);
    if (expandsNext) expanded = true;
  }

  key.addByte(0x01);
  final extraBytes = extra?.takeBytes() ?? Uint8List(0);
  var extraEnd = extraBytes.length;
  while (extraEnd > 0 && extraBytes[extraEnd - 1] <= 0x02) {
    extraEnd--;
  }
  if (extraEnd > 0) key.add(Uint8List.sublistView(extraBytes, 0, extraEnd));
  if (crazy.isNotEmpty || unprintable.length > 0) {
    key
      ..addByte(0x01)
      ..addByte(0x01);
    if (crazy.isNotEmpty) {
      final count = crazy.length;
      var end = crazy.length;
      while (end > 0 && crazy[end - 1] == 0x03) {
        end--;
      }
      var byte = 0x80;
      var n = 0;
      for (var i = 0; i < end; i++) {
        byte |= crazy[i] << ((2 - n) * 2);
        if (++n == 3) {
          key.addByte(byte);
          byte = 0x80;
          n = 0;
        }
      }
      if (n > 0) key.addByte(byte);
      final repeats = (count + 6) ~/ 7;
      key
        ..addByte(0xFF)
        ..addByte(0x02)
        ..add(List.filled(repeats, 0x80))
        ..addByte(0xFF)
        ..add(List.filled(repeats, 0x80));
      if (unprintable.length > 0) key.addByte(0xFF);
    }
    if (unprintable.length > 0) {
      key
        ..addByte(0x01)
        ..add(unprintable.takeBytes());
    }
  }
  if (ascending) {
    out
      ..add(key.takeBytes())
      ..addByte(0x00);
  } else {
    out
      ..add(_flipped(key.takeBytes()))
      ..addByte(0xFF)
      ..addByte(0x00);
  }
}
