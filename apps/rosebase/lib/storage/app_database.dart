import 'dart:convert';

import 'package:rose_shell/rose_shell.dart';
import 'package:sqlite3/sqlite3.dart';

import '../drivers/connection_profile.dart';
import '../drivers/ssh/ssh_settings.dart';

/// A query run from a console.
class const HistoryEntry({
  required final ProfileId profileId,
  required final String sql,
  required final DateTime executedAt,

  /// The console it ran in; it keeps its id between sessions, so a console
  /// opened again shows its own queries. Null for queries saved before
  /// entries knew their console.
  final String? tabId,

  /// The schema it ran in; null for a database without schemas, and for
  /// queries saved before entries knew theirs.
  final String? schema,
  final Duration? duration,

  /// Rows returned (or changed), when it succeeded.
  final int? rows,
  final String? error,
}) {}

enum SessionTabKind() {
  console,
  table,
  settings,

  /// The query console of [SessionTab.table].
  queryConsole,

  /// The structure of [SessionTab.table].
  structure,

  /// The form named [SessionTab.table].
  form,

  /// The report named [SessionTab.table].
  report,

  /// The VBA module named [SessionTab.table], at procedure
  /// [SessionTab.target].
  module,

  /// A console on the SQL file at path [SessionTab.table].
  sqlFile,
}

/// A tab left open, to open again in the next session. A console's text is
/// saved apart from it ([AppDatabase.saveConsoleDraft]), as it changes on
/// every key.
class const SessionTab({
  required final String id,
  required final SessionTabKind kind,
  final ProfileId? profileId,

  /// A console's number among those on its profile.
  final int? number,
  final String? table,
  final String? schema,

  /// What a structure tab was opened for in its table, as
  /// `kind:name`; null for the table.
  final String? target,
  final bool pinned = false,
}) {}

/// A console's text and selection, as character offsets in `sql`.
typedef ConsoleDraft = ({String sql, int selectionStart, int selectionEnd});

/// Rosebase's tables beside the shell's settings: saved connection
/// profiles, query history and what was open when the app closed.
///
/// Query results never go here, and neither do passwords.
class AppDatabase._(super.database) extends ShellDatabase {
  this : super(appMigrations: _migrations);

  factory open(String path) => AppDatabase._(ShellDatabase.openFile(path));

  factory inMemory() => AppDatabase._(sqlite3.openInMemory());

  Database get _db => database;

  /// Schema changes in order, counted apart from the shell's
  /// ([ShellDatabase]).
  static const _migrations = [
    '''
    CREATE TABLE profiles(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      driver TEXT NOT NULL,
      path TEXT,
      last_used INTEGER
    );
    ''',
    '''
    ALTER TABLE profiles ADD COLUMN host TEXT;
    ALTER TABLE profiles ADD COLUMN port INTEGER;
    ALTER TABLE profiles ADD COLUMN database_name TEXT;
    ALTER TABLE profiles ADD COLUMN username TEXT;
    ALTER TABLE profiles ADD COLUMN ssl_mode TEXT;
    ALTER TABLE profiles ADD COLUMN search_path TEXT;
    ''',
    '''
    CREATE TABLE history(
      id INTEGER PRIMARY KEY,
      profile_id TEXT NOT NULL,
      sql TEXT NOT NULL,
      executed_at INTEGER NOT NULL,
      duration_ms INTEGER,
      row_count INTEGER,
      error TEXT
    );
    CREATE INDEX history_profile ON history(profile_id, executed_at DESC);
    ''',
    // A JSON array of names; NULL until the user picks.
    'ALTER TABLE profiles ADD COLUMN shown_schemas TEXT;',
    // sql is NULL until a console's text is first saved.
    '''
    CREATE TABLE session_tabs(
      id TEXT PRIMARY KEY,
      position INTEGER NOT NULL,
      kind TEXT NOT NULL,
      profile_id TEXT,
      number INTEGER,
      table_name TEXT,
      schema_name TEXT,
      sql TEXT,
      selection_start INTEGER,
      selection_end INTEGER
    );
    ''',
    // A table tab's applied WHERE and ORDER BY; NULL until one is applied.
    '''
    ALTER TABLE session_tabs ADD COLUMN filter_where TEXT;
    ALTER TABLE session_tabs ADD COLUMN filter_order_by TEXT;
    ''',
    '''
    ALTER TABLE history ADD COLUMN tab_id TEXT;
    CREATE INDEX history_tab ON history(tab_id, executed_at DESC);
    ''',
    // Unused: databases it ran on keep their migration count in step.
    'ALTER TABLE session_tabs ADD COLUMN owner_tab TEXT;',
    'ALTER TABLE session_tabs ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0;',
    'ALTER TABLE session_tabs ADD COLUMN target TEXT;',
    // Where a console's queries run; NULL until it is chosen.
    'ALTER TABLE session_tabs ADD COLUMN console_schema TEXT;',
    'ALTER TABLE history ADD COLUMN schema_name TEXT;',
    // The history of data sources removed before deleteProfile took it.
    'DELETE FROM history WHERE profile_id NOT IN (SELECT id FROM profiles);',
    '''
    ALTER TABLE profiles ADD COLUMN ssh_host TEXT;
    ALTER TABLE profiles ADD COLUMN ssh_port INTEGER;
    ALTER TABLE profiles ADD COLUMN ssh_user TEXT;
    ALTER TABLE profiles ADD COLUMN ssh_auth TEXT;
    ALTER TABLE profiles ADD COLUMN ssh_key_path TEXT;
    CREATE TABLE ssh_host_keys(
      host TEXT NOT NULL,
      port INTEGER NOT NULL,
      key_type TEXT NOT NULL,
      fingerprint TEXT NOT NULL,
      PRIMARY KEY (host, port)
    );
    ''',
    'ALTER TABLE profiles ADD COLUMN read_only INTEGER NOT NULL DEFAULT 0;',
    'ALTER TABLE profiles ADD COLUMN color TEXT;',
    // The order the user gives the data sources, from the one they had:
    // the most recently used first.
    '''
    ALTER TABLE profiles ADD COLUMN position INTEGER;
    UPDATE profiles SET position = (
      SELECT ordered.n FROM (
        SELECT id, ROW_NUMBER() OVER (
          ORDER BY last_used IS NULL, last_used DESC, name
        ) AS n FROM profiles
      ) AS ordered WHERE ordered.id = profiles.id
    );
    ''',
    // The tab column took the width of the first tab's title each time it
    // filled again, and saved it as the user's: it starts over from its
    // default.
    "DELETE FROM settings WHERE key = 'pane_size.tabColumn';",
  ];

  /// Entries kept per profile; older ones are dropped.
  static const historyLimit = 1000;

  /// Saved profiles, in the order the user gave them ([moveProfile]); a new
  /// one comes last.
  List<ConnectionProfile> profiles() => [
    for (final row in _db.select(
      'SELECT id, name, driver, path, last_used, host, port, database_name, '
      'username, ssl_mode, search_path, shown_schemas, ssh_host, ssh_port, '
      'ssh_user, ssh_auth, ssh_key_path, read_only, color FROM profiles '
      'ORDER BY position, name',
    ))
      ConnectionProfile(
        id: ProfileId(row['id'] as String),
        name: row['name'] as String,
        driver: DriverKind.values.byName(row['driver'] as String),
        path: row['path'] as String?,
        host: row['host'] as String?,
        port: row['port'] as int?,
        database: row['database_name'] as String?,
        user: row['username'] as String?,
        sslMode:
            SslMode.values.asNameMap()[row['ssl_mode'] as String?] ?? .disable,
        searchPath: row['search_path'] as String?,
        shownSchemas: switch (row['shown_schemas']) {
          final String json => (jsonDecode(json) as List).cast<String>(),
          _ => null,
        },
        ssh: switch (row['ssh_host']) {
          final String host => SshSettings(
            host: host,
            port: row['ssh_port'] as int? ?? 22,
            user: row['ssh_user'] as String? ?? '',
            auth:
                SshAuth.values.asNameMap()[row['ssh_auth'] as String?] ??
                .password,
            keyPath: row['ssh_key_path'] as String?,
          ),
          _ => null,
        },
        readOnly: row['read_only'] == 1,
        color: SourceColor.values.asNameMap()[row['color'] as String?],
        lastUsed: row['last_used'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(row['last_used'] as int),
      ),
  ];

  void saveProfile(ConnectionProfile profile) {
    _db.execute(
      'INSERT INTO profiles(id, name, driver, path, last_used, host, port, '
      'database_name, username, ssl_mode, search_path, shown_schemas, '
      'ssh_host, ssh_port, ssh_user, ssh_auth, ssh_key_path, read_only, color, '
      'position) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, '
      '(SELECT COALESCE(MAX(position), 0) + 1 FROM profiles)) '
      'ON CONFLICT(id) DO UPDATE SET name = excluded.name, '
      'driver = excluded.driver, path = excluded.path, '
      'last_used = excluded.last_used, host = excluded.host, '
      'port = excluded.port, database_name = excluded.database_name, '
      'username = excluded.username, ssl_mode = excluded.ssl_mode, '
      'search_path = excluded.search_path, '
      'shown_schemas = excluded.shown_schemas, ssh_host = excluded.ssh_host, '
      'ssh_port = excluded.ssh_port, ssh_user = excluded.ssh_user, '
      'ssh_auth = excluded.ssh_auth, ssh_key_path = excluded.ssh_key_path, '
      'read_only = excluded.read_only, color = excluded.color',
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
        switch (profile.shownSchemas) {
          final shown? => jsonEncode(shown),
          null => null,
        },
        profile.ssh?.host,
        profile.ssh?.port,
        profile.ssh?.user,
        profile.ssh?.auth.name,
        profile.ssh?.keyPath,
        if (profile.readOnly) 1 else 0,
        profile.color?.name,
      ],
    );
  }

  /// The host key trusted for the SSH server at [host]:[port], if any.
  HostKey? hostKey(String host, int port) {
    final rows = _db.select(
      'SELECT key_type, fingerprint FROM ssh_host_keys '
      'WHERE host = ? AND port = ?',
      [host, port],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return HostKey(row['key_type'] as String, row['fingerprint'] as String);
  }

  /// Trusts [key] for the SSH server at [host]:[port], instead of the key
  /// trusted before.
  void trustHostKey(String host, int port, HostKey key) => _db.execute(
    'INSERT INTO ssh_host_keys(host, port, key_type, fingerprint) '
    'VALUES (?, ?, ?, ?) ON CONFLICT(host, port) DO UPDATE SET '
    'key_type = excluded.key_type, fingerprint = excluded.fingerprint',
    [host, port, key.type, key.fingerprint],
  );

  void forgetHostKey(String host, int port) => _db.execute(
    'DELETE FROM ssh_host_keys WHERE host = ? AND port = ?',
    [host, port],
  );

  /// Moves profile [id] to [index] in the order of [profiles].
  void moveProfile(String id, int index) {
    final ids = [
      for (final row in _db.select(
        'SELECT id FROM profiles ORDER BY position, name',
      ))
        row['id'] as String,
    ];
    if (!ids.remove(id)) return;
    ids.insert(index.clamp(0, ids.length), id);
    _db.execute('BEGIN');
    try {
      for (final (i, id) in ids.indexed) {
        _db.execute('UPDATE profiles SET position = ? WHERE id = ?', [
          i + 1,
          id,
        ]);
      }
      _db.execute('COMMIT');
    } on Object {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Removes the profile and its query history.
  void deleteProfile(String id) {
    _db.execute('BEGIN');
    try {
      _db
        ..execute('DELETE FROM history WHERE profile_id = ?', [id])
        ..execute('DELETE FROM profiles WHERE id = ?', [id])
        ..execute('COMMIT');
    } on Object {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Records a query run on `profileId`. Running the same SQL again in the
  /// same schema moves its entry to the top instead of adding another one.
  void addHistory(HistoryEntry entry) {
    final last = _db.select(
      'SELECT id, sql, schema_name FROM history WHERE profile_id = ? AND tab_id IS ? '
      'ORDER BY executed_at DESC, id DESC LIMIT 1',
      [entry.profileId, entry.tabId],
    );
    final values = [
      entry.executedAt.millisecondsSinceEpoch,
      entry.duration?.inMilliseconds,
      entry.rows,
      entry.error,
    ];
    if (last.isNotEmpty &&
        last.first['sql'] == entry.sql &&
        last.first['schema_name'] == entry.schema) {
      _db.execute(
        'UPDATE history SET executed_at = ?, duration_ms = ?, row_count = ?, '
        'error = ? WHERE id = ?',
        [...values, last.first['id']],
      );
      return;
    }
    _db.execute(
      'INSERT INTO history(profile_id, tab_id, schema_name, sql, executed_at, '
      'duration_ms, row_count, error) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [entry.profileId, entry.tabId, entry.schema, entry.sql, ...values],
    );
    _db.execute(
      'DELETE FROM history WHERE profile_id = ? AND id NOT IN '
      '(SELECT id FROM history WHERE profile_id = ? '
      'ORDER BY executed_at DESC, id DESC LIMIT $historyLimit)',
      [entry.profileId, entry.profileId],
    );
  }

  /// Queries run on [profileId], newest first; [search] matches anywhere in
  /// the SQL, ignoring case.
  List<HistoryEntry> history(
    ProfileId profileId, {
    String? tabId,
    String search = '',
    int limit = 200,
  }) => [
    for (final row in _db.select(
      'SELECT profile_id, tab_id, schema_name, sql, executed_at, duration_ms, row_count, '
      'error FROM history WHERE profile_id = ? '
      '${tabId == null ? '' : 'AND tab_id = ? '}'
      'AND instr(lower(sql), lower(?)) > 0 '
      'ORDER BY executed_at DESC, id DESC LIMIT ?',
      [profileId, ?tabId, search, limit],
    ))
      HistoryEntry(
        profileId: ProfileId(row['profile_id'] as String),
        tabId: row['tab_id'] as String?,
        schema: row['schema_name'] as String?,
        sql: row['sql'] as String,
        executedAt: DateTime.fromMillisecondsSinceEpoch(
          row['executed_at'] as int,
        ),
        duration: row['duration_ms'] == null
            ? null
            : Duration(milliseconds: row['duration_ms'] as int),
        rows: row['row_count'] as int?,
        error: row['error'] as String?,
      ),
  ];

  /// The tabs left open, in their order; kinds this version does not know
  /// are skipped.
  List<SessionTab> sessionTabs() => [
    for (final row in _db.select(
      'SELECT id, kind, profile_id, number, table_name, schema_name, '
      'target, pinned FROM session_tabs ORDER BY position',
    ))
      if (SessionTabKind.values.asNameMap()[row['kind']] case final kind?)
        SessionTab(
          id: row['id'] as String,
          kind: kind,
          profileId: switch (row['profile_id']) {
            final String id => ProfileId(id),
            _ => null,
          },
          number: row['number'] as int?,
          table: row['table_name'] as String?,
          schema: row['schema_name'] as String?,
          target: row['target'] as String?,
          pinned: row['pinned'] == 1,
        ),
  ];

  /// Saves [tabs] as the open ones: the others are forgotten with their
  /// drafts, the drafts of these are kept.
  void saveSessionTabs(List<SessionTab> tabs) {
    final open = {for (final tab in tabs) tab.id};
    _db.execute('BEGIN');
    try {
      for (final row in _db.select('SELECT id FROM session_tabs')) {
        final id = row['id'] as String;
        if (!open.contains(id)) {
          _db.execute('DELETE FROM session_tabs WHERE id = ?', [id]);
        }
      }
      for (final (position, tab) in tabs.indexed) {
        _db.execute(
          'INSERT INTO session_tabs(id, position, kind, profile_id, number, '
          'table_name, schema_name, target, pinned) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) '
          'ON CONFLICT(id) DO UPDATE SET position = excluded.position, '
          'kind = excluded.kind, profile_id = excluded.profile_id, '
          'number = excluded.number, table_name = excluded.table_name, '
          'schema_name = excluded.schema_name, target = excluded.target, '
          'pinned = excluded.pinned',
          [
            tab.id,
            position,
            tab.kind.name,
            tab.profileId,
            tab.number,
            tab.table,
            tab.schema,
            tab.target,
            tab.pinned ? 1 : 0,
          ],
        );
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// The text saved for console [tabId], or null if none was.
  ConsoleDraft? consoleDraft(String tabId) {
    final rows = _db.select(
      'SELECT sql, selection_start, selection_end FROM session_tabs '
      'WHERE id = ? AND sql IS NOT NULL',
      [tabId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return (
      sql: row['sql'] as String,
      selectionStart: row['selection_start'] as int? ?? 0,
      selectionEnd: row['selection_end'] as int? ?? 0,
    );
  }

  /// Saves console [tabId]'s text; does nothing once the tab is closed.
  void saveConsoleDraft(String tabId, ConsoleDraft draft) => _db.execute(
    'UPDATE session_tabs SET sql = ?, selection_start = ?, selection_end = ? '
    'WHERE id = ?',
    [draft.sql, draft.selectionStart, draft.selectionEnd, tabId],
  );

  /// Forgets console [tabId]'s text: a SQL file's console keeps its text in
  /// the file while it has no changes.
  void clearConsoleDraft(String tabId) => _db.execute(
    'UPDATE session_tabs SET sql = NULL, selection_start = NULL, '
    'selection_end = NULL WHERE id = ?',
    [tabId],
  );

  /// The schema chosen for console [tabId]'s queries, or null if none was.
  String? consoleSchema(String tabId) =>
      _db.select('SELECT console_schema FROM session_tabs WHERE id = ?', [
            tabId,
          ]).firstOrNull?['console_schema']
          as String?;

  /// Saves the schema of console [tabId]; does nothing once the tab is
  /// closed.
  void saveConsoleSchema(String tabId, String schema) => _db.execute(
    'UPDATE session_tabs SET console_schema = ? WHERE id = ?',
    [schema, tabId],
  );

  /// The WHERE and ORDER BY last applied in table tab [tabId], or null if
  /// none was.
  ({String where, String orderBy})? tableFilter(String tabId) {
    final rows = _db.select(
      'SELECT filter_where, filter_order_by FROM session_tabs '
      'WHERE id = ? AND filter_where IS NOT NULL',
      [tabId],
    );
    if (rows.isEmpty) return null;
    return (
      where: rows.first['filter_where'] as String,
      orderBy: rows.first['filter_order_by'] as String? ?? '',
    );
  }

  /// Saves table tab [tabId]'s filter; does nothing once the tab is closed.
  void saveTableFilter(String tabId, ({String where, String orderBy}) filter) =>
      _db.execute(
        'UPDATE session_tabs SET filter_where = ?, filter_order_by = ? '
        'WHERE id = ?',
        [filter.where, filter.orderBy, tabId],
      );
}
