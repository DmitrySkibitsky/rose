import '../statement_range.dart';

/// A statement of a MariaDB script: `[start, end)` covers its text and
/// delimiter, `[start, textEnd)` is what the server gets.
typedef MariaDbStatement = ({int start, int end, int textEnd});

/// Splits a MariaDB script into statements.
///
/// A delimiter (`;` unless a `DELIMITER` line changed it, so routine
/// bodies can hold `;`) ends a statement unless it is inside a string
/// (`'…'` or `"…"`, with backslash escapes), a `` `quoted` `` identifier or
/// a comment (`#`, `-- `, `/* */`). `DELIMITER` lines are client commands
/// and are not statements; ranges with nothing but whitespace and comments
/// are dropped.
List<MariaDbStatement> splitMariaDbScript(String sql) {
  final statements = <MariaDbStatement>[];
  var delimiter = ';';
  var start = -1;
  var i = 0;

  while (i < sql.length) {
    final c = sql.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    if (c == 0x23 ||
        (c == 0x2D &&
            _at(sql, i + 1) == 0x2D &&
            _isDashSpace(_at(sql, i + 2)))) {
      final newline = sql.indexOf('\n', i);
      i = newline < 0 ? sql.length : newline + 1;
      continue;
    }
    if (c == 0x2F && _at(sql, i + 1) == 0x2A) {
      final close = sql.indexOf('*/', i + 2);
      i = close < 0 ? sql.length : close + 2;
      continue;
    }
    if (start < 0) {
      final command = _delimiterCommand.matchAsPrefix(sql, i);
      if (command != null) {
        delimiter = command.group(1)!;
        i = command.end;
        continue;
      }
    }
    if (sql.startsWith(delimiter, i)) {
      // A lone delimiter (no tokens before it) is not a statement.
      if (start >= 0) {
        statements.add((start: start, end: i + delimiter.length, textEnd: i));
      }
      start = -1;
      i += delimiter.length;
      continue;
    }
    if (start < 0) start = i;

    if (c == 0x27 || c == 0x22) {
      i = _skipQuoted(sql, i, c, backslash: true);
    } else if (c == 0x60) {
      i = _skipQuoted(sql, i, c, backslash: false);
    } else {
      i++;
    }
  }
  if (start >= 0) {
    statements.add((start: start, end: sql.length, textEnd: sql.length));
  }
  return statements;
}

/// The ranges of [splitMariaDbScript], delimiters included.
List<StatementRange> splitMariaDbStatements(String sql) => [
  for (final s in splitMariaDbScript(sql)) (start: s.start, end: s.end),
];

final _delimiterCommand = RegExp(
  r'DELIMITER[ \t]+(\S+)[^\n]*',
  caseSensitive: false,
);

int _skipQuoted(String sql, int open, int quote, {required bool backslash}) {
  var i = open + 1;
  while (i < sql.length) {
    final c = sql.codeUnitAt(i);
    if (backslash && c == 0x5C) {
      i += 2;
      continue;
    }
    if (c == quote) {
      if (_at(sql, i + 1) == quote) {
        i += 2;
        continue;
      }
      return i + 1;
    }
    i++;
  }
  return sql.length;
}

int _at(String s, int i) => i < s.length ? s.codeUnitAt(i) : -1;

bool _isSpace(int c) => c == 0x20 || (c >= 0x09 && c <= 0x0D);

/// `--` starts a comment only when a space, a control character or the
/// end of the text follows.
bool _isDashSpace(int c) => c < 0 || c <= 0x20;
