import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3/sqlite3.dart';

/// An app's own small database: the shell's settings, and the tables the
/// app adds with migrations of its own
/// (`docs/architecture/006-app-family.md#commands-settings-and-storage-across-packages`).
///
/// Used synchronously from the UI isolate: every call reads or writes a
/// handful of rows.
class ShellDatabase(
  /// For the app's own tables.
  @protected final Database database, {
  List<String> appMigrations = const [],
}) {
  /// Applies the shell's migrations, then [appMigrations]: the app's
  /// schema changes in order, each SQL run in one transaction.
  this {
    _countParts();
    _migrate(_shellPart, _shellMigrations);
    _migrate(_appPart, appMigrations);
  }

  /// The file is written from the UI isolate on every tab change, so commits
  /// must not wait for the disk: in WAL mode with `synchronous = NORMAL` they
  /// do not sync (only checkpoints do). A power loss may drop the last
  /// commits; the file stays consistent.
  static Database openFile(String path) => sqlite3.open(path)
    ..execute('PRAGMA journal_mode = WAL')
    ..execute('PRAGMA synchronous = NORMAL');

  static const _shellPart = 'shell';
  static const _appPart = 'app';

  static const _shellMigrations = [
    'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);',
  ];

  /// How many migrations of [part] are applied; the shell's and the app's
  /// are counted apart, so either can add one.
  int _version(String part) =>
      database.select('SELECT version FROM schema_version WHERE part = ?', [
            part,
          ]).firstOrNull?['version']
          as int? ??
      0;

  void _migrate(String part, List<String> migrations) {
    for (var v = _version(part); v < migrations.length; v++) {
      database.execute('BEGIN');
      database.execute(migrations[v]);
      database.execute(
        'INSERT OR REPLACE INTO schema_version(part, version) VALUES (?, ?)',
        [part, v + 1],
      );
      database.execute('COMMIT');
    }
  }

  /// Creates the table of migration counts. A database without it counted
  /// rosebase's migrations in `PRAGMA user_version`, the first of which
  /// created the settings table that is now the shell's.
  void _countParts() {
    final exists = database
        .select(
          "SELECT 1 FROM sqlite_master WHERE type = 'table' "
          "AND name = 'schema_version'",
        )
        .isNotEmpty;
    if (exists) return;
    final legacy =
        database.select('PRAGMA user_version').first.columnAt(0) as int;
    database.execute('BEGIN');
    database.execute(
      'CREATE TABLE schema_version(part TEXT PRIMARY KEY, version INTEGER NOT NULL)',
    );
    if (legacy > 0) {
      database.execute(
        'INSERT INTO schema_version(part, version) VALUES (?, 1), (?, ?)',
        [_shellPart, _appPart, legacy],
      );
    }
    database.execute('COMMIT');
  }

  String? setting(String key) {
    final rows = database.select('SELECT value FROM settings WHERE key = ?', [
      key,
    ]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  void setSetting(String key, String value) => database.execute(
    'INSERT INTO settings(key, value) VALUES (?, ?) '
    'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
    [key, value],
  );

  void removeSetting(String key) =>
      database.execute('DELETE FROM settings WHERE key = ?', [key]);

  void close() => database.close();
}

/// The app's database; the app's `main` opens it and overrides this
/// provider.
final shellDatabaseProvider = Provider<ShellDatabase>(
  (ref) => throw StateError('shellDatabaseProvider must be overridden'),
);
