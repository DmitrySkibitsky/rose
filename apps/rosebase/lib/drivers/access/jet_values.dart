import 'dart:typed_data';

import 'jet_code_pages.dart';
import 'jet_file.dart';
import 'jet_table.dart';

/// Characters of bytes 0x80–0xFF in [codePage]; Windows-1252 for one the
/// reader does not know, which is what Access 97 wrote in the West.
String jetUpperHalf(int codePage) =>
    jetCodePages[codePage] ?? jetCodePages[1252]!;

/// The value of [column] stored in `[from, to)` of [page], as SQLite takes
/// it: int, double, String or Uint8List
/// (`docs/architecture/008-access.md#the-file-format`).
Object? decodeValue(
  JetFile file,
  JetColumn column,
  Uint8List page,
  int from,
  int to,
) {
  final data = ByteData.sublistView(page);
  final jet3 = file.layout == .jet3;
  String text(Uint8List bytes, int start, int end) => jet3
      ? decodeJet3Text(bytes, start, end, file.codePage)
      : decodeUcs2(bytes, start, end);
  return switch (column.type) {
    // Only a calculated Yes/No has bytes; the others are in the null mask.
    .boolean => to > from && page[from] != 0 ? 1 : 0,
    .byte => page[from],
    .integer => data.getInt16(from, .little),
    .long || .complex => data.getInt32(from, .little),
    .bigInt => data.getInt64(from, .little),
    .money => _scaled(BigInt.from(data.getInt64(from, .little)), 4),
    .float => shortestSingle(data.getFloat32(from, .little)),
    .double => data.getFloat64(from, .little),
    .dateTime => formatJetDate(data.getFloat64(from, .little)),
    .extDateTime => formatExtendedDate(asciiText(page, from, to)),
    .guid => formatGuid(page, from),
    .numeric =>
      column.calculated
          ? _calculatedNumeric(page, from, to)
          : _numeric(page, from + 1, page[from] != 0, column.scale),
    .text => text(page, from, to),
    .binary || .bigBinary => Uint8List.fromList(page.sublist(from, to)),
    .memo || .ole => () {
      final bytes = readLongValue(file, page, from, to);
      var (start, end) = (0, bytes.length);
      if (column.calculated) {
        final inner = calculatedValue(bytes, start, end);
        if (inner == null) return null;
        (start, end) = inner;
      }
      return column.type == .memo
          ? text(bytes, start, end)
          : Uint8List.fromList(bytes.sublist(start, end));
    }(),
  };
}

/// Where the value inside a calculated column's wrapper is: the wrapper
/// gives its length at 16 and it starts at 20 (Jackcess'
/// CalculatedColumnUtil). Null when the bytes are too short for one.
(int, int)? calculatedValue(Uint8List bytes, int from, int to) {
  if (to - from < 20) return null;
  final length = ByteData.sublistView(bytes, from).getUint32(16, .little);
  final start = from + 20;
  return (start, start + length <= to ? start + length : to);
}

/// The bytes of a memo or OLE value whose 12-byte header is at `[from, to)`:
/// inline after the header, in one LVAL row, or in a chain of them.
Uint8List readLongValue(JetFile file, Uint8List page, int from, int to) {
  if (to - from < 12) {
    throw const JetFormatException('A long value header is cut short');
  }
  final data = ByteData.sublistView(page);
  final head = data.getUint32(from, .little);
  final length = head & 0x3FFFFFFF;
  switch (head & 0xC0000000) {
    case 0x80000000:
      final end = from + 12 + length;
      return Uint8List.fromList(page.sublist(from + 12, end > to ? to : end));
    case 0x40000000:
      final pointer = data.getUint32(from + 4, .little);
      final row = file.row(pointer >> 8, pointer & 0xFF);
      if (row == null) {
        throw const JetFormatException('A long value is missing');
      }
      final end = row.start + length;
      return Uint8List.fromList(
        row.page.sublist(row.start, end > row.end ? row.end : end),
      );
    default:
      final out = BytesBuilder(copy: false);
      var pointer = data.getUint32(from + 4, .little);
      var steps = 0;
      while (pointer != 0 && out.length < length) {
        final row = file.row(pointer >> 8, pointer & 0xFF);
        if (row == null || row.end - row.start < 4) {
          throw const JetFormatException('A long value is missing');
        }
        pointer = ByteData.sublistView(row.page).getUint32(row.start, .little);
        out.add(Uint8List.sublistView(row.page, row.start + 4, row.end));
        if (++steps > file.pageCount) {
          throw const JetFormatException('A long value loops');
        }
      }
      final bytes = out.takeBytes();
      return bytes.length > length
          ? Uint8List.fromList(bytes.sublist(0, length))
          : bytes;
  }
}

/// A Date/Time value: days since 1899-12-30, whose fraction is the time of
/// day whatever the sign, as `YYYY-MM-DD HH:MM:SS`, with milliseconds when
/// it has any.
String formatJetDate(double value) {
  final days = value.truncate();
  final fraction = (value - days).abs();
  var millis = (fraction * Duration.millisecondsPerDay).round();
  var day = DateTime.utc(1899, 12, 30).add(Duration(days: days));
  if (millis >= Duration.millisecondsPerDay) {
    millis -= Duration.millisecondsPerDay;
    day = day.add(const Duration(days: 1));
  }
  final time = Duration(milliseconds: millis);
  final ms = millis % 1000;
  return '${_date(day.year, day.month, day.day)} '
      '${_two(time.inHours)}:${_two(time.inMinutes % 60)}:'
      '${_two(time.inSeconds % 60)}'
      '${ms == 0 ? '' : '.${ms.toString().padLeft(3, '0')}'}';
}

/// A Date/Time Extended value, `<19 digits of days since 0001-01-01>:
/// <12 digits of seconds><7 digits of 100 ns>:7`, in the same form as
/// [formatJetDate] with seven digits of fraction when it has any.
String formatExtendedDate(String stored) {
  final parts = stored.split(':');
  if (parts.length < 2 || parts[1].length < 19) {
    throw const JetFormatException('A Date/Time Extended value is damaged');
  }
  final days = int.parse(parts[0]);
  final seconds = int.parse(parts[1].substring(0, 12));
  final ticks = int.parse(parts[1].substring(12, 19));
  final day = DateTime.utc(1).add(Duration(days: days));
  return '${_date(day.year, day.month, day.day)} '
      '${_two(seconds ~/ 3600)}:${_two(seconds ~/ 60 % 60)}:'
      '${_two(seconds % 60)}'
      '${ticks == 0 ? '' : '.${ticks.toString().padLeft(7, '0')}'}';
}

String _date(int year, int month, int day) =>
    '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// A GUID as Access shows it: braces, the first three groups byte-swapped.
String formatGuid(Uint8List b, int at) {
  String hex(int i) => b[at + i].toRadixString(16).padLeft(2, '0');
  return '{${hex(3)}${hex(2)}${hex(1)}${hex(0)}-${hex(5)}${hex(4)}-'
          '${hex(7)}${hex(6)}-${hex(8)}${hex(9)}-'
          '${[for (var i = 10; i < 16; i++) hex(i)].join()}}'
      .toUpperCase();
}

/// A Decimal: a sign byte, then four 32-bit words of the unscaled value,
/// the most significant first, each little-endian.
String _numeric(Uint8List page, int from, bool negative, int scale) {
  final data = ByteData.sublistView(page);
  var value = BigInt.zero;
  for (var w = 0; w < 4; w++) {
    value = (value << 32) | BigInt.from(data.getUint32(from + w * 4, .little));
  }
  return _scaled(negative ? -value : value, scale);
}

/// A calculated Decimal is an OLE DECIMAL, which carries its own scale: two
/// reserved bytes, the scale, the sign, then the high 32 bits and the low
/// 64 bits of the unscaled value, little-endian.
String? _calculatedNumeric(Uint8List page, int from, int to) {
  if (to - from < 16) return null;
  final data = ByteData.sublistView(page);
  final value =
      BigInt.from(data.getUint32(from + 4, .little)) << 64 |
      BigInt.from(data.getUint32(from + 12, .little)) << 32 |
      BigInt.from(data.getUint32(from + 8, .little));
  return _scaled(page[from + 3] != 0 ? -value : value, page[from + 2]);
}

/// [unscaled] / 10^[scale] in decimal notation, every digit of the scale
/// written.
String _scaled(BigInt unscaled, int scale) {
  final negative = unscaled.isNegative;
  final digits = unscaled.abs().toString().padLeft(scale + 1, '0');
  final whole = digits.substring(0, digits.length - scale);
  final fraction = digits.substring(digits.length - scale);
  final sign = negative ? '-' : '';
  return scale == 0 ? '$sign$whole' : '$sign$whole.$fraction';
}

/// The double nearest to the shortest decimal that reads back as [value],
/// a Single: 1.1 rather than 1.100000023841858.
double shortestSingle(double value) {
  if (!value.isFinite || value == 0) return value;
  final single = Float32List(1);
  for (var digits = 1; digits <= 9; digits++) {
    final candidate = double.parse(value.toStringAsPrecision(digits));
    single[0] = candidate;
    if (single[0] == value) return candidate;
  }
  return value;
}
