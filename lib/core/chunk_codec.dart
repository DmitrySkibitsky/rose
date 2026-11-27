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

  /// Per column: vector type, whether a null mask follows, decimal scale.
  final Int32List _layout;
  final List<TransferableTypedData> _buffers;

  /// Shared dictionaries of dictionary-encoded text columns, by column.
  final List<List<String>?> _dictionaries;
}

const _intV = 0;
const _decimalV = 1;
const _realV = 2;
const _dictionaryV = 3;
const _boolV = 4;
const _timestampV = 5;
const _textV = 6;
const _blobV = 7;

EncodedChunk encodeChunk(ColumnarTable table) {
  final layout = Int32List(table.vectors.length * 3);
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
    final int type;
    switch (vector) {
      case IntVector(:final values):
        add(values);
        type = _intV;
      case DecimalVector(:final values):
        add(values);
        scale = vector.scale;
        type = _decimalV;
      case RealVector(:final values):
        add(values);
        type = _realV;
      case DictionaryTextVector(:final codes):
        add(codes);
        dictionary = vector.dictionary;
        type = _dictionaryV;
      case BoolVector(:final values):
        add(values);
        type = _boolV;
      case TimestampVector(:final micros):
        add(micros);
        type = _timestampV;
      case Utf8TextVector(:final bytes, :final offsets):
        add(bytes);
        add(offsets);
        type = _textV;
      case BlobVector(:final bytes, :final offsets):
        add(bytes);
        add(offsets);
        type = _blobV;
    }
    layout[c * 3] = type;
    layout[c * 3 + 1] = nulls == null ? 0 : 1;
    layout[c * 3 + 2] = scale;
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
    final type = chunk._layout[c * 3];
    final nulls = chunk._layout[c * 3 + 1] == 1
        ? NullMask.fromBytes(take().asUint8List())
        : null;
    vectors.add(switch (type) {
      _intV => IntVector(take().asInt64List(), nulls),
      _decimalV => DecimalVector(
        take().asFloat64List(),
        scale: chunk._layout[c * 3 + 2],
        nulls: nulls,
      ),
      _realV => RealVector(take().asFloat64List(), nulls),
      _dictionaryV => DictionaryTextVector(
        take().asUint16List(),
        chunk._dictionaries[c]!,
        nulls,
      ),
      _boolV => BoolVector(take().asUint8List(), nulls),
      _timestampV => TimestampVector(take().asInt64List(), nulls),
      _textV => Utf8TextVector(
        take().asUint8List(),
        take().asInt32List(),
        nulls,
      ),
      _blobV => BlobVector(take().asUint8List(), take().asInt32List(), nulls),
      _ => throw StateError('unknown vector type $type'),
    });
  }
  return ColumnarTable(
    rowCount: chunk.rowCount,
    columns: chunk.columns,
    vectors: vectors,
  );
}
