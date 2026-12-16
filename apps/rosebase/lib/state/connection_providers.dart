import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:rose_log/rose_log.dart';

import '../drivers/access/access_connection.dart';
import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/mariadb/mariadb_connection.dart';
import '../drivers/postgres/postgres_connection.dart';
import '../drivers/sqlite/sqlite_connection.dart';
import '../drivers/ssh/ssh_agent.dart';
import '../drivers/ssh/ssh_tunnel.dart';
import '../storage/secret_store.dart';
import '../storage/system_secret_store.dart';
import 'host_keys.dart';
import 'password_questions.dart';
import 'profiles.dart';

/// Opens a connection for a profile. [password] and [sshSecret] replace
/// the saved ones, e.g. to test a data source before saving it.
typedef ConnectionOpener = Future<DatabaseConnection> Function(
  ConnectionProfile profile, {
  String? password,
  String? sshSecret,
});

/// Where passwords live; tests override it with a [MemorySecretStore].
final secretStoreProvider = Provider<SecretStore>((ref) => systemSecretStore());

/// How connections are opened; tests override it with fakes. An SSH
/// server's key that is not known yet is put to the user
/// ([hostKeyQuestionsProvider]) and, once trusted, the connection is tried
/// again; so is a password a file needs ([passwordQuestionsProvider]),
/// until it opens or the user gives up.
final connectionOpenerProvider = Provider<ConnectionOpener>((ref) {
  final secrets = ref.watch(secretStoreProvider);
  final db = ref.watch(appDatabaseProvider);
  Future<DatabaseConnection> open(
    ConnectionProfile profile,
    String? password,
    String? sshSecret,
  ) => openConnection(
    profile,
    secrets: secrets,
    password: password,
    sshSecret: sshSecret,
    knownHostKey: switch (profile.ssh) {
      final ssh? => db.hostKey(ssh.host, ssh.port),
      null => null,
    },
  );
  Future<DatabaseConnection> withPassword(
    ConnectionProfile profile,
    String? password,
    String? sshSecret,
  ) async {
    var given = password;
    while (true) {
      try {
        return await open(profile, given, sshSecret);
      } on PasswordRequired catch (e) {
        final answer = await ref
            .read(passwordQuestionsProvider.notifier)
            .ask(profile, wrong: e.wrong);
        if (answer == null) rethrow;
        given = answer.password;
        if (answer.remember) {
          try {
            await secrets.write(
              profile.passwordKey,
              answer.password,
              label: 'Rosebase: ${profile.name}',
            );
          } on Exception {
            // Opening does not depend on the keyring: the password is asked
            // for again next time.
          }
        }
      }
    }
  }

  return (profile, {password, sshSecret}) async {
    try {
      return await withPassword(profile, password, sshSecret);
    } on HostKeyException catch (e) {
      if (e.problem != .unknown) rethrow;
      final trusted = await ref.read(hostKeyQuestionsProvider.notifier).ask(e);
      if (!trusted) rethrow;
      return withPassword(profile, password, sshSecret);
    }
  };
});

Future<DatabaseConnection> openConnection(
  ConnectionProfile profile, {
  required SecretStore secrets,
  String? password,
  String? sshSecret,
  HostKey? knownHostKey,
}) async {
  final watch = Stopwatch()..start();
  final driver = LogValue.name(profile.driver);
  try {
    final ssh = switch (profile.ssh) {
      final settings? => SshTarget(
        settings: settings,
        secret: !settings.auth.hasSecret
            ? null
            : sshSecret ?? await _saved(secrets, profile.sshSecretKey),
        knownKey: knownHostKey,
        agentSocket: SshAgent.defaultPath(),
      ),
      null => null,
    };
    final connection = await _open(profile, secrets, password, ssh);
    Log.info('connected', {
      'driver': driver,
      'ssh': LogValue.flag(ssh != null),
      'took': LogValue.duration(watch.elapsed),
    });
    return connection;
  } on Exception catch (e, stack) {
    Log.warning(
      'connection failed',
      error: e,
      stack: stack,
      fields: {
        'driver': driver,
        'ssh': LogValue.flag(profile.ssh != null),
        'took': LogValue.duration(watch.elapsed),
      },
    );
    rethrow;
  }
}

Future<DatabaseConnection> _open(
  ConnectionProfile profile,
  SecretStore secrets,
  String? password,
  SshTarget? ssh,
) async {
  switch (profile.driver) {
    case .sqlite:
      return SqliteConnection.open(profile.path!, readOnly: profile.readOnly);
    case .access:
      return AccessConnection.open(
        profile.path!,
        readOnly: profile.readOnly,
        password: password ?? await _saved(secrets, profile.passwordKey),
      );
    case .postgres:
      return PostgresConnection.open(
        PgTarget(
          host: profile.host!,
          port: profile.port ?? profile.driver.defaultPort!,
          database: profile.database!,
          user: profile.user!,
          password: password ?? await _saved(secrets, profile.passwordKey),
          sslMode: switch (profile.sslMode) {
            .disable => pg.SslMode.disable,
            .require => pg.SslMode.require,
            .verifyFull => pg.SslMode.verifyFull,
          },
          searchPath: profile.searchPath,
          ssh: ssh,
          readOnly: profile.readOnly,
        ),
      );
    case .mariadb:
      return MariaDbConnection.open(
        MariaDbTarget(
          host: profile.host!,
          port: profile.port ?? profile.driver.defaultPort!,
          database: profile.database,
          user: profile.user!,
          password: password ?? await _saved(secrets, profile.passwordKey),
          sslMode: profile.sslMode,
          ssh: ssh,
          readOnly: profile.readOnly,
        ),
      );
  }
}

/// The secret saved under [key], or none if the keyring cannot be reached:
/// the server then says what is missing.
Future<String?> _saved(SecretStore secrets, String key) async {
  try {
    return await secrets.read(key);
  } on Exception {
    return null;
  }
}
