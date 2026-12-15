import 'package:path/path.dart' as p;

import 'ssh/ssh_settings.dart';

import 'structure/access_structure.dart';
import 'structure/mariadb_structure.dart';
import 'structure/postgres_structure.dart';
import 'structure/sqlite_structure.dart';
import 'structure/structure_dialect.dart';

/// What a kind of database calls the level of names under a data source.
enum SchemaNoun() {
  schemas,
  databases,
}

/// A kind of database, with what the rest of the app needs to know about
/// it. Code that varies by kind beyond these fields switches over the enum
/// exhaustively.
enum DriverKind({
  /// The product name, as the UI shows it.
  required final String label,

  /// Starts the ids of its profiles (`pg:…`); saved, so it never changes.
  required final String idPrefix,

  /// What its schemas are called in the UI.
  required final SchemaNoun schemaNoun,

  /// Null for a database in a file.
  final int? defaultPort,

  /// The database a new data source suggests.
  final String? defaultDatabase,

  /// A session cannot start without a database.
  final bool requiresDatabase = false,

  /// A profile can name a schema to put first on the search path.
  final bool hasSearchPath = false,

  /// Its databases are the tree's schemas, the profile's one the default.
  final bool databaseIsSchema = false,

  /// A query for the server's version, to test a connection.
  final String? versionQuery,

  /// How its tables' definitions are changed.
  required final StructureDialect structure,

  /// Through an SSH tunnel its TLS certificate is still checked against
  /// the data source's host name. PostgreSQL's driver checks it against
  /// the address it connects to, the tunnel's, so `verify-full` cannot be
  /// used with a tunnel.
  final bool checksTlsHostThroughSsh = false,

  /// The extensions of its files, for a database in a file; the first is
  /// what a file dialog names it by.
  final List<String> fileExtensions = const [],

  /// The driver can change the database. One that cannot makes every data
  /// source of its kind read-only, whatever the source's switch says.
  final bool writes = true,
}) {
  sqlite(
    label: 'SQLite',
    idPrefix: 'sqlite',
    schemaNoun: .schemas,
    structure: SqliteStructure(),
    fileExtensions: ['sqlite', 'sqlite3', 'db', 'db3'],
  ),
  // Read-only until rows are written into the file
  // (docs/architecture/008-access.md#read-only-until-stage-3).
  access(
    label: 'Microsoft Access',
    idPrefix: 'access',
    schemaNoun: .schemas,
    structure: AccessStructure(),
    fileExtensions: ['accdb', 'mdb'],
    writes: false,
  ),
  postgres(
    label: 'PostgreSQL',
    idPrefix: 'pg',
    schemaNoun: .schemas,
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
    schemaNoun: .databases,
    defaultPort: 3306,
    databaseIsSchema: true,
    versionQuery: 'SELECT VERSION()',
    structure: MariaDbStructure(),
    checksTlsHostThroughSsh: true,
  );

  /// Reached over the network, with a host, a user and a password.
  bool get isServer => defaultPort != null;

  /// The kind of database in the file at [path], by its extension; SQLite
  /// for one no kind claims, as SQLite files have no fixed extension.
  static DriverKind forFile(String path) {
    final extension = p.extension(path).replaceFirst('.', '').toLowerCase();
    for (final kind in values) {
      if (kind.fileExtensions.contains(extension)) return kind;
    }
    return sqlite;
  }
}

/// How a connection to a database server uses TLS.
enum SslMode(final String label) {
  /// No TLS; fine for localhost.
  disable('disable'),

  /// TLS without checking the server's certificate.
  require('require'),

  /// TLS with the certificate checked against the host name.
  verifyFull('verify-full'),
}

/// A colour a data source is marked with in the tree, on its tabs and in
/// its consoles, chosen by the user; the interface picks the shade for
/// the theme.
enum SourceColor() {
  red,
  orange,
  yellow,
  green,
  teal,
  blue,
  purple,
  pink,
  grey,
}

/// A data source's id, `<driver's prefix>:<rest>` (`DriverKind.idPrefix`):
/// a type of its own, so that a tab's id cannot pass for one. It reads as
/// the text it is stored as.
extension type const ProfileId(String value) implements String {}

/// What to connect to and how: a saved data source. The password is not
/// part of it; it lives in the keyring under [passwordKey].
class const ConnectionProfile({
  required final ProfileId id,
  required final String name,
  required final DriverKind driver,

  /// The database file, for SQLite.
  final String? path,

  /// Server, database and user, for database servers. MariaDB may have
  /// no default [database].
  final String? host,
  final int? port,
  final String? database,
  final String? user,
  final SslMode sslMode = .disable,

  /// Schema to put first on the search path of new sessions (PostgreSQL).
  final String? searchPath,

  /// The SSH server the database server is reached through; null for a
  /// direct connection.
  final SshSettings? ssh,

  /// The user made the source read-only: SQLite opens the file read-only,
  /// a server's sessions are read-only. A console may turn a server session's
  /// mode back with SQL; only the user's rights stop that
  /// (`docs/architecture/005-editing.md#read-only-data-sources`).
  final bool readOnly = false,

  /// What it is marked with; null for no colour.
  final SourceColor? color,

  /// Schemas the tree shows besides [defaultSchema], chosen by the user.
  /// Null until a choice is made: then the tree shows only [defaultSchema]
  /// when there is one, every schema otherwise.
  final List<String>? shownSchemas,

  /// When the profile was last opened.
  final DateTime? lastUsed,
}) {
  /// A profile for a database file, named after it; its kind comes from
  /// its extension ([DriverKind.forFile]).
  factory file(String path, {ProfileId? id}) {
    final driver = DriverKind.forFile(path);
    return ConnectionProfile(
      id: id ?? ProfileId('${driver.idPrefix}:$path'),
      name: p.basename(path),
      driver: driver,
      path: path,
    );
  }

  /// The database refuses changes: the user's switch, or a driver that
  /// cannot write.
  bool get isReadOnly => readOnly || !driver.writes;

  /// The keyring entry holding this profile's password.
  String get passwordKey => 'password:$id';

  /// The keyring entry holding the SSH password or the key's passphrase.
  String get sshSecretKey => 'ssh:$id';

  /// The schema sessions start in, always shown in the tree: MariaDB's
  /// default database.
  String? get defaultSchema => driver.databaseIsSchema ? database : null;

  /// The schema a new session looks unqualified names up in; null when there
  /// is none.
  String? get sessionSchema => switch (driver) {
    .sqlite || .access => null,
    .postgres => searchPath ?? 'public',
    .mariadb => database,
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
    .sqlite || .access => path,
    .postgres || .mariadb =>
      '$user@$host:$port${database == null ? '' : '/$database'}'
          '${ssh == null ? '' : ' via ${ssh!.host}'}',
  };

  ConnectionProfile copyWith({
    String? name,
    DateTime? lastUsed,
    String? host,
    int? port,
    String? Function()? database,
    String? user,
    SslMode? sslMode,
    String? Function()? searchPath,
    List<String>? Function()? shownSchemas,
    SshSettings? Function()? ssh,
    bool? readOnly,
    SourceColor? Function()? color,
  }) => ConnectionProfile(
    id: id,
    name: name ?? this.name,
    driver: driver,
    path: path,
    host: host ?? this.host,
    port: port ?? this.port,
    database: database == null ? this.database : database(),
    user: user ?? this.user,
    sslMode: sslMode ?? this.sslMode,
    searchPath: searchPath == null ? this.searchPath : searchPath(),
    shownSchemas: shownSchemas == null ? this.shownSchemas : shownSchemas(),
    ssh: ssh == null ? this.ssh : ssh(),
    readOnly: readOnly ?? this.readOnly,
    color: color == null ? this.color : color(),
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
      other.ssh == ssh &&
      other.readOnly == readOnly &&
      other.color == color &&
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
    ssh,
    readOnly,
    color,
    lastUsed,
  );

  /// Whether a connection opened for [other] would be one for this profile:
  /// the same database, reached the same way, with the same mode.
  bool connectsLike(ConnectionProfile other) =>
      other.driver == driver &&
      other.path == path &&
      other.host == host &&
      other.port == port &&
      other.database == database &&
      other.user == user &&
      other.sslMode == sslMode &&
      other.searchPath == searchPath &&
      other.ssh == ssh &&
      other.readOnly == readOnly;
}

bool _sameList(List<String>? a, List<String>? b) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
