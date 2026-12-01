import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/features/results/result_side_panel.dart';
import 'package:rosebase/features/results/value_viewer.dart';
import 'package:rosebase/grid/cell_editor.dart';
import 'package:rosebase/grid/grid_selection.dart';
import 'package:rosebase/core/temporal.dart';
import 'package:rosebase/grid/grid_style.dart';
import 'package:rosebase/grid/temporal_picker.dart';

/// [columns] columns named `c0`…, row r of column c holds `r:c`; the
/// last column is null.
class _Table implements TableData {
  _Table(this.columnCount);

  final int columnCount;

  @override
  int get rowCount => 3;

  @override
  List<ColumnSpec> get columns => [
    for (var i = 0; i < columnCount; i++)
      ColumnSpec(name: 'c$i', kind: ColumnKind.text, nullable: true),
  ];

  @override
  bool isNull(int row, int column) => column == columnCount - 1;

  @override
  String format(int row, int column) => '$row:$column';
}

/// One row: a JSON object, text that only starts like one, plain text.
class _Values implements TableData {
  static const values = ['{"a":"b","n":1}', '{not json', 'plain'];

  @override
  int get rowCount => 1;

  @override
  List<ColumnSpec> get columns => [
    for (var i = 0; i < values.length; i++)
      ColumnSpec(name: 'v$i', kind: ColumnKind.text),
  ];

  @override
  bool isNull(int row, int column) => false;

  @override
  String format(int row, int column) => values[column];
}

void main() {
  Future<List<Object>> pumpPanel(
    WidgetTester tester, {
    required CellPosition? cell,
    SidePanelTab tab = SidePanelTab.record,
    int columns = 4,
    double? headerHeight,
    CellEditing? editing,
  }) async {
    final events = <Object>[];
    Widget panel(CellPosition? cell, SidePanelTab tab) => MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 380,
            height: 400,
            child: StatefulBuilder(
              builder: (context, setState) => ResultSidePanel(
                data: _Table(columns),
                cell: cell,
                tab: tab,
                headerHeight: headerHeight,
                editing: editing,
                onTab: (t) {
                  events.add(t);
                  setState(() => tab = t);
                },
                onSelectColumn: (column, {required keyboard}) {
                  events.add((column, keyboard));
                  setState(() => cell = (row: cell!.row, column: column));
                },
                onClose: () => events.add('close'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(panel(cell, tab));
    await tester.pumpAndSettle();
    return events;
  }

  testWidgets('the record shows every column of the current row', (
    tester,
  ) async {
    await pumpPanel(tester, cell: (row: 1, column: 0));
    for (final name in ['c0', 'c1', 'c2', 'c3']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('1:0'), findsOneWidget);
    expect(find.text('1:2'), findsOneWidget);
    expect(find.text('<null>'), findsOneWidget);
    expect(find.text('0:0'), findsNothing);
  });

  testWidgets('a field of the record selects its column', (tester) async {
    final events = await pumpPanel(tester, cell: (row: 1, column: 0));
    await tester.tap(find.text('1:2'));
    await tester.pump();
    expect(events, [(2, true)]);
  });

  testWidgets('the current field opens in the Value tab', (tester) async {
    final events = await pumpPanel(tester, cell: (row: 1, column: 1));
    expect(find.byTooltip('Open in the Value tab'), findsOneWidget);
    await tester.tap(find.byTooltip('Open in the Value tab'));
    await tester.pumpAndSettle();
    expect(events, [SidePanelTab.value]);
    expect(find.byType(ValueViewer), findsOneWidget);
    expect(find.byType(RecordView), findsNothing);
  });

  testWidgets('the tabs switch between the record and the value', (
    tester,
  ) async {
    final events = await pumpPanel(
      tester,
      cell: (row: 1, column: 1),
      tab: SidePanelTab.value,
    );
    expect(find.byType(ValueViewer), findsOneWidget);
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    expect(events, [SidePanelTab.record]);
    expect(find.byType(RecordView), findsOneWidget);
  });

  testWidgets('the current field is scrolled into view', (tester) async {
    await pumpPanel(tester, cell: (row: 0, column: 40), columns: 60);
    final field = find.text('0:40');
    expect(field, findsOneWidget);
    final rect = tester.getRect(field);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(400));
  });

  testWidgets('asks for a selection without a cell', (tester) async {
    await pumpPanel(tester, cell: null);
    expect(find.text('Select a cell'), findsOneWidget);
  });

  testWidgets('the header ends where the grid\'s header ends, the close '
      'button at its right', (tester) async {
    final height = GridStyle.headerHeightFor(15);
    final events = await pumpPanel(
      tester,
      cell: (row: 0, column: 0),
      headerHeight: height,
    );
    expect(tester.getRect(find.byType(Divider).first).bottom, height);
    final close = tester.getRect(find.byIcon(Icons.close));
    expect(close.right, greaterThan(380 - 16));
    await tester.tap(find.byIcon(Icons.close));
    expect(events, ['close']);
  });

  testWidgets('a JSON field is coloured as in the Value tab, other text '
      'is not', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecordView(
            data: _Values(),
            cell: (row: 0, column: 2),
            onSelectColumn: (_, {required keyboard}) {},
          ),
        ),
      ),
    );
    Set<Color?> colors(String text) {
      final span = tester
          .widget<RichText>(
            find.byWidgetPredicate(
              (w) => w is RichText && w.text.toPlainText() == text,
            ),
          )
          .text;
      final found = <Color?>{};
      span.visitChildren((s) {
        if (s is TextSpan && (s.text?.trim().isNotEmpty ?? false)) {
          found.add(s.style?.color);
        }
        return true;
      });
      return found;
    }

    expect(colors('{"a":"b","n":1}').length, greaterThanOrEqualTo(3));
    expect(colors('{not json').length, lessThanOrEqualTo(1));
    expect(colors('plain').length, lessThanOrEqualTo(1));
  });

  group('editing a field', () {
    late List<(CellPosition, String?)> written;
    CellEditing editing({TemporalKind? kind}) {
      written = [];
      return CellEditing(
        setValue: (cell, value) => written.add((cell, value)),
        canEdit: (cell) => cell.column != 1,
        temporalKind: (_) => kind,
      );
    }

    TextField editor(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));

    testWidgets('a click edits the field in the cell editor, the grid '
        'keeping the selection but not the keyboard; Enter writes the value '
        'and gives the grid the keyboard', (tester) async {
      final events = await pumpPanel(
        tester,
        cell: (row: 1, column: 0),
        editing: editing(),
      );
      await tester.tap(find.text('1:2'));
      await tester.pumpAndSettle();
      expect(find.byType(CellEditor), findsOneWidget);
      expect(editor(tester).controller!.text, '1:2');
      expect(editor(tester).focusNode!.hasFocus, isTrue);

      await tester.enterText(find.byType(TextField), 'x');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(written, [((row: 1, column: 2), 'x')]);
      expect(events, [(2, false), (2, true)]);
      expect(find.byType(CellEditor), findsNothing);
    });

    testWidgets('Escape leaves the value as it was', (tester) async {
      await pumpPanel(tester, cell: (row: 1, column: 0), editing: editing());
      await tester.tap(find.text('1:0'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'x');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(written, isEmpty);
      expect(find.byType(CellEditor), findsNothing);
    });

    testWidgets('a NULL left empty stays NULL', (tester) async {
      await pumpPanel(tester, cell: (row: 0, column: 0), editing: editing());
      await tester.tap(find.text('<null>'));
      await tester.pumpAndSettle();
      expect(editor(tester).controller!.text, '');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(written, [((row: 0, column: 3), null)]);
    });

    testWidgets('Tab writes the value and edits the next field', (
      tester,
    ) async {
      await pumpPanel(tester, cell: (row: 1, column: 0), editing: editing());
      await tester.tap(find.text('1:2'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'x');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(written, [((row: 1, column: 2), 'x')]);
      expect(editor(tester).controller!.text, '');
    });

    testWidgets('a field that cannot be edited only selects its column', (
      tester,
    ) async {
      final events = await pumpPanel(
        tester,
        cell: (row: 1, column: 0),
        editing: editing(),
      );
      await tester.tap(find.text('1:1'));
      await tester.pumpAndSettle();
      expect(find.byType(CellEditor), findsNothing);
      expect(events, [(1, true)]);
    });

    testWidgets('a date field opens with the picker', (tester) async {
      await pumpPanel(
        tester,
        cell: (row: 1, column: 0),
        editing: editing(kind: TemporalKind.date),
      );
      await tester.tap(find.text('1:0'));
      await tester.pumpAndSettle();
      expect(find.byType(TemporalPicker), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TemporalPicker), findsNothing);
      expect(find.byType(CellEditor), findsOneWidget);
    });

    testWidgets('the fields are read-only without editing', (tester) async {
      await pumpPanel(tester, cell: (row: 1, column: 0));
      await tester.tap(find.text('1:2'));
      await tester.pumpAndSettle();
      expect(find.byType(CellEditor), findsNothing);
    });
  });
}
