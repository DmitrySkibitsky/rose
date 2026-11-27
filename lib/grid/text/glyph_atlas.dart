import 'dart:math' as math;
import 'dart:ui' as ui;

/// Placement of one rasterized glyph inside the atlas texture.
///
/// All values are in physical pixels.
class AtlasGlyph {
  const AtlasGlyph({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.marginX,
    required this.baseline,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Empty space between the sprite's left edge and the pen position.
  final int marginX;

  /// Distance from the sprite's top edge to the glyph baseline.
  final int baseline;
}

/// Metrics of a registered text style, in logical pixels.
class GlyphStyleMetrics {
  const GlyphStyleMetrics({required this.lineHeight, required this.baseline});

  final double lineHeight;
  final double baseline;
}

class _Style {
  _Style(this.paragraphStyle, this.textStyle, this.fontSize, this.metrics);

  final ui.ParagraphStyle paragraphStyle;
  final ui.TextStyle textStyle;
  final double fontSize;
  final GlyphStyleMetrics metrics;
}

class _Pending {
  _Pending(this.paragraph, this.x, this.y, this.subpixel);

  final ui.Paragraph paragraph;

  /// Logical position where the paragraph is drawn inside the atlas.
  final double x;
  final double y;
  final double subpixel;
}

/// A texture with pre-rendered glyphs, shared by all grid cells.
///
/// This is the technique GPU-accelerated terminals and editors use: every
/// (character, style, subpixel offset) is rasterized once with the regular
/// text engine, then all visible text is drawn as sprites in a single
/// `drawRawAtlas` call instead of hundreds of `drawParagraph` calls.
///
/// Glyphs are white; the final color is applied per sprite with
/// [ui.BlendMode.modulate]. Each glyph is rendered at [subpixelBins]
/// horizontal subpixel offsets so proportional text keeps even spacing
/// while every sprite lands on a whole physical pixel (crisp, no blur).
///
/// Glyph positions never move once assigned: the texture is rebuilt by
/// copying the previous one and adding new glyphs, so cached cell layouts
/// stay valid. When the texture is full, [glyph] returns null and callers
/// fall back to regular paragraphs.
class GlyphAtlas {
  GlyphAtlas({
    required this.devicePixelRatio,
    this.subpixelBins = 4,
    this.width = 2048,
    this.maxHeight = 4096,
  });

  final double devicePixelRatio;
  final int subpixelBins;
  final int width;
  final int maxHeight;

  final List<_Style> _styles = [];
  final Map<int, AtlasGlyph> _glyphs = {};
  final Map<int, double> _advances = {};
  final List<_Pending> _pending = [];

  ui.Image? _image;
  int _shelfX = 0;
  int _shelfY = 0;
  int _shelfHeight = 0;
  bool _full = false;

  /// Number of texture rebuilds, for statistics.
  int rebuilds = 0;

  int get glyphCount => _glyphs.length;

  /// Current texture; call [flush] first so it contains all glyphs.
  ui.Image? get image => _image;

  /// Registers a text style and returns its id.
  int addStyle({
    required double fontSize,
    ui.FontWeight? fontWeight,
    ui.FontStyle? fontStyle,
    List<ui.FontFeature>? fontFeatures,
  }) {
    final paragraphStyle = ui.ParagraphStyle(
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      fontSize: fontSize,
    );
    final textStyle = ui.TextStyle(
      color: const ui.Color(0xFFFFFFFF),
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      fontFeatures: fontFeatures,
    );
    final probe = _layout(paragraphStyle, textStyle, 'Hg');
    final metrics = GlyphStyleMetrics(
      lineHeight: probe.height,
      baseline: probe.alphabeticBaseline,
    );
    probe.dispose();
    _styles.add(_Style(paragraphStyle, textStyle, fontSize, metrics));
    return _styles.length - 1;
  }

  GlyphStyleMetrics metrics(int style) => _styles[style].metrics;

  /// Horizontal advance of a UTF-16 code unit, in logical pixels.
  double advance(int style, int codeUnit) {
    final key = (style << 16) | codeUnit;
    final cached = _advances[key];
    if (cached != null) return cached;
    final s = _styles[style];
    final char = String.fromCharCode(codeUnit);
    final double value;
    if (_isWhitespace(codeUnit)) {
      // Trailing whitespace is not part of a line's width, so measure it
      // between two visible characters.
      final withSpace = _layout(s.paragraphStyle, s.textStyle, 'H${char}H');
      final without = _layout(s.paragraphStyle, s.textStyle, 'HH');
      value = withSpace.maxIntrinsicWidth - without.maxIntrinsicWidth;
      withSpace.dispose();
      without.dispose();
    } else {
      final p = _layout(s.paragraphStyle, s.textStyle, char);
      value = p.maxIntrinsicWidth;
      p.dispose();
    }
    _advances[key] = value;
    return value;
  }

  /// Sprite for [codeUnit] rendered at subpixel offset `bin / subpixelBins`,
  /// allocating it on first use. Returns null when the atlas is full.
  AtlasGlyph? glyph(int style, int codeUnit, int bin) {
    final key = (((style << 16) | codeUnit) * subpixelBins) + bin;
    final cached = _glyphs[key];
    if (cached != null || _full) return cached;

    final s = _styles[style];
    final dpr = devicePixelRatio;
    final paragraph = _layout(
      s.paragraphStyle,
      s.textStyle,
      String.fromCharCode(codeUnit),
    );
    // Margins leave room for ink outside the advance box (italics, accents).
    final marginX = (s.fontSize * 0.25 * dpr).ceil() + 1;
    const marginY = 2;
    final w = (advance(style, codeUnit) * dpr).ceil() + 2 * marginX + 2;
    final h = (paragraph.height * dpr).ceil() + 2 * marginY + 1;

    if (_shelfX + w > width) {
      _shelfY += _shelfHeight;
      _shelfX = 0;
      _shelfHeight = 0;
    }
    if (_shelfY + h > maxHeight) {
      _full = true;
      paragraph.dispose();
      return null;
    }
    final x = _shelfX;
    final y = _shelfY;
    _shelfX += w;
    _shelfHeight = math.max(_shelfHeight, h);

    // Put the baseline exactly on a whole physical pixel.
    final baseline = marginY + (paragraph.alphabeticBaseline * dpr).ceil();
    _pending.add(
      _Pending(
        paragraph,
        (x + marginX) / dpr,
        (y + baseline) / dpr - paragraph.alphabeticBaseline,
        bin / subpixelBins / dpr,
      ),
    );
    final glyph = AtlasGlyph(
      left: x.toDouble(),
      top: y.toDouble(),
      right: (x + w).toDouble(),
      bottom: (y + h).toDouble(),
      marginX: marginX,
      baseline: baseline,
    );
    _glyphs[key] = glyph;
    return glyph;
  }

  /// Rebuilds the texture if new glyphs were added. Returns true if it did.
  bool flush() {
    if (_pending.isEmpty) return false;
    final usedHeight = _shelfY + _shelfHeight;
    // Grow in steps to avoid reallocating on every new glyph.
    final height = math.min(maxHeight, ((usedHeight + 255) ~/ 256) * 256);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final previous = _image;
    if (previous != null) {
      canvas.drawImage(
        previous,
        ui.Offset.zero,
        ui.Paint()..filterQuality = ui.FilterQuality.none,
      );
    }
    canvas.scale(devicePixelRatio);
    for (final p in _pending) {
      canvas.drawParagraph(p.paragraph, ui.Offset(p.x + p.subpixel, p.y));
      p.paragraph.dispose();
    }
    _pending.clear();
    final picture = recorder.endRecording();
    _image = picture.toImageSync(width, height);
    picture.dispose();
    previous?.dispose();
    rebuilds++;
    return true;
  }

  void dispose() {
    for (final p in _pending) {
      p.paragraph.dispose();
    }
    _pending.clear();
    _image?.dispose();
    _image = null;
  }

  static ui.Paragraph _layout(
    ui.ParagraphStyle paragraphStyle,
    ui.TextStyle textStyle,
    String text,
  ) {
    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(text);
    return builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
  }

  static bool _isWhitespace(int c) =>
      c == 0x20 || c == 0xA0 || (c >= 0x2000 && c <= 0x200A) || c == 0x3000;
}
