import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();

  group('server sources', () {
    Finder field(String label) => find.widgetWithText(TextField, label);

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
  });
}
