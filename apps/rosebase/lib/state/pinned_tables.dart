import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import 'profiles.dart';

/// The tables each data source keeps at the top of its node in the tree,
/// by profile id; a table is its name, after its schema and a dot when it
/// has one. Saved in the app database's settings as JSON.
final pinnedTablesProvider =
    NotifierProvider<PinnedTables, Map<ProfileId, List<String>>>(
      PinnedTables.new,
    );

class PinnedTables() extends Notifier<Map<ProfileId, List<String>>> {
  static const _key = 'pinned_tables';

  /// How a table is kept.
  static String entry(String? schema, String table) =>
      schema == null ? table : '$schema.$table';

  @override
  Map<ProfileId, List<String>> build() {
    final stored = ref.watch(appDatabaseProvider).setting(_key);
    if (stored == null) return const {};
    try {
      final json = jsonDecode(stored);
      if (json is! Map<String, Object?>) return const {};
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (value is List) ProfileId(key): [for (final v in value) '$v'],
      };
    } on FormatException {
      return const {};
    }
  }

  /// Pins [table] of [profile], or unpins it when it is pinned.
  void toggle(ProfileId profile, String? schema, String table) {
    final name = entry(schema, table);
    final tables = [...?state[profile]];
    tables.contains(name) ? tables.remove(name) : tables.add(name);
    final next = {...state, profile: tables}
      ..removeWhere((_, tables) => tables.isEmpty);
    ref.read(appDatabaseProvider).setSetting(_key, jsonEncode(next));
    state = next;
  }

  /// Forgets the pins of a data source that is gone.
  void forget(ProfileId profile) {
    if (!state.containsKey(profile)) return;
    final next = {...state}..remove(profile);
    ref.read(appDatabaseProvider).setSetting(_key, jsonEncode(next));
    state = next;
  }
}
