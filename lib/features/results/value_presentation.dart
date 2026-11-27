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
  var isJson = false;
  final start = value.trimLeft();
  if (start.startsWith('{') || start.startsWith('[')) {
    try {
      final decoded = jsonDecode(value);
      isJson = true;
      if (!raw) text = const JsonEncoder.withIndent('  ').convert(decoded);
    } on FormatException {
      // Looks like JSON but is not: show it as it is.
    }
  }
  final truncated = text.length > maxChars;
  return PresentedValue(
    text: truncated ? text.substring(0, maxChars) : text,
    isJson: isJson,
    length: value.length,
    truncated: truncated,
  );
}
