import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/app_database.dart';
import 'profiles.dart';

/// Writes what changes often (a console's text, the tree's scroll) to the
/// app database once it has rested for [delay], and everything still
/// pending on [flush]: when the app exits and when the provider is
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

/// Where the database tree was: its open nodes, the selected one, and the
/// row at the top of the list with how far the list was scrolled past its
/// top. Node keys are the tree's own.
class TreeSession {
  const TreeSession({
    this.expanded = const {},
    this.selected,
    this.topKey,
    this.topOffset = 0,
    this.pixels = 0,
  });

  final Set<String> expanded;
  final String? selected;

  /// The node shown at the top of the list, or above the first row shown
  /// when that is a message; null when scrolled to the top.
  final String? topKey;

  /// How far the list was scrolled past [topKey]'s top, in logical pixels.
  final double topOffset;

  /// The scroll offset, in logical pixels: where to go when [topKey] is
  /// gone.
  final double pixels;

  static const _storageKey = 'session.tree';

  static TreeSession load(AppDatabase db) {
    final Object? json;
    try {
      json = jsonDecode(db.setting(_storageKey) ?? 'null');
    } on FormatException {
      return const TreeSession();
    }
    if (json is! Map) return const TreeSession();
    return TreeSession(
      expanded: {...?(json['expanded'] as List?)?.whereType<String>()},
      selected: json['selected'] as String?,
      topKey: json['topKey'] as String?,
      topOffset: (json['topOffset'] as num?)?.toDouble() ?? 0,
      pixels: (json['pixels'] as num?)?.toDouble() ?? 0,
    );
  }

  void save(AppDatabase db) => db.setSetting(
    _storageKey,
    jsonEncode({
      'expanded': [...expanded],
      'selected': selected,
      'topKey': topKey,
      'topOffset': topOffset,
      'pixels': pixels,
    }),
  );
}

/// Reads and saves [TreeSession]s for the tree, which keeps its nodes'
/// state itself.
final treeSessionProvider = Provider<TreeSessionStore>(
  (ref) => TreeSessionStore(
    ref.watch(appDatabaseProvider),
    ref.watch(sessionWriterProvider),
  ),
);

class TreeSessionStore {
  TreeSessionStore(this._db, this._writer);

  final AppDatabase _db;
  final SessionWriter _writer;

  TreeSession load() => TreeSession.load(_db);

  /// Saves what [read] returns once the tree has rested.
  void schedule(TreeSession Function() read) =>
      _writer.schedule(TreeSessionStore, () => read().save(_db));

  /// Saves a scheduled state now.
  void flush() => _writer.flush(TreeSessionStore);
}
