import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/query_tab.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

/// Where a console's queries really run, on the servers of `make pg-start`
/// and `make mariadb-start`; skipped without them.
void main() {
  for (final (driver, variable, current) in [
    (DriverKind.mariadb, 'ROSEBASE_MARIADB', 'SELECT DATABASE()'),
    (DriverKind.postgres, 'ROSEBASE_PG', 'SELECT current_schema()'),
  ]) {
    final url = Platform.environment[variable];
    group(driver.label, skip: url == null, () {
      late AppDatabase db;
      late ProviderContainer container;
      late ConnectionProfile profile;
      final suffix = Random().nextInt(1 << 30);
      final [first, second] = ['wb_a_$suffix', 'wb_b_$suffix'];

      QueryTabNotifier tab() => container.read(queryTabProvider('t').notifier);
      QueryTabState read() => container.read(queryTabProvider('t'));

      Future<void> run(String sql) async {
        await tab().run(sql);
        await until(container, [
          queryTabProvider('t'),
        ], () => !read().isRunning);
      }

      Future<String> where() async {
        await run(current);
        expect(read().error, isNull);
        return read().table!.format(0, 0);
      }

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
        db = AppDatabase.inMemory();
        final secrets = MemorySecretStore();
        await secrets.write(profile.passwordKey, password, label: 'test');
        container = ProviderContainer(
          overrides: [
            ...appOverrides(db),
            secretStoreProvider.overrideWithValue(secrets),
          ],
        );
        container.listen(queryTabProvider('t'), (_, _) {});
        await tab().open(profile);
        await run('CREATE SCHEMA $first; CREATE SCHEMA $second;');
        expect(read().error, isNull);
      });

      tearDown(() async {
        await run('DROP SCHEMA $first; DROP SCHEMA $second;');
        container.dispose();
        db.close();
      });

      test(
        'queries run in the chosen schema, and a query changes it',
        () async {
          expect(await where(), profile.sessionSchema);
          tab().setSchema(first);
          expect(await where(), first);
          final use = read().profile!.driver.structure.sql.useSchema(second);
          await run('$use;');
          expect(read().schema, second);
          expect(await where(), second);

          tab().setSchema('wb_missing_$suffix');
          await run('$use;');
          expect(read().error, isNull);
          expect(await where(), second);
        },
      );

      test('a rollback does not take the chosen schema back', () async {
        await run('BEGIN');
        tab().setSchema(first);
        expect(await where(), first);
        await run('ROLLBACK');
        expect(await where(), first);
      });
    });
  }
}
