import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:postgres/postgres.dart' as pg;
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/mariadb/mariadb_connection.dart';
import 'package:rosebase/drivers/postgres/postgres_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/sqlite/sqlite_connection.dart';
import 'package:sqlite3/sqlite3.dart';

/// A read-only data source's sessions refuse changes, enforced by the
/// database; the server tests run on the servers of `make pg-start` and
/// `make mariadb-start`.
void main() {
  Matcher refused() => throwsA(isA<SqlException>());

  test('SQLite opens the file read-only', () async {
    final dir = Directory.systemTemp.createTempSync('rosebase_ro');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/ro.sqlite';
    sqlite3.open(path)
      ..execute('CREATE TABLE t(id INTEGER)')
      ..close();

    final connection = await SqliteConnection.open(path, readOnly: true);
    addTearDown(connection.close);
    expect(
      (await queryAll(connection, 'SELECT COUNT(*) FROM t')).format(0, 0),
      '0',
    );
    await expectLater(
      queryAll(connection, 'INSERT INTO t VALUES (1)'),
      refused(),
    );
    await expectLater(
      queryAll(connection, 'CREATE TABLE u(id INTEGER)'),
      refused(),
    );
    await expectLater(queryAll(connection, 'DROP TABLE t'), refused());
  });

  for (final (name, variable, open) in [
    (
      'PostgreSQL',
      'ROSEBASE_PG',
      (Uri uri, String user, String password, {required bool readOnly}) =>
          PostgresConnection.open(
            PgTarget(
              host: uri.host,
              port: uri.port,
              database: uri.pathSegments.first,
              user: user,
              password: password,
              sslMode: pg.SslMode.disable,
              readOnly: readOnly,
            ),
          ),
    ),
    (
      'MariaDB',
      'ROSEBASE_MARIADB',
      (Uri uri, String user, String password, {required bool readOnly}) =>
          MariaDbConnection.open(
            MariaDbTarget(
              host: uri.host,
              port: uri.port,
              database: uri.pathSegments.first,
              user: user,
              password: password,
              readOnly: readOnly,
            ),
          ),
    ),
  ]) {
    final url = Platform.environment[variable];
    group(name, skip: url == null, () {
      late DatabaseConnection writer;
      late DatabaseConnection reader;
      final table = 'ro_${Random().nextInt(1 << 30)}';

      setUp(() async {
        final uri = Uri.parse(url!);
        final [user, password] = uri.userInfo.split(':');
        writer = await open(uri, user, password, readOnly: false);
        reader = await open(uri, user, password, readOnly: true);
        await queryAll(writer, 'CREATE TABLE $table (id INT)');
      });

      tearDown(() async {
        await queryAll(writer, 'DROP TABLE IF EXISTS $table');
        await writer.close();
        await reader.close();
      });

      test(
        'a read-only session reads, and refuses rows and definitions',
        () async {
          expect(
            (await queryAll(
              reader,
              'SELECT COUNT(*) FROM $table',
            )).format(0, 0),
            '0',
          );
          for (final sql in [
            'INSERT INTO $table VALUES (1)',
            'UPDATE $table SET id = 2',
            'DELETE FROM $table',
            'TRUNCATE TABLE $table',
            'ALTER TABLE $table ADD COLUMN x INT',
            'CREATE TABLE ${table}_new (id INT)',
            'DROP TABLE $table',
          ]) {
            await expectLater(queryAll(reader, sql), refused(), reason: sql);
          }
          expect(
            (await queryAll(
              writer,
              'SELECT COUNT(*) FROM $table',
            )).format(0, 0),
            '0',
          );
        },
      );
    });
  }
}
