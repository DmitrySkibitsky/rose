import 'dart:convert';
import 'dart:typed_data';

import 'column_vector.dart';
import 'columnar_table.dart';
import 'table_data.dart';

const _null = 0;
const _int = 1;
const _double = 2;
const _text = 3;
const _blob = 4;

/// Collects the values of one result column, of any dynamic type, and
/// turns them into the most specific [ColumnVector]: integers stay
/// integers, integers mixed with floats become reals, anything else mixed
/// becomes text. This is how SQLite's per-value typing reaches the grid.
class DynamicColumnBuilder {
  Uint8List _types = Uint8List(256);
  Int64List _ints = Int64List(256);
  Float64List _doubles = Float64List(256);
  final BytesVectorBuilder _bytes = BytesVectorBuilder();
  int _count = 0;
  int _seen = 0;

  int get length => _count;

  void addNull() => _add(_null);

  void addInt(int value) {
    _grow();
    _ints[_count] = value;
    _add(_int);
  }

  void addDouble(double value) {
    _grow();
    _doubles[_count] = value;
    _add(_double);
  }

  void addText(String value) {
    _grow();
    _bytes.add(utf8.encode(value));
    _push(_text);
  }

  void addBlob(List<int> value) {
    _grow();
    _bytes.add(value);
    _push(_blob);
  }

  /// For copying a value straight from a native buffer: write [size] bytes
  /// into [bytesBuffer] starting at the returned offset, then call
  /// [commitText] or [commitBlob].
  int reserveBytes(int size) {
    _grow();
    return _bytes.reserve(size);
  }

  Uint8List get bytesBuffer => _bytes.buffer;

  void commitText(int size) {
    _bytes.commit(size);
    _push(_text);
  }

  void commitBlob(int size) {
    _bytes.commit(size);
    _push(_blob);
  }

  void _add(int type) {
    _grow();
    _bytes.addEmpty();
    _push(type);
  }

  void _push(int type) {
    _types[_count++] = type;
    _seen |= 1 << type;
  }

  void _grow() {
    if (_count < _types.length) return;
    final capacity = _types.length * 2;
    _types = Uint8List(capacity)..setAll(0, _types);
    _ints = Int64List(capacity)..setAll(0, _ints);
    _doubles = Float64List(capacity)..setAll(0, _doubles);
  }

  bool _only(int types) => _seen & ~(1 << _null) & ~types == 0;

  /// The column's kind and values.
  (ColumnKind, ColumnVector) build() {
    final hasNulls = _seen & (1 << _null) != 0;
    NullMask? nulls;
    if (hasNulls) {
      nulls = NullMask(_count);
      for (var i = 0; i < _count; i++) {
        if (_types[i] == _null) nulls.setNull(i);
      }
    }
    final valueTypes = _seen & ~(1 << _null);

    if (valueTypes == 1 << _int) {
      return (
        ColumnKind.integer,
        IntVector(
          Int64List.fromList(Int64List.sublistView(_ints, 0, _count)),
          nulls,
        ),
      );
    }
    if (valueTypes != 0 && _only(1 << _int | 1 << _double)) {
      final values = Float64List(_count);
      for (var i = 0; i < _count; i++) {
        values[i] = _types[i] == _int ? _ints[i].toDouble() : _doubles[i];
      }
      return (ColumnKind.real, RealVector(values, nulls));
    }
    if (valueTypes == 0 || valueTypes == 1 << _text) {
      return (ColumnKind.text, _bytes.buildText(nulls));
    }
    if (valueTypes == 1 << _blob) {
      return (ColumnKind.blob, _bytes.buildBlob(nulls));
    }

    // Mixed types: show every value as text.
    final text = BytesVectorBuilder();
    final source = _bytes.buildBlob();
    for (var i = 0; i < _count; i++) {
      switch (_types[i]) {
        case _null:
          text.addEmpty();
        case _int:
          text.add(utf8.encode(_ints[i].toString()));
        case _double:
          text.add(utf8.encode(_doubles[i].toString()));
        case _text:
          text.add(source.valueBytes(i));
        case _blob:
          text.add(utf8.encode(blobPreview(source.valueBytes(i))));
      }
    }
    return (ColumnKind.text, text.buildText(nulls));
  }
}

/// Builds a [ColumnarTable] chunk row by row.
class ResultChunkBuilder {
  ResultChunkBuilder(this.columnNames)
    : columns = [for (final _ in columnNames) DynamicColumnBuilder()];

  final List<String> columnNames;
  final List<DynamicColumnBuilder> columns;

  int get rowCount => columns.isEmpty ? 0 : columns.first.length;

  ColumnarTable build() {
    final specs = <ColumnSpec>[];
    final vectors = <ColumnVector>[];
    for (var c = 0; c < columns.length; c++) {
      final (kind, vector) = columns[c].build();
      specs.add(
        ColumnSpec(
          name: columnNames[c],
          kind: kind,
          nullable: vector.nulls != null,
        ),
      );
      vectors.add(vector);
    }
    return ColumnarTable(rowCount: rowCount, columns: specs, vectors: vectors);
  }
}
