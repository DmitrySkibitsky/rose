import 'dart:typed_data';
import 'dart:ui' as ui;

import 'cell_text_run.dart';

/// Accumulates glyph sprites of a frame and draws them in one call.
class SpriteBatch() {
  Float32List _transforms = Float32List(4 * 4096);
  Float32List _rects = Float32List(4 * 4096);
  Int32List _colors = Int32List(4096);
  int _length = 0;

  int get length => _length;

  void clear() => _length = 0;

  /// Adds [run] at a cell whose origin and baseline are given in physical
  /// pixels (relative to the canvas origin).
  void addRun(
    CellTextRun run,
    double originX,
    double baselineY,
    double devicePixelRatio,
  ) {
    final n = run.length;
    if (n == 0) return;
    _ensureCapacity(_length + n);
    final inv = 1 / devicePixelRatio;
    final t = _transforms;
    final r = _rects;
    final src = run.rects;
    for (var i = 0; i < n; i++) {
      final o = (_length + i) * 4;
      // RSTransform: scale atlas pixels down to logical pixels, no rotation.
      t[o] = inv;
      t[o + 1] = 0;
      t[o + 2] = (originX + run.dx[i]) * inv;
      t[o + 3] = (baselineY + run.dy[i]) * inv;
      r[o] = src[i * 4];
      r[o + 1] = src[i * 4 + 1];
      r[o + 2] = src[i * 4 + 2];
      r[o + 3] = src[i * 4 + 3];
      _colors[_length + i] = run.color;
    }
    _length += n;
  }

  void draw(ui.Canvas canvas, ui.Image atlas, ui.Paint paint) {
    if (_length == 0) return;
    canvas.drawRawAtlas(
      atlas,
      Float32List.sublistView(_transforms, 0, _length * 4),
      Float32List.sublistView(_rects, 0, _length * 4),
      Int32List.sublistView(_colors, 0, _length),
      // White glyphs multiplied by the sprite color.
      ui.BlendMode.modulate,
      null,
      paint,
    );
  }

  void _ensureCapacity(int sprites) {
    if (sprites <= _colors.length) return;
    var capacity = _colors.length;
    while (capacity < sprites) {
      capacity *= 2;
    }
    _transforms = Float32List(capacity * 4)..setAll(0, _transforms);
    _rects = Float32List(capacity * 4)..setAll(0, _rects);
    _colors = Int32List(capacity)..setAll(0, _colors);
  }
}
