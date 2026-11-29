import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/core/table_data.dart';
import 'package:wingbase/features/results/value_viewer.dart';
import 'package:wingbase/grid/grid_style.dart';

class _Row implements TableData {
  _Row(this.values);

  final List<String?> values;

  @override
  int get rowCount => 1;

  @override
  List<ColumnSpec> get columns => [
    for (var i = 0; i < values.length; i++)
      ColumnSpec(name: 'col$i', kind: ColumnKind.text, nullable: true),
  ];

  @override
  bool isNull(int row, int column) => values[column] == null;

  @override
  String format(int row, int column) => values[column]!;
}

void main() {
  Future<void> pumpViewer(WidgetTester tester, TableData data, int column) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueViewer(data: data, cell: (row: 0, column: column)),
        ),
      ),
    );
  }

  testWidgets('shows JSON formatted and toggles to raw', (tester) async {
    await pumpViewer(tester, _Row(['{"a":1}']), 0);
    expect(find.text('{\n  "a": 1\n}', findRichText: true), findsOneWidget);
    expect(find.text('col0'), findsOneWidget);
    expect(find.text('7 characters'), findsOneWidget);

    await tester.tap(find.text('Raw'));
    await tester.pump();
    expect(find.text('{"a":1}', findRichText: true), findsOneWidget);
  });

  testWidgets('colours JSON keys and values, formatted and raw', (
    tester,
  ) async {
    Set<Color?> colors() {
      final span = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .textSpan!;
      final found = <Color?>{};
      span.visitChildren((s) {
        if (s is TextSpan && (s.text?.trim().isNotEmpty ?? false)) {
          found.add(s.style?.color);
        }
        return true;
      });
      return found;
    }

    await pumpViewer(tester, _Row(['{"a":"b","n":1,"t":true}']), 0);
    final formatted = colors();
    // Keys, strings, numbers, literals and the punctuation's plain colour.
    expect(formatted.length, greaterThanOrEqualTo(4));

    await tester.tap(find.text('Raw'));
    await tester.pump();
    expect(colors(), formatted);
  });

  testWidgets('shows plain text uncoloured', (tester) async {
    await pumpViewer(tester, _Row(['{not json']), 0);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      '{not json',
    );
  });

  testWidgets('shows the type and row beside the column name', (tester) async {
    await pumpViewer(tester, _Row(['x']), 0);
    final name = tester.getRect(find.text('col0'));
    final subtitle = tester.getRect(find.text('text · row 1'));
    expect(subtitle.left, greaterThan(name.right));
    expect(subtitle.center.dy, closeTo(name.center.dy, 2));
  });

  testWidgets('puts the header\'s buttons at its right end', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 380,
              height: 300,
              child: ValueViewer(
                data: _Row(['{"a":1}']),
                cell: (row: 0, column: 0),
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    final close = tester.getRect(find.byIcon(Icons.close));
    expect(close.right, greaterThan(380 - 16));
    final raw = tester.getRect(find.text('Raw'));
    expect(close.left - raw.right, lessThan(24));
  });

  testWidgets('ends its header line where the grid\'s header ends', (
    tester,
  ) async {
    final height = GridStyle.headerHeightFor(15);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueViewer(
            data: _Row(['x']),
            cell: (row: 0, column: 0),
            headerHeight: height,
          ),
        ),
      ),
    );
    final line = tester.getRect(find.byType(Divider).first);
    expect(line.bottom, height);
  });

  testWidgets('shows NULL for a null cell', (tester) async {
    await pumpViewer(tester, _Row(['x', null]), 1);
    expect(find.text('<null>'), findsOneWidget);
  });

  testWidgets('asks for a selection when there is no cell', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ValueViewer(data: _Row(['x']), cell: null)),
      ),
    );
    expect(find.text('Select a cell'), findsOneWidget);
  });
}
