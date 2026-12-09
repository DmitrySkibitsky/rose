import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Writes what changes often (an editor's text, a tree's scroll) to the
/// app's database once it has rested for [SessionWriter.delay], and everything still
/// pending on [SessionWriter.flush]: when the app exits and when the provider is
/// disposed (`docs/architecture/003-state.md#session`).
final sessionWriterProvider = Provider<SessionWriter>((ref) {
  final writer = SessionWriter();
  ref.onDispose(writer.flush);
  return writer;
});

class SessionWriter {
  SessionWriter({this.delay = const Duration(milliseconds: 500)});

  final Duration delay;
  final _pending = <Object, void Function()>{};
  Timer? _timer;

  /// Runs [write] after [delay]; a later write with the same [key] replaces
  /// it. The write reads its values when it runs, so it may be scheduled on
  /// every change.
  void schedule(Object key, void Function() write) {
    _pending[key] = write;
    _timer?.cancel();
    _timer = Timer(delay, flush);
  }

  /// Runs the pending writes now: all of them, or only [key]'s.
  void flush([Object? key]) {
    if (key != null) {
      _pending.remove(key)?.call();
      if (_pending.isEmpty) _timer?.cancel();
      return;
    }
    _timer?.cancel();
    _timer = null;
    final writes = [..._pending.values];
    _pending.clear();
    for (final write in writes) {
      write();
    }
  }
}
