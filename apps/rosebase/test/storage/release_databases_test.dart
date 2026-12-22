import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rose_shell/rose_shell.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/pinned_tables.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/session.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

/// The app database of every release, written by that release
/// (`release_database_writer_test.dart`), with what it holds.
final _folder = Directory('test/storage/release_databases');

void main() {
  final releases = [
    for (final file in _folder.listSync().whereType<File>())
      if (p.extension(file.path) == '.json') p.withoutExtension(file.path),
  ]..sort();

  test('there is a database of the current release', () {
    final version = RegExp(
      r'^version: ([^+\s]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
    expect(
      releases.map(p.basename),
      contains(version),
      reason: 'tool/release.sh writes it',
    );
  });

  for (final release in releases) {
    test('the database of ${p.basename(release)} opens without loss', () {
      final manifest = jsonDecode(
        File('$release.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final dir = Directory.systemTemp.createTempSync('rosebase_release_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final path = '${dir.path}/rosebase.sqlite';
      File('$release.sqlite').copySync(path);

      _check(AppDatabase.open(path), manifest);
      // Once more, now that it is migrated.
      _check(AppDatabase.open(path), manifest);
    });
  }
}

void _check(AppDatabase db, Map<String, Object?> manifest) {
  final container = ProviderContainer(overrides: appOverrides(db));
  try {
    _checkData(db, container, manifest);
  } finally {
    container.dispose();
    db.close();
  }
}

void _checkData(
  AppDatabase db,
  ProviderContainer container,
  Map<String, Object?> manifest,
) {
  if (manifest['profiles'] case final List<Object?> profiles) {
    _expectAll(
      [for (final p in db.profiles()) _profile(p)],
      profiles,
      'profiles',
    );
  }
  if (manifest['history'] case final List<Object?> history) {
    for (final entry in history.cast<Map<String, Object?>>()) {
      final id = ProfileId(entry['profileId']! as String);
      final found = db
          .history(id)
          .where((h) => h.sql == entry['sql'])
          .map(_history)
          .toList();
      expect(found, hasLength(1), reason: 'history: ${entry['sql']}');
      _expectSome(found.single, entry, 'history: ${entry['sql']}');
    }
  }
  if (manifest['sessionTabs'] case final List<Object?> tabs) {
    _expectAll(
      [for (final t in db.sessionTabs()) _tab(t)],
      tabs,
      'session tabs',
    );
  }
  if (manifest['consoleDrafts'] case final Map<String, Object?> drafts) {
    for (final MapEntry(key: id, value: draft) in drafts.entries) {
      final read = db.consoleDraft(id);
      _expectSome(
        {
          'sql': read?.sql,
          'selectionStart': read?.selectionStart,
          'selectionEnd': read?.selectionEnd,
        },
        draft! as Map<String, Object?>,
        'console text of $id',
      );
    }
  }
  if (manifest['consoleSchemas'] case final Map<String, Object?> schemas) {
    for (final MapEntry(key: id, value: schema) in schemas.entries) {
      expect(db.consoleSchema(id), schema, reason: 'console schema of $id');
    }
  }
  if (manifest['tableFilters'] case final Map<String, Object?> filters) {
    for (final MapEntry(key: id, value: filter) in filters.entries) {
      final read = db.tableFilter(id);
      _expectSome(
        {'where': read?.where, 'orderBy': read?.orderBy},
        filter! as Map<String, Object?>,
        'filter of $id',
      );
    }
  }
  if (manifest['hostKeys'] case final List<Object?> keys) {
    for (final key in keys.cast<Map<String, Object?>>()) {
      final read = db.hostKey(key['host']! as String, key['port']! as int);
      expect(
        (read?.type, read?.fingerprint),
        (key['type'], key['fingerprint']),
        reason: 'host key of ${key['host']}',
      );
    }
  }
  if (manifest['settings'] case final Map<String, Object?> settings) {
    _expectSome(_settings(container), settings, 'settings');
  }
  if (manifest['pinnedTables'] case final Map<String, Object?> pinned) {
    final read = container.read(pinnedTablesProvider);
    for (final MapEntry(key: id, value: tables) in pinned.entries) {
      expect(read[ProfileId(id)], tables, reason: 'pinned tables of $id');
    }
  }
  if (manifest['tree'] case final Map<String, Object?> tree) {
    final read = TreeSession.load(db);
    _expectSome(
      {
        'expanded': [...read.expanded],
        'selected': read.selected,
        'topKey': read.topKey,
        'topOffset': read.topOffset,
        'pixels': read.pixels,
      },
      tree,
      'tree',
    );
  }
  if (manifest['activeTab'] case final String id) {
    expect(db.setting('session.active_tab'), id, reason: 'active tab');
  }
  if (manifest['paneSizes'] case final Map<String, Object?> sizes) {
    for (final MapEntry(key: pane, value: size) in sizes.entries) {
      expect(
        container.read(paneSizeProvider(Pane.values.byName(pane))),
        size,
        reason: 'size of $pane',
      );
    }
  }
  if (manifest['stored'] case final Map<String, Object?> stored) {
    for (final MapEntry(:key, :value) in stored.entries) {
      expect(db.setting(key), value, reason: key);
    }
  }
}

/// Each of [expected], in order, is [_expectSome] of [actual]'s at its
/// place: a release records only what it kept.
void _expectAll(
  List<Map<String, Object?>> actual,
  List<Object?> expected,
  String what,
) {
  expect(actual, hasLength(expected.length), reason: what);
  for (final (i, e) in expected.indexed) {
    _expectSome(actual[i], e! as Map<String, Object?>, '$what[$i]');
  }
}

/// Every value of [expected] is [actual]'s under the same key.
void _expectSome(
  Map<String, Object?> actual,
  Map<String, Object?> expected,
  String what,
) {
  for (final MapEntry(:key, :value) in expected.entries) {
    expect(actual[key], value, reason: '$what: $key');
  }
}

Map<String, Object?> _settings(ProviderContainer container) {
  final shell = container.read(shellSettingsProvider);
  final db = container.read(dbSettingsProvider);
  return {
    'language': shell.language.name,
    'themeMode': shell.themeMode.name,
    'lightColorTheme': shell.lightColorTheme.name,
    'darkColorTheme': shell.darkColorTheme.name,
    'highContrast': shell.highContrast,
    'interfaceFont': shell.interfaceFont,
    'uiFontSize': shell.uiFontSize,
    'uiScale': shell.uiScale,
    'tabPlacement': shell.tabPlacement.name,
    'checkForUpdates': shell.checkForUpdates,
    'windowButtons': [for (final b in shell.windowButtons) b.name],
    'keymap': {
      for (final command in shell.keymap.commands)
        if (shell.keymap.isChanged(command))
          command.name: [
            for (final s in shell.keymap.of(command)) s.storageName,
          ],
    },
    'gridFont': db.gridFont,
    'editorFont': db.editorFont,
    'fontSize': db.fontSize,
    'rowHeight': db.rowHeight,
    'pageSize': db.pageSize,
    'confirmSubmit': db.confirmSubmit,
    'groupTables': db.groupTables,
    'groupTabs': db.groupTabs,
  };
}

Map<String, Object?> _profile(ConnectionProfile p) => {
  'id': p.id.value,
  'name': p.name,
  'driver': p.driver.name,
  'path': p.path,
  'host': p.host,
  'port': p.port,
  'database': p.database,
  'user': p.user,
  'sslMode': p.sslMode.name,
  'searchPath': p.searchPath,
  'shownSchemas': p.shownSchemas,
  'readOnly': p.readOnly,
  'color': p.color?.name,
  'ssh': switch (p.ssh) {
    final ssh? => {
      'host': ssh.host,
      'port': ssh.port,
      'user': ssh.user,
      'auth': ssh.auth.name,
      'keyPath': ssh.keyPath,
    },
    null => null,
  },
};

Map<String, Object?> _history(HistoryEntry h) => {
  'profileId': h.profileId.value,
  'sql': h.sql,
  'executedAt': h.executedAt.toUtc().toIso8601String(),
  'tabId': h.tabId,
  'schema': h.schema,
  'durationMs': h.duration?.inMilliseconds,
  'rows': h.rows,
  'error': h.error,
};

Map<String, Object?> _tab(SessionTab t) => {
  'id': t.id,
  'kind': t.kind.name,
  'profileId': t.profileId?.value,
  'number': t.number,
  'table': t.table,
  'schema': t.schema,
  'target': t.target,
  'pinned': t.pinned,
};
