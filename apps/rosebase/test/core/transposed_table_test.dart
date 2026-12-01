import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/transposed_table.dart';

class _Table implements TableData {
  _Table(this.rows);

  final List<List<String?>> rows;

  @override
  int get rowCount => rows.length;

  @override
  List<ColumnSpec> get columns => const [
    ColumnSpec(name: 'id', kind: ColumnKind.integer),
    ColumnSpec(name: 'name', kind: ColumnKind.text, nullable: true),
  ];

  @override
  bool isNull(int row, int column) => rows[row][column] == null;

  @override
  String format(int row, int column) => rows[row][column]!;
}

void main() {
  final base = _Table([
    ['1', 'Ann'],
    ['2', null],
    ['3', 'Cy'],
  ]);

  test('turns columns into rows and rows into numbered columns', () {
    final table = TransposedTable(base, firstRowNumber: 11);
    expect(table.rowCount, 2);
    expect([for (final c in table.columns) c.name], ['11', '12', '13']);
    expect(table.format(0, 2), '3');
    expect(table.format(1, 0), 'Ann');
    expect(table.isNull(1, 1), isTrue);
    expect(table.isNull(0, 1), isFalse);
  });

  test('reads every value as text', () {
    final table = TransposedTable(base);
    expect(table.columns.map((c) => c.kind).toSet(), {ColumnKind.text});
  });

  test('keeps the columns it was made with when the base grows', () {
    final growing = _Table([
      ['1', 'Ann'],
    ]);
    final table = TransposedTable(growing);
    growing.rows.add(['2', 'Bo']);
    expect(table.columns, hasLength(1));
  });
}
