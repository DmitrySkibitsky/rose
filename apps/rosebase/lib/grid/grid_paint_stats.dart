/// Counters written by the grid render object while painting.
///
/// This is a plain mutable object, not a ChangeNotifier: notifying
/// listeners during the paint phase is not allowed, so readers poll it.
class GridPaintStats() {
  int lastPaintMicros = 0;

  /// Cells whose text was laid out in the last frame (cache misses).
  int lastTextBuilt = 0;

  /// Cells left blank in the last frame because the text budget ran out.
  int lastDeferredCells = 0;

  /// Glyph sprites and paragraphs drawn in the last frame.
  int lastSprites = 0;
  int lastParagraphs = 0;

  int cacheSize = 0;
  int atlasGlyphs = 0;

  int paintCount = 0;
  int totalDeferredCells = 0;

  int _maxPaintMicros = 0;
  int _maxTextBuilt = 0;
  int _maxDeferredCells = 0;

  void record({
    required int paintMicros,
    required int textBuilt,
    required int deferredCells,
    required int sprites,
    required int paragraphs,
    required int cacheSize,
    required int atlasGlyphs,
  }) {
    lastPaintMicros = paintMicros;
    lastTextBuilt = textBuilt;
    lastDeferredCells = deferredCells;
    lastSprites = sprites;
    lastParagraphs = paragraphs;
    this.cacheSize = cacheSize;
    this.atlasGlyphs = atlasGlyphs;
    paintCount++;
    totalDeferredCells += deferredCells;
    if (paintMicros > _maxPaintMicros) _maxPaintMicros = paintMicros;
    if (textBuilt > _maxTextBuilt) _maxTextBuilt = textBuilt;
    if (deferredCells > _maxDeferredCells) _maxDeferredCells = deferredCells;
  }

  /// Returns the maxima since the previous call and resets them.
  ({int paintMicros, int textBuilt, int deferredCells}) takeMax() {
    final result = (
      paintMicros: _maxPaintMicros,
      textBuilt: _maxTextBuilt,
      deferredCells: _maxDeferredCells,
    );
    _maxPaintMicros = 0;
    _maxTextBuilt = 0;
    _maxDeferredCells = 0;
    return result;
  }
}
