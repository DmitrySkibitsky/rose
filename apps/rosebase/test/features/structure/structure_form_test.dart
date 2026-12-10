import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';
import 'package:rosebase/features/structure/structure_form.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/state/structure_editor.dart';
import 'package:rosebase/state/workspace.dart';
import 'package:rosebase/storage/app_database.dart';

import '../../support/fake_connection.dart';

void main() {
  late AppDatabase db;
  late FakeConnection fake;

  final sqlite = ConnectionProfile.sqliteFile('/data/shop.sqlite');
  final mariadb = ConnectionProfile(
    id: ProfileId('${DriverKind.mariadb.idPrefix}:shop'),
    name: 'shop',
    driver: .mariadb,
    host: 'localhost',
    database: 'shop',
    user: 'app',
  );
  final postgres = ConnectionProfile(
    id: ProfileId('${DriverKind.postgres.idPrefix}:shop'),
    name: 'shop',
    driver: .postgres,
    host: 'localhost',
    database: 'shop',
    user: 'app',
  );

  const orders = TableStructure(
    name: 'orders',
    columns: [
      ColumnDef(name: 'id', type: 'INTEGER', notNull: true),
      ColumnDef(name: 'total', type: 'REAL', expression: '0'),
    ],
    keys: [
      KeyDef(name: '', primary: true, columns: ['id']),
      KeyDef(name: 'orders_total_key', columns: ['total']),
    ],
    foreignKeys: [ForeignKeyDef(name: 'orders_customer_fk')],
    indexes: [
      IndexDef(name: 'orders_total', columns: ['total']),
    ],
    checks: [CheckDef(name: 'positive', expression: 'total >= 0')],
    triggers: [TriggerDef(name: 'audit', body: 'EXECUTE FUNCTION audit()')],
  );

  setUp(() {
    db = AppDatabase.inMemory();
    fake = FakeConnection()..structures = {'orders': orders};
  });
  tearDown(() => db.close());

  /// Shows the form of [node] (null for the table) in a structure tab of
  /// [orders], [width] logical pixels wide. [adjust] changes the editor's
  /// state the form is given.
  Future<ProviderContainer> pumpForm(
    WidgetTester tester, {
    ConnectionProfile? profile,
    StructureNode? node,
    double width = 600,
    StructureEditorState Function(StructureEditorState state)? adjust,
  }) async {
    final source = profile ?? sqlite;
    db.saveProfile(source);
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(db),
          connectionOpenerProvider.overrideWithValue(
            (_, {password, sshSecret}) async => fake,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: 860,
                child: Consumer(
                  builder: (context, ref, _) {
                    final tab = ref.watch(
                      workspaceProvider.select(
                        (w) => w.tabs.whereType<StructureTab>().firstOrNull,
                      ),
                    );
                    if (tab == null) return const SizedBox();
                    final state = ref.watch(structureEditorProvider(tab.id));
                    final table = state.edited;
                    if (table == null) return const SizedBox();
                    return StructureForm(
                      key: ValueKey(state.selected),
                      tab: tab,
                      state: adjust?.call(state) ?? state,
                      table: table,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.read(workspaceProvider.notifier).openStructure(source, 'orders');
    await tester.pumpAndSettle();
    expect(find.byType(StructureForm), findsOneWidget);
    if (node != null) {
      editorOf(container).select(node);
      await tester.pumpAndSettle();
    }
    return container;
  }

  /// The row of the field labelled [label].
  Finder row(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(Flex)).first;

  Finder field(String label) =>
      find.descendant(of: row(label), matching: find.byType(TextField));

  TextField fieldOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label));

  Checkbox checkbox(WidgetTester tester, String label) =>
      tester.widget<Checkbox>(
        find.descendant(
          of: find.ancestor(
            of: find.text(label),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(Checkbox),
        ),
      );

  Future<void> choose(WidgetTester tester, Finder opener, String item) async {
    await tester.tap(opener);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceRow, item));
    await tester.pumpAndSettle();
  }

  testWidgets('the table\'s name reports a rename, and only the fields the '
      'database has are shown', (tester) async {
    final container = await pumpForm(tester);
    expect(find.text('Options'), findsOneWidget);
    for (final label in [
      'Comment',
      'Engine',
      'Collation',
      'Next auto increment',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }

    await tester.enterText(field('Name'), 'purchases');
    await tester.pump();
    final state = stateOf(container);
    expect(state.edited!.name, 'purchases');
    expect(state.statements, ['ALTER TABLE "orders" RENAME TO "purchases"']);
  });

  testWidgets('a MariaDB table has its comment, engine, collation and next '
      'auto increment', (tester) async {
    final container = await pumpForm(tester, profile: mariadb);
    await tester.enterText(field('Comment'), 'All orders');
    await choose(
      tester,
      find.descendant(
        of: row('Engine'),
        matching: find.byIcon(Icons.expand_more),
      ),
      'Aria',
    );
    expect(fieldOf(tester, 'Engine').controller!.text, 'Aria');
    await tester.enterText(field('Collation'), 'utf8mb4_bin');
    await tester.pump();

    final table = stateOf(container).edited!;
    expect(table.comment, 'All orders');
    expect(table.engine, 'Aria');
    expect(table.collation, 'utf8mb4_bin');
    expect(find.text('Options'), findsNothing);
  });

  testWidgets('the next auto increment takes digits only, and empty is none', (
    tester,
  ) async {
    final container = await pumpForm(tester, profile: mariadb);
    await tester.enterText(field('Next auto increment'), '12a3');
    await tester.pump();
    expect(fieldOf(tester, 'Next auto increment').controller!.text, '123');
    expect(stateOf(container).edited!.autoIncrement, 123);

    await tester.enterText(field('Next auto increment'), '');
    await tester.pump();
    expect(stateOf(container).edited!.autoIncrement, isNull);
    expect(stateOf(container).hasChanges, isFalse);
  });

  testWidgets('a suggestion fills the field, and a reset shows the table as '
      'read again', (tester) async {
    final container = await pumpForm(tester);
    await choose(
      tester,
      find.descendant(
        of: row('Options'),
        matching: find.byIcon(Icons.expand_more),
      ),
      'WITHOUT ROWID',
    );
    expect(stateOf(container).edited!.options, 'WITHOUT ROWID');
    expect(fieldOf(tester, 'Options').controller!.text, 'WITHOUT ROWID');

    editorOf(container).reset();
    await tester.pumpAndSettle();
    expect(fieldOf(tester, 'Options').controller!.text, isEmpty);
    expect(stateOf(container).hasChanges, isFalse);
  });

  testWidgets('a column\'s checkboxes report what they set', (tester) async {
    final container = await pumpForm(tester, node: (kind: .column, index: 1));
    expect(find.text('Hidden'), findsNothing);
    await tester.tap(find.text('Not null'));
    await tester.pump();
    expect(stateOf(container).edited!.columns[1].notNull, isTrue);
    expect(checkbox(tester, 'Not null').value, isTrue);

    await tester.tap(find.text('Auto increment'));
    await tester.pump();
    expect(stateOf(container).edited!.columns[1].autoIncrement, isTrue);
    expect(stateOf(container).hasChanges, isTrue);
  });

  testWidgets('a generated column takes an expression instead of a default, '
      'and no auto increment', (tester) async {
    final container = await pumpForm(tester, node: (kind: .column, index: 1));
    ColumnDef column() => stateOf(container).edited!.columns[1];
    expect(fieldOf(tester, 'Default expression').controller!.text, '0');

    await choose(
      tester,
      find.byType(SelectBox<ColumnGeneration>),
      'Generated, stored',
    );
    expect(column().generation, ColumnGeneration.stored);
    expect(column().expression, isNull, reason: 'a default is no expression');
    expect(find.text('Default expression'), findsNothing);
    expect(fieldOf(tester, 'Expression').decoration!.hintText, 'required');
    expect(checkbox(tester, 'Auto increment').onChanged, isNull);

    await tester.enterText(field('Expression'), 'id * 2');
    await tester.pump();
    expect(column().expression, 'id * 2');

    await choose(tester, find.byType(SelectBox<ColumnGeneration>), 'Normal');
    expect(column().generation, ColumnGeneration.none);
    expect(column().expression, isNull);
    expect(
      fieldOf(tester, 'Default expression').decoration!.hintText,
      'no default',
    );
  });

  testWidgets('virtual columns are offered only where the database has them', (
    tester,
  ) async {
    await pumpForm(tester, profile: postgres, node: (kind: .column, index: 1));
    await tester.tap(find.byType(SelectBox<ColumnGeneration>));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceRow, 'Generated, stored'), findsOneWidget);
    expect(find.widgetWithText(ChoiceRow, 'Generated, virtual'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  });

  testWidgets('only a table without a primary key can make a key primary', (
    tester,
  ) async {
    final container = await pumpForm(tester, node: (kind: .key, index: 1));
    expect(
      fieldOf(tester, 'Name').decoration!.hintText,
      'named by the database',
    );
    expect(checkbox(tester, 'Primary key').onChanged, isNull);

    editorOf(container).select((kind: .key, index: 0));
    await tester.pumpAndSettle();
    expect(checkbox(tester, 'Primary key').value, isTrue);
    await tester.tap(find.text('Primary key'));
    await tester.pump();
    expect(stateOf(container).edited!.keys[0].primary, isFalse);
  });

  testWidgets('an index\'s columns are removed and added from the free ones', (
    tester,
  ) async {
    final container = await pumpForm(
      tester,
      node: (kind: .tableIndex, index: 0),
    );
    List<String> columns() => stateOf(container).edited!.indexes[0].columns;
    expect(fieldOf(tester, 'Name').decoration!.hintText, 'required');

    await tester.tap(find.byTooltip('Remove total'));
    await tester.pump();
    expect(columns(), isEmpty);

    await tester.tap(find.byTooltip('Add a column'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceRow), findsNWidgets(2));
    await tester.tap(find.widgetWithText(ChoiceRow, 'total'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add a column'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceRow), findsOneWidget, reason: 'id alone is free');
    await tester.tap(find.widgetWithText(ChoiceRow, 'id'));
    await tester.pumpAndSettle();
    expect(columns(), ['total', 'id']);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add))
          .onPressed,
      isNull,
      reason: 'no column is left to add',
    );

    await tester.tap(find.text('Unique'));
    await tester.pump();
    expect(stateOf(container).edited!.indexes[0].unique, isTrue);
  });

  testWidgets('an index without a name is named by a database that can', (
    tester,
  ) async {
    await pumpForm(
      tester,
      profile: postgres,
      node: (kind: .tableIndex, index: 0),
    );
    expect(
      fieldOf(tester, 'Name').decoration!.hintText,
      'named by the database',
    );
  });

  testWidgets('a foreign key offers the tables and the target\'s columns', (
    tester,
  ) async {
    fake
      ..objects = const [
        SchemaObject('customers', .table),
        SchemaObject('orders', .table),
        SchemaObject('big_customers', .view),
      ]
      ..details = const {
        'customers': TableDetails(
          name: 'customers',
          columns: [
            ColumnInfo(
              name: 'number',
              declaredType: 'INTEGER',
              notNull: true,
              primaryKeyPosition: 1,
            ),
          ],
          indexes: [],
        ),
      };
    final container = await pumpForm(
      tester,
      node: (kind: .foreignKey, index: 0),
    );
    ForeignKeyDef key() => stateOf(container).edited!.foreignKeys[0];
    Finder addTo(String label) => find.descendant(
      of: row(label),
      matching: find.byTooltip('Add a column'),
    );
    expect(
      tester
          .widget<IconButton>(
            find.descendant(
              of: row('Target columns'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
      reason: 'no target table, no columns to choose',
    );

    await tester.tap(
      find.descendant(
        of: row('Target table'),
        matching: find.byIcon(Icons.expand_more),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceRow, 'big_customers'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceRow, 'customers'));
    await tester.pumpAndSettle();
    expect(key().targetTable, 'customers');

    await choose(tester, addTo('Columns'), 'total');
    await choose(tester, addTo('Target columns'), 'number');
    expect(key().columns, ['total']);
    expect(key().targetColumns, ['number']);

    // The table's own columns, as edited, for a key to the same table.
    await tester.enterText(field('Target table'), 'orders');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove number'));
    await tester.pump();
    await tester.tap(addTo('Target columns'));
    await tester.pumpAndSettle();
    expect(
      [
        for (final r in tester.widgetList<ChoiceRow>(find.byType(ChoiceRow)))
          r.label,
      ],
      ['id', 'total'],
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await choose(
      tester,
      find.descendant(
        of: row('On delete'),
        matching: find.byType(SelectBox<ReferenceAction>),
      ),
      'CASCADE',
    );
    expect(key().onDelete, ReferenceAction.cascade);
    expect(key().onUpdate, ReferenceAction.noAction);
  });

  testWidgets('a check\'s expression reports its change', (tester) async {
    final container = await pumpForm(tester, node: (kind: .check, index: 0));
    await tester.enterText(field('Expression'), 'total > 0');
    await tester.pump();
    expect(stateOf(container).edited!.checks[0].expression, 'total > 0');
  });

  testWidgets('a trigger fires on one event at least, where it may fire on '
      'several', (tester) async {
    final container = await pumpForm(
      tester,
      profile: postgres,
      node: (kind: .trigger, index: 0),
    );
    TriggerDef trigger() => stateOf(container).edited!.triggers[0];
    expect(checkbox(tester, 'INSERT').onChanged, isNull);

    await tester.tap(find.text('UPDATE'));
    await tester.pump();
    expect(trigger().events, {TriggerEvent.insert, TriggerEvent.update});
    expect(checkbox(tester, 'INSERT').onChanged, isNotNull);
    await tester.tap(find.text('INSERT'));
    await tester.pump();
    expect(trigger().events, {TriggerEvent.update});
    expect(checkbox(tester, 'UPDATE').onChanged, isNull);

    await tester.tap(find.text('For each row'));
    await tester.pump();
    expect(trigger().forEachRow, isFalse);
    await choose(tester, find.byType(SelectBox<TriggerTiming>), 'AFTER');
    expect(trigger().timing, TriggerTiming.after);
    await tester.enterText(field('Condition'), 'NEW.total > 0');
    await tester.pump();
    expect(trigger().condition, 'NEW.total > 0');
  });

  testWidgets('a trigger of a database with one event each picks it from a '
      'list', (tester) async {
    final container = await pumpForm(tester, node: (kind: .trigger, index: 0));
    expect(find.text('For each row'), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
    await choose(tester, find.byType(SelectBox<TriggerEvent>), 'DELETE');
    expect(stateOf(container).edited!.triggers[0].events, {
      TriggerEvent.delete,
    });
  });

  testWidgets('nothing can be changed while the changes run', (tester) async {
    final container = await pumpForm(
      tester,
      node: (kind: .column, index: 1),
      adjust: (state) => state.copyWith(applying: true),
    );
    void expectDisabled(String what) {
      for (final f in tester.widgetList<TextField>(find.byType(TextField))) {
        expect(f.enabled, isFalse, reason: '$what: ${f.decoration?.hintText}');
      }
      for (final c in tester.widgetList<Checkbox>(find.byType(Checkbox))) {
        expect(c.onChanged, isNull, reason: what);
      }
      for (final b in tester.widgetList<IconButton>(find.byType(IconButton))) {
        expect(b.onPressed, isNull, reason: what);
      }
      for (final c in tester.widgetList<InputChip>(find.byType(InputChip))) {
        expect(c.onDeleted, isNull, reason: what);
      }
    }

    expectDisabled('column');
    expect(
      tester
          .widget<SelectBox<ColumnGeneration>>(
            find.byType(SelectBox<ColumnGeneration>),
          )
          .onChanged,
      isNull,
    );
    editorOf(container).select((kind: .tableIndex, index: 0));
    await tester.pumpAndSettle();
    expectDisabled('index');
    editorOf(container).select(null);
    await tester.pumpAndSettle();
    expectDisabled('table');
  });

  testWidgets('a rename request gives the name the keyboard, its text '
      'selected', (tester) async {
    final container = await pumpForm(tester);
    container
        .read(workspaceProvider.notifier)
        .requestStructure(sqlite, 'orders', const RenameStructureItem(null));
    await tester.pumpAndSettle();
    final name = fieldOf(tester, 'Name');
    expect(name.focusNode!.hasFocus, isTrue);
    expect(
      name.controller!.selection,
      const TextSelection(baseOffset: 0, extentOffset: 6),
    );
    expect(stateOf(container).renaming, isFalse);
  });

  for (final (width, above) in [(300.0, true), (600.0, false)]) {
    testWidgets('a ${width.toInt()} pixel wide form puts the labels '
        '${above ? 'above' : 'beside'} the fields', (tester) async {
      await pumpForm(tester, width: width);
      final label = tester.getRect(find.text('Name'));
      final box = tester.getRect(field('Name'));
      if (above) {
        expect(label.bottom, lessThanOrEqualTo(box.top));
        expect(box.width, greaterThan(width / 2));
      } else {
        expect(label.right, lessThanOrEqualTo(box.left));
        expect(label.top, lessThan(box.bottom));
      }
    });
  }
}

StructureEditorNotifier editorOf(ProviderContainer container) =>
    container.read(structureEditorProvider(_tabOf(container).id).notifier);

StructureEditorState stateOf(ProviderContainer container) =>
    container.read(structureEditorProvider(_tabOf(container).id));

StructureTab _tabOf(ProviderContainer container) =>
    container.read(workspaceProvider).tabs.whereType<StructureTab>().single;
