import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/ssh/ssh_settings.dart';
import 'package:rosebase/state/clock.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/secret_store.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  late AppDatabase db;
  late MemorySecretStore secrets;
  late ProviderContainer container;
  var ticks = 0;

  setUp(() {
    db = AppDatabase.inMemory();
    secrets = MemorySecretStore();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        secretStoreProvider.overrideWithValue(secrets),
        // Every use a second later than the one before.
        clockProvider.overrideWithValue(
          () => DateTime(2026).add(Duration(seconds: ++ticks)),
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    db.close();
  });

  ProfilesNotifier profiles() => container.read(profilesProvider.notifier);

  test('opening a file twice reuses its profile', () {
    final first = profiles().addSqliteFile('/data/shop.sqlite');
    final second = profiles().addSqliteFile('/data/shop.sqlite');
    expect(second.id, first.id);
    expect(container.read(profilesProvider), hasLength(1));
    expect(db.profiles().single.name, 'shop.sqlite');
  });

  test('a new file comes last, and opening one again keeps its place', () {
    profiles().addSqliteFile('/data/a.sqlite');
    profiles().addSqliteFile('/data/b.sqlite');
    profiles().addSqliteFile('/data/a.sqlite');
    expect(container.read(profilesProvider).map((p) => p.name), [
      'a.sqlite',
      'b.sqlite',
    ]);
  });

  test('a data source moves where the user puts it', () {
    final a = profiles().addSqliteFile('/data/a.sqlite');
    profiles().addSqliteFile('/data/b.sqlite');
    profiles().addSqliteFile('/data/c.sqlite');
    profiles().move(a.id, 2);
    expect(container.read(profilesProvider).map((p) => p.name), [
      'b.sqlite',
      'c.sqlite',
      'a.sqlite',
    ]);
    expect(db.profiles().last.id, a.id);
  });

  test('rename and remove are saved', () {
    final p = profiles().addSqliteFile('/data/a.sqlite');
    profiles().rename(p.id, '  Shop  ');
    expect(db.profiles().single.name, 'Shop');
    profiles().remove(p.id);
    expect(container.read(profilesProvider), isEmpty);
  });

  test('a server profile keeps its password in the keyring only', () async {
    const pg = ConnectionProfile(
      id: ProfileId('pg:1'),
      name: 'prod',
      driver: .postgres,
      host: 'localhost',
      port: 5432,
      database: 'shop',
      user: 'me',
    );
    await profiles().save(pg, password: 'secret');
    expect(await secrets.read(pg.passwordKey), 'secret');
    expect(container.read(profilesProvider).single, pg);

    // Saving without a password keeps the stored one.
    await profiles().save(pg.copyWith(name: 'production'));
    expect(await secrets.read(pg.passwordKey), 'secret');

    profiles().remove(pg.id);
    await Future<void>.delayed(Duration.zero);
    expect(await secrets.read(pg.passwordKey), isNull);
  });

  test(
    'an SSH password stays in the keyring while the tunnel uses one',
    () async {
      const pg = ConnectionProfile(
        id: ProfileId('pg:1'),
        name: 'prod',
        driver: .postgres,
        host: 'db.internal',
        port: 5432,
        database: 'shop',
        user: 'me',
        ssh: SshSettings(host: 'bastion', user: 'deploy'),
      );
      await profiles().save(pg, password: 'db', sshSecret: 'ssh');
      expect(await secrets.read(pg.passwordKey), 'db');
      expect(await secrets.read(pg.sshSecretKey), 'ssh');

      await profiles().save(pg.copyWith(name: 'production'));
      expect(await secrets.read(pg.sshSecretKey), 'ssh');

      // The agent signs: nothing of the tunnel's is kept.
      await profiles().save(
        pg.copyWith(
          ssh: () =>
              const SshSettings(host: 'bastion', user: 'deploy', auth: .agent),
        ),
      );
      expect(await secrets.read(pg.sshSecretKey), isNull);
      expect(await secrets.read(pg.passwordKey), 'db');

      await profiles().save(pg, sshSecret: 'again');
      profiles().remove(pg.id);
      await Future<void>.delayed(Duration.zero);
      expect(await secrets.read(pg.sshSecretKey), isNull);
      expect(await secrets.read(pg.passwordKey), isNull);
    },
  );
}
