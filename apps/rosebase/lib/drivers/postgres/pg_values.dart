import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:postgres/postgres.dart';

import '../../core/column_vector.dart';
import '../../core/columnar_table.dart';
import '../../core/table_data.dart';

/// A value exactly as the server sent it: with the simple query protocol,
/// the text psql shows (exact numerics, time zones, JSON as written).
class RawValue {
  const RawValue(this.bytes);

  final Uint8List bytes;
}

/// Leaves values undecoded, so the grid shows the server's own text and no
/// Dart object is built per value.
class _RawCodec extends Codec {
  _RawCodec();

  @override
  FutureOr<EncodedValue?> encode(TypedValue input, CodecContext context) =>
      null;

  @override
  FutureOr<Object?> decode(EncodedValue input, CodecContext context) {
    final bytes = input.bytes;
    return bytes == null ? null : RawValue(bytes);
  }
}

final _raw = _RawCodec();

/// Every built-in type (OIDs below 16384) decodes to [RawValue]; other
/// types (enums, domains, extensions) arrive as the package's fallback and
/// are converted in [PgChunkBuilder.addValue].
final rawTypeRegistry = TypeRegistry(
  codecs: {for (var oid = 1; oid < 16384; oid++) oid: _raw},
);

/// How a PostgreSQL type shows in the grid.
ColumnKind kindOf(int typeOid) => switch (typeOid) {
  20 || 21 || 23 || 26 => ColumnKind.integer, // int8, int2, int4, oid
  1700 => ColumnKind.decimal, // numeric
  700 || 701 => ColumnKind.real, // float4, float8
  16 => ColumnKind.boolean,
  1082 || 1083 || 1114 || 1184 || 1266 => ColumnKind.timestamp,
  17 => ColumnKind.blob, // bytea, shown as \x hex
  _ => ColumnKind.text,
};

/// Builds a chunk column by column from rows of server values.
class PgChunkBuilder {
  PgChunkBuilder(this.names, this.typeOids)
    : _columns = [for (final _ in names) BytesVectorBuilder()],
      _nulls = [for (final _ in names) <int>[]];

  final List<String> names;
  final List<int> typeOids;
  final List<BytesVectorBuilder> _columns;
  final List<List<int>> _nulls;
  int _rows = 0;

  int get rowCount => _rows;

  void addRow(List<Object?> row) {
    for (var c = 0; c < names.length; c++) {
      addValue(c, row[c]);
    }
    _rows++;
  }

  void addValue(int column, Object? value) {
    final out = _columns[column];
    switch (value) {
      case null:
        _nulls[column].add(_rows);
        out.addEmpty();
      case RawValue(:final bytes) when typeOids[column] == 16:
        // The server writes booleans as t / f.
        out.add(
          utf8.encode(bytes.isNotEmpty && bytes[0] == 0x74 ? 'true' : 'false'),
        );
      case RawValue(:final bytes):
        out.add(bytes);
      case UndecodedBytes(:final bytes):
        out.add(bytes);
      default:
        out.add(utf8.encode('$value'));
    }
  }

  ColumnarTable build() {
    final specs = <ColumnSpec>[];
    final vectors = <ColumnVector>[];
    for (var c = 0; c < names.length; c++) {
      NullMask? nulls;
      if (_nulls[c].isNotEmpty) {
        nulls = NullMask(_rows);
        _nulls[c].forEach(nulls.setNull);
      }
      specs.add(
        ColumnSpec(
          name: names[c],
          kind: kindOf(typeOids[c]),
          nullable: nulls != null,
        ),
      );
      vectors.add(_columns[c].buildText(nulls));
    }
    return ColumnarTable(rowCount: _rows, columns: specs, vectors: vectors);
  }
}

/// The value of a one-row, one-column result as text.
String? firstText(Result result) {
  if (result.isEmpty) return null;
  final value = result.first.first;
  return switch (value) {
    null => null,
    RawValue(:final bytes) => utf8.decode(bytes),
    UndecodedBytes(:final bytes) => utf8.decode(bytes),
    _ => '$value',
  };
}
