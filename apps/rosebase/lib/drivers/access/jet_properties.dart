import 'dart:typed_data';

import 'jet_file.dart';
import 'jet_table.dart';

/// The properties of an object and its columns, from the `LvProp` value
/// of its catalog row: a magic word, then chunks of names and of values
/// (mdbtools' HACKING.md, Properties).
final class JetProperties._(
  /// The object's own properties, by name.
  final Map<String, Object?> object,

  /// Each named column's or index's properties, by its name and then by
  /// the property's.
  final Map<String, Map<String, Object?>> columns,
) {
  static final empty = JetProperties._(const {}, const {});

  static JetProperties parse(JetFile file, Uint8List bytes) {
    if (bytes.length < 4) return empty;
    final data = ByteData.sublistView(bytes);
    final jet3 = file.layout == .jet3;
    String text(int start, int end) => jet3
        ? decodeJet3Text(bytes, start, end, file.codePage)
        : decodeUcs2(bytes, start, end);

    final names = <String>[];
    final object = <String, Object?>{};
    final columns = <String, Map<String, Object?>>{};
    var at = 4;
    while (at + 6 <= bytes.length) {
      final length = data.getUint32(at, .little);
      final type = data.getUint16(at + 4, .little);
      final end = at + length;
      if (length < 6 || end > bytes.length) break;
      if (type == 0x80) {
        for (var p = at + 6; p + 2 <= end;) {
          final size = data.getUint16(p, .little);
          names.add(text(p + 2, p + 2 + size));
          p += 2 + size;
        }
      } else if (at + 12 <= end) {
        final nameSize = data.getUint16(at + 10, .little);
        final owner = nameSize == 0 ? null : text(at + 12, at + 12 + nameSize);
        final values = owner == null
            ? object
            : columns.putIfAbsent(owner, () => {});
        for (var p = at + 12 + nameSize; p + 8 <= end;) {
          final size = data.getUint16(p, .little);
          if (size < 8) break;
          final valueType = bytes[p + 3];
          final nameIndex = data.getUint16(p + 4, .little);
          final valueSize = data.getUint16(p + 6, .little);
          if (nameIndex < names.length && p + 8 + valueSize <= end) {
            values[names[nameIndex]] = _value(
              file,
              bytes,
              valueType,
              p + 8,
              p + 8 + valueSize,
            );
          }
          p += size;
        }
      }
      at = end;
    }
    return JetProperties._(object, columns);
  }
}

/// A property value of DAO type [type]: what the interface needs is
/// numbers, flags and text; anything else stays bytes.
Object? _value(JetFile file, Uint8List bytes, int type, int from, int to) {
  final data = ByteData.sublistView(bytes);
  final size = to - from;
  return switch (type) {
    1 when size >= 1 => bytes[from] != 0 ? 1 : 0,
    2 when size >= 1 => bytes[from],
    3 when size >= 2 => data.getInt16(from, .little),
    4 when size >= 4 => data.getInt32(from, .little),
    7 when size >= 8 => data.getFloat64(from, .little),
    10 || 12 =>
      file.layout == .jet3
          ? decodeJet3Text(bytes, from, to, file.codePage)
          : decodeUcs2(bytes, from, to),
    _ => Uint8List.fromList(bytes.sublist(from, to)),
  };
}

/// The type a calculated column's values have: its `ResultType` property
/// holds a column type code (Jackcess' ColumnImpl.create).
JetColumnType? calculatedResultType(Object? resultType) =>
    resultType is int ? JetColumnType.fromCode(resultType) : null;
