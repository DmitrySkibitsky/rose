import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_forms.dart';
import 'package:rosebase/features/forms/access_form_view.dart';
import 'package:rosebase/l10n/l10n.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/form_records.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../../support/providers.dart';

const _sports = 'test/drivers/access/data/SportsAdmin/Sports.accdb';

/// Every form of SportsAdmin opens in a form tab with its records, its
/// subforms, lists and expressions, and draws without an error.
void main() {
  testWidgets('every form of a real Access application opens', (tester) async {
    final db = AppDatabase.inMemory();
    final secrets = MemorySecretStore();
    final connections = OpenedConnections(secrets);
    final container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        secretStoreProvider.overrideWithValue(secrets),
        connections.override,
      ],
    );
    final notifier = container.read(profilesProvider.notifier);
    final added = notifier.addFile(_sports);
    notifier.setReadOnly(added.id, readOnly: true);
    final profile = container.read(profilesProvider).single;
    final jet = JetDatabase.open(_sports);
    final names = jetFormStorages(JetStorage.read(jet)!).keys.toList();
    jet.close();
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final problems = <String, String>{};
    for (final name in names) {
      final tab = container
          .read(workspaceProvider.notifier)
          .openForm(profile, name);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: const [AppLocalizations.delegate],
            home: Scaffold(body: AccessFormView(tab: tab)),
          ),
        ),
      );
      // The records, then the subforms' and lists' rows, come from the
      // worker outside the test's fake time.
      var settled = 0;
      for (var i = 0; i < 100 && settled < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        final loading = container.read(formRecordsProvider(tab.id)).loading;
        settled = loading ? 0 : settled + 1;
      }
      final records = container.read(formRecordsProvider(tab.id));
      if (tester.takeException() case final e?) problems[name] = '$e';
      if (records.error case final e?) problems[name] = '$e';
      if (find.text('#Error').evaluate().isNotEmpty) {
        problems[name] = '#Error';
      }
      // A subform's own error is shown in its frame.
      for (final alert in tester.widgetList<Alert>(find.byType(Alert))) {
        if (alert.kind == AlertKind.error) problems[name] = alert.message;
      }
    }
    // Final_lev is a subform that reads its parent: alone, the parent is
    // not open.
    expect(problems, {'Final_lev': contains('Forms.EventType.ET_Code')});

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(connections.closeAll);
    container.dispose();
    db.close();
  });
}
