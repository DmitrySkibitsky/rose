import 'dart:async';
import 'dart:ui' as ui;

/// Cap heights of fonts as the screen draws them.
///
/// `dart:ui` reports a line's ascent and descent but not the cap height,
/// and centring the whole line in a row leaves the letters high. The
/// height comes from the ink of an "H" drawn at the size and pixel ratio
/// the grid uses, as the glyph atlas draws it: hinting moves the top of
/// small capitals by a pixel or more from what the font's outlines say.
/// Drawing takes a frame or two: until then [of] returns null.
abstract final class CapHeights() {
  static final _heights = <_Key, double?>{};
  static final _measuring = <_Key, Future<double?>>{};

  /// The cap height of [family] at [fontSize] on a screen of
  /// [devicePixelRatio], in logical pixels; null while it is unknown.
  static double? of(String? family, double fontSize, double devicePixelRatio) =>
      _heights[(family, fontSize, devicePixelRatio)];

  /// Measures the cap height unless it is known or being measured;
  /// completes with it, null when the "H" left no ink.
  static Future<double?> measure(
    String? family,
    double fontSize,
    double devicePixelRatio,
  ) {
    final key = (family, fontSize, devicePixelRatio);
    if (_heights.containsKey(key)) return Future.value(_heights[key]);
    return _measuring[key] ??= _measure(key).then((height) {
      _heights[key] = height;
      // The value removed is this future, which is completing.
      unawaited(_measuring.remove(key));
      return height;
    });
  }

  static Future<double?> _measure(_Key key) async {
    final (family, fontSize, dpr) = key;
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: family, fontSize: fontSize),
          )
          ..pushStyle(
            ui.TextStyle(
              color: const ui.Color(0xFFFFFFFF),
              fontFamily: family,
              fontSize: fontSize,
            ),
          )
          ..addText('H');
    final paragraph = builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
    const margin = 2;
    final width = (paragraph.maxIntrinsicWidth * dpr).ceil() + 2 * margin;
    final height = (paragraph.height * dpr).ceil() + 2 * margin + 1;
    // The baseline on a whole physical pixel, as in the atlas.
    final baseline = margin + (paragraph.alphabeticBaseline * dpr).ceil();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..scale(dpr)
      ..drawParagraph(
        paragraph,
        ui.Offset(margin / dpr, baseline / dpr - paragraph.alphabeticBaseline),
      );
    paragraph.dispose();
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    final bytes = await image.toByteData();
    image.dispose();
    if (bytes == null) return null;
    for (var y = 0; y < baseline; y++) {
      for (var x = 0; x < width; x++) {
        // Alpha over half: the edge of the stem, not its antialiasing.
        if (bytes.getUint8((y * width + x) * 4 + 3) > 127) {
          return (baseline - y) / dpr;
        }
      }
    }
    return null;
  }
}

/// A family, a font size in logical pixels and a device pixel ratio.
typedef _Key = (String?, double, double);
