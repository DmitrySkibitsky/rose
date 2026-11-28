import 'package:sqlite3/sqlite3.dart';

import '../drivers/connection_profile.dart';

/// The app's own small database: saved connection profiles and settings.
///
/// Used synchronously from the UI isolate: every call reads or writes a
/// handful of rows. Query results never go here, and neither do passwords.
class AppDatabase {
  AppDatabase._(this._db) {
    _migrate();
  }

  factory AppDatabase.open(String path) => AppDatabase._(sqlite3.open(path));

  factory AppDatabase.inMemory() => AppDatabase._(sqlite3.openInMemory());

  final Database _db;

  /// Schema changes in order; `PRAGMA user_version` counts the applied ones.
  static const _migrations = [
    '''
    CREATE TABLE profiles(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      driver TEXT NOT NULL,
      path TEXT,
      last_used INTEGER
    );
    CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
    ''',
    '''
    ALTER TABLE profiles ADD COLUMN host TEXT;
    ALTER TABLE profiles ADD COLUMN port INTEGER;
    ALTER TABLE profiles ADD COLUMN database_name TEXT;
    ALTER TABLE profiles ADD COLUMN username TEXT;
    ALTER TABLE profiles ADD COLUMN ssl_mode TEXT;
    ALTER TABLE profiles ADD COLUMN search_path TEXT;
    ''',
  ];

  void _migrate() {
    final version = _db.select('PRAGMA user_version').first.columnAt(0) as int;
    for (var v = version; v < _migrations.length; v++) {
      _db.execute('BEGIN');
      _db.execute(_migrations[v]);
      _db.execute('PRAGMA user_version = ${v + 1}');
      _db.execute('COMMIT');
    }
  }

  /// Saved profiles, the most recently used first.
  List<ConnectionProfile> profiles() => [
    for (final row in _db.select(
      'SELECT id, name, driver, path, last_used, host, port, database_name, '
      'username, ssl_mode, search_path FROM profiles '
      'ORDER BY last_used IS NULL, last_used DESC, name',
    ))
      ConnectionProfile(
        id: row['id'] as String,
        name: row['name'] as String,
        driver: DriverKind.values.byName(row['driver'] as String),
        path: row['path'] as String?,
        host: row['host'] as String?,
        port: row['port'] as int?,
        database: row['database_name'] as String?,
        user: row['username'] as String?,
        sslMode:
            SslMode.values.asNameMap()[row['ssl_mode'] as String?] ??
            SslMode.disable,
        searchPath: row['search_path'] as String?,
        lastUsed: row['last_used'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row['last_used'] as int),
      ),
  ];

  void saveProfile(ConnectionProfile profile) {
    _db.execute(
      'INSERT INTO profiles(id, name, driver, path, last_used, host, port, '
      'database_name, username, ssl_mode, search_path) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET name = excluded.name, '
      'driver = excluded.driver, path = excluded.path, '
      'last_used = excluded.last_used, host = excluded.host, '
      'port = excluded.port, database_name = excluded.database_name, '
      'username = excluded.username, ssl_mode = excluded.ssl_mode, '
      'search_path = excluded.search_path',
      [
        profile.id,
        profile.name,
        profile.driver.name,
        profile.path,
        profile.lastUsed?.millisecondsSinceEpoch,
        profile.host,
        profile.port,
        profile.database,
        profile.user,
        profile.sslMode.name,
        profile.searchPath,
      ],
    );
  }

  void deleteProfile(String id) =>
      _db.execute('DELETE FROM profiles WHERE id = ?', [id]);

  String? setting(String key) {
    final rows = _db.select('SELECT value FROM settings WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  void setSetting(String key, String value) => _db.execute(
    'INSERT INTO settings(key, value) VALUES (?, ?) '
    'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
    [key, value],
  );

  void close() => _db.close();
}
