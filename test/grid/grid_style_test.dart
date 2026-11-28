import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wingbase/grid/grid_style.dart';

void main() {
  test('a row is never lower than a line of the font needs', () {
    final big = GridStyle.fromTheme(ThemeData(), fontSize: 30, rowHeight: 22);
    expect(big.rowHeight, greaterThanOrEqualTo(30 * 1.4));
    final usual = GridStyle.fromTheme(ThemeData(), fontSize: 13, rowHeight: 22);
    expect(usual.rowHeight, 22);
  });
}
