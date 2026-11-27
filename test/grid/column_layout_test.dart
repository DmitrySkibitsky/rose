import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/grid/column_layout.dart';

void main() {
  final layout = ColumnLayout([100, 50, 200]);

  test('computes offsets and total width', () {
    expect(layout.length, 3);
    expect(layout.totalWidth, 350);
    expect(layout.startOf(1), 100);
    expect(layout.endOf(1), 150);
    expect(layout.widthOf(2), 200);
  });

  test('columnAt finds the column under x', () {
    expect(layout.columnAt(0), 0);
    expect(layout.columnAt(99.9), 0);
    expect(layout.columnAt(100), 1);
    expect(layout.columnAt(149), 1);
    expect(layout.columnAt(150), 2);
    expect(layout.columnAt(349), 2);
  });

  test('columnAt clamps out-of-range coordinates', () {
    expect(layout.columnAt(-10), 0);
    expect(layout.columnAt(1000), 2);
    expect(ColumnLayout([]).columnAt(10), -1);
  });

  test('columnAt agrees with a linear scan on many columns', () {
    final widths = [for (var i = 0; i < 1000; i++) 40.0 + (i % 7) * 13];
    final big = ColumnLayout(widths);
    for (var x = 0.0; x < big.totalWidth; x += 37.3) {
      final expected = List.generate(
        big.length,
        (i) => i,
      ).lastWhere((i) => big.startOf(i) <= x);
      expect(big.columnAt(x), expected, reason: 'x=$x');
    }
  });
}
