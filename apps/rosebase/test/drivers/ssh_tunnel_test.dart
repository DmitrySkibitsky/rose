import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/ssh/ssh_tunnel.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/host_keys.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

/// Tunnels through the server of `make ssh-start`, to a local echo server
/// and to the servers of `make pg-start` and `make mariadb-start`; skipped
/// without them.
void main() {
  final url = Platform.environment['ROSEBASE_SSH'];
  final server = url == null ? null : Uri.parse(url);
  String file(String name) => p.join(server!.path, name);

  /// The key `ssh-keygen -l` shows for the server.
  HostKey serverKey() {
    final [type, blob, ...] = File(file('host_ed25519.pub'))
        .readAsStringSync()
        .split(' ');
    final digest = sha256.convert(base64.decode(blob)).bytes;
    return HostKey(type, 'SHA256:${base64.encode(digest).replaceAll('=', '')}');
  }

  SshSettings settings({SshAuth auth = .key, String key = 'client_ed25519'}) =>
      SshSettings(
        host: server!.host,
        port: server.port,
        user: server.userInfo,
        auth: auth,
        keyPath: auth == .key ? file(key) : null,
      );

  group('SSH tunnel', skip: url == null, () {
    late ServerSocket echo;

    setUp(() async {
      echo = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      echo.listen((socket) => socket.cast<List<int>>().pipe(socket));
    });

    tearDown(() => echo.close());

    Future<SshTunnel> open({
      SshSettings? ssh,
      String? secret,
      HostKey? known,
      String? agentSocket,
    }) => SshTunnel.open(
      SshTarget(
        settings: ssh ?? settings(),
        secret: secret,
        knownKey: known ?? serverKey(),
        agentSocket: agentSocket,
      ),
      host: '127.0.0.1',
      port: echo.port,
    );

    Future<String> roundTrip(SshTunnel tunnel, String text) async {
      final socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        tunnel.port,
      );
      socket.write(text);
      final reply = await utf8.decoder.bind(socket).first;
      socket.destroy();
      return reply;
    }

    test('an unknown host key is refused, with its fingerprint', () async {
      final refused = await SshTunnel.open(
        SshTarget(settings: settings()),
        host: '127.0.0.1',
        port: echo.port,
      ).then<Object?>((_) => null, onError: (Object e) => e);
      expect(
        refused,
        isA<HostKeyException>()
            .having((e) => e.problem, 'problem', HostKeyProblem.unknown)
            .having((e) => e.offered, 'offered', serverKey()),
      );
    });

    test('a changed host key is refused', () async {
      const known = HostKey('ssh-ed25519', 'SHA256:someoneElse');
      await expectLater(
        open(known: known),
        throwsA(
          isA<HostKeyException>()
              .having((e) => e.problem, 'problem', HostKeyProblem.changed)
              .having((e) => e.known, 'known', known)
              .having((e) => e.offered, 'offered', serverKey()),
        ),
      );
    });

    test('forwards each connection to the server it names', () async {
      final tunnel = await open();
      addTearDown(tunnel.close);
      expect(
        await Future.wait([
          roundTrip(tunnel, 'first'),
          roundTrip(tunnel, 'second'),
        ]),
        ['first', 'second'],
      );
    });

    test('a key with a passphrase opens with it, and says what is wrong '
        'without it', () async {
      final rsa = settings(key: 'client_rsa');
      await expectLater(
        open(ssh: rsa),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('needs its passphrase'),
          ),
        ),
      );
      await expectLater(
        open(ssh: rsa, secret: 'wrong'),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('passphrase is wrong'),
          ),
        ),
      );
      final tunnel = await open(ssh: rsa, secret: 'rosebase');
      addTearDown(tunnel.close);
      expect(await roundTrip(tunnel, 'rsa'), 'rsa');
    });

    test('a key the server does not accept is refused', () async {
      await expectLater(
        open(ssh: settings(key: 'host_ed25519')),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('refused to sign in'),
          ),
        ),
      );
    });

    test('signs in with the keys of an SSH agent', () async {
      final dir = await Directory.systemTemp.createTemp('rosebase_agent');
      addTearDown(() => dir.delete(recursive: true));
      final socket = p.join(dir.path, 'agent.sock');
      final agent = await Process.start('ssh-agent', ['-D', '-a', socket]);
      addTearDown(agent.kill);
      await untilChecked(() async => File(socket).existsSync());
      final added = await Process.run(
        'ssh-add',
        [file('client_ed25519')],
        environment: {'SSH_AUTH_SOCK': socket},
      );
      expect(added.exitCode, 0, reason: '${added.stderr}');

      final tunnel = await open(
        ssh: settings(auth: .agent),
        agentSocket: socket,
      );
      addTearDown(tunnel.close);
      expect(await roundTrip(tunnel, 'agent'), 'agent');
    });

    test('without an agent says so', () async {
      await expectLater(
        open(ssh: settings(auth: .agent)),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('no SSH agent'),
          ),
        ),
      );
    });
  });

  for (final (driver, variable) in [
    (DriverKind.postgres, 'ROSEBASE_PG'),
    (DriverKind.mariadb, 'ROSEBASE_MARIADB'),
  ]) {
    final databaseUrl = Platform.environment[variable];
    group(
      '${driver.label} through SSH',
      skip: url == null || databaseUrl == null,
      () {
        late AppDatabase db;
        late ProviderContainer container;
        late ConnectionProfile profile;

        setUp(() async {
          final uri = Uri.parse(databaseUrl!);
          final [user, password] = uri.userInfo.split(':');
          profile = ConnectionProfile(
            id: ProfileId('${driver.idPrefix}:ssh'),
            name: 'ssh',
            driver: driver,
            host: uri.host,
            port: uri.port,
            database: uri.pathSegments.first,
            user: user,
            ssh: settings(),
          );
          db = AppDatabase.inMemory();
          final secrets = MemorySecretStore();
          await secrets.write(profile.passwordKey, password, label: 'test');
          container = ProviderContainer(
            overrides: [
              ...appOverrides(db),
              secretStoreProvider.overrideWithValue(secrets),
            ],
          );
        });

        tearDown(() {
          container.dispose();
          db.close();
        });

        Future<void> selectOne(DatabaseConnection connection) async {
          final rows = await queryAll(connection, 'SELECT 1');
          expect(rows.format(0, 0), '1');
          await connection.close();
        }

        test('asks to trust the server key once, then connects', () async {
          final questions = <HostKeyQuestion>[];
          container.listen(
            hostKeyQuestionsProvider,
            (_, next) => questions
              ..clear()
              ..addAll(next),
          );
          final opening = container.read(connectionOpenerProvider)(profile);
          await until(container, [
            hostKeyQuestionsProvider,
          ], () => questions.isNotEmpty);
          expect(questions.single.key.offered, serverKey());
          container
              .read(hostKeyQuestionsProvider.notifier)
              .answer(questions.single, trust: true);
          await selectOne(await opening);
          expect(db.hostKey(server!.host, server.port), serverKey());

          await selectOne(
            await container.read(connectionOpenerProvider)(profile),
          );
          expect(container.read(hostKeyQuestionsProvider), isEmpty);
        });

        test('a key not trusted is not connected to', () async {
          container.listen(hostKeyQuestionsProvider, (_, next) {
            if (next.isNotEmpty) {
              container
                  .read(hostKeyQuestionsProvider.notifier)
                  .answer(next.first, trust: false);
            }
          });
          await expectLater(
            container.read(connectionOpenerProvider)(profile),
            throwsA(isA<HostKeyException>()),
          );
          expect(db.hostKey(server!.host, server.port), isNull);
        });
      },
    );
  }
}
