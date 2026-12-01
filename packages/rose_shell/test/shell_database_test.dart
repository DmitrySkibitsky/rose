import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/shell_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late String path;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('shell_database_test');
    path = '${dir.path}/app.sqlite';
  });
  tearDown(() => dir.deleteSync(recursive: true));

  const appMigrations = [
    'CREATE TABLE notes(id INTEGER PRIMARY KEY);',
    'ALTER TABLE notes ADD COLUMN body TEXT;',
  ];

  List<String> columns(Database db, String table) => [
    for (final row in db.select('PRAGMA table_info($table)'))
      row['name'] as String,
  ];

  test('a new database gets the settings and the app\'s tables', () {
    final db = ShellDatabase(
      ShellDatabase.openFile(path),
      appMigrations: appMigrations,
    );
    db.setSetting('theme', 'dark');
    expect(db.setting('theme'), 'dark');
    db.close();

    final raw = sqlite3.open(path);
    addTearDown(raw.close);
    expect(columns(raw, 'notes'), ['id', 'body']);
  });

  test('each migration runs once, and a new one of the app runs alone', () {
    ShellDatabase(
      ShellDatabase.openFile(path),
      appMigrations: appMigrations.sublist(0, 1),
    ).close();
    final db = ShellDatabase(
      ShellDatabase.openFile(path),
      appMigrations: appMigrations,
    );
    db.close();

    final raw = sqlite3.open(path);
    addTearDown(raw.close);
    expect(columns(raw, 'notes'), ['id', 'body']);
  });

  test('a database that counted the app\'s migrations in user_version keeps '
      'its settings and runs only the newer ones', () {
    final legacy = sqlite3.open(path)
      ..execute('''
        CREATE TABLE notes(id INTEGER PRIMARY KEY);
        CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
        INSERT INTO settings VALUES ('theme', 'dark');
        PRAGMA user_version = 1;
      ''');
    legacy.close();

    final db = ShellDatabase(
      ShellDatabase.openFile(path),
      appMigrations: appMigrations,
    );
    expect(db.setting('theme'), 'dark');
    db.close();

    final raw = sqlite3.open(path);
    addTearDown(raw.close);
    expect(columns(raw, 'notes'), ['id', 'body']);
  });
}
