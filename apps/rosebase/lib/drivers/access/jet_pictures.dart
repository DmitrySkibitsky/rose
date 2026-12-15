// The pictures a form keeps in its design (PictureData), as files Flutter
// decodes (docs/architecture/008-access.md#pictures).

import 'dart:math' as math;
import 'dart:typed_data';

/// [data] of a PictureData property as an image file: a device-independent
/// bitmap gets a BMP file header; a metafile, the form Access keeps a GIF,
/// JPEG or PNG in, gives the bitmap it draws; a file is kept as it is. Null
/// for anything else, such as a metafile of lines and text.
Uint8List? pictureFile(Uint8List data) {
  if (_isImageFile(data)) return data;
  if (_dibHeader(data, 0)) return _bmp(data, 0, data.length, null);
  // A metafile, after 8 bytes of Access' own (kind 0x0E).
  for (final start in const [0, 8]) {
    if (_isEmf(data, start)) return _emfBitmap(data, start);
  }
  return null;
}

bool _isImageFile(Uint8List d) =>
    _starts(d, const [0x89, 0x50, 0x4E, 0x47]) || // PNG
    _starts(d, const [0xFF, 0xD8, 0xFF]) || // JPEG
    _starts(d, const [0x47, 0x49, 0x46, 0x38]) || // GIF8
    _starts(d, const [0x42, 0x4D]); // BM

bool _starts(Uint8List d, List<int> prefix) {
  if (d.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (d[i] != prefix[i]) return false;
  }
  return true;
}

/// A BITMAPINFOHEADER, or one of its later versions, at [at].
bool _dibHeader(Uint8List d, int at) {
  if (d.length < at + 40) return false;
  final view = ByteData.sublistView(d);
  final size = view.getUint32(at, .little);
  final planes = view.getUint16(at + 12, .little);
  final bits = view.getUint16(at + 14, .little);
  return const {40, 52, 56, 108, 124}.contains(size) &&
      planes == 1 &&
      const {1, 4, 8, 16, 24, 32}.contains(bits);
}

bool _isEmf(Uint8List d, int at) {
  if (d.length < at + 88) return false;
  final view = ByteData.sublistView(d);
  return view.getUint32(at, .little) == 1 &&
      view.getUint32(at + 40, .little) == 0x464D4520; // " EMF"
}

/// The first bitmap a metafile draws: EMR_SETDIBITSTODEVICE (0x50) and
/// EMR_STRETCHDIBITS (0x51) keep their header and bits at the same places.
Uint8List? _emfBitmap(Uint8List d, int start) {
  final view = ByteData.sublistView(d);
  var at = start;
  while (at + 8 <= d.length) {
    final type = view.getUint32(at, .little);
    final size = view.getUint32(at + 4, .little);
    if (size < 8 || at + size > d.length) return null;
    if ((type == 0x50 || type == 0x51) && size >= 64) {
      final header = at + view.getUint32(at + 48, .little);
      final headerSize = view.getUint32(at + 52, .little);
      final bits = at + view.getUint32(at + 56, .little);
      final bitsSize = view.getUint32(at + 60, .little);
      if (_dibHeader(d, header) &&
          header + headerSize <= d.length &&
          bits + bitsSize <= d.length) {
        return _bmp(d, header, header + headerSize, (bits, bitsSize));
      }
    }
    if (type == 0x0E) return null; // EMR_EOF
    at += size;
  }
  return null;
}

/// A BMP file of the bitmap whose header is at [from] in [d]: its colour
/// table follows up to [to], and its pixels follow that, or are [bits].
Uint8List _bmp(Uint8List d, int from, int to, (int, int)? bits) {
  final view = ByteData.sublistView(d);
  final headerSize = view.getUint32(from, .little);
  final bitCount = view.getUint16(from + 14, .little);
  final compression = view.getUint32(from + 16, .little);
  final used = view.getUint32(from + 32, .little);
  final colours = used != 0 ? used : (bitCount <= 8 ? 1 << bitCount : 0);
  // BI_BITFIELDS keeps three masks after a 40-byte header.
  final masks = headerSize == 40 && compression == 3 ? 12 : 0;
  final info = headerSize + masks + colours * 4;
  final width = view.getInt32(from + 4, .little);
  final height = view.getInt32(from + 8, .little).abs();
  // Uncompressed rows are padded to 4 bytes; what a picture keeps after
  // them (a button's mask) is not part of the bitmap.
  final rows = compression == 0 || compression == 3
      ? ((width * bitCount + 31) ~/ 32) * 4 * height
      : null;
  final pixels = switch (bits) {
    (final at, final size) => Uint8List.sublistView(d, at, at + size),
    null => Uint8List.sublistView(
      d,
      from + info,
      rows == null ? to : math.min(to, from + info + rows),
    ),
  };
  final header = Uint8List.sublistView(d, from, from + info);
  final file = Uint8List(14 + info + pixels.length);
  ByteData.sublistView(file)
    ..setUint8(0, 0x42)
    ..setUint8(1, 0x4D)
    ..setUint32(2, file.length, .little)
    ..setUint32(10, 14 + info, .little);
  file
    ..setRange(14, 14 + header.length, header)
    ..setRange(14 + info, file.length, pixels);
  return file;
}
