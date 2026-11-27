import 'dart:convert';
import 'dart:typed_data';

/// Bit set marking null cells of a column (1 bit per row).
class NullMask {
  NullMask(int length) : _bits = Uint8List((length + 7) >> 3);

  /// A mask over existing bits, e.g. received from another isolate.
  NullMask.fromBytes(this._bits);

  final Uint8List _bits;

  Uint8List get bytes => _bits;

  bool isNull(int row) => (_bits[row >> 3] & (1 << (row & 7))) != 0;

  void setNull(int row) => _bits[row >> 3] |= 1 << (row & 7);

  int get sizeInBytes => _bits.lengthInBytes;
}

/// Column-oriented storage backed by typed arrays.
///
/// Storing values per column in typed arrays (instead of a `List<Map>` of
/// boxed objects per row) keeps memory compact and puts no pressure on the
/// garbage collector, which matters for millions of cells.
sealed class ColumnVector {
  ColumnVector(this.nulls);

  final NullMask? nulls;

  int get length;

  /// Approximate memory used by this column.
  int get sizeInBytes;

  bool isNull(int row) => nulls?.isNull(row) ?? false;

  String format(int row);
}

final class IntVector extends ColumnVector {
  IntVector(this.values, [super.nulls]);

  final Int64List values;

  @override
  int get length => values.length;

  @override
  int get sizeInBytes => values.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => values[row].toString();
}

final class DecimalVector extends ColumnVector {
  DecimalVector(this.values, {this.scale = 2, NullMask? nulls}) : super(nulls);

  final Float64List values;

  /// Number of digits after the decimal point.
  final int scale;

  @override
  int get length => values.length;

  @override
  int get sizeInBytes => values.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => values[row].toStringAsFixed(scale);
}

/// Text column with dictionary encoding: each row stores an index into a
/// shared list of distinct strings.
final class DictionaryTextVector extends ColumnVector {
  DictionaryTextVector(this.codes, this.dictionary, [super.nulls]);

  final Uint16List codes;
  final List<String> dictionary;

  @override
  int get length => codes.length;

  /// The dictionary is shared between columns, so only codes are counted.
  @override
  int get sizeInBytes => codes.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => dictionary[codes[row]];
}

final class BoolVector extends ColumnVector {
  BoolVector(this.values, [super.nulls]);

  final Uint8List values;

  @override
  int get length => values.length;

  @override
  int get sizeInBytes => values.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => values[row] != 0 ? 'true' : 'false';
}

/// UTC timestamps stored as microseconds since the Unix epoch.
final class TimestampVector extends ColumnVector {
  TimestampVector(this.micros, [super.nulls]);

  final Int64List micros;

  @override
  int get length => micros.length;

  @override
  int get sizeInBytes => micros.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => formatTimestamp(micros[row]);
}

/// Formats epoch microseconds as `yyyy-MM-dd HH:mm:ss` (UTC).
String formatTimestamp(int micros) {
  final t = DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true);
  return '${_pad(t.year, 4)}-${_pad(t.month, 2)}-${_pad(t.day, 2)} '
      '${_pad(t.hour, 2)}:${_pad(t.minute, 2)}:${_pad(t.second, 2)}';
}

String _pad(int value, int width) => value.toString().padLeft(width, '0');

/// Floating point values printed in full (shortest round-trip form), like
/// SQLite REAL.
final class RealVector extends ColumnVector {
  RealVector(this.values, [super.nulls]);

  final Float64List values;

  @override
  int get length => values.length;

  @override
  int get sizeInBytes => values.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  @override
  String format(int row) => values[row].toString();
}

/// Variable-length values stored back to back in one byte buffer, Arrow
/// style: value `i` is `bytes[offsets[i]..offsets[i + 1])`. No object per
/// value, and the buffers move between isolates without copying.
sealed class BytesVector extends ColumnVector {
  BytesVector(this.bytes, this.offsets, [super.nulls])
    : assert(offsets.isNotEmpty);

  final Uint8List bytes;
  final Int32List offsets;

  @override
  int get length => offsets.length - 1;

  @override
  int get sizeInBytes =>
      bytes.lengthInBytes + offsets.lengthInBytes + (nulls?.sizeInBytes ?? 0);

  Uint8List valueBytes(int row) =>
      Uint8List.sublistView(bytes, offsets[row], offsets[row + 1]);
}

/// UTF-8 text, decoded only when a cell is formatted (i.e. shown).
final class Utf8TextVector extends BytesVector {
  Utf8TextVector(super.bytes, super.offsets, [super.nulls]);

  @override
  String format(int row) => utf8.decode(valueBytes(row), allowMalformed: true);
}

/// Binary values, shown as hex like `0A1B…` (the first [previewBytes]).
final class BlobVector extends BytesVector {
  BlobVector(super.bytes, super.offsets, [super.nulls]);

  static const previewBytes = 32;

  @override
  String format(int row) => blobPreview(valueBytes(row));
}

/// Hex preview of a binary value: the first [BlobVector.previewBytes]
/// bytes, then `…` if there are more.
String blobPreview(Uint8List value) {
  final shown = value.length < BlobVector.previewBytes
      ? value.length
      : BlobVector.previewBytes;
  final out = StringBuffer();
  for (var i = 0; i < shown; i++) {
    out.write(value[i].toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  if (value.length > shown) out.write('…');
  return out.toString();
}

/// Appends variable-length values into one growing buffer.
class BytesVectorBuilder {
  Uint8List _bytes = Uint8List(1024);
  Int32List _offsets = Int32List(257);
  int _count = 0;

  int get length => _count;

  /// Makes room for [size] more bytes and returns where they start in
  /// [buffer]; write them there, then call [commit].
  int reserve(int size) {
    final start = _offsets[_count];
    if (start + size > _bytes.length) {
      var capacity = _bytes.length * 2;
      while (capacity < start + size) {
        capacity *= 2;
      }
      _bytes = Uint8List(capacity)..setRange(0, start, _bytes);
    }
    return start;
  }

  Uint8List get buffer => _bytes;

  /// Ends the value whose [size] bytes were written after [reserve].
  void commit(int size) {
    if (_count + 2 > _offsets.length) {
      _offsets = Int32List(_offsets.length * 2)..setAll(0, _offsets);
    }
    _offsets[_count + 1] = _offsets[_count] + size;
    _count++;
  }

  void add(List<int> value) {
    final start = reserve(value.length);
    _bytes.setRange(start, start + value.length, value);
    commit(value.length);
  }

  /// An empty value, e.g. for a NULL row.
  void addEmpty() => commit(0);

  Utf8TextVector buildText([NullMask? nulls]) =>
      Utf8TextVector(_trimmedBytes(), _trimmedOffsets(), nulls);

  BlobVector buildBlob([NullMask? nulls]) =>
      BlobVector(_trimmedBytes(), _trimmedOffsets(), nulls);

  Uint8List _trimmedBytes() =>
      Uint8List.fromList(Uint8List.sublistView(_bytes, 0, _offsets[_count]));

  Int32List _trimmedOffsets() =>
      Int32List.fromList(Int32List.sublistView(_offsets, 0, _count + 1));
}
