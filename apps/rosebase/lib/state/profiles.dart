import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:rose_shell/rose_shell.dart';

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

/// Whether a data source is read-only, as saved now: what the open tabs
/// let the user change follows it.
final profileReadOnlyProvider = Provider.family<bool, ProfileId>(
  (ref, id) => ref.watch(
    profilesProvider.select(
      (profiles) =>
          profiles.where((p) => p.id == id).firstOrNull?.readOnly ?? false,
    ),
  ),
);

/// Whether the definitions of a data source's tables are kept as they
/// are: a read-only source, or a driver that does not change them.
final profileStructureLockedProvider = Provider.family<bool, ProfileId>(
  (ref, id) => ref.watch(
    profilesProvider.select((profiles) {
      final profile = profiles.where((p) => p.id == id).firstOrNull;
      return profile != null &&
          (profile.readOnly || !profile.driver.structure.altersTables);
    }),
  ),
);

/// The colour a data source is marked with, as saved now.
final profileColorProvider = Provider.family<SourceColor?, ProfileId>(
  (ref, id) => ref.watch(
    profilesProvider.select(
      (profiles) => profiles.where((p) => p.id == id).firstOrNull?.color,
    ),
  ),
);

/// Saved data sources, in the order the user gave them; a new one comes
/// last.
final profilesProvider =
    NotifierProvider<ProfilesNotifier, List<ConnectionProfile>>(
      ProfilesNotifier.new,
    );

class ProfilesNotifier() extends Notifier<List<ConnectionProfile>> {
  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  List<ConnectionProfile> build() => ref.watch(appDatabaseProvider).profiles();

  /// Moves [id] to [index] among the data sources.
  void move(String id, int index) {
    _db.moveProfile(id, index);
    state = _db.profiles();
  }

  /// The profile for a database file, saved if it is new, marked as used.
  ConnectionProfile addFile(String path) {
    final existing = state.where((p) => p.path == path).firstOrNull;
    final profile = (existing ?? ConnectionProfile.file(path)).copyWith(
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

  /// Makes [id] read-only or lets it change again; open tabs connect
  /// again in the new mode.
  void setReadOnly(String id, {required bool readOnly}) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null) return;
    _db.saveProfile(profile.copyWith(readOnly: readOnly));
    state = _db.profiles();
  }

  /// Leaves [id] without a default database: it was dropped, and no
  /// session could start in it.
  void clearDatabase(String id) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null || profile.driver.requiresDatabase) return;
    _db.saveProfile(profile.copyWith(database: () => null));
    state = _db.profiles();
  }

  /// Marks [id] with [color], or with none.
  void setColor(String id, SourceColor? color) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    if (profile == null) return;
    _db.saveProfile(profile.copyWith(color: () => color));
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

  /// Saves a new or edited data source. A non-null [password] or
  /// [sshSecret] goes to the keyring, an empty one removes the saved one;
  /// a data source that stops using an SSH secret loses its saved one.
  Future<void> save(
    ConnectionProfile profile, {
    String? password,
    String? sshSecret,
  }) async {
    final secrets = ref.read(secretStoreProvider);
    Future<void> keep(String key, String? value, String label) async {
      if (value == null) return;
      if (value.isEmpty) {
        await secrets.delete(key);
      } else {
        await secrets.write(key, value, label: label);
      }
    }

    await keep(profile.passwordKey, password, 'Rosebase: ${profile.name}');
    final before = state.where((p) => p.id == profile.id).firstOrNull;
    final hadSshSecret = before?.ssh?.auth.hasSecret ?? false;
    await keep(
      profile.sshSecretKey,
      (profile.ssh?.auth.hasSecret ?? false)
          ? sshSecret
          : (hadSshSecret ? '' : null),
      'Rosebase: ${profile.name} (SSH)',
    );
    _db.saveProfile(profile);
    state = _db.profiles();
  }

  void remove(String id) {
    final profile = state.where((p) => p.id == id).firstOrNull;
    _db.deleteProfile(id);
    state = _db.profiles();
    if (profile != null &&
        (profile.driver.isServer || profile.driver.filePassword)) {
      final secrets = ref.read(secretStoreProvider);
      for (final key in [profile.passwordKey, profile.sshSecretKey]) {
        // Best effort: a keyring that cannot be reached keeps the entry.
        unawaited(
          secrets
              .delete(key)
              .catchError((Object _) {}, test: (e) => e is Exception),
        );
      }
    }
  }
}
