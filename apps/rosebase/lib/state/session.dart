import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_shell/session.dart';

import '../storage/app_database.dart';
import 'profiles.dart';

export 'package:rose_shell/session.dart';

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
    // Whatever does not have the expected type is left out: a damaged
    // setting must not keep the app from starting.
    if (json is! Map<String, Object?>) return const TreeSession();
    return TreeSession(
      expanded: {
        if (json['expanded'] case final List<Object?> keys)
          ...keys.whereType<String>(),
      },
      selected: switch (json['selected']) {
        final String key => key,
        _ => null,
      },
      topKey: switch (json['topKey']) {
        final String key => key,
        _ => null,
      },
      topOffset: switch (json['topOffset']) {
        final num offset => offset.toDouble(),
        _ => 0,
      },
      pixels: switch (json['pixels']) {
        final num pixels => pixels.toDouble(),
        _ => 0,
      },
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
