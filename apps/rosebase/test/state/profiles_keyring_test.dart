import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

class _MockSecretStore() extends Mock implements SecretStore {}

class _KeyringUnavailable() implements Exception {}

void main() {
  late AppDatabase db;
  late _MockSecretStore secrets;
  late ProviderContainer container;
  const server = ConnectionProfile(
    id: ProfileId('pg:shop'),
    name: 'shop',
    driver: .postgres,
    host: 'localhost',
    port: 5432,
    database: 'shop',
    user: 'ann',
  );

  setUp(() {
    db = AppDatabase.inMemory();
    secrets = _MockSecretStore();
    when(() => secrets.delete(any())).thenAnswer((_) async {});
    when(() => secrets.write(any(), any(), label: any(named: 'label')))
        .thenAnswer((_) async {});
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

  ProfilesNotifier profiles() => container.read(profilesProvider.notifier);

  test('a password is saved in the keyring under the profile name', () async {
    await profiles().save(server, password: 'secret');
    verify(
      () =>
          secrets.write(server.passwordKey, 'secret', label: 'Rosebase: shop'),
    ).called(1);
    verifyNever(() => secrets.delete(any()));
  });

  test('an empty password removes the saved one', () async {
    await profiles().save(server, password: '');
    verify(() => secrets.delete(server.passwordKey)).called(1);
    verifyNever(() => secrets.write(any(), any(), label: any(named: 'label')));
  });

  test('saving without a password leaves the keyring alone', () async {
    await profiles().save(server);
    verifyZeroInteractions(secrets);
  });

  test('removing a server profile deletes its password, even when the '
      'keyring cannot be reached', () async {
    when(() => secrets.delete(any()))
        .thenAnswer((_) => Future.error(_KeyringUnavailable()));
    await profiles().save(server);
    profiles().remove(server.id);
    await pumpEventQueue();
    verify(() => secrets.delete(server.passwordKey)).called(1);
    expect(container.read(profilesProvider), isEmpty);
  });

  test('removing a file leaves the keyring alone', () async {
    final file = profiles().addSqliteFile('/data/shop.sqlite');
    profiles().remove(file.id);
    await pumpEventQueue();
    verifyZeroInteractions(secrets);
  });
}
