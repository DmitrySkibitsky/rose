import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/grid/grid_selection.dart';

void main() {
  test('a cell range spans anchor and focus in any direction', () {
    const s = GridSelection(
      anchor: (row: 5, column: 4),
      focus: (row: 2, column: 7),
    );
    expect(s.rowRange(100), (first: 2, last: 5));
    expect(s.columnRange(10), (first: 4, last: 7));
    expect(s.isSingleCell, isFalse);
  });

  test('rows and columns kinds span the other dimension fully', () {
    const rows = GridSelection(
      anchor: (row: 3, column: 1),
      focus: (row: 4, column: 1),
      kind: SelectionKind.rows,
    );
    expect(rows.columnRange(10), (first: 0, last: 9));
    expect(rows.rowRange(100), (first: 3, last: 4));

    const columns = GridSelection(
      anchor: (row: 0, column: 2),
      focus: (row: 0, column: 2),
      kind: SelectionKind.columns,
    );
    expect(columns.rowRange(100), (first: 0, last: 99));
  });

  test('a whole-table selection follows a growing row count', () {
    const all = GridSelection(
      anchor: (row: 0, column: 0),
      focus: (row: 0, column: 0),
      kind: SelectionKind.all,
    );
    expect(all.rowRange(100).last, 99);
    expect(all.rowRange(5000).last, 4999);
  });

  test('extendTo keeps the anchor and the kind', () {
    const s = GridSelection(
      anchor: (row: 1, column: 1),
      focus: (row: 1, column: 1),
      kind: SelectionKind.rows,
    );
    final extended = s.extendTo((row: 9, column: 1));
    expect(extended.anchor, (row: 1, column: 1));
    expect(extended.kind, SelectionKind.rows);
    expect(extended.rowRange(100), (first: 1, last: 9));
  });
}
