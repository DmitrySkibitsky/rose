import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('the policy uses only the Markdown the app shows', () {
    final blocks = parseMarkdown(File('PRIVACY.md').readAsStringSync());
    expect(blocks.whereType<MarkdownHeading>(), isNotEmpty);
  });

  test('the policy knows every table the app stores', () {
    final dir = Directory.systemTemp.createTempSync('rosebase_policy_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/app.sqlite';
    AppDatabase.open(path).close();
    final db = sqlite3.open(path);
    addTearDown(db.close);
    final tables = {
      for (final row in db.select(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      ))
        row['name'] as String,
    };
    expect(
      tables,
      {
        'settings',
        'schema_version',
        'profiles',
        'history',
        'session_tabs',
        'ssh_host_keys',
      },
      reason:
          'PRIVACY.md says what the app keeps: describe a new table there, '
          'then add it here',
    );
  });
}
