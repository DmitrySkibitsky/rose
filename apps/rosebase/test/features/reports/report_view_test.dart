import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/features/reports/report_view.dart';
import 'package:rosebase/l10n/app_localizations.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/report_layout.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  const section = FormSection(
    kind: .detail,
    height: 600,
    controls: [
      FormControl(
        type: .textBox,
        name: 'Name',
        width: 3000,
        height: 300,
        controlSource: 'Name',
      ),
    ],
  );
  const design = FormDesign(
    name: 'People',
    width: 9000,
    page: ReportPage(),
    sections: [section],
  );
  final layout = ReportLayout(
    design: design,
    pages: [
      for (final name in ['Ann', 'Bob'])
        PrintedPage([
          PrintedSection(
            section: section,
            left: 1440,
            top: 1440,
            values: {'name': name},
          ),
        ]),
    ],
    errors: const ['no such function: DLookUp'],
  );

  Future<ProviderContainer> pump(WidgetTester tester) async {
    final appDb = AppDatabase.inMemory();
    addTearDown(appDb.close);
    final container = ProviderContainer(
      overrides: [
        ...appOverrides(appDb),
        reportLayoutProvider.overrideWith((ref, tabId) async => layout),
      ],
    );
    addTearDown(container.dispose);
    final profile = container
        .read(profilesProvider.notifier)
        .addFile('/nowhere/db.accdb');
    final tab = container
        .read(workspaceProvider.notifier)
        .openReport(profile, 'People');
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: ReportView(tab: tab)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('shows its pages fitted to the width, and why some values '
      'are #Error', (tester) async {
    await pump(tester);
    expect(find.text('2 pages'), findsOneWidget);
    expect(find.text('Ann'), findsOneWidget);
    expect(find.textContaining('DLookUp'), findsOneWidget);
    final page = tester.getSize(find.byType(ReportPageView).first);
    // A Letter page, 816 pixels at 100%, fitted to the view.
    expect(tester.getSize(find.byType(FittedBox).first).width, lessThan(1000));
    expect(page.width, 816);
  });

  testWidgets('zooms in and out by steps', (tester) async {
    await pump(tester);
    double shown() => tester.getSize(find.byType(FittedBox).first).width;
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(shown(), closeTo(816 * 1.25, 1));
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pumpAndSettle();
    expect(shown(), closeTo(816 * 0.75, 1));
  });
}
