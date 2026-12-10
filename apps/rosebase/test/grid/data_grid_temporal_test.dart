import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/grid/cell_editor.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/temporal_picker.dart';

import '../support/grid.dart';

/// name, day (date), at (timestamp), clock (time).
EditedTable events() {
  final b = ResultChunkBuilder(['name', 'day', 'at', 'clock']);
  b.columns[0].addText('launch');
  b.columns[1].addText('2024-03-10');
  b.columns[2].addText('2024-03-10 08:30:00.25+03');
  b.columns[3].addText('23:59:59');
  return EditedTable(b.build(), TableEdits());
}

const _kinds = [
  null,
  TemporalKind.date,
  TemporalKind.dateTime,
  TemporalKind.time,
];

void main() {
  late EditedTable table;
  late List<(CellPosition, String?)> edits;

  Future<void> pumpGrid(
    WidgetTester tester, {
    double scale = 1,
    Size size = const Size(1000, 700),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => UiScale(scale: scale, child: child!),
        home: Scaffold(
          body: DataGrid(
            data: table,
            temporalKind: (cell) => _kinds[cell.column],
            onEditCell: (cell, value) => edits.add((cell, value)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, int row, int column) async {
    await tester.tapAt(cellCenter(tester, row, column));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
    await tester.sendKeyEvent(k);
    await tester.pumpAndSettle();
  }

  Finder cellEditor() => find.byWidgetPredicate(
    (w) => w is TextField && w.focusNode?.debugLabel == 'Cell editor',
  );

  String? editorText(WidgetTester tester) =>
      tester.widgetList<TextField>(cellEditor()).firstOrNull?.controller?.text;

  Finder inPicker(Finder finder) =>
      find.descendant(of: find.byType(TemporalPicker), matching: finder);

  Finder calendar() => inPicker(find.byTooltip('Next month'));

  setUp(() {
    table = events();
    edits = [];
  });

  testWidgets('a date picked in the calendar is written on Enter', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    expect(calendar(), findsOneWidget);
    await tester.tap(inPicker(find.text('21')));
    await tester.pumpAndSettle();
    expect(editorText(tester), '2024-03-21');
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.byType(TemporalPicker), findsNothing);
    expect(edits, [((row: 0, column: 1), '2024-03-21')]);
  });

  testWidgets('Escape closes the picker, the value is then typed', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TemporalPicker), findsNothing);
    expect(editorText(tester), '2024-03-10');
    await tester.enterText(cellEditor(), '2025-01-01');
    await key(tester, LogicalKeyboardKey.enter);
    expect(edits, [((row: 0, column: 1), '2025-01-01')]);
  });

  testWidgets('a second Escape cancels the edit', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.escape);
    await key(tester, LogicalKeyboardKey.escape);
    expect(cellEditor(), findsNothing);
    expect(edits, isEmpty);
  });

  testWidgets('the close button keeps the editor and the keyboard', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await tester.tap(inPicker(find.byIcon(Icons.close)));
    await tester.pumpAndSettle();
    expect(find.byType(TemporalPicker), findsNothing);
    expect(editorText(tester), '2024-03-10');
    expect(tester.binding.focusManager.primaryFocus?.debugLabel, 'Cell editor');
  });

  testWidgets('Alt+Down and the editor icon open the picker again', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.escape);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.byType(TemporalPicker), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TemporalPicker), findsNothing);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(TemporalPicker), findsOneWidget);
    expect(cellEditor(), findsOneWidget);
  });

  testWidgets('typing into a date cell opens no picker', (tester) async {
    await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 0, 1));
    await tester.pump(const Duration(milliseconds: 400));
    await key(tester, LogicalKeyboardKey.digit2);
    expect(editorText(tester), '2');
    expect(find.byType(TemporalPicker), findsNothing);
  });

  testWidgets('other columns have no picker', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 0);
    expect(editorText(tester), 'launch');
    expect(find.byType(TemporalPicker), findsNothing);
    expect(find.byIcon(Icons.calendar_today_outlined), findsNothing);
  });

  testWidgets('the time keeps its fraction and zone and wraps around', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 2);
    expect(calendar(), findsOneWidget);
    await tester.tap(inPicker(find.byKey(const ValueKey('up'))).first);
    await tester.pumpAndSettle();
    expect(editorText(tester), '2024-03-10 09:30:00.25+03');
    await tester.tap(inPicker(find.text('11')));
    await tester.pumpAndSettle();
    expect(editorText(tester), '2024-03-11 09:30:00.25+03');

    await key(tester, LogicalKeyboardKey.enter);
    await tester.tapAt(cellCenter(tester, 0, 3));
    await tester.pump(const Duration(milliseconds: 400));
    await key(tester, LogicalKeyboardKey.enter);
    expect(calendar(), findsNothing);
    await tester.tap(inPicker(find.byKey(const ValueKey('up'))).last);
    await tester.pumpAndSettle();
    expect(editorText(tester), '23:59:00');
  });

  testWidgets('the arrows change the month shown, not the value', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await tester.tap(inPicker(find.byTooltip('Next month')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('April 2024')), findsOneWidget);
    await tester.tap(inPicker(find.byTooltip('Previous year')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('April 2023')), findsOneWidget);
    expect(editorText(tester), '2024-03-10');
    // April 2023 shows the first days of May after its 30th.
    await tester.tap(inPicker(find.text('6')).last);
    await tester.pumpAndSettle();
    expect(editorText(tester), '2023-05-06');
    expect(inPicker(find.text('May 2023')), findsOneWidget);
  });

  testWidgets('hovering a picker button shows its tooltip', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    final mouse = await tester.createGesture(kind: .mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      tester.getCenter(inPicker(find.byTooltip('Next month'))),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Next month'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the mouse wheel over the calendar changes the month', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    final pointer = TestPointer(1, .mouse);
    final at = tester.getCenter(inPicker(find.text('20')));
    await tester.sendEventToBinding(pointer.hover(at));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 20)));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('April 2024')), findsOneWidget);
    expect(editorText(tester), '2024-03-10');
  });

  Finder timeField(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.focusNode?.debugLabel == label,
  );

  String? focused(WidgetTester tester) =>
      tester.binding.focusManager.primaryFocus?.debugLabel;

  group('the calendar from the keyboard', () {
    Future<void> shiftKey(WidgetTester tester, LogicalKeyboardKey k) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(k);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
    }

    testWidgets('Down goes into it, the arrows walk the days and Enter '
        'takes one, ending the edit', (tester) async {
      await pumpGrid(tester);
      await open(tester, 0, 1);
      expect(focused(tester), 'Cell editor');
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(focused(tester), 'Calendar');
      // From 10 March 2024: a week on, a day back, two days on.
      await key(tester, LogicalKeyboardKey.arrowDown);
      await key(tester, LogicalKeyboardKey.arrowLeft);
      await key(tester, LogicalKeyboardKey.arrowRight);
      await key(tester, LogicalKeyboardKey.arrowRight);
      expect(editorText(tester), '2024-03-10', reason: 'only Enter takes it');
      await key(tester, LogicalKeyboardKey.enter);
      expect(cellEditor(), findsNothing);
      expect(edits, [((row: 0, column: 1), '2024-03-18')]);
    });

    testWidgets('pages turn a month, or a year with Shift; Home and End go '
        'to the ends of the month', (tester) async {
      await pumpGrid(tester);
      await open(tester, 0, 1);
      await key(tester, LogicalKeyboardKey.arrowDown);
      await key(tester, LogicalKeyboardKey.pageDown);
      expect(inPicker(find.text('April 2024')), findsOneWidget);
      await shiftKey(tester, LogicalKeyboardKey.pageUp);
      expect(inPicker(find.text('April 2023')), findsOneWidget);
      await key(tester, LogicalKeyboardKey.end);
      await key(tester, LogicalKeyboardKey.space);
      expect(editorText(tester), '2023-04-30');
      expect(focused(tester), 'Calendar', reason: 'Space keeps the keyboard');
      await key(tester, LogicalKeyboardKey.home);
      await key(tester, LogicalKeyboardKey.enter);
      expect(edits, [((row: 0, column: 1), '2023-04-01')]);
    });

    testWidgets('Escape gives the keyboard back to the cell', (tester) async {
      await pumpGrid(tester);
      await open(tester, 0, 1);
      await key(tester, LogicalKeyboardKey.arrowDown);
      await key(tester, LogicalKeyboardKey.arrowRight);
      await key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(TemporalPicker), findsNothing);
      expect(focused(tester), 'Cell editor');
      expect(editorText(tester), '2024-03-10');
      expect(edits, isEmpty);
    });

    testWidgets('Alt+Down opens the picker with the keyboard in it', (
      tester,
    ) async {
      await pumpGrid(tester);
      await open(tester, 0, 1);
      await key(tester, LogicalKeyboardKey.escape);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(focused(tester), 'Calendar');
    });

    testWidgets('Tab goes on to the time and Shift+Tab comes back', (
      tester,
    ) async {
      await pumpGrid(tester);
      await open(tester, 0, 2);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(focused(tester), 'Calendar');
      await key(tester, LogicalKeyboardKey.tab);
      expect(focused(tester), 'Hours');
      await shiftKey(tester, LogicalKeyboardKey.tab);
      expect(focused(tester), 'Calendar');
      await key(tester, LogicalKeyboardKey.arrowRight);
      await key(tester, LogicalKeyboardKey.enter);
      expect(edits, [((row: 0, column: 2), '2024-03-11 08:30:00.25+03')]);
    });

    testWidgets('a time cell sends the keyboard to its hours', (tester) async {
      await pumpGrid(tester);
      await open(tester, 0, 3);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(focused(tester), 'Hours');
    });
  });

  testWidgets('the time is typed into its fields', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 2);
    await tester.tap(timeField('Hours'));
    await tester.pumpAndSettle();
    expect(focused(tester), 'Hours');
    expect(cellEditor(), findsOneWidget);
    await tester.enterText(timeField('Hours'), '7');
    await tester.pumpAndSettle();
    expect(editorText(tester), '2024-03-10 07:30:00.25+03');
    await key(tester, LogicalKeyboardKey.arrowUp);
    expect(editorText(tester), '2024-03-10 08:30:00.25+03');
    await key(tester, LogicalKeyboardKey.tab);
    expect(focused(tester), 'Minutes');
    await tester.enterText(timeField('Minutes'), '75');
    await tester.pumpAndSettle();
    expect(editorText(tester), '2024-03-10 08:30:00.25+03');
    await tester.enterText(timeField('Minutes'), '45');
    await tester.pumpAndSettle();
    await key(tester, LogicalKeyboardKey.enter);
    expect(cellEditor(), findsNothing);
    expect(edits, [((row: 0, column: 2), '2024-03-10 08:45:00.25+03')]);
  });

  testWidgets('Escape in a time field gives the keyboard back to the editor', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 3);
    await tester.tap(timeField('Seconds'));
    await tester.pumpAndSettle();
    await key(tester, LogicalKeyboardKey.escape);
    expect(find.byType(TemporalPicker), findsNothing);
    expect(focused(tester), 'Cell editor');
    expect(editorText(tester), '23:59:59');
  });

  testWidgets('the title goes up to months and years, a click comes back', (
    tester,
  ) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    await tester.tap(inPicker(find.text('March 2024')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('2024')), findsOneWidget);
    await tester.tap(inPicker(find.text('Jul')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('July 2024')), findsOneWidget);
    expect(editorText(tester), '2024-03-10');

    await tester.tap(inPicker(find.text('July 2024')));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.text('2024')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('2016 – 2027')), findsOneWidget);
    await tester.tap(inPicker(find.byTooltip('Earlier years')));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.text('2009')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('2009')), findsOneWidget);
    await tester.tap(inPicker(find.text('Feb')));
    await tester.pumpAndSettle();
    expect(inPicker(find.text('February 2009')), findsOneWidget);
    // February 2009 starts on a Sunday: March's first days follow it.
    await tester.tap(inPicker(find.text('14')).first);
    await tester.pumpAndSettle();
    expect(editorText(tester), '2009-02-14');
  });

  testWidgets('the title keeps its size in every view', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    Rect title(String text) => tester.getRect(
      find
          .ancestor(
            of: inPicker(find.text(text)),
            matching: find.byType(InkWell),
          )
          .first,
    );
    final days = title('March 2024');
    final yearArrow = tester.getCenter(
      inPicker(find.byIcon(Icons.keyboard_double_arrow_left)),
    );
    await tester.tap(inPicker(find.text('March 2024')));
    await tester.pumpAndSettle();
    expect(title('2024'), days);
    // The year arrows keep their room in the other views, without answering.
    await tester.tapAt(yearArrow);
    await tester.pumpAndSettle();
    expect(inPicker(find.text('2024')), findsOneWidget);
    await tester.tap(inPicker(find.text('2024')));
    await tester.pumpAndSettle();
    expect(title('2016 – 2027'), days);
  });

  testWidgets('a typed date moves the calendar to its month', (tester) async {
    await pumpGrid(tester);
    await open(tester, 0, 1);
    expect(inPicker(find.text('March 2024')), findsOneWidget);
    await tester.enterText(cellEditor(), '2023-11-05');
    await tester.pumpAndSettle();
    expect(inPicker(find.text('November 2023')), findsOneWidget);
    expect(find.byType(TemporalPicker), findsOneWidget);
  });

  Rect editorFrame(WidgetTester tester) => tester.getRect(
    find.ancestor(of: cellEditor(), matching: find.byType(Material)).first,
  );

  double editorScroll(WidgetTester tester) => tester
      .state<EditableTextState>(
        find.descendant(of: cellEditor(), matching: find.byType(EditableText)),
      )
      .renderEditable
      .offset
      .pixels;

  testWidgets('in a wide column the editor keeps the column width', (
    tester,
  ) async {
    final b = ResultChunkBuilder([
      'name',
      'the_day_of_the_launch_in_local_time',
    ]);
    b.columns[0].addText('launch');
    b.columns[1].addText('2024-03-10');
    table = EditedTable(b.build(), TableEdits());
    await pumpGrid(tester);
    await open(tester, 0, 1);
    expect(find.byType(TemporalPicker), findsOneWidget);
    final cell = cellRect(tester, 0, 1);
    expect(editorFrame(tester).width, cell.width);
  });

  testWidgets(
    'in a narrowed column the editor widens to show the whole value',
    (tester) async {
      await pumpGrid(tester);
      final gesture = await tester.startGesture(
        headerEdge(tester, 2),
        kind: .mouse,
      );
      await gesture.moveBy(const Offset(-80, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      await open(tester, 0, 2);
      final cell = cellRect(tester, 0, 2);
      final frame = editorFrame(tester);
      expect(frame.width, greaterThan(cell.width));
      expect(frame.left, cell.left);
      expect(frame.height, cell.height);
      expect(editorScroll(tester), 0);
    },
  );

  testWidgets('the picker sits under the editor at any scale', (tester) async {
    await pumpGrid(tester, scale: 1.5);
    await open(tester, 0, 1);
    final editor = editorFrame(tester);
    final picker = tester.getRect(find.byType(TemporalPicker));
    expect(picker.left, closeTo(editor.left, 0.5));
    expect(picker.top, closeTo(editor.bottom + 2 * 1.5, 0.5));
  });

  testWidgets('without room under the editor the picker opens above it', (
    tester,
  ) async {
    final b = ResultChunkBuilder(['name', 'day']);
    for (var r = 0; r < 20; r++) {
      b.columns[0].addText('row $r');
      b.columns[1].addText('2024-03-${(r + 1).toString().padLeft(2, '0')}');
    }
    table = EditedTable(b.build(), TableEdits());
    await pumpGrid(tester);
    await open(tester, 19, 1);
    final editor = editorFrame(tester);
    final picker = tester.getRect(find.byType(TemporalPicker));
    expect(picker.bottom, closeTo(editor.top - 2, 0.5));
    expect(picker.left, closeTo(editor.left, 0.5));
  });

  testWidgets('a date or time column is as wide as its editor needs', (
    tester,
  ) async {
    await pumpGrid(tester);
    for (final column in [1, 2, 3]) {
      await open(tester, 0, column);
      expect(
        tester.getRect(find.byType(CellEditor)).width,
        lessThanOrEqualTo(cellRect(tester, 0, column).width),
        reason: 'column $column',
      );
      await key(tester, LogicalKeyboardKey.escape);
      await key(tester, LogicalKeyboardKey.escape);
    }
  });

  testWidgets('a column found to hold dates later widens for its editor', (
    tester,
  ) async {
    TemporalKind? Function(CellPosition) kinds = (_) => null;
    Widget grid() => MaterialApp(
      home: Scaffold(
        body: DataGrid(
          data: table,
          temporalKind: (cell) => kinds(cell),
          onEditCell: (cell, value) => edits.add((cell, value)),
        ),
      ),
    );
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(grid());
    await tester.pumpAndSettle();
    final before = cellRect(tester, 0, 2).width;

    kinds = (cell) => _kinds[cell.column];
    await tester.pumpWidget(grid());
    await tester.pumpAndSettle();
    expect(cellRect(tester, 0, 2).width, greaterThan(before));
    await open(tester, 0, 2);
    expect(
      tester.getRect(find.byType(CellEditor)).width,
      lessThanOrEqualTo(cellRect(tester, 0, 2).width),
    );
  });
}
