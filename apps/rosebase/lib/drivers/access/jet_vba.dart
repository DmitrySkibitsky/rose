// The VBA source of an Access file, as its VBA project keeps it in
// MSysAccessStorage ([MS-OVBA]; docs/architecture/008-access.md#vba).

import 'dart:convert';
import 'dart:typed_data';

import '../form_design.dart';
import 'jet_forms.dart';

/// The modules of [storage]'s VBA project, in the order the project lists
/// them; empty for a file without one.
List<VbaModule> readVbaModules(JetStorage storage) {
  const root = ['VBA', 'VBAProject', 'VBA'];
  final dir = storage.data([...root, 'dir']);
  if (dir == null) return const [];
  final project = parseVbaDir(decompressVba(dir));
  return [
    for (final m in project.modules)
      if (storage.data([...root, m.stream]) case final stream?
          when m.offset <= stream.length)
        VbaModule(
          name: m.name,
          kind: m.kind,
          source: _withoutAttributes(
            _decode(
              decompressVba(Uint8List.sublistView(stream, m.offset)),
              project.codePage,
            ),
          ),
        ),
  ];
}

/// A module as the `dir` stream lists it.
typedef VbaDirModule = ({
  String name,
  String stream,
  int offset,
  VbaModuleKind kind,
});

/// The project's code page and modules from its decompressed `dir` stream:
/// records of an id (u16), a size (u32) and their data.
({int codePage, List<VbaDirModule> modules}) parseVbaDir(Uint8List dir) {
  final view = ByteData.sublistView(dir);
  var codePage = 1252;
  final modules = <VbaDirModule>[];
  String? name;
  String? unicodeName;
  String? stream;
  String? unicodeStream;
  var offset = 0;
  var kind = VbaModuleKind.standard;
  var at = 0;
  while (at + 6 <= dir.length) {
    final id = view.getUint16(at, .little);
    var size = view.getUint32(at + 2, .little);
    // PROJECTVERSION gives 4 as its size and holds 6 bytes.
    if (id == 0x0009) size = 6;
    final data = Uint8List.sublistView(
      dir,
      at + 6,
      (at + 6 + size).clamp(0, dir.length),
    );
    at += 6 + size;
    switch (id) {
      case 0x0003 when data.length >= 2:
        codePage = ByteData.sublistView(data).getUint16(0, .little);
      case 0x0019:
        name = _decode(data, codePage);
        unicodeName = null;
        stream = null;
        unicodeStream = null;
        offset = 0;
        kind = .standard;
      case 0x0047:
        unicodeName = _utf16(data);
      case 0x001A:
        stream = _decode(data, codePage);
      case 0x0032:
        unicodeStream = _utf16(data);
      case 0x0031 when data.length >= 4:
        offset = ByteData.sublistView(data).getUint32(0, .little);
      case 0x0022:
        kind = .document;
      case 0x002B:
        final moduleName = unicodeName ?? name;
        final streamName = unicodeStream ?? stream;
        if (moduleName != null && streamName != null) {
          modules.add((
            name: moduleName,
            stream: streamName,
            offset: offset,
            kind: kind,
          ));
        }
        name = null;
      case 0x0010:
        return (codePage: codePage, modules: modules);
    }
  }
  return (codePage: codePage, modules: modules);
}

/// [data] decompressed as [MS-OVBA] 2.4.1 says: a signature byte 0x01, then
/// chunks of at most 4096 bytes, each raw or of tokens copying what came
/// before in the chunk.
Uint8List decompressVba(Uint8List data) {
  if (data.isEmpty || data[0] != 0x01) {
    throw const FormatException('Not a compressed VBA container');
  }
  final out = BytesBuilder(copy: false);
  final view = ByteData.sublistView(data);
  var at = 1;
  while (at + 2 <= data.length) {
    final header = view.getUint16(at, .little);
    final end = (at + 2 + (header & 0x0FFF) + 1).clamp(0, data.length);
    at += 2;
    if (header & 0x8000 == 0) {
      // A raw chunk: 4096 bytes as they are.
      out.add(Uint8List.sublistView(data, at, (at + 4096).clamp(0, end)));
      at = end;
      continue;
    }
    final chunk = <int>[];
    while (at < end) {
      final flags = data[at++];
      for (var bit = 0; bit < 8 && at < end; bit++) {
        if (flags & (1 << bit) == 0) {
          chunk.add(data[at++]);
          continue;
        }
        if (at + 2 > end) break;
        final token = view.getUint16(at, .little);
        at += 2;
        var bits = 4;
        while ((1 << bits) < chunk.length) {
          bits++;
        }
        final lengthMask = 0xFFFF >> bits;
        final back = (token >> (16 - bits)) + 1;
        final length = (token & lengthMask) + 3;
        if (back > chunk.length) {
          throw const FormatException('A VBA copy token reaches too far');
        }
        final from = chunk.length - back;
        // A copy may overlap what it writes: byte by byte.
        for (var i = 0; i < length; i++) {
          chunk.add(chunk[from + i]);
        }
      }
    }
    out.add(Uint8List.fromList(chunk));
    at = end;
  }
  return out.takeBytes();
}

String _utf16(Uint8List bytes) => String.fromCharCodes([
  for (var i = 0; i + 1 < bytes.length; i += 2) bytes[i] | bytes[i + 1] << 8,
]);

/// Text of [codePage]: Windows-1252 and its Latin-1 core here; other code
/// pages show their ASCII, and a replacement for the rest.
String _decode(Uint8List bytes, int codePage) {
  if (codePage == 65001) return utf8.decode(bytes, allowMalformed: true);
  final latin = codePage == 1252 || codePage == 28591;
  return String.fromCharCodes([
    for (final b in bytes)
      if (b < 0x80)
        b
      else if (!latin)
        0xFFFD
      else if (b < 0xA0)
        _cp1252[b - 0x80]
      else
        b,
  ]);
}

/// Windows-1252's 0x80–0x9F; 0xFFFD where it has none.
const _cp1252 = [
  0x20AC, 0xFFFD, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0xFFFD, 0x017D, 0xFFFD,
  0xFFFD, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0xFFFD, 0x017E, 0x0178,
];

/// [source] without the `Attribute` lines before its code, which the VBA
/// editor does not show; lines end in `\n`.
String _withoutAttributes(String source) {
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  var first = 0;
  while (first < lines.length && lines[first].startsWith('Attribute ')) {
    first++;
  }
  return lines.skip(first).join('\n');
}
