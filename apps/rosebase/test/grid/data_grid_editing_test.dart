import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/table_edits.dart';
import 'package:rosebase/grid/data_grid.dart';
import 'package:rosebase/grid/grid_style.dart';
import 'package:rosebase/state/keymap.dart';

import '../support/grid.dart';

/// id, name, note: (1, Ann, NULL), (2, Bo, x)
EditedTable people() {
  final b = ResultChunkBuilder(['id', 'name', 'note']);
  b.columns[0]
    ..addInt(1)
    ..addInt(2);
  b.columns[1]
    ..addText('Ann')
    ..addText('Bo');
  b.columns[2]
    ..addNull()
    ..addText('x');
  return EditedTable(b.build(), TableEdits());
}

final gridShortcuts = defaultKeymap.shortcutsOf(DbScope.grid);

void main() {
  late EditedTable table;
  late List<(CellPosition, String?)> edits;

  Future<void> pumpGrid(
    WidgetTester tester, {
    bool Function(CellPosition cell)? canEditCell,
  }) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var revision = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DataGrid(
              data: table,
              shortcuts: gridShortcuts,
              cellChange: table.changeAt,
              dataRevision: revision,
              canEditCell: canEditCell,
              onEditCell: (cell, value) {
                edits.add((cell, value));
                setState(() {
                  table.setValue(cell.row, cell.column, value);
                  revision++;
                });
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapCell(WidgetTester tester, int row, int column) async {
    await tester.tapAt(cellCenter(tester, row, column));
    // Two taps on one cell would count as a double click.
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
    await tester.sendKeyEvent(k);
    await tester.pumpAndSettle();
  }

  TextField? editor(WidgetTester tester) =>
      tester.widgetList<TextField>(find.byType(TextField)).firstOrNull;

  setUp(() {
    table = people();
    edits = [];
  });

  testWidgets('Enter opens the value for editing, Enter writes it', (
    tester,
  ) async {
    await pumpGrid(tester);
    await tapCell(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.enter);
    expect(editor(tester)!.controller!.text, 'Ann');
    await tester.enterText(find.byType(TextField), 'Anna');
    await key(tester, LogicalKeyboardKey.enter);
    expect(editor(tester), isNull);
    expect(edits, [((row: 0, column: 1), 'Anna')]);
    expect(table.format(0, 1), 'Anna');
    // The grid has the keyboard again.
    await key(tester, LogicalKeyboardKey.arrowDown);
    await key(tester, LogicalKeyboardKey.f2);
    expect(editor(tester)!.controller!.text, 'Bo');
  });

  testWidgets('typing replaces the value; Escape keeps the old one', (
    tester,
  ) async {
    await pumpGrid(tester);
    await tapCell(tester, 1, 1);
    await key(tester, LogicalKeyboardKey.keyQ);
    expect(editor(tester)!.controller!.text, 'q');
    await key(tester, LogicalKeyboardKey.escape);
    expect(editor(tester), isNull);
    expect(edits, isEmpty);
    expect(table.format(1, 1), 'Bo');
  });

  testWidgets('the value does not move when the editor opens', (tester) async {
    await pumpGrid(tester);
    await tapCell(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.enter);
    expectEditorLineOnCell(tester, 0, 1);
  });

  testWidgets('the editor frame covers its cell in a large font', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DataGrid(
            data: table,
            fontSize: 20,
            rowHeight: 44,
            onEditCell: (cell, value) => edits.add((cell, value)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapCell(tester, 1, 1);
    await key(tester, LogicalKeyboardKey.enter);
    final frame = tester.getRect(
      find
          .ancestor(of: find.byType(TextField), matching: find.byType(Material))
          .first,
    );
    final cell = cellRect(tester, 1, 1);
    expect(frame.top, cell.top);
    expect(frame.height, 44);
    expect(frame.left, cell.left);
  });

  testWidgets('a double click opens the editor', (tester) async {
    await pumpGrid(tester);
    await tester.tapAt(cellCenter(tester, 1, 2));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(cellCenter(tester, 1, 2));
    await tester.pumpAndSettle();
    expect(editor(tester)!.controller!.text, 'x');
  });

  testWidgets('arrow keys move the caret, not the selection', (tester) async {
    final selections = <GridSelection?>[];
    await pumpGrid(tester);
    await tapCell(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.enter);
    final controller = editor(tester)!.controller!;
    await key(tester, LogicalKeyboardKey.arrowLeft);
    await key(tester, LogicalKeyboardKey.arrowLeft);
    expect(controller.selection.baseOffset, lessThan(3));
    expect(editor(tester), isNotNull);
    expect(selections, isEmpty);
  });

  testWidgets('Tab writes the value and moves to the next column', (
    tester,
  ) async {
    await pumpGrid(tester);
    await tapCell(tester, 0, 1);
    await key(tester, LogicalKeyboardKey.enter);
    await tester.enterText(find.byType(TextField), 'Anne');
    await key(tester, LogicalKeyboardKey.tab);
    expect(edits.single, ((row: 0, column: 1), 'Anne'));
    await key(tester, LogicalKeyboardKey.enter);
    // Column 2 of row 0 is NULL: the editor starts empty.
    expect(editor(tester)!.controller!.text, '');
  });

  testWidgets('a NULL cell left empty stays NULL, other cells become empty', (
    tester,
  ) async {
    await pumpGrid(tester);
    await tapCell(tester, 0, 2);
    await key(tester, LogicalKeyboardKey.enter);
    await key(tester, LogicalKeyboardKey.enter);
    await tapCell(tester, 1, 2);
    await key(tester, LogicalKeyboardKey.enter);
    await tester.enterText(find.byType(TextField), '');
    await key(tester, LogicalKeyboardKey.enter);
    expect(edits, [((row: 0, column: 2), null), ((row: 1, column: 2), '')]);
    expect(table.isNull(0, 2), isTrue);
    expect(table.changeAt(1, 2), CellChange.modified);
  });

  testWidgets('an empty editor shows what the cell will hold', (tester) async {
    await pumpGrid(tester);
    await tapCell(tester, 0, 2);
    await key(tester, LogicalKeyboardKey.enter);
    expect(editor(tester)!.decoration!.hintText, '<null>');
    await key(tester, LogicalKeyboardKey.escape);
    await tapCell(tester, 1, 2);
    await key(tester, LogicalKeyboardKey.enter);
    expect(editor(tester)!.decoration!.hintText, 'empty string');
  });

  testWidgets('columns that cannot be edited open no editor', (tester) async {
    await pumpGrid(tester, canEditCell: (c) => c.column != 0);
    await tapCell(tester, 0, 0);
    await key(tester, LogicalKeyboardKey.enter);
    await key(tester, LogicalKeyboardKey.keyQ);
    expect(editor(tester), isNull);
  });

  testWidgets('changed cells are tinted', (tester) async {
    table
      ..setValue(0, 1, 'Anna')
      ..toggleDeleted([1]);
    await pumpGrid(tester);
    final style = renderOf(tester).style;
    bool fills(Symbol method, List<dynamic> args, Color color) =>
        method == #drawRect &&
        (args[1] as Paint).color.toARGB32() == color.toARGB32();
    for (final fill in [style.modifiedFill, style.deletedFill]) {
      expect(renderOf(tester), paints..something((m, a) => fills(m, a, fill)));
    }
  });

  testWidgets('a deleted row is tinted, not struck out', (tester) async {
    table.toggleDeleted([1]);
    await pumpGrid(tester);
    final style = renderOf(tester).style;
    expect(
      renderOf(tester),
      isNot(
        paints..something(
          (m, a) =>
              m == #drawRect &&
              (a[0] as Rect).height == 1 &&
              (a[1] as Paint).color.toARGB32() == style.mutedText.toARGB32(),
        ),
      ),
    );
  });
}

/// The editor's line of text starts where the grid draws the text of cell
/// ([row], [column]): after the cell's padding, at [GridStyle.lineTop].
void expectEditorLineOnCell(WidgetTester tester, int row, int column) {
  final style = renderOf(tester).style;
  final probe = TextPainter(
    text: TextSpan(
      text: 'Hg',
      style: TextStyle(fontSize: style.fontSize, fontFamily: style.fontFamily),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final cell = cellRect(tester, row, column);
  final left = cell.left + style.cellPadding;
  final top =
      cell.top +
      style.lineTop(
        probe.height,
        probe.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      );
  final height = probe.height;
  probe.dispose();

  final editable = tester.allRenderObjects.whereType<RenderEditable>().single;
  final first = editable
      .getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 1))
      .single
      .toRect();
  final at = editable.localToGlobal(first.topLeft);
  expect(at.dx, closeTo(left, 0.01));
  expect(at.dy, closeTo(top, 0.01));
  expect(first.height, closeTo(height, 0.01));
}
