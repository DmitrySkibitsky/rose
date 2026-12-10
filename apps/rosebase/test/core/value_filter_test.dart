import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/value_filter.dart';

void main() {
  String quote(String value) => "'${value.replaceAll("'", "''")}'";

  test('a value is filtered by equality, and text also by LIKE', () {
    expect(ValueFilter.forValue('Ann', text: true), [
      ValueFilter.equal,
      ValueFilter.notEqual,
      ValueFilter.contains,
    ]);
    expect(ValueFilter.forValue('7', text: false), [
      ValueFilter.equal,
      ValueFilter.notEqual,
    ]);
    expect(
      ValueFilter.forValue('50%', text: true),
      isNot(contains(ValueFilter.contains)),
    );
    expect(ValueFilter.forValue(null, text: true), [
      ValueFilter.isNull,
      ValueFilter.isNotNull,
    ]);
  });

  test('conditions quote the value', () {
    expect(
      ValueFilter.equal.condition('"name"', "O'Neil", quote),
      '"name" = \'O\'\'Neil\'',
    );
    expect(ValueFilter.notEqual.condition('id', '7', quote), "id <> '7'");
    expect(
      ValueFilter.contains.condition('name', 'nn', quote),
      "name LIKE '%nn%'",
    );
    expect(ValueFilter.isNull.condition('name', null, quote), 'name IS NULL');
    expect(
      ValueFilter.isNotNull.condition('name', null, quote),
      'name IS NOT NULL',
    );
  });

  test('a condition joins the filter with AND, an OR in parentheses', () {
    expect(addCondition('  ', 'a = 1'), 'a = 1');
    expect(addCondition('b > 2', 'a = 1'), 'b > 2 AND a = 1');
    expect(addCondition('b > 2 OR c', 'a = 1'), '(b > 2 OR c) AND a = 1');
    expect(addCondition('origin = 2', 'a = 1'), 'origin = 2 AND a = 1');
  });
}
