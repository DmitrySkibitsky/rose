import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/ssh/ssh_settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  test('profiles are saved, updated and kept in the order given', () {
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
    List<String> names() => [for (final p in db.profiles()) p.name];
    expect(names(), ['a.sqlite', 'b.sqlite', 'c.sqlite'], reason: 'new last');

    // Using or editing one does not move it.
    db.saveProfile(a.copyWith(name: 'Archive', lastUsed: DateTime(2026, 2)));
    expect(
      db.profiles().first,
      a.copyWith(name: 'Archive', lastUsed: DateTime(2026, 2)),
    );

    db.moveProfile(c.id, 0);
    expect(names(), ['c.sqlite', 'Archive', 'b.sqlite']);
    db.moveProfile(c.id, 2);
    expect(names(), ['Archive', 'b.sqlite', 'c.sqlite']);
    db.moveProfile(b.id, 99);
    expect(names(), ['Archive', 'c.sqlite', 'b.sqlite']);

    db.deleteProfile(c.id);
    expect(db.profiles().map((p) => p.id), [a.id, b.id]);
  });

  test('profiles saved before an order was kept start most recent '
      'first', () {
    final dir = Directory.systemTemp.createTempSync('rosebase_order');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/app.sqlite';
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE profiles(id TEXT PRIMARY KEY, name TEXT NOT NULL,
          driver TEXT NOT NULL, path TEXT, last_used INTEGER);
        CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO profiles VALUES
          ('sqlite:/a', 'a', 'sqlite', '/a', 1),
          ('sqlite:/b', 'b', 'sqlite', '/b', 3),
          ('sqlite:/c', 'c', 'sqlite', '/c', NULL),
          ('sqlite:/d', 'd', 'sqlite', '/d', 2);
        PRAGMA user_version = 1;
      ''')
      ..close();
    final db = AppDatabase.open(path);
    addTearDown(db.close);
    expect(db.profiles().map((p) => p.name), ['b', 'd', 'a', 'c']);
    db.saveProfile(ConnectionProfile.sqliteFile('/e.sqlite'));
    expect(db.profiles().last.name, 'e.sqlite');
  });

  test('the tab column\'s width saved by earlier releases is dropped', () {
    final dir = Directory.systemTemp.createTempSync('rosebase_tabs');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/app.sqlite';
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE profiles(id TEXT PRIMARY KEY, name TEXT NOT NULL,
          driver TEXT NOT NULL, path TEXT, last_used INTEGER);
        CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO settings VALUES
          ('pane_size.tabColumn', '212.5'), ('pane_size.explorer', '320.0');
        PRAGMA user_version = 1;
      ''')
      ..close();
    final db = AppDatabase.open(path);
    addTearDown(db.close);
    expect(db.setting('pane_size.tabColumn'), isNull);
    expect(db.setting('pane_size.explorer'), '320.0');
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
    final dir = await Directory.systemTemp.createTemp('rosebase_app_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/app.sqlite';
    AppDatabase.open(path)
      ..saveProfile(ConnectionProfile.sqliteFile('/data/a.sqlite'))
      ..close();
    final again = AppDatabase.open(path);
    addTearDown(again.close);
    expect(again.profiles().single.path, '/data/a.sqlite');
  });

  test('a file is written ahead of a log, without a sync per commit', () async {
    final dir = await Directory.systemTemp.createTemp('rosebase_app_');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/app.sqlite';
    final db = AppDatabase.open(path)..setSetting('theme', 'dark');
    addTearDown(db.close);
    final other = sqlite3.open(path);
    addTearDown(other.close);
    expect(other.select('PRAGMA journal_mode').single.columnAt(0), 'wal');
    expect(other.select('SELECT value FROM settings').single['value'], 'dark');
  });

  test(
    'a database from version 1 keeps its profiles after migrating',
    () async {
      final dir = await Directory.systemTemp.createTemp('rosebase_app_');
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
        id: ProfileId('pg:1'),
        name: 'prod',
        driver: .postgres,
        host: 'db.example.com',
        port: 5433,
        database: 'shop',
        user: 'reader',
        sslMode: .verifyFull,
        searchPath: 'sales',
        shownSchemas: ['sales', 'odd "name"'],
      );
      db.saveProfile(pg);
      expect(db.profiles().firstWhere((p) => p.id == 'pg:1'), pg);

      final tunnelled = pg.copyWith(
        ssh: () => const SshSettings(
          host: 'bastion.example.com',
          port: 2222,
          user: 'deploy',
          auth: .key,
          keyPath: '~/.ssh/id_ed25519',
        ),
        readOnly: true,
        color: () => SourceColor.teal,
      );
      db.saveProfile(tunnelled);
      expect(db.profiles().firstWhere((p) => p.id == 'pg:1'), tunnelled);
      db.saveProfile(pg);
      expect(db.profiles().firstWhere((p) => p.id == 'pg:1').ssh, isNull);
    },
  );

  test('an SSH server keeps one trusted host key until it is forgotten', () {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    const first = HostKey('ssh-ed25519', 'SHA256:first');
    const second = HostKey('ecdsa-sha2-nistp256', 'SHA256:second');
    expect(db.hostKey('bastion', 22), isNull);
    db.trustHostKey('bastion', 22, first);
    expect(db.hostKey('bastion', 22), first);
    expect(db.hostKey('bastion', 2222), isNull);
    db.trustHostKey('bastion', 22, second);
    expect(db.hostKey('bastion', 22), second);
    db.forgetHostKey('bastion', 22);
    expect(db.hostKey('bastion', 22), isNull);
  });

  group('history', () {
    HistoryEntry entry(
      String sql, {
      String profile = 'p',
      String? tab,
      String? schema,
      int minute = 0,
    }) => HistoryEntry(
      profileId: ProfileId(profile),
      tabId: tab,
      schema: schema,
      sql: sql,
      executedAt: DateTime(2026, 1, 1, 12, minute),
      rows: 1,
    );

    test('newest first, per profile, searchable ignoring case', () {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      db
        ..addHistory(entry('SELECT * FROM orders', minute: 1))
        ..addHistory(entry('DELETE FROM carts', minute: 2))
        ..addHistory(entry('SELECT 1', profile: 'other', minute: 3));
      expect(db.history(ProfileId('p')).map((e) => e.sql), [
        'DELETE FROM carts',
        'SELECT * FROM orders',
      ]);
      expect(
        db.history(ProfileId('p'), search: 'ORDERS').single.sql,
        'SELECT * FROM orders',
      );
    });

    test('running the same SQL again moves it up instead of repeating it', () {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      db
        ..addHistory(entry('SELECT 1', minute: 1))
        ..addHistory(entry('SELECT 1', minute: 5));
      final only = db.history(ProfileId('p')).single;
      expect(only.executedAt, DateTime(2026, 1, 1, 12, 5));
    });

    test('the same SQL in another schema is another entry', () {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      db
        ..addHistory(entry('SELECT 1', schema: 'shop', minute: 1))
        ..addHistory(entry('SELECT 1', schema: 'crm', minute: 2))
        ..addHistory(entry('SELECT 1', schema: 'crm', minute: 3));
      expect(db.history(ProfileId('p')).map((e) => e.schema), ['crm', 'shop']);
    });

    test('a console lists its own queries, kept for its next session', () {
      final path =
          '${Directory.systemTemp.createTempSync('rosebase_history_').path}/app.db';
      addTearDown(() => File(path).parent.deleteSync(recursive: true));
      AppDatabase.open(path)
        ..addHistory(entry('SELECT 1', tab: 'tab-1', minute: 1))
        ..addHistory(entry('SELECT 2', tab: 'tab-2', minute: 2))
        ..addHistory(entry('SELECT 1', tab: 'tab-2', minute: 3))
        ..close();

      final db = AppDatabase.open(path);
      addTearDown(db.close);
      expect(db.history(ProfileId('p'), tabId: 'tab-1').map((e) => e.sql), [
        'SELECT 1',
      ]);
      expect(db.history(ProfileId('p'), tabId: 'tab-2').map((e) => e.sql), [
        'SELECT 1',
        'SELECT 2',
      ]);
      expect(db.history(ProfileId('p')), hasLength(3));
      expect(db.history(ProfileId('p')).first.tabId, 'tab-2');
    });

    test('a removed data source takes its history with it', () {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      for (final id in ['p', 'other']) {
        db.saveProfile(
          ConnectionProfile(id: ProfileId(id), name: id, driver: .sqlite),
        );
      }
      db
        ..addHistory(entry('SELECT secret', minute: 1))
        ..addHistory(entry('SELECT 1', profile: 'other', minute: 2))
        ..deleteProfile('p');
      expect(db.history(ProfileId('p')), isEmpty);
      expect(db.history(ProfileId('other')), hasLength(1));
    });

    test('old entries beyond the limit are dropped', () {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      for (var i = 0; i < AppDatabase.historyLimit + 5; i++) {
        db.addHistory(
          HistoryEntry(
            profileId: ProfileId('p'),
            sql: 'SELECT $i',
            executedAt: DateTime(2026).add(Duration(seconds: i)),
          ),
        );
      }
      final all = db.history(ProfileId('p'), limit: 5000);
      expect(all, hasLength(AppDatabase.historyLimit));
      expect(all.last.sql, 'SELECT 5');
    });
  });
}
