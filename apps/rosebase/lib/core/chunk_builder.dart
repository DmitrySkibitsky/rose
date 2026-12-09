import 'dart:convert';
import 'dart:typed_data';

import 'column_vector.dart';
import 'columnar_table.dart';
import 'table_data.dart';

/// The type of one collected value; a column keeps its values' indexes in
/// a byte list and the set of types seen as bits.
enum _Value {
  none,
  integer,
  real,
  text,
  blob;

  int get bit => 1 << index;
}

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

  void addNull() => _add(_Value.none);

  void addInt(int value) {
    _grow();
    _ints[_count] = value;
    _add(_Value.integer);
  }

  void addDouble(double value) {
    _grow();
    _doubles[_count] = value;
    _add(_Value.real);
  }

  void addText(String value) {
    _grow();
    _bytes.add(utf8.encode(value));
    _push(_Value.text);
  }

  void addBlob(List<int> value) {
    _grow();
    _bytes.add(value);
    _push(_Value.blob);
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
    _push(_Value.text);
  }

  void commitBlob(int size) {
    _bytes.commit(size);
    _push(_Value.blob);
  }

  void _add(_Value type) {
    _grow();
    _bytes.addEmpty();
    _push(type);
  }

  void _push(_Value type) {
    _types[_count++] = type.index;
    _seen |= type.bit;
  }

  void _grow() {
    if (_count < _types.length) return;
    final capacity = _types.length * 2;
    _types = Uint8List(capacity)..setAll(0, _types);
    _ints = Int64List(capacity)..setAll(0, _ints);
    _doubles = Float64List(capacity)..setAll(0, _doubles);
  }

  bool _only(int types) => _seen & ~_Value.none.bit & ~types == 0;

  /// The column's kind and values.
  (ColumnKind, ColumnVector) build() {
    final hasNulls = _seen & _Value.none.bit != 0;
    NullMask? nulls;
    if (hasNulls) {
      nulls = NullMask(_count);
      for (var i = 0; i < _count; i++) {
        if (_types[i] == _Value.none.index) nulls.setNull(i);
      }
    }
    final valueTypes = _seen & ~_Value.none.bit;

    if (valueTypes == _Value.integer.bit) {
      return (
        ColumnKind.integer,
        IntVector(
          Int64List.fromList(Int64List.sublistView(_ints, 0, _count)),
          nulls,
        ),
      );
    }
    if (valueTypes != 0 && _only(_Value.integer.bit | _Value.real.bit)) {
      final values = Float64List(_count);
      for (var i = 0; i < _count; i++) {
        values[i] = _types[i] == _Value.integer.index
            ? _ints[i].toDouble()
            : _doubles[i];
      }
      return (ColumnKind.real, RealVector(values, nulls));
    }
    if (valueTypes == 0 || valueTypes == _Value.text.bit) {
      return (ColumnKind.text, _bytes.buildText(nulls));
    }
    if (valueTypes == _Value.blob.bit) {
      return (ColumnKind.blob, _bytes.buildBlob(nulls));
    }

    // Mixed types: show every value as text.
    final text = BytesVectorBuilder();
    final source = _bytes.buildBlob();
    for (var i = 0; i < _count; i++) {
      switch (_Value.values[_types[i]]) {
        case _Value.none:
          text.addEmpty();
        case _Value.integer:
          text.add(utf8.encode(_ints[i].toString()));
        case _Value.real:
          text.add(utf8.encode(_doubles[i].toString()));
        case _Value.text:
          text.add(source.valueBytes(i));
        case _Value.blob:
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
