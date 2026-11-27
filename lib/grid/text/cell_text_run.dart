import 'dart:typed_data';

import 'glyph_atlas.dart';

/// Pre-computed sprites for the text of one cell.
///
/// Offsets are in physical pixels relative to the cell origin (x) and the
/// cell baseline (y). The cell origin and baseline are snapped to whole
/// physical pixels when drawing, so a run can be reused at any scroll
/// position.
class CellTextRun {
  CellTextRun({
    required this.dx,
    required this.dy,
    required this.rects,
    required this.color,
  });

  static final CellTextRun empty = CellTextRun(
    dx: Float32List(0),
    dy: Float32List(0),
    rects: Float32List(0),
    color: 0,
  );

  final Float32List dx;
  final Float32List dy;

  /// Atlas rectangles, 4 values (left, top, right, bottom) per glyph.
  final Float32List rects;

  /// ARGB color applied to every glyph.
  final int color;

  int get length => dx.length;
}

/// Longest prefix of a cell value that is ever laid out. Anything past it
/// cannot be visible in a single-line cell.
const maxCellTextLength = 512;

/// Whether a UTF-16 code unit can be drawn from the atlas without text
/// shaping: no combining marks, no right-to-left scripts, no surrogate
/// pairs (emoji), no zero-width or bidi control characters.
bool isAtlasCodeUnit(int c) {
  if (c < 0x0300) return true; // Latin, Latin-1, Latin Extended, controls
  if (c >= 0x0370 && c < 0x0530) return true; // Greek, Cyrillic
  if (c >= 0x2010 && c < 0x2028) return true; // dashes, quotes, ellipsis
  if (c >= 0x2030 && c < 0x2060) return true; // per mille, primes, etc.
  if (c >= 0x20A0 && c < 0x20C0) return true; // currency symbols
  if (c >= 0x3040 && c < 0x3100) return true; // Hiragana, Katakana
  if (c >= 0x4E00 && c < 0xA000) return true; // CJK ideographs
  return false;
}

const _ellipsis = 0x2026;

/// Lays out [text] as atlas sprites, or returns null when the text needs a
/// real paragraph (complex script) or the atlas is full.
///
/// [startX] and [maxWidth] are logical pixels relative to the cell origin.
/// Text wider than [maxWidth] is cut and ends with an ellipsis.
CellTextRun? buildCellTextRun({
  required String text,
  required GlyphAtlas atlas,
  required int style,
  required double startX,
  required double maxWidth,
  required bool alignRight,
  required int color,
}) {
  if (text.isEmpty || maxWidth <= 0) return CellTextRun.empty;

  final limit = text.length < maxCellTextLength
      ? text.length
      : maxCellTextLength;
  final codes = Uint16List(limit + 1);
  final advances = Float64List(limit + 1);
  var count = 0;
  var total = 0.0;
  var overflow = false;
  for (var i = 0; i < limit; i++) {
    var c = text.codeUnitAt(i);
    if (!isAtlasCodeUnit(c)) return null;
    if (c < 0x20) c = 0x20; // Tabs and newlines render as spaces.
    final a = atlas.advance(style, c);
    codes[count] = c;
    advances[count] = a;
    count++;
    total += a;
    if (total > maxWidth) {
      overflow = true;
      break;
    }
  }
  if (!overflow && limit < text.length) overflow = true;

  if (overflow) {
    // Keep as many characters as fit together with the ellipsis.
    final e = atlas.advance(style, _ellipsis);
    var width = 0.0;
    var kept = 0;
    while (kept < count && width + advances[kept] + e <= maxWidth) {
      width += advances[kept];
      kept++;
    }
    codes[kept] = _ellipsis;
    advances[kept] = e;
    count = kept + 1;
    total = width + e;
  }

  final dpr = atlas.devicePixelRatio;
  final bins = atlas.subpixelBins;
  final dx = Float32List(count);
  final dy = Float32List(count);
  final rects = Float32List(count * 4);
  var pen = startX + (alignRight && total < maxWidth ? maxWidth - total : 0);
  for (var i = 0; i < count; i++) {
    final position = pen * dpr;
    var pixel = position.floor();
    var bin = ((position - pixel) * bins).round();
    if (bin == bins) {
      pixel++;
      bin = 0;
    }
    final glyph = atlas.glyph(style, codes[i], bin);
    if (glyph == null) return null;
    dx[i] = (pixel - glyph.marginX).toDouble();
    dy[i] = -glyph.baseline.toDouble();
    rects[i * 4] = glyph.left;
    rects[i * 4 + 1] = glyph.top;
    rects[i * 4 + 2] = glyph.right;
    rects[i * 4 + 3] = glyph.bottom;
    pen += advances[i];
  }
  return CellTextRun(dx: dx, dy: dy, rects: rects, color: color);
}
