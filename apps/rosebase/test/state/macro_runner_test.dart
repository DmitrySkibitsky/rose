import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/drivers/macro.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/form_records.dart';
import 'package:rosebase/state/macro_runner.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/schema_providers.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

final class _Host() implements MacroHost {
  final messages = <String>[];
  final told = <MacroNotRun>[];

  @override
  Future<void> messageBox(String message, {String title = ''}) async =>
      messages.add(message);

  /// Statements a macro asked to run, and the answer it gets.
  final confirmed = <String>[];
  var confirm = true;

  @override
  Future<bool> confirmChange(String sql) async {
    confirmed.add(sql);
    return confirm;
  }

  @override
  void notRun(MacroNotRun what) => told.add(what);
}

/// A form's events run as macros over a real Access file
/// (docs/architecture/008-access.md#running-macros); the test files have no
/// embedded macros, so the form here is the test's own.
void main() {
  late Directory dir;
  late AppDatabase appDb;
  late ProviderContainer container;
  late OpenedConnections connections;
  late ConnectionProfile profile;
  late _Host host;
  late MacroRunner runner;
  late String tabId;

  const click = MacroIf([
    (
      condition: '[C] = 0',
      body: [
        MacroAction('GoToRecord', {'Record': 'Next'}),
      ],
    ),
  ]);
  const design = FormDesign(
    name: 'People',
    recordSource: 'Table1',
    events: {'OnLoad': '[Event Procedure]'},
    macros: {
      'go.onclick': Macro('go.onclick', [
        click,
        MacroAction('MessageBox', {'Message': '=[A] & "!"'}),
      ]),
      'filter.onclick': Macro('filter.onclick', [
        MacroAction('ApplyFilter', {'WhereCondition': "[A] = 'a'"}),
      ]),
      'all.onclick': Macro('all.onclick', [MacroAction('ShowAllRecords', {})]),
      'open.onclick': Macro('open.onclick', [
        MacroAction('OpenForm', {
          'FormName': 'Other',
          'WhereCondition': '[A] = [Forms]![People]![A]',
        }),
      ]),
      'vba.onclick': Macro('vba.onclick', [
        MacroAction('RunCode', {'FunctionName': 'Fn()'}),
      ]),
      'close.onclick': Macro('close.onclick', [MacroAction('CloseWindow', {})]),
      'change.onclick': Macro('change.onclick', [
        MacroAction('RunSQL', {
          'SQLStatement': "UPDATE Table1 SET B = 'run' WHERE A = 'a'",
        }),
        MacroAction('Requery', {}),
      ]),
      'quiet.onclick': Macro('quiet.onclick', [
        MacroAction('SetWarnings', {'WarningsOn': 'No'}),
        MacroAction('RunSQL', {
          'SQLStatement': "UPDATE Table1 SET B = 'quiet' WHERE A = 'a'",
        }),
        MacroAction('Requery', {}),
      ]),
    },
  );

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('rosebase_macro');
    final path = File('test/drivers/access/data/common1V2010.accdb')
        .copySync('${dir.path}/db.accdb')
        .path;
    appDb = AppDatabase.inMemory();
    final secrets = MemorySecretStore();
    connections = OpenedConnections(secrets);
    container = ProviderContainer(
      overrides: [
        ...appOverrides(appDb),
        secretStoreProvider.overrideWithValue(secrets),
        connections.override,
        formDesignProvider.overrideWith((ref, key) async => design),
      ],
    );
    profile = container.read(profilesProvider.notifier).addFile(path);
    tabId = container
        .read(workspaceProvider.notifier)
        .openForm(profile, 'People')
        .id;
    container.listen(formRecordsProvider(tabId), (_, _) {});
    await until(container, [
      formRecordsProvider(tabId),
    ], () => !container.read(formRecordsProvider(tabId)).loading);
    host = _Host();
    runner = MacroRunner(container.read, tabId, host);
  });

  tearDown(() async {
    await connections.closeAll();
    container.dispose();
    appDb.close();
    dir.deleteSync(recursive: true);
  });

  FormRecords records() => container.read(formRecordsProvider(tabId));

  Future<void> clickOn(String control) =>
      runner.runEvent(design, control, 'OnClick', '[Embedded Macro]');

  test('a condition, a move and a message of the record', () async {
    await clickOn('Go');
    expect(records().values['a'], 'abcdefg');
    expect(host.messages, ['abcdefg!']);
    // C of the second record is 2: the condition does not hold.
    await clickOn('Go');
    expect(records().values['a'], 'abcdefg');
  });

  test('a filter and all records again', () async {
    await clickOn('Filter');
    expect(records().count, 1);
    await clickOn('All');
    expect(records().count, 2);
  });

  test('a form opens with the records its condition picks', () async {
    await clickOn('Open');
    final other = container
        .read(workspaceProvider)
        .tabs
        .whereType<FormTab>()
        .where((t) => t.form == 'Other')
        .single;
    expect(other.filter, "[A] = 'a'");
  });

  test('VBA and actions not done here are told, not run', () async {
    await runner.runEvent(design, null, 'OnLoad', '[Event Procedure]');
    await clickOn('Vba');
    await runner.runEvent(design, 'Close Me', 'OnClick', '[Event Procedure]');
    await runner.runEvent(design, 'Go', 'OnDblClick', '=ShowHelp(1)');
    expect(host.told, [
      isA<VbaNotRun>().having((v) => v.procedure, 'procedure', 'Form_Load'),
      isA<ActionNotRun>().having((a) => a.action, 'action', 'RunCode'),
      isA<VbaNotRun>()
          .having((v) => v.module, 'module', 'Form_People')
          .having((v) => v.procedure, 'procedure', 'Close_Me_Click'),
      isA<VbaNotRun>()
          .having((v) => v.module, 'module', isNull)
          .having((v) => v.procedure, 'procedure', 'ShowHelp'),
    ]);
  });

  test(
    'RunSQL changes rows once confirmed; a refusal stops the macro',
    () async {
      host.confirm = false;
      await clickOn('Change');
      expect(host.confirmed, ["UPDATE Table1 SET B = 'run' WHERE A = 'a'"]);
      expect(records().values['b'], 'b');
      host.confirm = true;
      await clickOn('Change');
      expect(records().values['b'], 'run');
    },
  );

  test('SetWarnings No runs a change without asking', () async {
    await clickOn('Quiet');
    expect(host.confirmed, isEmpty);
    expect(records().values['b'], 'quiet');
    // Warnings are on again for the next event.
    await clickOn('Change');
    expect(host.confirmed, hasLength(1));
  });

  test('a form closes itself', () async {
    await clickOn('Close');
    expect(
      container.read(workspaceProvider).tabs.whereType<FormTab>(),
      isEmpty,
    );
  });

  test("a subform's macro acts on the subform's records", () async {
    final key = (
      tabId: tabId,
      form: design,
      sql: 'SELECT * FROM [Table1]',
      links: const FormLinks({}),
    );
    container.listen(subformRecordsProvider(key), (_, _) {});
    await until(container, [
      subformRecordsProvider(key),
    ], () => !container.read(subformRecordsProvider(key)).loading);
    final inner = runner.subform(
      () => container.read(subformRecordsProvider(key).notifier),
      () => {
        'outer': const {'x': 'y'},
      },
    );
    await inner.runEvent(design, 'Filter', 'OnClick', '[Embedded Macro]');
    expect(container.read(subformRecordsProvider(key)).count, 1);
    expect(records().count, 2, reason: "the form's own records stay");
  });
}
