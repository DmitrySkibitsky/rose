// Usage maps as Jackcess changes them: an inline bitmap in a row, or a row
// of references to bitmap pages (docs/architecture/008-access.md#writing-rows).

import 'dart:typed_data';

import 'jet_file.dart';

/// Pages a bitmap page covers: its bytes after the 4-byte header.
const _perMapPage = (4096 - 4) * 8;

/// A usage map: the row [row] of page [page] that marks a set of pages.
///
/// The file's global map (page 1, row 0) marks the free pages; a table's
/// maps mark the pages it owns and those with room for a row.
final class JetUsageMap(
  final JetFile file,
  final int page,
  final int row, {
  final bool global = false,
}) {
  /// The global map of [file].
  factory global(JetFile file) => JetUsageMap(file, 1, 0, global: true);

  ({int start, int end}) get _span {
    final found = file.row(page, row);
    if (found == null) {
      throw JetFormatException('The page map at $page:$row is missing');
    }
    return (start: found.start, end: found.end);
  }

  /// Whether [number] is in the map.
  bool contains(int number) {
    final (:start, :end) = _span;
    final bytes = file.page(page);
    final data = ByteData.sublistView(bytes);
    switch (bytes[start]) {
      case 0x00:
        final first = data.getUint32(start + 1, .little);
        final bit = number - first;
        if (bit < 0 || bit >= (end - start - 5) * 8) return global;
        return bytes[start + 5 + bit ~/ 8] & (1 << (bit % 8)) != 0;
      case 0x01:
        final i = number ~/ _perMapPage;
        if (start + 1 + i * 4 + 4 > end) return global;
        final mapPage = data.getUint32(start + 1 + i * 4, .little);
        if (mapPage == 0) return global;
        final bit = number % _perMapPage;
        return file.page(mapPage)[4 + bit ~/ 8] & (1 << (bit % 8)) != 0;
      default:
        throw const JetFormatException('A page map has an unknown type');
    }
  }

  void add(int number) => _set(number, true);

  void remove(int number) => _set(number, false);

  /// Marks a page the file now uses: the global map keeps the free ones.
  void markUsed(int number) => _set(number, false);

  /// Marks a page the file no longer uses.
  void markFree(int number) => _set(number, true);

  void _set(int number, bool present) {
    final (:start, :end) = _span;
    final bytes = file.page(page);
    final data = ByteData.sublistView(bytes);
    switch (bytes[start]) {
      case 0x00:
        final first = data.getUint32(start + 1, .little);
        final bit = number - first;
        final bits = (end - start - 5) * 8;
        if (bit >= 0 && bit < bits) {
          _flip(file.edit(page), start + 5, bit, present);
        } else if (present != global) {
          // A page outside the bitmap becomes part of the map.
          _grow(number, start, end, first, bits);
        }
      case 0x01:
        final i = number ~/ _perMapPage;
        if (start + 1 + i * 4 + 4 > end) {
          if (present == global) return;
          throw const JetFormatException('A page map is full');
        }
        var mapPage = data.getUint32(start + 1 + i * 4, .little);
        if (mapPage == 0) {
          if (present == global) return;
          mapPage = _newMapPage(i, start);
        }
        _flip(file.edit(mapPage), 4, number % _perMapPage, present);
      default:
        throw const JetFormatException('A page map has an unknown type');
    }
  }

  static void _flip(Uint8List bytes, int at, int bit, bool on) {
    final i = at + bit ~/ 8;
    final mask = 1 << (bit % 8);
    bytes[i] = on ? bytes[i] | mask : bytes[i] & ~mask;
  }

  /// Makes room for [number] in an inline map: moves its first page when
  /// the pages still span its bitmap, or turns it into references.
  void _grow(int number, int start, int end, int first, int bits) {
    if (global) {
      // The global map marks free pages; everything up to [number] is used.
      _promote(start, end, used: number);
      return;
    }
    final pages = [..._inlinePages(start, end, first, bits), number];
    var low = pages.reduce((a, b) => a < b ? a : b);
    final high = pages.reduce((a, b) => a > b ? a : b);
    low -= low % 8;
    if (high - low < bits) {
      final bytes = file.edit(page);
      bytes.fillRange(start + 1, end, 0);
      ByteData.sublistView(bytes).setUint32(start + 1, low, .little);
      for (final p in pages) {
        _flip(bytes, start + 5, p - low, true);
      }
      return;
    }
    _promote(start, end, pages: pages);
  }

  Iterable<int> _inlinePages(int start, int end, int first, int bits) sync* {
    final bytes = file.page(page);
    for (var bit = 0; bit < bits; bit++) {
      if (bytes[start + 5 + bit ~/ 8] & (1 << (bit % 8)) != 0) {
        yield first + bit;
      }
    }
  }

  /// Turns an inline map into a reference map holding [pages], or, for the
  /// global map, the pages up to [used] as used.
  void _promote(int start, int end, {List<int>? pages, int? used}) {
    final bytes = file.edit(page);
    bytes.fillRange(start, end, 0);
    bytes[start] = 0x01;
    if (used != null) {
      for (var n = 0; n <= used; n++) {
        _set(n, false);
      }
      return;
    }
    for (final p in pages!) {
      _set(p, true);
    }
  }

  /// Allocates bitmap page [i] of a reference map: all free for the
  /// global map, empty for a table's.
  int _newMapPage(int i, int start) {
    final number = file.allocate();
    final bytes = file.edit(number);
    bytes[0] = 0x05;
    bytes[1] = 0x01;
    if (global) bytes.fillRange(4, bytes.length, 0xFF);
    ByteData.sublistView(file.edit(page))
        .setUint32(start + 1 + i * 4, number, .little);
    // The new page is used: in the global map itself, or through it.
    JetUsageMap.global(file).markUsed(number);
    return number;
  }
}

/// A new page at the end of [file], marked used in its global map.
int allocatePage(JetFile file) {
  final number = file.allocate();
  JetUsageMap.global(file).markUsed(number);
  return number;
}
