import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/features/results/value_presentation.dart';

void main() {
  test('JSON objects and arrays are pretty-printed', () {
    final value = presentValue('{"a": 1, "b": [true, null]}');
    expect(value.isJson, isTrue);
    expect(value.text, '{\n  "a": 1,\n  "b": [\n    true,\n    null\n  ]\n}');
  });

  test('raw keeps JSON as it is but still recognises it', () {
    final value = presentValue('[1,2]', raw: true);
    expect(value.isJson, isTrue);
    expect(value.text, '[1,2]');
  });

  test('text that only looks like JSON is shown unchanged', () {
    final value = presentValue('{not json');
    expect(value.isJson, isFalse);
    expect(value.text, '{not json');
  });

  test('plain text is not parsed', () {
    final value = presentValue('42');
    expect(value.isJson, isFalse);
    expect(value.text, '42');
  });

  test('long values are cut at the display limit', () {
    final value = presentValue('x' * 50, maxChars: 20);
    expect(value.text.length, 20);
    expect(value.length, 50);
    expect(value.truncated, isTrue);
  });
}
