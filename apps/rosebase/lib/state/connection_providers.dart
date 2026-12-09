import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:postgres/postgres.dart' as pg;

import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/mariadb/mariadb_connection.dart';
import '../drivers/postgres/postgres_connection.dart';
import '../drivers/sqlite/sqlite_connection.dart';
import '../storage/secret_store.dart';

/// Opens a connection for a profile. [password] replaces the saved one,
/// e.g. to test a data source before saving it.
typedef ConnectionOpener = Future<DatabaseConnection> Function(
  ConnectionProfile profile, {
  String? password,
});

/// Where passwords live; tests override it with a [MemorySecretStore].
final secretStoreProvider = Provider<SecretStore>(
  (ref) => SecretServiceStore(),
);

/// How connections are opened; tests override it with fakes.
final connectionOpenerProvider = Provider<ConnectionOpener>((ref) {
  final secrets = ref.watch(secretStoreProvider);
  return (profile, {password}) =>
      openConnection(profile, secrets: secrets, password: password);
});

Future<DatabaseConnection> openConnection(
  ConnectionProfile profile, {
  required SecretStore secrets,
  String? password,
}) async {
  switch (profile.driver) {
    case DriverKind.sqlite:
      return SqliteConnection.open(profile.path!);
    case DriverKind.postgres:
      return PostgresConnection.open(
        PgTarget(
          host: profile.host!,
          port: profile.port ?? profile.driver.defaultPort!,
          database: profile.database!,
          user: profile.user!,
          password: password ?? await _savedPassword(secrets, profile),
          sslMode: switch (profile.sslMode) {
            SslMode.disable => pg.SslMode.disable,
            SslMode.require => pg.SslMode.require,
            SslMode.verifyFull => pg.SslMode.verifyFull,
          },
          searchPath: profile.searchPath,
        ),
      );
    case DriverKind.mariadb:
      return MariaDbConnection.open(
        MariaDbTarget(
          host: profile.host!,
          port: profile.port ?? profile.driver.defaultPort!,
          database: profile.database,
          user: profile.user!,
          password: password ?? await _savedPassword(secrets, profile),
          sslMode: profile.sslMode,
        ),
      );
  }
}

/// The saved password, or none if the keyring cannot be reached: the
/// server then says what is missing.
Future<String?> _savedPassword(SecretStore secrets, ConnectionProfile p) async {
  try {
    return await secrets.read(p.passwordKey);
  } on Exception {
    return null;
  }
}
