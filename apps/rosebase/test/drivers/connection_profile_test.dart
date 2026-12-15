import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';

void main() {
  const mariadb = ConnectionProfile(
    id: ProfileId('m'),
    name: 'm',
    driver: .mariadb,
    database: 'shop',
  );
  const pg = ConnectionProfile(
    id: ProfileId('p'),
    name: 'p',
    driver: .postgres,
    database: 'shop',
  );
  const listed = ['analytics', 'shop', 'staging'];

  group('shown schemas', () {
    test('a default database is shown alone until more are picked', () {
      expect(mariadb.visibleSchemas(listed), ['shop']);
      expect(
        mariadb
            .copyWith(shownSchemas: () => ['staging'])
            .visibleSchemas(listed),
        ['shop', 'staging'],
      );
      expect(
        mariadb
            .copyWith(shownSchemas: () => ['staging', 'analytics'])
            .visibleSchemas(listed),
        ['shop', 'analytics', 'staging'],
        reason: 'the default first, the others in the server\'s order',
      );
    });

    test('without a default every schema is shown until some are picked', () {
      expect(pg.visibleSchemas(listed), listed);
      expect(
        pg.copyWith(shownSchemas: () => <String>[]).visibleSchemas(listed),
        isEmpty,
      );
    });

    test('a default database the server does not list is still a choice', () {
      final system = mariadb.copyWith(database: () => 'mysql');
      final choices = system.schemaChoices(listed);
      expect(choices, ['analytics', 'mysql', 'shop', 'staging']);
      expect(system.visibleSchemas(choices), ['mysql']);
      expect(pg.schemaChoices(listed), listed);
    });

    test('profiles with different picks differ', () {
      expect(
        mariadb.copyWith(shownSchemas: () => ['a']),
        isNot(mariadb.copyWith(shownSchemas: () => ['b'])),
      );
      expect(
        mariadb.copyWith(shownSchemas: () => ['a']),
        mariadb.copyWith(shownSchemas: () => ['a']),
      );
    });
  });

  test('every server kind can be tested, and ids never collide', () {
    for (final driver in DriverKind.values.where((d) => d.isServer)) {
      expect(driver.versionQuery, isNotNull, reason: driver.label);
    }
    expect(
      DriverKind.values.map((d) => d.idPrefix).toSet(),
      hasLength(DriverKind.values.length),
    );
  });

  test('a file opens with the driver of its extension, SQLite otherwise', () {
    expect(
      ConnectionProfile.file('/data/shop.sqlite').driver,
      DriverKind.sqlite,
    );
    expect(
      ConnectionProfile.file('/data/Shop.ACCDB').driver,
      DriverKind.access,
    );
    expect(ConnectionProfile.file('/data/old.mdb').driver, DriverKind.access);
    expect(ConnectionProfile.file('/data/notes').driver, DriverKind.sqlite);
    expect(
      ConnectionProfile.file('/data/old.mdb').id,
      ProfileId('access:/data/old.mdb'),
    );
  });

  test('a driver that cannot write makes its sources read-only', () {
    final access = ConnectionProfile.file('/data/old.mdb');
    expect(access.readOnly, isFalse);
    expect(access.isReadOnly, isTrue);
    expect(ConnectionProfile.file('/data/shop.sqlite').isReadOnly, isFalse);
  });
}
