import 'dart:ui' as ui;

/// Horizontal advance of one UTF-16 code unit, in logical pixels.
double measureAdvance(
  ui.ParagraphStyle paragraphStyle,
  ui.TextStyle textStyle,
  int codeUnit,
) {
  if (_isWhitespace(codeUnit)) {
    // Trailing whitespace is not part of a line's width, so measure it
    // between two visible characters.
    final char = String.fromCharCode(codeUnit);
    final withSpace = _layout(paragraphStyle, textStyle, 'H${char}H');
    final without = _layout(paragraphStyle, textStyle, 'HH');
    final width = withSpace.maxIntrinsicWidth - without.maxIntrinsicWidth;
    withSpace.dispose();
    without.dispose();
    return width;
  }
  final p = _layout(paragraphStyle, textStyle, String.fromCharCode(codeUnit));
  final width = p.maxIntrinsicWidth;
  p.dispose();
  return width;
}

/// Estimates single-line text widths from cached per-character advances,
/// without laying out a paragraph per string. Kerning and shaping are
/// ignored, which is close enough for sizing columns.
class TextMeasurer {
  TextMeasurer({
    required double fontSize,
    String? fontFamily,
    ui.FontWeight? fontWeight,
    ui.FontStyle? fontStyle,
    List<ui.FontFeature>? fontFeatures,
  }) : _paragraphStyle = ui.ParagraphStyle(
         textDirection: ui.TextDirection.ltr,
         maxLines: 1,
         fontFamily: fontFamily,
         fontSize: fontSize,
       ),
       _textStyle = ui.TextStyle(
         fontFamily: fontFamily,
         fontSize: fontSize,
         fontWeight: fontWeight,
         fontStyle: fontStyle,
         fontFeatures: fontFeatures,
       );

  final ui.ParagraphStyle _paragraphStyle;
  final ui.TextStyle _textStyle;
  final Map<int, double> _advances = {};

  double advance(int codeUnit) => _advances[codeUnit] ??= measureAdvance(
    _paragraphStyle,
    _textStyle,
    codeUnit,
  );

  /// Width of [text]; stops counting once it exceeds [limit].
  double measure(String text, {double limit = double.infinity}) {
    var width = 0.0;
    for (var i = 0; i < text.length; i++) {
      width += advance(text.codeUnitAt(i));
      if (width > limit) break;
    }
    return width;
  }
}

ui.Paragraph _layout(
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

bool _isWhitespace(int c) =>
    c == 0x20 || c == 0xA0 || (c >= 0x2000 && c <= 0x200A) || c == 0x3000;
