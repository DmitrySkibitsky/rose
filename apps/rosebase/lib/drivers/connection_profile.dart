import 'package:path/path.dart' as p;

import 'structure/mariadb_structure.dart';
import 'structure/postgres_structure.dart';
import 'structure/sqlite_structure.dart';
import 'structure/structure_dialect.dart';

/// What a kind of database calls the level of names under a data source.
enum SchemaNoun { schemas, databases }

/// A kind of database, with what the rest of the app needs to know about
/// it. Code that varies by kind beyond these fields switches over the enum
/// exhaustively.
enum DriverKind {
  sqlite(
    label: 'SQLite',
    idPrefix: 'sqlite',
    schemaNoun: SchemaNoun.schemas,
    structure: SqliteStructure(),
  ),
  postgres(
    label: 'PostgreSQL',
    idPrefix: 'pg',
    schemaNoun: SchemaNoun.schemas,
    defaultPort: 5432,
    defaultDatabase: 'postgres',
    requiresDatabase: true,
    hasSearchPath: true,
    versionQuery: 'SHOW server_version',
    structure: PostgresStructure(),
  ),
  mariadb(
    label: 'MariaDB',
    idPrefix: 'mariadb',
    schemaNoun: SchemaNoun.databases,
    defaultPort: 3306,
    databaseIsSchema: true,
    versionQuery: 'SELECT VERSION()',
    structure: MariaDbStructure(),
  );

  const DriverKind({
    required this.label,
    required this.idPrefix,
    required this.schemaNoun,
    this.defaultPort,
    this.defaultDatabase,
    this.requiresDatabase = false,
    this.hasSearchPath = false,
    this.databaseIsSchema = false,
    this.versionQuery,
    required this.structure,
  });

  /// How its tables' definitions are changed.
  final StructureDialect structure;

  /// The product name, as the UI shows it.
  final String label;

  /// Starts the ids of its profiles (`pg:…`); saved, so it never changes.
  final String idPrefix;

  /// What its schemas are called in the UI.
  final SchemaNoun schemaNoun;

  /// Null for a database in a file.
  final int? defaultPort;

  /// The database a new data source suggests.
  final String? defaultDatabase;

  /// A session cannot start without a database.
  final bool requiresDatabase;

  /// A profile can name a schema to put first on the search path.
  final bool hasSearchPath;

  /// Its databases are the tree's schemas, the profile's one the default.
  final bool databaseIsSchema;

  /// A query for the server's version, to test a connection.
  final String? versionQuery;

  /// Reached over the network, with a host, a user and a password.
  bool get isServer => defaultPort != null;
}

/// How a connection to a database server uses TLS.
enum SslMode {
  /// No TLS; fine for localhost.
  disable('disable'),

  /// TLS without checking the server's certificate.
  require('require'),

  /// TLS with the certificate checked against the host name.
  verifyFull('verify-full');

  const SslMode(this.label);

  final String label;
}

/// What to connect to and how: a saved data source. The password is not
/// part of it; it lives in the keyring under [passwordKey].
class ConnectionProfile {
  const ConnectionProfile({
    required this.id,
    required this.name,
    required this.driver,
    this.path,
    this.host,
    this.port,
    this.database,
    this.user,
    this.sslMode = SslMode.disable,
    this.searchPath,
    this.shownSchemas,
    this.lastUsed,
  });

  /// A profile for a SQLite file, named after it.
  factory ConnectionProfile.sqliteFile(String path, {String? id}) =>
      ConnectionProfile(
        id: id ?? '${DriverKind.sqlite.idPrefix}:$path',
        name: p.basename(path),
        driver: DriverKind.sqlite,
        path: path,
      );

  final String id;
  final String name;
  final DriverKind driver;

  /// The database file, for SQLite.
  final String? path;

  /// Server, database and user, for database servers. MariaDB may have
  /// no default [database].
  final String? host;
  final int? port;
  final String? database;
  final String? user;
  final SslMode sslMode;

  /// Schema to put first on the search path of new sessions (PostgreSQL).
  final String? searchPath;

  /// Schemas the tree shows besides [defaultSchema], chosen by the user.
  /// Null until a choice is made: then the tree shows only [defaultSchema]
  /// when there is one, every schema otherwise.
  final List<String>? shownSchemas;

  /// When the profile was last opened, for ordering recent sources.
  final DateTime? lastUsed;

  /// The keyring entry holding this profile's password.
  String get passwordKey => 'password:$id';

  /// The schema sessions start in, always shown in the tree: MariaDB's
  /// default database.
  String? get defaultSchema => driver.databaseIsSchema ? database : null;

  /// The schema a new session looks unqualified names up in; null when there
  /// is none.
  String? get sessionSchema => switch (driver) {
    DriverKind.sqlite => null,
    DriverKind.postgres => searchPath ?? 'public',
    DriverKind.mariadb => database,
  };

  /// The schemas to choose from: [listed] plus [defaultSchema], which a
  /// server may not list (e.g. a system database).
  List<String> schemaChoices(List<String> listed) {
    final pinned = defaultSchema;
    if (pinned == null || listed.contains(pinned)) return listed;
    return [...listed, pinned]..sort();
  }

  /// Which of [choices] the tree shows: [defaultSchema] first, then the
  /// others in their order.
  List<String> visibleSchemas(List<String> choices) {
    final pinned = defaultSchema;
    final shown = shownSchemas;
    if (shown == null && pinned == null) return choices;
    return [
      if (pinned != null && choices.contains(pinned)) pinned,
      for (final s in choices)
        if (s != pinned && (shown?.contains(s) ?? false)) s,
    ];
  }

  /// A second line for the tree: where the data source is.
  String? get description => switch (driver) {
    DriverKind.sqlite => path,
    DriverKind.postgres || DriverKind.mariadb =>
      '$user@$host:$port${database == null ? '' : '/$database'}',
  };

  ConnectionProfile copyWith({
    String? name,
    DateTime? lastUsed,
    String? host,
    int? port,
    String? database,
    String? user,
    SslMode? sslMode,
    String? Function()? searchPath,
    List<String>? Function()? shownSchemas,
  }) => ConnectionProfile(
    id: id,
    name: name ?? this.name,
    driver: driver,
    path: path,
    host: host ?? this.host,
    port: port ?? this.port,
    database: database ?? this.database,
    user: user ?? this.user,
    sslMode: sslMode ?? this.sslMode,
    searchPath: searchPath == null ? this.searchPath : searchPath(),
    shownSchemas: shownSchemas == null ? this.shownSchemas : shownSchemas(),
    lastUsed: lastUsed ?? this.lastUsed,
  );

  @override
  bool operator ==(Object other) =>
      other is ConnectionProfile &&
      other.id == id &&
      other.name == name &&
      other.driver == driver &&
      other.path == path &&
      other.host == host &&
      other.port == port &&
      other.database == database &&
      other.user == user &&
      other.sslMode == sslMode &&
      other.searchPath == searchPath &&
      _sameList(other.shownSchemas, shownSchemas) &&
      other.lastUsed == lastUsed;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    driver,
    path,
    host,
    port,
    database,
    user,
    sslMode,
    searchPath,
    shownSchemas == null ? null : Object.hashAll(shownSchemas!),
    lastUsed,
  );
}

bool _sameList(List<String>? a, List<String>? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
