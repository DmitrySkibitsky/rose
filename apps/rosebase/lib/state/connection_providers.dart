import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:rose_log/rose_log.dart';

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
  final watch = Stopwatch()..start();
  final driver = LogValue.name(profile.driver);
  try {
    final connection = await _open(profile, secrets, password);
    Log.info('connected', {
      'driver': driver,
      'took': LogValue.duration(watch.elapsed),
    });
    return connection;
  } on Exception catch (e, stack) {
    Log.warning(
      'connection failed',
      error: e,
      stack: stack,
      fields: {'driver': driver, 'took': LogValue.duration(watch.elapsed)},
    );
    rethrow;
  }
}

Future<DatabaseConnection> _open(
  ConnectionProfile profile,
  SecretStore secrets,
  String? password,
) async {
  switch (profile.driver) {
    case .sqlite:
      return SqliteConnection.open(profile.path!);
    case .postgres:
      return PostgresConnection.open(
        PgTarget(
          host: profile.host!,
          port: profile.port ?? profile.driver.defaultPort!,
          database: profile.database!,
          user: profile.user!,
          password: password ?? await _savedPassword(secrets, profile),
          sslMode: switch (profile.sslMode) {
            .disable => pg.SslMode.disable,
            .require => pg.SslMode.require,
            .verifyFull => pg.SslMode.verifyFull,
          },
          searchPath: profile.searchPath,
        ),
      );
    case .mariadb:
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
