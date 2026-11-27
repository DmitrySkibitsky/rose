/// Counters written by the grid render object while painting.
///
/// This is a plain mutable object, not a ChangeNotifier: notifying
/// listeners during the paint phase is not allowed, so readers poll it.
class GridPaintStats {
  int lastPaintMicros = 0;
  int lastParagraphsBuilt = 0;
  int cacheSize = 0;
  int paintCount = 0;

  int _maxPaintMicros = 0;
  int _maxParagraphsBuilt = 0;

  void record({
    required int paintMicros,
    required int paragraphsBuilt,
    required int cacheSize,
  }) {
    lastPaintMicros = paintMicros;
    lastParagraphsBuilt = paragraphsBuilt;
    this.cacheSize = cacheSize;
    paintCount++;
    if (paintMicros > _maxPaintMicros) _maxPaintMicros = paintMicros;
    if (paragraphsBuilt > _maxParagraphsBuilt) {
      _maxParagraphsBuilt = paragraphsBuilt;
    }
  }

  /// Returns the maxima since the previous call and resets them.
  ({int paintMicros, int paragraphsBuilt}) takeMax() {
    final result = (
      paintMicros: _maxPaintMicros,
      paragraphsBuilt: _maxParagraphsBuilt,
    );
    _maxPaintMicros = 0;
    _maxParagraphsBuilt = 0;
    return result;
  }
}
