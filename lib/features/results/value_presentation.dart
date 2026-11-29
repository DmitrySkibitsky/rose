import 'dart:convert';

/// A cell value prepared for the value viewer.
class PresentedValue {
  const PresentedValue({
    required this.text,
    required this.isJson,
    required this.length,
    required this.truncated,
  });

  /// What to show: the value, pretty-printed if it is JSON.
  final String text;

  final bool isJson;

  /// Characters in the original value.
  final int length;

  /// Whether [text] stops at the display limit.
  final bool truncated;
}

/// Pretty-prints JSON objects and arrays (unless [raw]) and cuts the text
/// at [maxChars]: a single text widget with megabytes of text is slow to
/// lay out.
PresentedValue presentValue(
  String value, {
  bool raw = false,
  int maxChars = 100000,
}) {
  var text = value;
  final decoded = _decodeJson(value);
  final isJson = decoded != null;
  if (isJson && !raw) {
    text = const JsonEncoder.withIndent('  ').convert(decoded.value);
  }
  final truncated = text.length > maxChars;
  return PresentedValue(
    text: truncated ? text.substring(0, maxChars) : text,
    isJson: isJson,
    length: value.length,
    truncated: truncated,
  );
}

/// Whether [value] is a JSON object or array.
bool isJsonValue(String value) => _decodeJson(value) != null;

/// [value] decoded if it is a JSON object or array; null otherwise.
({Object? value})? _decodeJson(String value) {
  final start = value.trimLeft();
  if (!start.startsWith('{') && !start.startsWith('[')) return null;
  try {
    return (value: jsonDecode(value));
  } on FormatException {
    // Looks like JSON but is not: shown as it is.
    return null;
  }
}
