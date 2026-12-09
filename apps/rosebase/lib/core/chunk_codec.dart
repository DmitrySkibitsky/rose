import 'dart:isolate';
import 'dart:typed_data';

import 'column_vector.dart';
import 'columnar_table.dart';
import 'table_data.dart';

/// A [ColumnarTable] flattened into buffers that move to another isolate
/// without being copied on arrival.
///
/// Sending a table object through a port copies every list and string in
/// the receiving isolate, on the UI thread. Here the typed arrays travel as
/// [TransferableTypedData]: one copy into transferable memory on the
/// sending side, none on the receiving side.
final class EncodedChunk {
  EncodedChunk._(
    this.rowCount,
    this.columns,
    this._layout,
    this._buffers,
    this._dictionaries,
  );

  final int rowCount;
  final List<ColumnSpec> columns;

  final List<_ColumnLayout> _layout;
  final List<TransferableTypedData> _buffers;

  /// Shared dictionaries of dictionary-encoded text columns, by column.
  final List<List<String>?> _dictionaries;
}

enum _Vector {
  integer,
  decimal,
  real,
  dictionary,
  boolean,
  timestamp,
  text,
  blob,
}

/// How a column's buffers are to be read back; `scale` is a decimal's.
typedef _ColumnLayout = ({_Vector vector, bool hasNulls, int scale});

EncodedChunk encodeChunk(ColumnarTable table) {
  final layout = <_ColumnLayout>[];
  final buffers = <TransferableTypedData>[];
  final dictionaries = <List<String>?>[];

  void add(TypedData data) =>
      buffers.add(TransferableTypedData.fromList([data]));

  for (var c = 0; c < table.vectors.length; c++) {
    final vector = table.vectors[c];
    final nulls = vector.nulls;
    if (nulls != null) add(nulls.bytes);
    List<String>? dictionary;
    var scale = 0;
    final _Vector type;
    switch (vector) {
      case IntVector(:final values):
        add(values);
        type = _Vector.integer;
      case DecimalVector(:final values):
        add(values);
        scale = vector.scale;
        type = _Vector.decimal;
      case RealVector(:final values):
        add(values);
        type = _Vector.real;
      case DictionaryTextVector(:final codes):
        add(codes);
        dictionary = vector.dictionary;
        type = _Vector.dictionary;
      case BoolVector(:final values):
        add(values);
        type = _Vector.boolean;
      case TimestampVector(:final micros):
        add(micros);
        type = _Vector.timestamp;
      case Utf8TextVector(:final bytes, :final offsets):
        add(bytes);
        add(offsets);
        type = _Vector.text;
      case BlobVector(:final bytes, :final offsets):
        add(bytes);
        add(offsets);
        type = _Vector.blob;
    }
    layout.add((vector: type, hasNulls: nulls != null, scale: scale));
    dictionaries.add(dictionary);
  }
  return EncodedChunk._(
    table.rowCount,
    table.columns,
    layout,
    buffers,
    dictionaries,
  );
}

/// Rebuilds the table; an [EncodedChunk] can be decoded only once.
ColumnarTable decodeChunk(EncodedChunk chunk) {
  var next = 0;
  ByteBuffer take() => chunk._buffers[next++].materialize();

  final vectors = <ColumnVector>[];
  for (var c = 0; c < chunk.columns.length; c++) {
    final (:vector, :hasNulls, :scale) = chunk._layout[c];
    final nulls = hasNulls ? NullMask.fromBytes(take().asUint8List()) : null;
    vectors.add(switch (vector) {
      _Vector.integer => IntVector(take().asInt64List(), nulls),
      _Vector.decimal => DecimalVector(
        take().asFloat64List(),
        scale: scale,
        nulls: nulls,
      ),
      _Vector.real => RealVector(take().asFloat64List(), nulls),
      _Vector.dictionary => DictionaryTextVector(
        take().asUint16List(),
        chunk._dictionaries[c]!,
        nulls,
      ),
      _Vector.boolean => BoolVector(take().asUint8List(), nulls),
      _Vector.timestamp => TimestampVector(take().asInt64List(), nulls),
      _Vector.text => Utf8TextVector(
        take().asUint8List(),
        take().asInt32List(),
        nulls,
      ),
      _Vector.blob => BlobVector(
        take().asUint8List(),
        take().asInt32List(),
        nulls,
      ),
    });
  }
  return ColumnarTable(
    rowCount: chunk.rowCount,
    columns: chunk.columns,
    vectors: vectors,
  );
}
