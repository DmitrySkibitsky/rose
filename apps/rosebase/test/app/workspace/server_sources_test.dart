import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/file_dialogs.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/ssh/ssh_tunnel.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';
import 'package:rosebase/features/explorer/host_key_dialog.dart';
import 'package:rosebase/features/explorer/source_color.dart';
import 'package:rosebase/features/editor/sql_editor.dart';
import 'package:rosebase/app/workspace_tabs.dart';
import 'package:rosebase/state/host_keys.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('server sources', () {
    Finder field(String label) => find.widgetWithText(TextField, label);

    testDesktop('the add menu lists the servers first, then the files', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      final labels = [
        for (final row in tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)))
          row.label,
      ];
      expect(labels, [
        'PostgreSQL…',
        'MariaDB…',
        'SQLite file…',
        'Microsoft Access file…',
      ]);
    });

    testDesktop('a new source is tested, saved and shown in the tree', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PostgreSQL…'));
      await tester.pumpAndSettle();

      await tester.enterText(field('Host'), 'db.local');
      await tester.enterText(field('Database'), 'shop');
      await tester.enterText(field('User'), 'reader');
      await tester.enterText(field('Password'), 'secret');
      await tester.tap(find.text('Test connection'));
      await tester.pump();
      expect(fake.lastSql, 'SHOW server_version');
      final version = ResultChunkBuilder(['server_version']);
      version.columns[0].addText('17.12');
      fake
        ..emit(const QueryColumns(['server_version']))
        ..emit(QueryRows(version.build()));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.text('Connected · PostgreSQL 17.12'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = db.profiles().single;
      expect(
        (saved.driver, saved.host, saved.port, saved.database, saved.user),
        (DriverKind.postgres, 'db.local', 5432, 'shop', 'reader'),
      );
      expect(await secrets.read(saved.passwordKey), 'secret');
      expect(find.text('reader@db.local/shop'), findsOneWidget);
      expect(find.text('reader@db.local:5432/shop'), findsOneWidget);
    });

    testDesktop('missing fields are named instead of saving', (tester) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PostgreSQL…'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Database'), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Fill in: Database, User'), findsOneWidget);
      expect(db.profiles(), isEmpty);
    });

    testDesktop('a MariaDB source needs no database', (tester) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MariaDB…'));
      await tester.pumpAndSettle();
      expect(find.text('New MariaDB source'), findsOneWidget);
      expect(field('Default schema'), findsNothing);

      await tester.enterText(field('Host'), 'db.local');
      await tester.enterText(field('User'), 'reader');
      await tester.tap(find.text('Test connection'));
      await tester.pump();
      expect(fake.lastSql, 'SELECT VERSION()');
      final version = ResultChunkBuilder(['VERSION()']);
      version.columns[0].addText('11.4.13-MariaDB');
      fake
        ..emit(const QueryColumns(['VERSION()']))
        ..emit(QueryRows(version.build()));
      fake.finish(rows: 1);
      await tester.pumpAndSettle();
      expect(find.text('Connected · MariaDB 11.4.13-MariaDB'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final saved = db.profiles().single;
      expect(
        (saved.driver, saved.port, saved.database, saved.searchPath),
        (DriverKind.mariadb, 3306, null, null),
      );
      expect(find.text('reader@db.local:3306'), findsOneWidget);
    });

    Future<void> openNew(WidgetTester tester, String driver) async {
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('$driver…'));
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String label, String text) async {
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), text);
      await tester.pump();
    }

    Future<void> choose(WidgetTester tester, String label, String item) async {
      final box = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is SelectField),
      );
      await tester.ensureVisible(box);
      await tester.tap(box);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceRow, item));
      await tester.pumpAndSettle();
    }

    Future<void> tunnel(WidgetTester tester) async {
      await tester.tap(find.text('Connect through an SSH tunnel'));
      await tester.pumpAndSettle();
    }

    testDesktop('a tunnel is saved with its secret in the keyring', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await openNew(tester, 'PostgreSQL');
      await enter(tester, 'Host', 'db.internal');
      await enter(tester, 'User', 'reader');
      await tunnel(tester);
      await enter(tester, 'SSH host', 'bastion');
      await enter(tester, 'SSH user', 'deploy');
      await enter(tester, 'SSH password', 'ssh-secret');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = db.profiles().single;
      expect(saved.ssh, const SshSettings(host: 'bastion', user: 'deploy'));
      expect(await secrets.read(saved.sshSecretKey), 'ssh-secret');
      expect(
        find.text('reader@db.internal:5432/postgres via bastion'),
        findsOneWidget,
      );
    });

    testDesktop('a key file is chosen, and the agent needs no secret', (
      tester,
    ) async {
      await pumpApp(
        tester,
        database: null,
        overrides: [
          keyFileChooserProvider.overrideWithValue(
            () async => '/home/me/.ssh/id_ed25519',
          ),
        ],
      );
      await openNew(tester, 'MariaDB');
      await enter(tester, 'User', 'reader');
      await tunnel(tester);
      await enter(tester, 'SSH host', 'bastion');
      await enter(tester, 'SSH user', 'deploy');
      await choose(tester, 'Sign in with', 'Key file');
      await tester.tap(find.byTooltip('Choose a key file'));
      await tester.pumpAndSettle();
      expect(find.text('/home/me/.ssh/id_ed25519'), findsOneWidget);
      expect(field('Key passphrase'), findsOneWidget);

      await choose(tester, 'Sign in with', 'SSH agent');
      expect(field('Key passphrase'), findsNothing);
      expect(
        find.text('Signs in with the keys of the running SSH agent.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        db.profiles().single.ssh,
        const SshSettings(host: 'bastion', user: 'deploy', auth: .agent),
      );
    });

    testDesktop('PostgreSQL cannot use verify-full through a tunnel', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await openNew(tester, 'PostgreSQL');
      await enter(tester, 'User', 'reader');
      await choose(tester, 'TLS', 'verify-full');
      await tunnel(tester);
      await enter(tester, 'SSH host', 'bastion');
      await enter(tester, 'SSH user', 'deploy');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'verify-full cannot check the certificate through an SSH tunnel: '
          'choose require.',
        ),
        findsOneWidget,
      );
      expect(db.profiles(), isEmpty);
    });

    testDesktop('the trusted key of the SSH server is shown and forgotten', (
      tester,
    ) async {
      db.trustHostKey('bastion', 22, const HostKey('ssh-ed25519', 'SHA256:k'));
      await pumpApp(tester, database: null);
      await openNew(tester, 'PostgreSQL');
      await tunnel(tester);
      const shown = 'Trusted host key: ssh-ed25519 SHA256:k';
      await enter(tester, 'SSH host', 'bastio');
      expect(find.text(shown), findsNothing);
      await enter(tester, 'SSH host', 'bastion');
      expect(find.text(shown), findsOneWidget);
      await tester.tap(find.text('Forget'));
      await tester.pumpAndSettle();
      expect(find.text(shown), findsNothing);
      expect(db.hostKey('bastion', 22), isNull);
    });
  });

  group('read-only data sources', () {
    Finder inTree(String label) => find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text(label),
    );

    ChoiceRow row(WidgetTester tester, String label) =>
        tester.widget<ChoiceRow>(find.widgetWithText(ChoiceRow, label));

    testDesktop('a server source is made read-only in its dialog', (
      tester,
    ) async {
      await pumpApp(tester, database: null);
      await tester.tap(find.byTooltip('Add a data source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MariaDB…'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'User'), 'reader');
      await tester.tap(find.text('Read-only'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(db.profiles().single.readOnly, isTrue);
      expect(
        find.byTooltip('Read-only: the database refuses changes'),
        findsOneWidget,
      );
    });

    testDesktop('a source made read-only from its menu locks what would '
        'change it', (tester) async {
      await pumpApp(tester);
      Finder tabLock() => find.descendant(
        of: find.byType(WorkspaceTabs),
        matching: find.byIcon(Icons.lock_outline),
      );
      expect(tabLock(), findsNothing);
      await tester.tap(inTree('shop.sqlite'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Allow changes'), findsNothing);
      await tester.tap(find.text('Make read-only'));
      await tester.pumpAndSettle();
      expect(db.profiles().single.readOnly, isTrue);
      expect(
        find.descendant(
          of: find.byType(ExplorerPanel),
          matching: find.byTooltip('Read-only: the database refuses changes'),
        ),
        findsOneWidget,
      );
      // The console open on it shows it too.
      expect(tabLock(), findsOneWidget);

      for (var i = 0; i < 2; i++) {
        await tester.tap(treeExpanders().first);
        await tester.pumpAndSettle();
      }
      await tester.tap(inTree('people'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      for (final label in ['Rename…', 'Truncate…', 'Drop…']) {
        expect(row(tester, label).enabled, isFalse, reason: label);
        expect(row(tester, label).detail, 'read-only', reason: label);
      }
      expect(row(tester, 'Open data').enabled, isTrue);
      expect(row(tester, 'Modify Table…').enabled, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.tap(inTree('shop.sqlite'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow changes'));
      await tester.pumpAndSettle();
      expect(db.profiles().single.readOnly, isFalse);
      expect(
        find.byTooltip('Read-only: the database refuses changes'),
        findsNothing,
      );
      expect(tabLock(), findsNothing);
    });
  });

  group('data source order', () {
    Finder inTree(String label) => find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text(label),
    );

    testDesktop('a data source is dragged to another place in the tree', (
      tester,
    ) async {
      for (final name in ['a', 'b', 'c']) {
        db.saveProfile(ConnectionProfile.file('/data/$name.sqlite'));
      }
      await pumpApp(tester, database: null);
      List<String> order() => [for (final p in db.profiles()) p.name];

      // A click that shakes a little moves nothing.
      final shaken = await tester.startGesture(
        tester.getCenter(inTree('a.sqlite')),
      );
      // Dragged, its row would fade under the copy that follows the pointer.
      final faded = find.byWidgetPredicate(
        (w) => w is Opacity && w.opacity < 1,
      );
      await tester.pump();
      expect(faded, findsNothing, reason: 'a press is no drag');
      await shaken.moveBy(const Offset(0, 3));
      await tester.pump();
      expect(faded, findsNothing, reason: 'nor a shaky one');
      await shaken.up();
      await tester.pumpAndSettle();
      expect(order(), ['a.sqlite', 'b.sqlite', 'c.sqlite']);

      final drag = await tester.startGesture(
        tester.getCenter(inTree('a.sqlite')),
      );
      await drag.moveBy(const Offset(0, 10));
      await tester.pump();
      expect(faded, findsOneWidget);
      await drag.moveTo(
        tester.getCenter(inTree('c.sqlite')) + const Offset(0, 20),
      );
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      expect(order(), ['b.sqlite', 'c.sqlite', 'a.sqlite']);
      expect(
        tester.getTopLeft(inTree('a.sqlite')).dy,
        greaterThan(tester.getTopLeft(inTree('c.sqlite')).dy),
      );

      final up = await tester.startGesture(
        tester.getCenter(inTree('c.sqlite')),
      );
      await up.moveBy(const Offset(0, -10));
      await tester.pump();
      await up.moveTo(
        tester.getCenter(inTree('b.sqlite')) - const Offset(0, 20),
      );
      await tester.pump();
      await up.up();
      await tester.pumpAndSettle();
      expect(order(), ['c.sqlite', 'b.sqlite', 'a.sqlite']);
    });
  });

  group('data source colours', () {
    Finder inTree(String label) => find.descendant(
      of: find.byType(ExplorerPanel),
      matching: find.text(label),
    );

    Future<void> mark(WidgetTester tester, String colour) async {
      await tester.tap(inTree('shop.sqlite'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Colour'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceRow, colour));
      await tester.pumpAndSettle();
    }

    testDesktop('a colour marks the source in the tree, on its tabs and in '
        'its consoles', (tester) async {
      await pumpApp(tester);
      final context = tester.element(find.byType(ExplorerPanel));
      final teal = sourceColor(context, .teal).toARGB32();
      TreeNode node() => tester.widget<TreeNode>(
        find.ancestor(
          of: inTree('shop.sqlite'),
          matching: find.byType(TreeNode),
        ),
      );
      Icon tabIcon() => tester.widget<Icon>(
        find.descendant(
          of: find.byType(WorkspaceTabs),
          matching: find.byIcon(Icons.terminal),
        ),
      );

      await mark(tester, 'Teal');
      expect(db.profiles().single.color, SourceColor.teal);
      expect(node().mark?.toARGB32(), teal);
      expect(tabIcon().color?.toARGB32(), teal);
      expect(tester.widget<SqlEditor>(find.byType(SqlEditor)).wash, isNotNull);

      await mark(tester, 'None');
      expect(db.profiles().single.color, isNull);
      expect(node().mark, isNull);
      expect(tabIcon().color?.toARGB32(), isNot(teal));
      expect(tester.widget<SqlEditor>(find.byType(SqlEditor)).wash, isNull);
    });
  });

  group('SSH host keys', () {
    HostKeyException unknown() => HostKeyException(
      .unknown,
      host: 'bastion',
      port: 22,
      offered: const HostKey('ssh-ed25519', 'SHA256:k'),
    );

    testDesktop('a key seen for the first time is trusted from a dialog', (
      tester,
    ) async {
      final container = await pumpApp(tester, database: null);
      final answer = container
          .read(hostKeyQuestionsProvider.notifier)
          .ask(unknown());
      await tester.pumpAndSettle();
      expect(find.text('Trust the SSH server bastion:22?'), findsOneWidget);
      expect(find.text('ssh-ed25519\nSHA256:k'), findsOneWidget);
      await tester.tap(find.text('Trust and connect'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
      expect(
        db.hostKey('bastion', 22),
        const HostKey('ssh-ed25519', 'SHA256:k'),
      );
      expect(find.text('Trust the SSH server bastion:22?'), findsNothing);
    });

    testDesktop('Escape does not trust the key, and the next one is asked', (
      tester,
    ) async {
      final container = await pumpApp(tester, database: null);
      final questions = container.read(hostKeyQuestionsProvider.notifier);
      final first = questions.ask(unknown());
      final second = questions.ask(
        HostKeyException(
          .unknown,
          host: 'other',
          port: 2222,
          offered: const HostKey('ssh-ed25519', 'SHA256:o'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(await first, isFalse);
      expect(db.hostKey('bastion', 22), isNull);
      expect(find.text('Trust the SSH server other:2222?'), findsOneWidget);
      // Cancel has the keyboard: Enter out of habit trusts nothing.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(await second, isFalse);
      expect(find.byType(HostKeyDialog), findsNothing);
    });
  });
}
