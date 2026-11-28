import 'package:path/path.dart' as p;

enum DriverKind { sqlite, postgres, mariadb }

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
    this.lastUsed,
  });

  /// A profile for a SQLite file, named after it.
  factory ConnectionProfile.sqliteFile(String path, {String? id}) =>
      ConnectionProfile(
        id: id ?? 'sqlite:$path',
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

  /// When the profile was last opened, for ordering recent sources.
  final DateTime? lastUsed;

  /// The keyring entry holding this profile's password.
  String get passwordKey => 'password:$id';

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
    lastUsed,
  );
}
