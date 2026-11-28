import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:wingbase/drivers/connection_profile.dart';
import 'package:wingbase/storage/app_database.dart';

void main() {
  test('profiles are saved, updated and ordered by last use', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final a = ConnectionProfile.sqliteFile('/data/a.sqlite');
    final b = ConnectionProfile.sqliteFile('/data/b.sqlite')
        .copyWith(lastUsed: DateTime(2026, 1, 2));
    final c = ConnectionProfile.sqliteFile('/data/c.sqlite')
        .copyWith(lastUsed: DateTime(2026, 1, 3));
    db
      ..saveProfile(a)
      ..saveProfile(b)
      ..saveProfile(c);
    expect(db.profiles().map((p) => p.name), [
      'c.sqlite',
      'b.sqlite',
      'a.sqlite',
    ]);

    db.saveProfile(a.copyWith(name: 'Archive', lastUsed: DateTime(2026, 2)));
    expect(
      db.profiles().first,
      a.copyWith(name: 'Archive', lastUsed: DateTime(2026, 2)),
    );
    expect(db.profiles(), hasLength(3));

    db.deleteProfile(b.id);
    expect(db.profiles().map((p) => p.id), [a.id, c.id]);
  });

  test('settings are strings by key', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    expect(db.setting('theme'), isNull);
    db
      ..setSetting('theme', 'dark')
      ..setSetting('theme', 'light');
    expect(db.setting('theme'), 'light');
  });

  test('reopening a file keeps its data and does not migrate twice', () async {
    final dir = await Directory.systemTemp.createTemp('wingbase_app_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/app.sqlite';
    AppDatabase.open(path)
      ..saveProfile(ConnectionProfile.sqliteFile('/data/a.sqlite'))
      ..close();
    final again = AppDatabase.open(path);
    addTearDown(again.close);
    expect(again.profiles().single.path, '/data/a.sqlite');
  });

  test(
    'a database from version 1 keeps its profiles after migrating',
    () async {
      final dir = await Directory.systemTemp.createTemp('wingbase_app_');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/app.sqlite';
      sqlite3.open(path)
        ..execute('''
        CREATE TABLE profiles(id TEXT PRIMARY KEY, name TEXT NOT NULL,
          driver TEXT NOT NULL, path TEXT, last_used INTEGER);
        CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO profiles VALUES ('sqlite:/a', 'a', 'sqlite', '/a', NULL);
        PRAGMA user_version = 1;
      ''')
        ..close();

      final db = AppDatabase.open(path);
      addTearDown(db.close);
      expect(db.profiles().single.path, '/a');

      const pg = ConnectionProfile(
        id: 'pg:1',
        name: 'prod',
        driver: DriverKind.postgres,
        host: 'db.example.com',
        port: 5433,
        database: 'shop',
        user: 'reader',
        sslMode: SslMode.verifyFull,
        searchPath: 'sales',
      );
      db.saveProfile(pg);
      expect(db.profiles().firstWhere((p) => p.id == 'pg:1'), pg);
    },
  );
}
