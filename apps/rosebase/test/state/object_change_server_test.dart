import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/structure_dialect.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/object_change.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

/// Drops on the servers of `make pg-start` and `make mariadb-start`, in
/// schemas of the test's own; skipped without them.
void main() {
  for (final (driver, variable) in [
    (DriverKind.postgres, 'ROSEBASE_PG'),
    (DriverKind.mariadb, 'ROSEBASE_MARIADB'),
  ]) {
    final url = Platform.environment[variable];
    group(driver.label, skip: url == null, () {
      late AppDatabase db;
      late ProviderContainer container;
      late ConnectionProfile profile;
      late DatabaseConnection connection;
      final suffix = Random().nextInt(1 << 30);
      final [first, second] = ['drop_a_$suffix', 'drop_b_$suffix'];
      final keyword = driver.structure.schemaKeyword;

      setUp(() async {
        final uri = Uri.parse(url!);
        final [user, password] = uri.userInfo.split(':');
        profile = ConnectionProfile(
          id: ProfileId('${driver.idPrefix}:test'),
          name: 'test',
          driver: driver,
          host: uri.host,
          port: uri.port,
          database: uri.pathSegments.first,
          user: user,
        );
        db = AppDatabase.inMemory()..saveProfile(profile);
        final secrets = MemorySecretStore();
        await secrets.write(profile.passwordKey, password, label: 'test');
        container = ProviderContainer(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
          ],
        );
        container.listen(objectChangeProvider, (_, _) {});
        connection = await container.read(connectionOpenerProvider)(profile);
        for (final sql in [
          'CREATE $keyword $first',
          'CREATE $keyword $second',
          'CREATE TABLE $first.parent (id INT PRIMARY KEY)',
          'CREATE TABLE $first.child (id INT PRIMARY KEY, parent INT, '
              'FOREIGN KEY (parent) REFERENCES $first.parent (id))',
          'CREATE VIEW $first.seen AS SELECT id FROM $first.child',
        ]) {
          await queryAll(connection, sql);
        }
      });

      tearDown(() async {
        final cascade = driver.structure.has(.cascade) ? ' CASCADE' : '';
        for (final schema in [first, second]) {
          await queryAll(connection, 'DROP $keyword IF EXISTS $schema$cascade');
        }
        await connection.close();
        container.dispose();
        db.close();
      });

      Future<List<ChangeTarget>> drop(
        List<ChangeTarget> targets, {
        bool cascade = false,
      }) => container
          .read(objectChangeProvider.notifier)
          .run(profile, targets, .drop, cascade: cascade);

      ObjectTarget object(String name, [SchemaObjectKind kind = .table]) =>
          ObjectTarget(SchemaObject(name, kind, schema: first));

      test('tables go in any order, a view they are read by too', () async {
        final made = await drop([
          object('parent'),
          object('child'),
          object('seen', .view),
        ]);
        expect(container.read(objectChangeProvider).error, isNull);
        expect(made, hasLength(3));
        expect(await connection.listObjects(schema: first), isEmpty);
      });

      test('several schemas are dropped with what they hold', () async {
        final targets = [SchemaTarget(first), SchemaTarget(second)];
        if (driver.structure.has(.cascade)) {
          expect(await drop(targets), isEmpty, reason: 'one is not empty');
          expect(container.read(objectChangeProvider).error, isNotNull);
          expect(await connection.listSchemas(), containsAll([first, second]));
        }
        expect(
          await drop(targets, cascade: driver.structure.has(.cascade)),
          targets,
        );
        final left = await connection.listSchemas();
        expect(left, isNot(contains(first)));
        expect(left, isNot(contains(second)));
      });
    });
  }
}
