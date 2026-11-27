import 'dart:ui' as ui;

/// Cache of laid-out text paragraphs keyed by an integer (e.g. a cell id).
///
/// Shaping and laying out text is the most expensive part of painting a
/// cell, so paragraphs survive between frames. When the cache grows past
/// [capacity], every entry not used in the current frame is evicted.
class ParagraphCache {
  ParagraphCache({this.capacity = 8000});

  final int capacity;

  final Map<int, _Entry> _entries = {};
  int _frame = 0;
  int _builtThisFrame = 0;

  int get length => _entries.length;

  /// Number of paragraphs created since the last [beginFrame].
  int get builtThisFrame => _builtThisFrame;

  void beginFrame() {
    _frame++;
    _builtThisFrame = 0;
  }

  /// Returns the cached paragraph and marks it as used, or null.
  ui.Paragraph? lookup(int key) {
    final entry = _entries[key];
    if (entry == null) return null;
    entry.frame = _frame;
    return entry.paragraph;
  }

  void store(int key, ui.Paragraph paragraph) {
    _entries.remove(key)?.paragraph.dispose();
    _entries[key] = _Entry(paragraph, _frame);
    _builtThisFrame++;
  }

  void endFrame() {
    if (_entries.length <= capacity) return;
    _entries.removeWhere((_, entry) {
      if (entry.frame == _frame) return false;
      entry.paragraph.dispose();
      return true;
    });
  }

  void clear() {
    for (final entry in _entries.values) {
      entry.paragraph.dispose();
    }
    _entries.clear();
  }
}

class _Entry {
  _Entry(this.paragraph, this.frame);

  final ui.Paragraph paragraph;
  int frame;
}
