import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/state/profiles.dart';
import 'package:wingbase/storage/app_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.inMemory();
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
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

  test('the most recently opened file comes first', () async {
    profiles().addSqliteFile('/data/a.sqlite');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    profiles().addSqliteFile('/data/b.sqlite');
    expect(container.read(profilesProvider).map((p) => p.name), [
      'b.sqlite',
      'a.sqlite',
    ]);
  });

  test('rename and remove are saved', () {
    final p = profiles().addSqliteFile('/data/a.sqlite');
    profiles().rename(p.id, '  Shop  ');
    expect(db.profiles().single.name, 'Shop');
    profiles().remove(p.id);
    expect(container.read(profilesProvider), isEmpty);
  });
}
