import 'dart:typed_data';

import '../../core/column_vector.dart';
import '../../core/columnar_table.dart';
import '../../core/table_data.dart';
import 'mariadb_protocol.dart';

/// The `binary` character set: string columns with it hold bytes.
const _binaryCharset = 63;

const _bit = 16;
const _geometry = 255;

/// Types whose values are strings, text or bytes depending on the
/// character set.
const _stringTypes = {15, 249, 250, 251, 252, 253, 254};

/// How a value is turned into grid text.
enum _Conversion {
  /// The server's text as it is.
  text,

  /// Bytes as `0x` and hex digits.
  hex,

  /// BIT(n), sent as big-endian bytes, as a number.
  bits,
}

_Conversion _conversionOf(MariaDbColumn c) => switch (c.type) {
  _bit => _Conversion.bits,
  _geometry => _Conversion.hex,
  final t when _stringTypes.contains(t) && c.charset == _binaryCharset =>
    _Conversion.hex,
  _ => _Conversion.text,
};

/// How a MariaDB type shows in the grid.
ColumnKind kindOf(MariaDbColumn c) => switch (c.type) {
  // tiny, short, long, longlong, int24, year
  1 || 2 || 3 || 8 || 9 || 13 || _bit => ColumnKind.integer,
  0 || 246 => ColumnKind.decimal,
  4 || 5 => ColumnKind.real,
  // timestamp, date, time, datetime, newdate and their fractional forms
  7 || 10 || 11 || 12 || 14 || 17 || 18 || 19 => ColumnKind.timestamp,
  _ when _conversionOf(c) == _Conversion.hex => ColumnKind.blob,
  _ => ColumnKind.text,
};

const _hexDigits = '0123456789abcdef';

/// Builds a chunk column by column from text-protocol row packets.
class MariaDbChunkBuilder {
  MariaDbChunkBuilder(this.columns)
    : _conversions = [for (final c in columns) _conversionOf(c)],
      _vectors = [for (final _ in columns) BytesVectorBuilder()],
      _nulls = [for (final _ in columns) <int>[]];

  final List<MariaDbColumn> columns;
  final List<_Conversion> _conversions;
  final List<BytesVectorBuilder> _vectors;
  final List<List<int>> _nulls;
  int _rows = 0;

  int get rowCount => _rows;

  /// Adds a row packet: per column a length-encoded string, or 0xFB for
  /// NULL.
  void addRow(Uint8List packet) {
    final p = Payload(packet);
    for (var c = 0; c < columns.length; c++) {
      final out = _vectors[c];
      if (packet[p.position] == 0xFB) {
        p.skip(1);
        _nulls[c].add(_rows);
        out.addEmpty();
        continue;
      }
      final length = p.lenenc();
      final from = p.position;
      p.skip(length);
      switch (_conversions[c]) {
        case _Conversion.text:
          final at = out.reserve(length);
          out.buffer.setRange(at, at + length, packet, from);
          out.commit(length);
        case _Conversion.hex:
          final size = 2 + 2 * length;
          final at = out.reserve(size);
          final buffer = out.buffer
            ..[at] = 0x30
            ..[at + 1] = 0x78;
          for (var i = 0; i < length; i++) {
            final b = packet[from + i];
            buffer[at + 2 + 2 * i] = _hexDigits.codeUnitAt(b >> 4);
            buffer[at + 3 + 2 * i] = _hexDigits.codeUnitAt(b & 0xF);
          }
          out.commit(size);
        case _Conversion.bits:
          var value = BigInt.zero;
          for (var i = 0; i < length; i++) {
            value = value << 8 | BigInt.from(packet[from + i]);
          }
          out.add('$value'.codeUnits);
      }
    }
    _rows++;
  }

  ColumnarTable build() {
    final specs = <ColumnSpec>[];
    final vectors = <ColumnVector>[];
    for (var c = 0; c < columns.length; c++) {
      NullMask? nulls;
      if (_nulls[c].isNotEmpty) {
        nulls = NullMask(_rows);
        _nulls[c].forEach(nulls.setNull);
      }
      specs.add(
        ColumnSpec(
          name: columns[c].name,
          kind: kindOf(columns[c]),
          nullable: nulls != null,
        ),
      );
      vectors.add(_vectors[c].buildText(nulls));
    }
    return ColumnarTable(rowCount: _rows, columns: specs, vectors: vectors);
  }
}
