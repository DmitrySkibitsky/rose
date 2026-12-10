import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/mariadb/mariadb_connection.dart';
import 'package:rosebase/drivers/postgres/postgres_connection.dart';
import 'package:rosebase/drivers/query_all.dart';

import '../support/providers.dart';

/// Connections the server ends, on the servers of `make pg-start` and
/// `make mariadb-start`; skipped without them.
void main() {
  for (final (name, variable, open, idQuery, kill, sleep, running) in [
    (
      'PostgreSQL',
      'ROSEBASE_PG',
      (Uri uri, String user, String password) => PostgresConnection.open(
        PgTarget(
          host: uri.host,
          port: uri.port,
          database: uri.pathSegments.first,
          user: user,
          password: password,
          sslMode: pg.SslMode.disable,
        ),
      ),
      'SELECT pg_backend_pid()',
      (String id) => 'SELECT pg_terminate_backend($id)',
      'SELECT pg_sleep(5)',
      (String id) =>
          "SELECT COUNT(*) FROM pg_stat_activity WHERE pid = $id AND state = 'active'",
    ),
    (
      'MariaDB',
      'ROSEBASE_MARIADB',
      (Uri uri, String user, String password) => MariaDbConnection.open(
        MariaDbTarget(
          host: uri.host,
          port: uri.port,
          database: uri.pathSegments.first,
          user: user,
          password: password,
        ),
      ),
      'SELECT CONNECTION_ID()',
      (String id) => 'KILL CONNECTION $id',
      'SELECT SLEEP(5)',
      (String id) =>
          'SELECT COUNT(*) FROM information_schema.PROCESSLIST '
          "WHERE ID = $id AND COMMAND = 'Query'",
    ),
  ]) {
    final url = Platform.environment[variable];
    group(name, skip: url == null, () {
      late DatabaseConnection victim;
      late DatabaseConnection killer;
      late String id;
      final table = 'lost_${Random().nextInt(1 << 30)}';

      setUp(() async {
        final uri = Uri.parse(url!);
        final [user, password] = uri.userInfo.split(':');
        victim = await open(uri, user, password);
        killer = await open(uri, user, password);
        id = (await queryAll(victim, idQuery)).format(0, 0);
      });

      tearDown(() async {
        await queryAll(killer, 'DROP TABLE IF EXISTS $table');
        await victim.close();
        await killer.close();
      });

      test('a connection ended between queries reports the loss, and '
          'every later query fails with it', () async {
        await queryAll(killer, kill(id));
        final lost = await victim.lost.timeout(const Duration(seconds: 10));
        expect(lost, isA<ConnectionLost>());
        await expectLater(
          queryAll(victim, 'SELECT 1'),
          throwsA(isA<ConnectionLost>()),
        );
      });

      test('a connection ended during a query ends it with the loss', () async {
        // Listened to at once: the loss may come before the kill returns.
        final ended = expectLater(
          queryAll(victim, sleep),
          throwsA(
            isA<ConnectionLost>().having(
              (e) => e.statementStart,
              'statementStart',
              0,
            ),
          ),
        );
        // The statement must be on the server before it is ended.
        await untilChecked(
          () async => (await queryAll(killer, running(id))).format(0, 0) == '1',
        );
        await queryAll(killer, kill(id));
        await ended;
        await victim.lost.timeout(const Duration(seconds: 10));
      });

      test('the server rolls back what a lost session left open', () async {
        await queryAll(killer, 'CREATE TABLE $table (id INT)');
        await queryAll(victim, 'BEGIN');
        await queryAll(victim, 'INSERT INTO $table VALUES (1)');
        await queryAll(killer, kill(id));
        await victim.lost.timeout(const Duration(seconds: 10));
        expect(
          (await queryAll(killer, 'SELECT COUNT(*) FROM $table')).format(0, 0),
          '0',
        );
      });
    });
  }
}
