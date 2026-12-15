import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/form_records.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/schema_providers.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

import '../support/providers.dart';

/// A form's records read and changed through a real Access file
/// (docs/architecture/008-access.md#the-form-tab). The forms of the test
/// files read linked tables, so the design here is the test's own.
void main() {
  group('a form over a table of the file', _formTests);

  test('singleTableOf finds the one table a SELECT reads', () {
    expect(singleTableOf('SELECT * FROM [My T] ORDER BY x;'), 'My T');
    expect(singleTableOf('SELECT DISTINCTROW a FROM t WHERE b = 1'), 't');
    expect(singleTableOf('SELECT a FROM t INNER JOIN u ON t.x = u.x'), isNull);
    expect(singleTableOf('SELECT a, Count(*) FROM t GROUP BY a'), isNull);
    expect(singleTableOf('Table1'), isNull);
  });
}

void _formTests() {
  late Directory dir;
  late AppDatabase appDb;
  late ProviderContainer container;
  late OpenedConnections connections;
  late ConnectionProfile profile;

  Future<FormRecords> open(FormDesign design) async {
    final tab = container
        .read(workspaceProvider.notifier)
        .openForm(profile, design.name);
    container.listen(formRecordsProvider(tab.id), (_, _) {});
    await until(container, [
      formRecordsProvider(tab.id),
    ], () => !container.read(formRecordsProvider(tab.id)).loading);
    return container.read(formRecordsProvider(tab.id));
  }

  void setUpWith(FormDesign design, {bool readOnly = false}) {
    dir = Directory.systemTemp.createTempSync('rosebase_form');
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
    if (readOnly) {
      container
          .read(profilesProvider.notifier)
          .setReadOnly(profile.id, readOnly: true);
      profile = container.read(profilesProvider).single;
    }
  }

  tearDown(() async {
    await connections.closeAll();
    container.dispose();
    appDb.close();
    dir.deleteSync(recursive: true);
  });

  const table1 = FormDesign(name: 'Table1 form', recordSource: 'Table1');

  test('a field is written into the file and the form reads it back', () async {
    setUpWith(table1);
    final records = await open(table1);
    expect(records.count, 2);
    expect(records.values['b'], 'b');
    expect(records.canEdit('B'), isTrue);
    final tabId = container
        .read(workspaceProvider)
        .tabs
        .whereType<FormTab>()
        .single
        .id;
    final notifier = container.read(formRecordsProvider(tabId).notifier);
    await notifier.setValue('B', 'changed');
    expect(container.read(formRecordsProvider(tabId)).values['b'], 'changed');
    expect(container.read(formRecordsProvider(tabId)).error, isNull);
    notifier.next();
    expect(container.read(formRecordsProvider(tabId)).values['a'], 'abcdefg');
  });

  test('a SELECT of one table is written too, a join only shown', () async {
    const select = FormDesign(
      name: 'select',
      recordSource: 'SELECT A, B FROM Table1 WHERE C >= 0 ORDER BY A',
    );
    setUpWith(select);
    expect((await open(select)).table?.name, 'Table1');
  });

  test('a form without the key of its table is only shown', () async {
    const noKey = FormDesign(
      name: 'nokey',
      recordSource: 'SELECT B FROM Table1',
    );
    setUpWith(noKey);
    expect((await open(noKey)).readOnly, FormReadOnlyReason.noKey);
  });

  test('a form that does not allow edits, or a read-only source, only '
      'shows', () async {
    const locked = FormDesign(
      name: 'locked',
      recordSource: 'Table1',
      allowEdits: false,
    );
    setUpWith(locked);
    expect((await open(locked)).readOnly, FormReadOnlyReason.form);
  });

  test('a read-only source only shows', () async {
    setUpWith(table1, readOnly: true);
    expect((await open(table1)).readOnly, FormReadOnlyReason.table);
  });

  test('a field of another record of a continuous form is written to it, '
      'which becomes the current one', () async {
    setUpWith(table1);
    await open(table1);
    final tabId = container
        .read(workspaceProvider)
        .tabs
        .whereType<FormTab>()
        .single
        .id;
    await container
        .read(formRecordsProvider(tabId).notifier)
        .setValue('B', 'second', record: 1);
    final records = container.read(formRecordsProvider(tabId));
    expect(records.current, 1);
    expect(records.valuesAt(1)['b'], 'second');
    expect(records.valuesAt(0)['b'], 'b');
  });

  test("a subform's records are written over its form's connection", () async {
    setUpWith(table1);
    await open(table1);
    final tabId = container
        .read(workspaceProvider)
        .tabs
        .whereType<FormTab>()
        .single
        .id;
    final key = (
      tabId: tabId,
      form: table1,
      sql: "SELECT * FROM [Table1] WHERE [A] = 'a'",
      links: const FormLinks({}),
    );
    container.listen(subformRecordsProvider(key), (_, _) {});
    await until(container, [
      subformRecordsProvider(key),
    ], () => !container.read(subformRecordsProvider(key)).loading);
    expect(container.read(subformRecordsProvider(key)).count, 1);
    await container
        .read(subformRecordsProvider(key).notifier)
        .setValue('B', 'from subform', record: 0);
    expect(
      container.read(subformRecordsProvider(key)).values['b'],
      'from subform',
    );
    await container.read(formRecordsProvider(tabId).notifier).requery();
    expect(
      container.read(formRecordsProvider(tabId)).values['b'],
      'from subform',
    );
  });

  test(
    'a new record is typed, added and gone to; a record is deleted',
    () async {
      setUpWith(table1);
      await open(table1);
      final tabId = container
          .read(workspaceProvider)
          .tabs
          .whereType<FormTab>()
          .single
          .id;
      FormRecords records() => container.read(formRecordsProvider(tabId));
      final notifier = container.read(formRecordsProvider(tabId).notifier);
      expect(records().canAdd, isTrue);
      expect(records().canDelete, isTrue);

      await notifier.newRecord();
      expect(records().values, isEmpty);
      await notifier.setValue('A', 'new');
      await notifier.setValue('B', 'row');
      await notifier.setValue('C', '3');
      expect(records().count, 2, reason: 'nothing is written while typed');
      expect(await notifier.saveRecord(), isTrue);
      expect(records().newRecord, isNull);
      expect(records().count, 3);
      expect(records().values['a'], 'new');

      // A key the table has already: the record stays, with why.
      await notifier.newRecord();
      await notifier.setValue('A', 'a');
      expect(await notifier.saveRecord(), isFalse);
      expect(records().newRecord, {'a': 'a'});
      expect(records().error, isNotNull);
      notifier.cancelNewRecord();
      expect(records().newRecord, isNull);

      await notifier.deleteRecord();
      expect(records().count, 2);
      expect([
        for (var r = 0; r < 2; r++) records().valuesAt(r)['a'],
      ], isNot(contains('new')));
    },
  );

  test('typing into the empty record after the last starts a new one, '
      'which leaving it adds', () async {
    setUpWith(table1);
    await open(table1);
    final tabId = container
        .read(workspaceProvider)
        .tabs
        .whereType<FormTab>()
        .single
        .id;
    FormRecords records() => container.read(formRecordsProvider(tabId));
    final notifier = container.read(formRecordsProvider(tabId).notifier);
    await notifier.setValue('A', 'typed', record: 2);
    expect(records().newRecord, {'a': 'typed'});
    notifier.first();
    await until(container, [
      formRecordsProvider(tabId),
    ], () => records().newRecord == null);
    expect(records().count, 3);
    expect(records().current, 0);
  });

  test(
    "a subform's new record takes its link to the parent's record",
    () async {
      setUpWith(table1);
      await open(table1);
      final tabId = container
          .read(workspaceProvider)
          .tabs
          .whereType<FormTab>()
          .single
          .id;
      final key = (
        tabId: tabId,
        form: table1,
        sql: 'SELECT * FROM [Table1] WHERE [C] = 7',
        links: const FormLinks({'c': '7'}),
      );
      container.listen(subformRecordsProvider(key), (_, _) {});
      await until(container, [
        subformRecordsProvider(key),
      ], () => !container.read(subformRecordsProvider(key)).loading);
      FormRecords records() => container.read(subformRecordsProvider(key));
      final notifier = container.read(subformRecordsProvider(key).notifier);
      expect(records().count, 0);
      expect(records().canAdd, isTrue);
      await notifier.setValue('A', 'child', record: 0);
      expect(await notifier.saveRecord(), isTrue);
      expect(records().count, 1);
      expect(records().values['c'], '7');
      expect(records().values['a'], 'child');
      await notifier.deleteRecord();
      expect(records().count, 0);
    },
  );
}
