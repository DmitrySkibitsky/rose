import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../storage/app_database.dart';

/// The app database; `main` opens it and overrides this provider.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('appDatabaseProvider must be overridden'),
);

/// Saved data sources, the most recently used first.
final profilesProvider =
    NotifierProvider<ProfilesNotifier, List<ConnectionProfile>>(
      ProfilesNotifier.new,
    );

class ProfilesNotifier extends Notifier<List<ConnectionProfile>> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  List<ConnectionProfile> build() => ref.watch(appDatabaseProvider).profiles();

  /// The profile for a SQLite file, saved if it is new, marked as used.
  ConnectionProfile addSqliteFile(String path) {
    final existing = state.where((p) => p.path == path).firstOrNull;
    final profile = (existing ?? ConnectionProfile.sqliteFile(path)).copyWith(
      lastUsed: DateTime.now(),
    );
    _db.saveProfile(profile);
    state = _db.profiles();
    return profile;
  }

  void markUsed(String id) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null) return;
    _db.saveProfile(profile.copyWith(lastUsed: DateTime.now()));
    state = _db.profiles();
  }

  void rename(String id, String name) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null || name.trim().isEmpty) return;
    _db.saveProfile(profile.copyWith(name: name.trim()));
    state = _db.profiles();
  }

  void remove(String id) {
    _db.deleteProfile(id);
    state = _db.profiles();
  }
}
