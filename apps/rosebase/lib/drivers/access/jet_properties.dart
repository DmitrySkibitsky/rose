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

/// DAO types of the properties written here.
enum JetPropertyType(final int code) {
  boolean(1),
  memo(12),
}

/// An `LvProp` value as it is stored, to change and write again
/// (Jackcess' PropertyMaps): its magic word, the names, then blocks of
/// values, the object's own and one per column or index. What it does not
/// change, it writes back byte for byte.
final class JetPropertyMaps._(
  final Uint8List _magic,
  final List<String> _names,
  final List<_PropertyBlock> _blocks,
) {
  /// The maps of [bytes], or new, empty ones of a file of [file]'s kind
  /// for none.
  static JetPropertyMaps read(JetFile file, Uint8List? bytes) {
    final jet3 = file.layout == .jet3;
    if (bytes == null || bytes.length < 4) {
      return JetPropertyMaps._(
        Uint8List.fromList(
          jet3 ? 'KKD\u0000'.codeUnits : 'MR2\u0000'.codeUnits,
        ),
        [],
        [],
      );
    }
    final data = ByteData.sublistView(bytes);
    final names = <String>[];
    final blocks = <_PropertyBlock>[];
    var at = 4;
    while (at + 6 <= bytes.length) {
      final length = data.getUint32(at, .little);
      final type = data.getUint16(at + 4, .little);
      final end = at + length;
      if (length < 6 || end > bytes.length) {
        throw const JetFormatException(
          'The properties of an object are damaged',
        );
      }
      if (type == 0x80) {
        for (var p = at + 6; p + 2 <= end;) {
          final size = data.getUint16(p, .little);
          names.add(String.fromCharCodes(_units(bytes, p + 2, p + 2 + size)));
          p += 2 + size;
        }
      } else {
        final headerLength = data.getUint32(at + 6, .little);
        final header = Uint8List.fromList(
          bytes.sublist(at + 6, at + 6 + headerLength),
        );
        final ownerSize = headerLength > 6
            ? data.getUint16(at + 10, .little)
            : 0;
        final owner = String.fromCharCodes(
          _units(bytes, at + 12, at + 12 + ownerSize),
        );
        final entries = <_PropertyEntry>[];
        for (var p = at + 6 + headerLength; p + 8 <= end;) {
          final size = data.getUint16(p, .little);
          if (size < 8 || p + size > end) {
            throw const JetFormatException(
              'The properties of an object are damaged',
            );
          }
          entries.add(
            _PropertyEntry(
              flags: bytes[p + 2],
              type: bytes[p + 3],
              name: data.getUint16(p + 4, .little),
              raw: Uint8List.fromList(bytes.sublist(p, p + size)),
            ),
          );
          p += size;
        }
        blocks.add(_PropertyBlock(type, owner, header, entries));
      }
      at = end;
    }
    return JetPropertyMaps._(
      Uint8List.fromList(bytes.sublist(0, 4)),
      names,
      blocks,
    );
  }

  /// Sets property [name] of column [column] (null: of the object itself,
  /// whose map Access names after it, [objectName]) to [data] of [type],
  /// with the flag Access gives properties set by DDL.
  void set(
    String? column,
    String name,
    JetPropertyType type,
    Uint8List data, {
    String objectName = '',
  }) {
    var index = _names.indexWhere((n) => n.toLowerCase() == name.toLowerCase());
    if (index < 0) {
      _names.add(name);
      index = _names.length - 1;
    }
    final blockType = column == null ? 0 : 1;
    final owner = column ?? objectName;
    var block = _blocks
        .where(
          (b) =>
              b.type == blockType &&
              b.owner.toLowerCase() == owner.toLowerCase(),
        )
        .firstOrNull;
    if (block == null) {
      block = _PropertyBlock(blockType, owner, _ownerHeader(owner), []);
      _blocks.add(block);
    }
    final raw = ByteData(8 + data.length)
      ..setUint16(0, 8 + data.length, .little)
      ..setUint8(2, 1)
      ..setUint8(3, type.code)
      ..setUint16(4, index, .little)
      ..setUint16(6, data.length, .little);
    final bytes = raw.buffer.asUint8List()..setAll(8, data);
    final entry = _PropertyEntry(
      flags: 1,
      type: type.code,
      name: index,
      raw: bytes,
    );
    final at = block.entries.indexWhere((e) => e.name == index);
    if (at >= 0) {
      block.entries[at] = entry;
    } else {
      final before = block.entries.indexWhere((e) => e.name > index);
      block.entries.insert(before < 0 ? block.entries.length : before, entry);
    }
  }

  /// Removes property [name] of [column]; the name stays in the list.
  void remove(String column, String name) {
    final index = _names.indexWhere(
      (n) => n.toLowerCase() == name.toLowerCase(),
    );
    for (final b in _blocks) {
      if (b.type == 1 && b.owner.toLowerCase() == column.toLowerCase()) {
        b.entries.removeWhere((e) => e.name == index);
      }
    }
  }

  Uint8List encode() {
    final out = BytesBuilder()..add(_magic);
    void block(int type, List<int> body) {
      final header = ByteData(6)
        ..setUint32(0, 6 + body.length, .little)
        ..setUint16(4, type, .little);
      out
        ..add(header.buffer.asUint8List())
        ..add(body);
    }

    block(0x80, [for (final n in _names) ..._name(n)]);
    for (final b in _blocks) {
      block(b.type, [...b.header, for (final e in b.entries) ...e.raw]);
    }
    return out.takeBytes();
  }

  static Uint8List _name(String name) {
    final out = ByteData(2 + name.length * 2)
      ..setUint16(0, name.length * 2, .little);
    for (final (i, u) in name.codeUnits.indexed) {
      out.setUint16(2 + i * 2, u, .little);
    }
    return out.buffer.asUint8List();
  }

  static Uint8List _ownerHeader(String owner) {
    final name = _name(owner);
    final out = ByteData(4)..setUint32(0, 4 + name.length, .little);
    return Uint8List.fromList([...out.buffer.asUint8List(), ...name]);
  }

  static List<int> _units(Uint8List bytes, int from, int to) => [
    for (var i = from; i + 1 < to; i += 2) bytes[i] | bytes[i + 1] << 8,
  ];
}

final class _PropertyBlock(
  final int type,
  final String owner,
  final Uint8List header,
  final List<_PropertyEntry> entries,
);

final class const _PropertyEntry({
  required final int flags,
  required final int type,
  required final int name,
  required final Uint8List raw,
});
