import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:rose_shell/shell_database.dart';

import '../drivers/connection_profile.dart';
import '../storage/app_database.dart';
import 'app_spec.dart';
import 'clock.dart';
import 'connection_providers.dart';

/// The app database; `main` opens it and overrides this provider and the
/// shell's with [appOverrides].
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('appDatabaseProvider must be overridden'),
);

/// What the shell needs of rosebase: [db] as rosebase's database and as
/// the shell's, which share the file, and [rosebaseSpec].
List<Override> appOverrides(AppDatabase db) => [
  appDatabaseProvider.overrideWithValue(db),
  shellDatabaseProvider.overrideWithValue(db),
  appSpecProvider.overrideWithValue(rosebaseSpec),
];

/// Saved data sources, the most recently used first.
final profilesProvider =
    NotifierProvider<ProfilesNotifier, List<ConnectionProfile>>(
      ProfilesNotifier.new,
    );

class ProfilesNotifier() extends Notifier<List<ConnectionProfile>> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  List<ConnectionProfile> build() => ref.watch(appDatabaseProvider).profiles();

  /// The profile for a SQLite file, saved if it is new, marked as used.
  ConnectionProfile addSqliteFile(String path) {
    final existing = state.where((p) => p.path == path).firstOrNull;
    final profile = (existing ?? ConnectionProfile.sqliteFile(path)).copyWith(
      lastUsed: ref.read(clockProvider)(),
    );
    _db.saveProfile(profile);
    state = _db.profiles();
    return profile;
  }

  void markUsed(String id) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null) return;
    _db.saveProfile(profile.copyWith(lastUsed: ref.read(clockProvider)()));
    state = _db.profiles();
  }

  void rename(String id, String name) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null || name.trim().isEmpty) return;
    _db.saveProfile(profile.copyWith(name: name.trim()));
    state = _db.profiles();
  }

  /// Sets the schemas the tree shows for [id] (see
  /// [ConnectionProfile.shownSchemas]).
  void showSchemas(String id, List<String> schemas) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null) return;
    _db.saveProfile(profile.copyWith(shownSchemas: () => schemas));
    state = _db.profiles();
  }

  /// Saves a new or edited data source; a non-null [password] goes to the
  /// keyring (an empty one removes the saved password).
  Future<void> save(ConnectionProfile profile, {String? password}) async {
    if (password != null) {
      final secrets = ref.read(secretStoreProvider);
      if (password.isEmpty) {
        await secrets.delete(profile.passwordKey);
      } else {
        await secrets.write(
          profile.passwordKey,
          password,
          label: 'Rosebase: ${profile.name}',
        );
      }
    }
    _db.saveProfile(profile);
    state = _db.profiles();
  }

  void remove(String id) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    _db.deleteProfile(id);
    state = _db.profiles();
    if (profile != null && profile.driver.isServer) {
      // Best effort: a keyring that cannot be reached keeps the entry.
      unawaited(
        ref
            .read(secretStoreProvider)
            .delete(profile.passwordKey)
            .catchError((Object _) {}, test: (e) => e is Exception),
      );
    }
  }
}
