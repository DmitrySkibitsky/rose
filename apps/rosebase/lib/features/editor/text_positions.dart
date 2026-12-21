import '../../drivers/statement_range.dart';

export '../../drivers/split_script.dart';
export '../../drivers/statement_range.dart';

/// Line and column (both from 0) of character [offset] in [text].
({int line, int column}) positionAt(String text, int offset) {
  final clamped = offset.clamp(0, text.length);
  var line = 0;
  var lineStart = 0;
  for (var i = 0; i < clamped; i++) {
    if (text.codeUnitAt(i) == 0x0A) {
      line++;
      lineStart = i + 1;
    }
  }
  return (line: line, column: clamped - lineStart);
}

/// Where the lines of a text start, to find the line of many offsets in it:
/// [positionAt] reads the text from its start on every call, which a list
/// of thousands of a script's statements cannot afford.
final class LineStarts(String text) {
  final List<int> _starts = _startsOf(text);

  /// The text's length, in UTF-16 code units.
  final int length = text.length;

  static List<int> _startsOf(String text) {
    final starts = [0];
    for (var i = text.indexOf('\n'); i >= 0; i = text.indexOf('\n', i + 1)) {
      starts.add(i + 1);
    }
    return starts;
  }

  /// The line (from 0) of character [offset], as [positionAt] gives it.
  int lineAt(int offset) {
    final clamped = offset.clamp(0, length);
    // The last line that starts at or before [clamped].
    var low = 0;
    var high = _starts.length - 1;
    while (low < high) {
      final middle = (low + high + 1) >> 1;
      if (_starts[middle] <= clamped) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }
}

/// Character offset of [line] and [column] (both from 0) in [text].
int offsetAt(String text, int line, int column) {
  var offset = 0;
  for (var l = 0; l < line; l++) {
    final next = text.indexOf('\n', offset);
    if (next < 0) return text.length;
    offset = next + 1;
  }
  final end = text.indexOf('\n', offset);
  final lineLength = (end < 0 ? text.length : end) - offset;
  return offset + column.clamp(0, lineLength);
}

/// The statement the caret at [offset] belongs to: the one it is in or
/// right after (on the line after its `;`), else the first one. Null when
/// the script has no statements.
StatementRange? statementAt(List<StatementRange> statements, int offset) {
  if (statements.isEmpty) return null;
  StatementRange? before;
  for (final s in statements) {
    if (offset >= s.start && offset <= s.end) return s;
    if (s.end <= offset) before = s;
  }
  return before ?? statements.first;
}
