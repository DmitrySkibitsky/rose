import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/structure_editor.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

import '../features/query/fake_connection.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late FakeConnection connection;
  final shop = ConnectionProfile.sqliteFile('/data/shop.sqlite');

  const orders = TableStructure(
    name: 'orders',
    columns: [
      ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
      ColumnDef(name: 'total', type: 'REAL'),
    ],
    keys: [
      KeyDef(name: '', primary: true, columns: ['id']),
    ],
    indexes: [
      IndexDef(name: 'orders_total', columns: ['total']),
    ],
  );

  setUp(() {
    db = AppDatabase.inMemory()..saveProfile(shop);
    connection = FakeConnection()
      ..structures = {'orders': orders}
      ..changesOneRow = (_) => true;
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        connectionOpenerProvider.overrideWithValue(
          (_, {password}) async => connection,
        ),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    db.close();
  });

  Future<(String, StructureEditorNotifier)> open({
    StructureTarget? target,
  }) async {
    final tab = container
        .read(workspaceProvider.notifier)
        .openStructure(shop, 'orders', target: target);
    container.listen(structureEditorProvider(tab.id), (_, _) {});
    await pumpEventQueue();
    return (tab.id, container.read(structureEditorProvider(tab.id).notifier));
  }

  StructureEditorState stateOf(String id) =>
      container.read(structureEditorProvider(id));

  test('selects the item the tab was opened for', () async {
    final (id, _) = await open(
      target: (kind: StructureKind.column, name: 'total'),
    );
    expect(stateOf(id).selected, (kind: StructureKind.column, index: 1));
    expect(stateOf(id).hasChanges, isFalse);
  });

  test('a renamed column is renamed in its key and index', () async {
    final (id, editor) = await open();
    editor.updateItem((
      kind: StructureKind.column,
      index: 1,
    ), stateOf(id).edited!.columns[1].renamed('amount'));
    final edited = stateOf(id).edited!;
    expect(edited.indexes.single.columns, ['amount']);
    expect(stateOf(id).statements, [
      'ALTER TABLE "orders" RENAME COLUMN "total" TO "amount"',
    ]);
    editor.reset();
    expect(stateOf(id).hasChanges, isFalse);
  });

  test('adds after the selected item, removes and moves', () async {
    final (id, editor) = await open();
    editor
      ..select((kind: StructureKind.column, index: 0))
      ..add(StructureKind.column);
    expect(stateOf(id).edited!.columns.map((c) => c.name), [
      'id',
      'column',
      'total',
    ]);
    expect(stateOf(id).selected, (kind: StructureKind.column, index: 1));
    editor.moveSelected(1);
    expect(stateOf(id).edited!.columns.last.name, 'column');
    editor.removeSelected();
    expect(stateOf(id).hasChanges, isFalse);
  });

  StructureTab request(StructureKind kind, {String? column}) => container
      .read(workspaceProvider.notifier)
      .requestStructure(shop, 'orders', AddStructureItem(kind, column: column));

  test('a requested item is added once the table is read, only once', () async {
    final tab = request(StructureKind.tableIndex, column: 'total');
    final editor = container.listen(structureEditorProvider(tab.id), (_, _) {});
    await pumpEventQueue();
    expect(stateOf(tab.id).selectedItem?.origin, isNull);
    expect(stateOf(tab.id).edited!.indexes.last.columns, ['total']);
    expect(stateOf(tab.id).statements, hasLength(1));

    editor.close();
    await pumpEventQueue();
    container.listen(structureEditorProvider(tab.id), (_, _) {});
    await pumpEventQueue();
    expect(stateOf(tab.id).original, isNotNull);
    expect(stateOf(tab.id).hasChanges, isFalse);
  });

  test('a requested item joins the changes of an open tab', () async {
    final (id, editor) = await open(
      target: (kind: StructureKind.column, name: 'total'),
    );
    editor.updateItem((
      kind: StructureKind.column,
      index: 0,
    ), stateOf(id).edited!.columns[0].renamed('number'));

    expect(request(StructureKind.column, column: 'id').id, id);
    await pumpEventQueue();
    expect(stateOf(id).edited!.columns.map((c) => c.name), [
      'number',
      'column',
      'total',
    ]);

    // For the table, not for the column chosen in the tab.
    request(StructureKind.tableIndex);
    await pumpEventQueue();
    expect(stateOf(id).edited!.indexes.last.columns, isEmpty);
    expect(stateOf(id).selected, (kind: StructureKind.tableIndex, index: 1));
  });

  test('an item requested while the changes run is added after them', () async {
    final (id, editor) = await open();
    editor.updateItem((
      kind: StructureKind.column,
      index: 1,
    ), stateOf(id).edited!.columns[1].renamed('amount'));
    final applied = editor.apply();
    request(StructureKind.column);
    expect(stateOf(id).edited!.columns, hasLength(2));
    await applied;
    await pumpEventQueue();
    expect(stateOf(id).edited!.columns.last.name, 'column');
    expect(stateOf(id).statements, hasLength(1));
  });

  void ask(StructureRequest request) => container
      .read(workspaceProvider.notifier)
      .requestStructure(shop, 'orders', request);

  test('a requested drop removes the item, however it was renamed', () async {
    final (id, editor) = await open();
    editor.updateItem((
      kind: StructureKind.tableIndex,
      index: 0,
    ), stateOf(id).edited!.indexes.single.renamed('by_total'));
    const index = (kind: StructureKind.tableIndex, name: 'orders_total');
    ask(const DropStructureItem(index));
    await pumpEventQueue();
    expect(stateOf(id).edited!.indexes, isEmpty);
    expect(stateOf(id).statements, ['DROP INDEX "orders_total"']);

    // Nothing is left to drop, and nothing else is.
    editor.select((kind: StructureKind.column, index: 0));
    ask(const DropStructureItem(index));
    await pumpEventQueue();
    expect(stateOf(id).statements, hasLength(1));
    expect(stateOf(id).edited!.columns, hasLength(2));
  });

  test('the index of a key stands for the key', () async {
    connection.structures = {
      'orders': orders.copyWith(
        keys: [
          ...orders.keys,
          const KeyDef(name: 'orders_total_key', columns: ['total']),
        ],
      ),
    };
    const index = (kind: StructureKind.tableIndex, name: 'orders_total_key');
    final (id, _) = await open(target: index);
    expect(stateOf(id).selected, (kind: StructureKind.key, index: 1));
    ask(const DropStructureItem(index));
    await pumpEventQueue();
    expect(stateOf(id).edited!.keys.single.primary, isTrue);
    expect(stateOf(id).edited!.indexes, hasLength(1));
  });

  test('runs the statements in a transaction and follows a rename', () async {
    final (id, editor) = await open(
      target: (kind: StructureKind.column, name: 'total'),
    );
    editor.updateItem((
      kind: StructureKind.column,
      index: 1,
    ), stateOf(id).edited!.columns[1].renamed('amount'));
    connection.structures = {
      'orders': orders.copyWith(
        columns: [orders.columns[0], orders.columns[1].renamed('amount')],
      ),
    };
    await editor.apply();
    expect(connection.executed, [
      'BEGIN',
      'ALTER TABLE "orders" RENAME COLUMN "total" TO "amount";',
      'COMMIT',
    ]);
    final tab = container.read(workspaceProvider).tabs.single as StructureTab;
    expect(tab.target, (kind: StructureKind.column, name: 'amount'));
    await pumpEventQueue();
    expect(stateOf(id).hasChanges, isFalse);
    expect(stateOf(id).original!.columns[1].name, 'amount');
  });

  test('a failed statement rolls back and is shown', () async {
    final (id, editor) = await open();
    editor.add(StructureKind.check);
    connection.changesOneRow = (sql) => !sql.contains('CREATE TABLE');
    final applying = editor.apply();
    await pumpEventQueue();
    connection.query!.addError(const SqlError('syntax error'));
    await connection.query!.close();
    await applying;
    expect(connection.executed.last, 'ROLLBACK');
    expect(
      stateOf(id).applyError,
      isA<StructureStatementFailed>().having(
        (e) => e.error.message,
        'message',
        'syntax error',
      ),
    );
    expect(stateOf(id).hasChanges, isTrue);
  });
}
