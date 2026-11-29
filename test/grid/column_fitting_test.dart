import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/grid/column_fitting.dart';
import 'package:rosebase/grid/grid_style.dart';

/// A one-column table with the given values (null = NULL).
class _Values implements TableData {
  _Values(this.name, this.values);

  final String name;
  final List<String?> values;

  @override
  int get rowCount => values.length;

  @override
  List<ColumnSpec> get columns => [
    ColumnSpec(name: name, kind: ColumnKind.text),
  ];

  @override
  bool isNull(int row, int column) => values[row] == null;

  @override
  String format(int row, int column) => values[row]!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fitter = ColumnFitter(GridStyle.fromTheme(ThemeData()));

  double fitAll(TableData data) => fitter.fitAll(data).single;

  test('a longer value makes a wider column', () {
    final short = fitAll(_Values('c', ['abcdefghij']));
    final long = fitAll(_Values('c', ['abcdefghij', 'abcdefghijabcdefghij']));
    expect(long, greaterThan(short));
  });

  test('the header counts when values are short', () {
    final byValue = fitAll(_Values('c', ['abcdefghijklmn']));
    final byHeader = fitAll(_Values('abcdefghijklmn', ['a']));
    expect(byHeader, greaterThanOrEqualTo(byValue));
  });

  test('the header holds the name and the type side by side', () {
    final header = fitAll(_Values('abcdefghij', ['a']));
    final nameAsValue = fitAll(_Values('', ['abcdefghij']));
    expect(header, greaterThan(nameAsValue), reason: 'the type adds width');
  });

  test('widths stay within the limits', () {
    // The header's type keeps even a one-letter column above the minimum,
    // so only check the bounds.
    expect(fitAll(_Values('c', ['a'])), greaterThanOrEqualTo(48));
    expect(fitAll(_Values('c', ['a' * 1000])), ColumnFitter.maxWidth);
  });

  test('NULL is measured like it is drawn', () {
    // No name: the header, with its type beside the name, would be wider
    // than both.
    final nulls = fitAll(_Values('', [null, null]));
    final text = fitAll(_Values('', ['a', 'a']));
    expect(nulls, greaterThan(text));
  });

  test('only rows inside the sample are measured', () {
    final base = fitAll(_Values('c', ['a']));
    final values = [...List.filled(ColumnFitter.sampleRows, 'a'), 'a' * 30];
    final data = _Values('c', values);
    expect(fitAll(data), base);
    expect(
      fitter.fit(data, 0, firstRow: ColumnFitter.sampleRows, rowCount: 10),
      greaterThan(base),
    );
  });
}
