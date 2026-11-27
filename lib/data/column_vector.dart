import 'dart:typed_data';

/// Bit set marking null cells of a column (1 bit per row).
class NullMask {
  NullMask(int length) : _bits = Uint8List((length + 7) >> 3);

  final Uint8List _bits;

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
