// Writes this release's app database, and what it holds, for
// release_databases_test.dart (docs/development.md#release-databases).
// tool/release.sh runs it with ROSEBASE_RELEASE_DB set to the folder.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/ssh/ssh_settings.dart';
import 'package:rosebase/state/keymap.dart';
import 'package:rosebase/state/pane_sizes.dart';
import 'package:rosebase/state/pinned_tables.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/session.dart';
import 'package:rosebase/state/settings.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  final folder = Platform.environment['ROSEBASE_RELEASE_DB'];

  test('writes the app database of this release', () {
    final version = RegExp(
      r'^version: ([^+\s]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
    final path = '$folder/$version.sqlite';
    for (final suffix in ['', '-wal', '-shm']) {
      File('$path$suffix').deleteIfExistsSync();
    }
    final db = AppDatabase.open(path);
    final container = ProviderContainer(overrides: appOverrides(db));
    final manifest = _write(db, container);
    container.dispose();
    // The last connection closing folds the log into the file.
    db.close();
    File('$folder/$version.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({'version': version, ...manifest})}\n',
    );
  }, skip: folder == null ? 'only for a release (tool/release.sh)' : false);
}

extension on File {
  void deleteIfExistsSync() {
    if (existsSync()) deleteSync();
  }
}

/// Writes the same data as every release's database, as far as the release
/// keeps it, and returns it as the manifest records it.
Map<String, Object?> _write(AppDatabase db, ProviderContainer container) {
  const shopId = ProfileId('sqlite:shop');
  const ordersId = ProfileId('pg:orders');
  const legacyId = ProfileId('mariadb:legacy');
  const clubId = ProfileId('access:club');
  final profiles = [
    const ConnectionProfile(
      id: shopId,
      name: 'Shop',
      driver: .sqlite,
      path: '/data/shop.sqlite',
    ),
    const ConnectionProfile(
      id: ordersId,
      name: 'Orders',
      driver: .postgres,
      host: 'db.example.test',
      port: 5433,
      database: 'orders',
      user: 'app',
      sslMode: .require,
      searchPath: 'sales',
      shownSchemas: ['public', 'sales'],
      readOnly: true,
      color: .orange,
      ssh: SshSettings(
        host: 'bastion.example.test',
        port: 2222,
        user: 'deploy',
        auth: .key,
        keyPath: '~/.ssh/id_ed25519',
      ),
    ),
    const ConnectionProfile(
      id: legacyId,
      name: 'Legacy',
      driver: .mariadb,
      host: 'maria.example.test',
      port: 3307,
      database: 'legacy',
      user: 'root',
    ),
    const ConnectionProfile(
      id: clubId,
      name: 'Club',
      driver: .access,
      path: '/data/club.accdb',
    ),
  ];
  profiles.forEach(db.saveProfile);
  // The user's order: Legacy first.
  db.moveProfile(legacyId.value, 0);

  final history = [
    HistoryEntry(
      profileId: ordersId,
      sql: 'SELECT * FROM sales.orders',
      executedAt: DateTime.utc(2026, 1, 2, 3, 4, 5),
      tabId: 'console-1',
      schema: 'sales',
      duration: const Duration(milliseconds: 42),
      rows: 7,
    ),
    HistoryEntry(
      profileId: ordersId,
      sql: 'DELETE FROM missing',
      executedAt: DateTime.utc(2026, 1, 2, 3, 5),
      tabId: 'console-1',
      schema: 'sales',
      duration: const Duration(milliseconds: 3),
      error: 'relation "missing" does not exist',
    ),
    HistoryEntry(
      profileId: shopId,
      sql: 'SELECT count(*) FROM customers',
      executedAt: DateTime.utc(2026, 1, 3),
      duration: const Duration(milliseconds: 1),
      rows: 1,
    ),
  ];
  history.forEach(db.addHistory);

  const tabs = [
    SessionTab(id: 'console-1', kind: .console, profileId: ordersId, number: 1),
    SessionTab(
      id: 'table-1',
      kind: .table,
      profileId: shopId,
      table: 'customers',
      pinned: true,
    ),
    SessionTab(
      id: 'structure-1',
      kind: .structure,
      profileId: ordersId,
      table: 'orders',
      schema: 'sales',
      target: 'column:total',
    ),
    SessionTab(id: 'form-1', kind: .form, profileId: clubId, table: 'Members'),
    SessionTab(
      id: 'report-1',
      kind: .report,
      profileId: clubId,
      table: 'Results',
    ),
    SessionTab(
      id: 'module-1',
      kind: .module,
      profileId: clubId,
      table: 'Utilities',
      target: 'OpenMember',
    ),
    SessionTab(id: 'settings', kind: .settings),
  ];
  db.saveSessionTabs(tabs);
  db.saveConsoleDraft('console-1', (
    sql: 'SELECT 1;\nSELECT 2;',
    selectionStart: 10,
    selectionEnd: 19,
  ));
  db.saveConsoleSchema('console-1', 'sales');
  db.saveTableFilter('table-1', (where: "city = 'Kyiv'", orderBy: 'id DESC'));
  db.trustHostKey(
    'bastion.example.test',
    2222,
    const HostKey(
      'ssh-ed25519',
      'SHA256:abcdefghijklmnopqrstuvwxyz0123456789ABCDEFG',
    ),
  );

  final shell = container.read(shellSettingsProvider);
  container
      .read(shellSettingsProvider.notifier)
      .update(
        shell.copyWith(
          language: .german,
          themeMode: .dark,
          lightColorTheme: .githubLight,
          darkColorTheme: .classicDark,
          highContrast: false,
          interfaceFont: () => 'Inter',
          uiFontSize: 15,
          uiScale: 1.25,
          tabPlacement: .top,
          checkForUpdates: false,
          windowButtons: {.close},
          keymap: Keymap(rosebaseCommands, {
            DbCommand.newConsole: const [
              KeyCombo(.n, control: true, alt: true),
            ],
          }),
        ),
      );
  final dbSettings = container.read(dbSettingsProvider);
  container
      .read(dbSettingsProvider.notifier)
      .update(
        dbSettings.copyWith(
          gridFont: () => 'Iosevka',
          editorFont: () => 'JetBrains Mono',
          fontSize: 14,
          rowHeight: 32,
          pageSize: () => 500,
          confirmSubmit: true,
          groupTables: false,
          groupTabs: false,
        ),
      );
  container.read(pinnedTablesProvider.notifier)
    ..toggle(ordersId, 'sales', 'orders')
    ..toggle(shopId, null, 'customers');

  const tree = TreeSession(
    expanded: {'pg:orders', 'pg:orders/sales'},
    selected: 'pg:orders/sales/orders',
    topKey: 'pg:orders',
    topOffset: 4,
    pixels: 120,
  );
  tree.save(db);
  db.setSetting('session.active_tab', 'console-1');
  container.read(paneSizeProvider(Pane.explorer).notifier).resize(310);
  // Saved by the platform's side of the window, which tests do not run.
  const window = {
    'window_x': '40',
    'window_y': '30',
    'window_width': '1280',
    'window_height': '800',
    'window_maximized': 'false',
  };
  window.forEach(db.setSetting);

  return {
    // In the order this release shows them.
    'profiles': [for (final p in db.profiles()) _profile(p)],
    'history': [for (final h in history) _history(h)],
    'sessionTabs': [for (final t in tabs) _tab(t)],
    'consoleDrafts': {
      'console-1': {
        'sql': 'SELECT 1;\nSELECT 2;',
        'selectionStart': 10,
        'selectionEnd': 19,
      },
    },
    'consoleSchemas': {'console-1': 'sales'},
    'tableFilters': {
      'table-1': {'where': "city = 'Kyiv'", 'orderBy': 'id DESC'},
    },
    'hostKeys': [
      {
        'host': 'bastion.example.test',
        'port': 2222,
        'type': 'ssh-ed25519',
        'fingerprint': 'SHA256:abcdefghijklmnopqrstuvwxyz0123456789ABCDEFG',
      },
    ],
    'settings': {
      'language': 'german',
      'themeMode': 'dark',
      'lightColorTheme': 'githubLight',
      'darkColorTheme': 'classicDark',
      'highContrast': false,
      'interfaceFont': 'Inter',
      'uiFontSize': 15,
      'uiScale': 1.25,
      'tabPlacement': 'top',
      'checkForUpdates': false,
      'windowButtons': ['close'],
      'keymap': {
        'newConsole': ['control+alt+n'],
      },
      'gridFont': 'Iosevka',
      'editorFont': 'JetBrains Mono',
      'fontSize': 14,
      'rowHeight': 32,
      'pageSize': 500,
      'confirmSubmit': true,
      'groupTables': false,
      'groupTabs': false,
    },
    'pinnedTables': {
      ordersId.value: ['sales.orders'],
      shopId.value: ['customers'],
    },
    'tree': {
      'expanded': [...tree.expanded],
      'selected': tree.selected,
      'topKey': tree.topKey,
      'topOffset': tree.topOffset,
      'pixels': tree.pixels,
    },
    'activeTab': 'console-1',
    'paneSizes': {'explorer': 310},
    'stored': window,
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
