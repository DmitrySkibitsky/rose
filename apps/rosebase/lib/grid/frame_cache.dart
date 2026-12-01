/// Cache keyed by an integer (e.g. a cell id) that survives between frames.
///
/// When the cache grows past [capacity], every entry not used in the
/// current frame is evicted and passed to [onEvict] (e.g. to free native
/// resources).
class FrameCache<V extends Object> {
  FrameCache({this.capacity = 8000, this.onEvict});

  final int capacity;
  final void Function(V value)? onEvict;

  final Map<int, _Entry<V>> _entries = {};
  int _frame = 0;
  int _storedThisFrame = 0;

  int get length => _entries.length;

  /// Number of values stored since the last [beginFrame].
  int get storedThisFrame => _storedThisFrame;

  void beginFrame() {
    _frame++;
    _storedThisFrame = 0;
  }

  /// Returns the cached value and marks it as used, or null.
  V? lookup(int key) {
    final entry = _entries[key];
    if (entry == null) return null;
    entry.frame = _frame;
    return entry.value;
  }

  void store(int key, V value) {
    final previous = _entries[key];
    if (previous != null) onEvict?.call(previous.value);
    _entries[key] = _Entry(value, _frame);
    _storedThisFrame++;
  }

  void endFrame() {
    if (_entries.length <= capacity) return;
    _entries.removeWhere((_, entry) {
      if (entry.frame == _frame) return false;
      onEvict?.call(entry.value);
      return true;
    });
  }

  /// Removes (and evicts) every entry whose key matches [test].
  void removeWhere(bool Function(int key) test) {
    _entries.removeWhere((key, entry) {
      if (!test(key)) return false;
      onEvict?.call(entry.value);
      return true;
    });
  }

  void clear() {
    if (onEvict != null) {
      for (final entry in _entries.values) {
        onEvict!(entry.value);
      }
    }
    _entries.clear();
  }
}

class _Entry<V> {
  _Entry(this.value, this.frame);

  final V value;
  int frame;
}
