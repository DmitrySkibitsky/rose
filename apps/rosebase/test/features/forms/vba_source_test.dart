import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/features/forms/access_form_view.dart';
import 'package:rosebase/features/forms/vba_module_view.dart';
import 'package:rosebase/l10n/app_localizations.dart';
import 'package:rosebase/state/macro_runner.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/schema_providers.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  final source = [
    'Option Explicit',
    for (var i = 0; i < 200; i++) "x = $i ' line $i",
    "' Says hello.",
    'Private Sub Hello_Click()',
    '    MsgBox "Hello"',
    'End Sub',
  ].join('\n');

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    await tester.pumpAndSettle();
  }

  testWidgets('shows numbered lines, built as they come into view', (
    tester,
  ) async {
    await pump(tester, VbaSource(source: source));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Option Explicit', findRichText: true), findsOneWidget);
    expect(find.text('204'), findsNothing);
  });

  testWidgets('opens at its procedure, the comment above it first', (
    tester,
  ) async {
    await pump(tester, VbaSource(source: source, procedure: 'hello_click'));
    expect(find.text("' Says hello.", findRichText: true), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('202')).dy,
      lessThan(tester.getTopLeft(find.text('203')).dy),
    );
    expect(find.text('1'), findsNothing);
  });

  test('a comment and a string are set apart from the code', () {
    final line = vbaLine(
      'MsgBox "it\'s" \' says it',
      const TextStyle(),
      const ColorScheme.light(),
    );
    expect(
      [for (final s in line.children!) (s as TextSpan).text],
      ['MsgBox ', '"it\'s"', ' ', "' says it"],
    );
  });

  testWidgets("a VBA button's dialog shows its procedure and opens its "
      'module there', (tester) async {
    final appDb = AppDatabase.inMemory();
    addTearDown(appDb.close);
    final container = ProviderContainer(
      overrides: [
        ...appOverrides(appDb),
        vbaProcedureProvider.overrideWith(
          (ref, key) async => key.procedure == 'Go_Click'
              ? (module: 'Form_People', code: 'Private Sub Go_Click()\nEnd Sub')
              : null,
        ),
      ],
    );
    addTearDown(container.dispose);
    final profile = container
        .read(profilesProvider.notifier)
        .addFile('/nowhere/db.accdb');
    final tab = container
        .read(workspaceProvider.notifier)
        .openForm(profile, 'People');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: VbaDialog(
              tab: tab,
              vba: const VbaNotRun(
                '[Event Procedure]',
                module: 'Form_People',
                procedure: 'Go_Click',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Private Sub Go_Click()', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Open module'));
    await tester.pumpAndSettle();
    final module = container.read(workspaceProvider).active;
    expect(module, isA<ModuleTab>());
    expect((module! as ModuleTab).module, 'Form_People');
    expect((module as ModuleTab).procedure, 'Go_Click');
  });
}
