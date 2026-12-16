// Rows as Access stores them, made from the copy's values: the inverse of
// the reader, as Jackcess writes them (docs/architecture/008-access.md#writing-rows).

import 'dart:convert';
import 'dart:typed_data';

import 'access_dates.dart';
import 'jet_file.dart';
import 'jet_table.dart';
import 'jet_usage_map.dart';

/// A calculated Decimal's value that is a Decimal column's own, as text:
/// Access stores it with no variant type in its first two bytes, where a
/// value it computed has 14 (`VT_DECIMAL`), as `calcFieldV2010.accdb`
/// shows.
final class const JetCopiedDecimal(final String text);

/// A value that does not fit its column; nothing was written.
final class const JetValueException(final String message) implements Exception {
  @override
  String toString() => message;
}

/// The largest row a data page takes.
const jetMaxRowSize = 4060;

/// Room in an empty data page: its size less the 14-byte header.
const jetEmptyPageSpace = 4096 - 14;

/// The longest memo or OLE value kept in the row itself.
const _maxInlineLongValue = 64;

/// The most bytes of a long value one LVAL row holds.
const _maxLongValueRow = 4076;

/// A column's value as bytes, before it is placed: the row's bytes for a
/// fixed or variable value, or a long value's data, written to LVAL pages
/// when the row is made.
sealed class const JetColumnBytes();

final class const _Plain(final Uint8List bytes) extends JetColumnBytes;

final class const _Long(final Uint8List data) extends JetColumnBytes;

/// Bytes kept from the stored row: a value that did not change.
final class const _Kept(final Uint8List bytes) extends JetColumnBytes;

/// Makes rows for one table and writes their long values, within one
/// change of the file.
class JetRowWriter(final JetFile file, final JetTable table) {
  /// The LVAL page being filled, per long-value column or for the table.
  final _longValuePages = <int, int>{};

  /// The bytes of [value] for [column], or null for a null; Yes/No gives
  /// null too: its value goes into [JetRowWriter.makeRow] apart.
  JetColumnBytes? bytesOf(JetColumn column, Object? value) {
    if (value == null) return null;
    if (column.calculated) return _calculated(column, value);
    return _bytesOf(column, value);
  }

  JetColumnBytes _bytesOf(JetColumn column, Object value) {
    final name = column.name;
    Never invalid(String what) =>
        throw JetValueException('Column $name: $what');
    switch (column.type) {
      case .boolean:
        throw StateError('A Yes/No value is in the null mask');
      case .byte:
        final n = _integer(value, 0, 255, invalid);
        return _Plain(Uint8List.fromList([n]));
      case .integer:
        final n = _integer(value, -0x8000, 0x7FFF, invalid);
        return _Plain(
          Uint8List(2)..buffer.asByteData().setInt16(0, n, .little),
        );
      case .long || .complex:
        final n = _integer(value, -0x80000000, 0x7FFFFFFF, invalid);
        return _Plain(
          Uint8List(4)..buffer.asByteData().setInt32(0, n, .little),
        );
      case .bigInt:
        final n = _integer(
          value,
          -0x8000000000000000,
          0x7FFFFFFFFFFFFFFF,
          invalid,
        );
        return _Plain(
          Uint8List(8)..buffer.asByteData().setInt64(0, n, .little),
        );
      case .money:
        final scaled = _exact(value, 4, invalid);
        if (scaled.bitLength > 63) invalid('the amount is too large');
        return _Plain(
          Uint8List(8)
            ..buffer.asByteData().setInt64(0, scaled.toInt(), .little),
        );
      case .float:
        final n = _real(value, invalid);
        return _Plain(
          Uint8List(4)..buffer.asByteData().setFloat32(0, n, .little),
        );
      case .double:
        final n = _real(value, invalid);
        return _Plain(
          Uint8List(8)..buffer.asByteData().setFloat64(0, n, .little),
        );
      case .dateTime:
        final serial = switch (value) {
          num n => n.toDouble(),
          String s => switch (parseAccessDate(s)) {
            final d? => accessSerial(d),
            null => invalid('"$s" is not a date'),
          },
          _ => invalid('not a date'),
        };
        return _Plain(
          Uint8List(8)..buffer.asByteData().setFloat64(0, serial, .little),
        );
      case .extDateTime:
        return _Plain(_extendedDate(value, invalid));
      case .guid:
        return _Plain(_guid(value, invalid));
      case .numeric:
        return _Plain(_decimal(value, column, invalid));
      case .text:
        final text = value is String ? value : '$value';
        if (text.length > column.length ~/ 2) {
          invalid(
            'the text is longer than its ${column.length ~/ 2} characters',
          );
        }
        return _Plain(_encodeText(text, column.compressed));
      case .memo:
        final text = value is String ? value : '$value';
        return _Long(_encodeText(text, column.compressed));
      case .binary:
        if (value is! Uint8List) invalid('not binary data');
        if (value.length > column.length) {
          invalid('the data is longer than its ${column.length} bytes');
        }
        return _Plain(value);
      case .ole:
        if (value is! Uint8List) invalid('not binary data');
        return _Long(value);
      case .bigBinary:
        invalid('this type is not written');
    }
  }

  /// A calculated column's value inside the wrapper Access keeps it in
  /// (Jackcess' CalculatedColumnUtil): 16 zero bytes, the value's length,
  /// the value, 3 zero bytes. A Yes/No is a byte there, not in the null
  /// mask; a Decimal has a layout of its own. Text is compressed where it
  /// can be and a Memo's never, as Access writes them in
  /// `calcFieldV2010.accdb`, whatever the column's flags say.
  JetColumnBytes _calculated(JetColumn column, Object value) {
    Never invalid(String what) =>
        throw JetValueException('Column ${column.name}: $what');
    switch (column.type) {
      case .boolean:
        final on = switch (value) {
          bool b => b,
          num n => n != 0,
          String s => s != '0' && s.toLowerCase() != 'false' && s.isNotEmpty,
          _ => false,
        };
        return _Plain(_wrapCalculated(Uint8List.fromList([on ? 0xFF : 0])));
      case .numeric:
        return _Plain(_wrapCalculated(_calculatedDecimal(value, invalid)));
      case .text:
        final text = '$value';
        final room = (column.length - _calculatedExtra) ~/ 2;
        if (text.length > room) {
          invalid('the text is longer than its $room characters');
        }
        return _Plain(_wrapCalculated(_encodeText(text, true)));
      case .memo:
        return _Long(_wrapCalculated(_encodeText('$value', false)));
      case .ole || .binary || .bigBinary:
        invalid('a calculated value of this type is not written');
      default:
        return _Plain(_wrapCalculated(rawBytes(_bytesOf(column, value))));
    }
  }

  /// The stored bytes of a value that did not change: written as they
  /// were, a long value's header with them. A calculated value's are the
  /// value inside its wrapper, which is put back.
  JetColumnBytes kept(JetColumn column, Uint8List bytes) =>
      column.calculated && !column.type.isLong
      ? _Plain(_wrapCalculated(bytes))
      : _Kept(bytes);

  /// The bytes an index key is made of: the row's bytes of the value.
  Uint8List rawBytes(JetColumnBytes bytes) => switch (bytes) {
    _Plain(:final bytes) || _Kept(:final bytes) => bytes,
    _Long(:final data) => data,
  };

  /// The row for [values] (one per column of the table, as [bytesOf]
  /// gives them) and [booleans] (the Yes/No columns that are set, by
  /// number), at least [minSize] bytes. Long values are written to LVAL
  /// pages now.
  Uint8List makeRow(
    List<JetColumnBytes?> values,
    Set<int> booleans, {
    int minSize = 0,
  }) {
    final columns = table.columns;
    final maxColumns = table.maxColumns;
    final varCount = table.varColumnCount;
    final maskSize = (maxColumns + 7) ~/ 8;
    final mask = Uint8List(maskSize);
    void setBit(int number) => mask[number ~/ 8] |= 1 << (number % 8);

    final out = BytesBuilder();
    final count = Uint8List(2)
      ..buffer.asByteData().setUint16(0, maxColumns, .little);
    out.add(count);

    // The fixed area: each fixed column at its offset, nulls as zeros.
    var fixedEnd = 0;
    for (final c in columns) {
      if (c.isFixed && !_inMask(c)) {
        final end = c.fixedOffset + _fixedLength(c);
        if (end > fixedEnd) fixedEnd = end;
      }
    }
    final fixed = Uint8List(fixedEnd);
    for (final (i, c) in columns.indexed) {
      if (_inMask(c)) {
        if (booleans.contains(c.number)) setBit(c.number);
        continue;
      }
      if (!c.isFixed) continue;
      final value = values[i];
      if (value == null) continue;
      final bytes = switch (value) {
        _Plain(:final bytes) || _Kept(:final bytes) => bytes,
        _Long() => throw StateError('A fixed column holds a long value'),
      };
      fixed.setAll(c.fixedOffset, bytes);
      setBit(c.number);
    }
    out.add(fixed);

    if (varCount == 0) {
      _pad(out, minSize, maskSize);
      out.add(mask);
      return out.takeBytes();
    }

    // The variable area, by place in the offset table.
    final variable = [
      for (final (i, c) in columns.indexed)
        if (!c.isFixed && !_inMask(c)) (i, c),
    ]..sort((a, b) => a.$2.varIndex.compareTo(b.$2.varIndex));
    final longCount = [
      for (final (i, c) in variable)
        if (c.type.isLong && values[i] != null) i,
    ].length;
    var budget =
        jetMaxRowSize -
        (2 + fixedEnd) -
        (maskSize + 4 + 2 * varCount) -
        12 * longCount;
    final offsets = List<int>.filled(varCount, 0);
    var filled = 0;
    for (final (i, c) in variable) {
      final position = out.length;
      while (filled <= c.varIndex && filled < varCount) {
        offsets[filled++] = position;
      }
      final value = values[i];
      if (value == null) continue;
      final Uint8List bytes;
      switch (value) {
        case _Plain(bytes: final b) || _Kept(bytes: final b):
          bytes = b;
        case _Long(:final data):
          bytes = _longValue(c, data, budget);
          budget += 12;
      }
      out.add(bytes);
      budget -= bytes.length;
      setBit(c.number);
    }
    final end = out.length;
    while (filled < varCount) {
      offsets[filled++] = end;
    }
    _pad(out, minSize, maskSize + 4 + 2 * varCount);
    final trailer = ByteData(4 + 2 * varCount);
    trailer.setUint16(0, end, .little);
    for (var k = 0; k < varCount; k++) {
      trailer.setUint16(2 + 2 * k, offsets[varCount - 1 - k], .little);
    }
    trailer.setUint16(2 + 2 * varCount, varCount, .little);
    out.add(trailer.buffer.asUint8List());
    out.add(mask);
    final row = out.takeBytes();
    if (row.length > jetMaxRowSize) {
      throw JetValueException(
        'The row is ${row.length} bytes; Access keeps at most $jetMaxRowSize',
      );
    }
    return row;
  }

  static void _pad(BytesBuilder out, int minSize, int trailer) {
    final missing = minSize - out.length - trailer;
    if (missing > 0) out.add(Uint8List(missing));
  }

  /// A Yes/No column's value is its null mask bit; a calculated one's is
  /// a byte in its wrapper.
  static bool _inMask(JetColumn c) => c.type == .boolean && !c.calculated;

  static int _fixedLength(JetColumn c) =>
      c.type.fixedSize > 0 ? c.type.fixedSize : c.length;

  /// The 12-byte header of a long value, and the value itself when it fits
  /// in the row; otherwise written to LVAL pages.
  Uint8List _longValue(JetColumn column, Uint8List data, int budget) {
    final length = data.length;
    if (length > 0x3FFFFFFF) {
      throw JetValueException('Column ${column.name}: the value is too long');
    }
    final header = ByteData(12);
    if (12 + length <= budget && length <= _maxInlineLongValue) {
      header.setUint32(0, length | 0x80000000, .little);
      return Uint8List.fromList([...header.buffer.asUint8List(), ...data]);
    }
    if (length <= _maxLongValueRow) {
      final (page, row) = _addLongValueRow(column, data);
      header.setUint32(0, length | 0x40000000, .little);
      header.setUint32(4, row | page << 8, .little);
      return header.buffer.asUint8List();
    }
    // A chain: each link names the next, the last none.
    final chunks = <Uint8List>[
      for (var at = 0; at < length; at += _maxLongValueRow - 4)
        Uint8List.sublistView(
          data,
          at,
          at + _maxLongValueRow - 4 < length
              ? at + _maxLongValueRow - 4
              : length,
        ),
    ];
    var next = (page: 0, row: 0);
    for (final chunk in chunks.reversed) {
      final link = Uint8List(4 + chunk.length);
      ByteData.sublistView(link)
          .setUint32(0, next.row | next.page << 8, .little);
      link.setAll(4, chunk);
      final (page, row) = _addLongValueRow(column, link);
      next = (page: page, row: row);
    }
    header.setUint32(0, length, .little);
    header.setUint32(4, next.row | next.page << 8, .little);
    return header.buffer.asUint8List();
  }

  /// Adds [bytes] as a row of an LVAL page with room for it.
  (int, int) _addLongValueRow(JetColumn column, Uint8List bytes) {
    final maps = table.longValueMaps[column.number];
    final key = maps == null ? -1 : column.number;
    var page = _longValuePages[key];
    if (page == null || !jetRowFits(file.page(page), bytes.length)) {
      if (page != null && maps != null) {
        JetUsageMap(file, maps.free.page, maps.free.row).remove(page);
      }
      page = allocatePage(file);
      final bytesOfPage = file.edit(page);
      final data = ByteData.sublistView(bytesOfPage);
      bytesOfPage[0] = 0x01;
      bytesOfPage[1] = 0x01;
      data.setUint16(2, jetEmptyPageSpace, .little);
      bytesOfPage.setAll(4, ascii.encode('LVAL'));
      if (maps != null) {
        JetUsageMap(file, maps.owned.page, maps.owned.row).add(page);
        JetUsageMap(file, maps.free.page, maps.free.row).add(page);
      }
      _longValuePages[key] = page;
    }
    final row = jetAddRow(file, page, bytes);
    return (page, row);
  }
}

/// Whether a row of [size] bytes fits on data page [page].
bool jetRowFits(Uint8List page, int size) {
  final data = ByteData.sublistView(page);
  return size + 2 <= data.getUint16(2, .little) &&
      data.getUint16(12, .little) < 255;
}

/// Adds [bytes] as a new row of data page [number], with [flags] in its
/// offset; the row's number.
int jetAddRow(JetFile file, int number, Uint8List bytes, {int flags = 0}) {
  final page = file.edit(number);
  final data = ByteData.sublistView(page);
  final free = data.getUint16(2, .little);
  final count = data.getUint16(12, .little);
  final end = count == 0
      ? page.length
      : data.getUint16(14 + (count - 1) * 2, .little) & 0x1FFF;
  final start = end - bytes.length;
  data.setUint16(2, free - bytes.length - 2, .little);
  data.setUint16(12, count + 1, .little);
  data.setUint16(14 + count * 2, start | flags, .little);
  page.setAll(start, bytes);
  return count;
}

int _integer(Object value, int min, int max, Never Function(String) invalid) {
  final n = switch (value) {
    int n => n,
    double d when d == d.truncateToDouble() && d.isFinite => d.toInt(),
    String s => int.tryParse(s.trim()) ?? invalid('"$s" is not a whole number'),
    _ => invalid('not a whole number'),
  };
  if (n < min || n > max) invalid('$n is outside $min to $max');
  return n;
}

double _real(Object value, Never Function(String) invalid) => switch (value) {
  num n => n.toDouble(),
  String s => double.tryParse(s.trim()) ?? invalid('"$s" is not a number'),
  _ => invalid('not a number'),
};

/// [value] times 10^[scale], exactly: a value with more decimals is refused.
BigInt _exact(Object value, int scale, Never Function(String) invalid) {
  final text = switch (value) {
    int n => '$n',
    // The shortest text that reads back as the double, as typed.
    double d when d.isFinite => _plainDecimal(d),
    String s => s.trim(),
    _ => invalid('not a number'),
  };
  final match = RegExp(r'^([+-]?)(\d*)(?:\.(\d*))?$').firstMatch(text);
  if (match == null || (match[2]!.isEmpty && (match[3] ?? '').isEmpty)) {
    invalid('"$text" is not a number');
  }
  var fraction = match[3] ?? '';
  final trimmed = fraction.replaceFirst(RegExp(r'0+$'), '');
  if (trimmed.length > scale) invalid('$text has more than $scale decimals');
  fraction = fraction.padRight(scale, '0').substring(0, scale);
  final digits = '${match[2]}$fraction';
  final unscaled = BigInt.parse(digits.isEmpty ? '0' : digits);
  return match[1] == '-' ? -unscaled : unscaled;
}

/// [value] as a Decimal of [scale] decimals writes it: exact text with
/// that many decimals; a value with more is refused.
String jetDecimalText(Object value, int scale) {
  final unscaled = _exact(
    value,
    scale,
    (what) => throw JetValueException(what),
  );
  final digits = unscaled.abs().toString().padLeft(scale + 1, '0');
  final sign = unscaled.isNegative ? '-' : '';
  if (scale == 0) return '$sign$digits';
  final point = digits.length - scale;
  return '$sign${digits.substring(0, point)}.${digits.substring(point)}';
}

/// A double in decimal notation without an exponent.
String _plainDecimal(double d) {
  final text = d.toString();
  if (!text.contains('e')) return text;
  final [mantissa, exponent] = text.split('e');
  final e = int.parse(exponent);
  final negative = mantissa.startsWith('-');
  final digits = mantissa.replaceAll(RegExp(r'[-.]'), '');
  final point = mantissa.replaceFirst('-', '').indexOf('.');
  final integerDigits = (point < 0 ? digits.length : point) + e;
  final String plain;
  if (integerDigits <= 0) {
    plain = '0.${'0' * -integerDigits}$digits';
  } else if (integerDigits >= digits.length) {
    plain = digits + '0' * (integerDigits - digits.length);
  } else {
    plain =
        '${digits.substring(0, integerDigits)}.${digits.substring(integerDigits)}';
  }
  return negative ? '-$plain' : plain;
}

/// A Decimal: the sign byte, then the unscaled value as four 32-bit words,
/// the most significant first, each little-endian.
Uint8List _decimal(
  Object value,
  JetColumn column,
  Never Function(String) invalid,
) {
  final scaled = _exact(value, column.scale, invalid);
  final magnitude = scaled.abs();
  if (magnitude.toString().length > column.precision &&
      magnitude != BigInt.zero) {
    invalid(
      '${magnitude.toString().length} digits do not fit '
      'its precision of ${column.precision}',
    );
  }
  final out = Uint8List(17);
  out[0] = scaled.isNegative ? 0x80 : 0x00;
  final data = ByteData.sublistView(out);
  final mask = BigInt.from(0xFFFFFFFF);
  for (var word = 0; word < 4; word++) {
    final shift = (3 - word) * 32;
    data.setUint32(
      1 + word * 4,
      ((magnitude >> shift) & mask).toInt(),
      .little,
    );
  }
  return out;
}

/// `{xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx}`, the first three groups stored
/// little-endian.
Uint8List _guid(Object value, Never Function(String) invalid) {
  if (value is Uint8List && value.length == 16) return value;
  final text = '$value'.trim();
  final match = RegExp(
    r'^\{?([0-9a-fA-F]{8})-([0-9a-fA-F]{4})-([0-9a-fA-F]{4})-'
    r'([0-9a-fA-F]{4})-([0-9a-fA-F]{12})\}?$',
  ).firstMatch(text);
  if (match == null) invalid('"$text" is not a GUID');
  final hex = match.groups([1, 2, 3, 4, 5]).join();
  final bytes = Uint8List.fromList([
    for (var i = 0; i < 32; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
  return Uint8List.fromList([
    bytes[3], bytes[2], bytes[1], bytes[0], bytes[5], bytes[4], //
    bytes[7], bytes[6], ...bytes.sublist(8),
  ]);
}

/// Date/Time Extended: `<19 digits of days since 0001-01-01>:<12 digits of
/// seconds><7 digits of 100 ns>:7` and a NUL, from the reader's text.
Uint8List _extendedDate(Object value, Never Function(String) invalid) {
  final text = '$value'.trim();
  final match = RegExp(
    r'^(\d{4})-(\d\d)-(\d\d)(?: (\d\d):(\d\d):(\d\d)(?:\.(\d{1,7}))?)?$',
  ).firstMatch(text);
  if (match == null) invalid('"$text" is not a date');
  final day = DateTime.utc(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  if (day.month != int.parse(match[2]!) || day.day != int.parse(match[3]!)) {
    invalid('"$text" is not a date');
  }
  final days = day.difference(DateTime.utc(1)).inDays;
  final seconds =
      int.parse(match[4] ?? '0') * 3600 +
      int.parse(match[5] ?? '0') * 60 +
      int.parse(match[6] ?? '0');
  if (seconds >= 86400) invalid('"$text" is not a time of day');
  final ticks = (match[7] ?? '').padRight(7, '0');
  final stored =
      '${days.toString().padLeft(19, '0')}:'
      '${seconds.toString().padLeft(12, '0')}$ticks:7';
  return Uint8List.fromList([...ascii.encode(stored), 0]);
}

/// Text as Jet 4 stores it: one byte per character after `FF FE` when the
/// column allows it and every character is in U+0001–U+00FF, else UTF-16LE.
Uint8List _encodeText(String text, bool compressible) {
  final units = text.codeUnits;
  if (compressible &&
      units.length > 2 &&
      units.length <= 1024 &&
      units.every((u) => u >= 0x01 && u <= 0xFF)) {
    return Uint8List.fromList([0xFF, 0xFE, ...units]);
  }
  final out = Uint8List(units.length * 2);
  for (var i = 0; i < units.length; i++) {
    out[i * 2] = units[i] & 0xFF;
    out[i * 2 + 1] = units[i] >> 8;
  }
  return out;
}

/// The bytes a calculated value's wrapper adds: 16 before the length, the
/// length, 3 after the value.
const _calculatedExtra = 23;

Uint8List _wrapCalculated(Uint8List value) {
  final out = Uint8List(value.length + _calculatedExtra);
  ByteData.sublistView(out).setUint32(16, value.length, .little);
  out.setAll(20, value);
  return out;
}

/// A calculated Decimal as Access keeps it, the layout of a VARIANT's
/// DECIMAL: its variant type, scale, sign (0x80 for a negative), then the
/// 96-bit unscaled value, its high 32 bits and low 64 bits each
/// little-endian. A double becomes a Decimal of its 15 significant digits,
/// as Access converts one.
Uint8List _calculatedDecimal(Object value, Never Function(String) invalid) {
  final copied = value is JetCopiedDecimal;
  final text = switch (value) {
    JetCopiedDecimal(:final text) => text.trim(),
    double d when d.isFinite => _significant15(d),
    int n => '$n',
    String s => s.trim(),
    _ => invalid('not a number'),
  };
  final match = RegExp(r'^([+-]?)(\d*)(?:\.(\d*))?$').firstMatch(text);
  if (match == null || (match[2]!.isEmpty && (match[3] ?? '').isEmpty)) {
    invalid('"$text" is not a number');
  }
  final fraction = match[3] ?? '';
  if (fraction.length > 28) invalid('$text has more than 28 decimals');
  final unscaled = BigInt.parse('${match[2]}$fraction'.padLeft(1, '0'));
  if (unscaled.bitLength > 96) invalid('$text has more than 28 digits');
  final negative = match[1] == '-' && unscaled != BigInt.zero;
  final out = Uint8List(16);
  final data = ByteData.sublistView(out);
  data.setUint16(0, copied ? 0 : 14, .little);
  out[2] = fraction.length;
  out[3] = negative ? 0x80 : 0;
  final mask = BigInt.from(0xFFFFFFFF);
  data.setUint32(4, (unscaled >> 64 & mask).toInt(), .little);
  data.setUint32(8, (unscaled & mask).toInt(), .little);
  data.setUint32(12, (unscaled >> 32 & mask).toInt(), .little);
  return out;
}

/// [d] rounded to 15 significant digits, in plain decimal notation without
/// trailing zeros.
String _significant15(double d) {
  if (d == 0) return '0';
  var text = _plainDecimal(double.parse(d.toStringAsPrecision(15)));
  if (text.contains('.')) {
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}
