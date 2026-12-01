import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/tsv.dart';

class _Grid implements TableData {
  _Grid(this.cells);

  final List<List<String?>> cells;

  @override
  int get rowCount => cells.length;

  @override
  List<ColumnSpec> get columns => [
    for (var c = 0; c < cells.first.length; c++)
      ColumnSpec(name: 'col$c', kind: ColumnKind.text),
  ];

  @override
  bool isNull(int row, int column) => cells[row][column] == null;

  @override
  String format(int row, int column) => cells[row][column]!;
}

void main() {
  final data = _Grid([
    ['a', 'b', 'c'],
    ['d', null, 'f'],
    ['g', 'h', 'i'],
  ]);

  TsvCopy copy({
    int firstRow = 0,
    int lastRow = 2,
    int firstColumn = 0,
    int lastColumn = 2,
    bool includeHeader = false,
    int maxCells = 1000000,
  }) => copyAsTsv(
    data,
    firstRow: firstRow,
    lastRow: lastRow,
    firstColumn: firstColumn,
    lastColumn: lastColumn,
    includeHeader: includeHeader,
    maxCells: maxCells,
  );

  test('copies a range as tab-separated lines; NULL is empty', () {
    final result = copy(firstRow: 1, lastColumn: 1);
    expect(result.text, 'd\t\ng\th\n');
    expect((result.rows, result.columns, result.truncated), (2, 2, false));
  });

  test('a header line is optional', () {
    expect(
      copy(lastRow: 0, includeHeader: true).text,
      'col0\tcol1\tcol2\na\tb\tc\n',
    );
  });

  test('values with tabs, line breaks or quotes are quoted', () {
    final tricky = _Grid([
      ['tab\there', 'two\nlines', 'say "hi"', 'plain'],
    ]);
    final result = copyAsTsv(
      tricky,
      firstRow: 0,
      lastRow: 0,
      firstColumn: 0,
      lastColumn: 3,
    );
    expect(result.text, '"tab\there"\t"two\nlines"\t"say ""hi"""\tplain\n');
  });

  test('a range over the limit is cut to its first rows', () {
    final result = copy(maxCells: 7);
    expect(result.rows, 2);
    expect(result.requestedRows, 3);
    expect(result.truncated, isTrue);
    expect(result.text, 'a\tb\tc\nd\t\tf\n');
  });

  test('at least one row is copied even if it alone is over the limit', () {
    expect(copy(maxCells: 1).rows, 1);
  });
}
