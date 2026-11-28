import '../statement_range.dart';

/// Splits a PostgreSQL script into statements, so each one's errors and
/// rows can be told apart.
///
/// A `;` ends a statement unless it is inside a string (`'…'`, `E'…'` with
/// backslash escapes, `$tag$…$tag$`), a quoted identifier, or a comment
/// (`--`, and `/* */`, which nests). Ranges with nothing but whitespace and
/// comments are dropped.
List<StatementRange> splitPostgresStatements(String sql) {
  final ranges = <StatementRange>[];
  var start = -1;
  var i = 0;

  while (i < sql.length) {
    final c = sql.codeUnitAt(i);
    if (_isSpace(c)) {
      i++;
      continue;
    }
    if (c == 0x2D && _at(sql, i + 1) == 0x2D) {
      final newline = sql.indexOf('\n', i);
      i = newline < 0 ? sql.length : newline + 1;
      continue;
    }
    if (c == 0x2F && _at(sql, i + 1) == 0x2A) {
      i = _skipBlockComment(sql, i);
      continue;
    }
    if (c == 0x3B) {
      // A lone ; (no tokens before it) is not a statement.
      if (start >= 0) ranges.add((start: start, end: i + 1));
      start = -1;
      i++;
      continue;
    }
    if (start < 0) start = i;

    if ((c == 0x45 || c == 0x65) && _at(sql, i + 1) == 0x27) {
      // E'…': backslash escapes.
      i = _skipQuoted(sql, i + 1, 0x27, backslash: true);
    } else if (c == 0x27 || c == 0x22) {
      i = _skipQuoted(sql, i, c, backslash: false);
    } else if (c == 0x24) {
      final tag = _dollarTag(sql, i);
      if (tag == null) {
        i++; // $1 parameter or a lone $
      } else {
        final close = sql.indexOf(tag, i + tag.length);
        i = close < 0 ? sql.length : close + tag.length;
      }
    } else if (_isWordPart(c)) {
      // Skip a whole word so E'…' is only recognised at a word start.
      while (i < sql.length && _isWordPart(sql.codeUnitAt(i))) {
        i++;
      }
    } else {
      i++;
    }
  }
  if (start >= 0) ranges.add((start: start, end: sql.length));
  return ranges;
}

/// The `$tag$` opening a dollar-quoted string at [i], or null.
String? _dollarTag(String sql, int i) {
  var j = i + 1;
  if (j < sql.length && _isDigit(sql.codeUnitAt(j))) return null;
  while (j < sql.length && _isWordPart(sql.codeUnitAt(j))) {
    j++;
  }
  if (j < sql.length && sql.codeUnitAt(j) == 0x24) {
    return sql.substring(i, j + 1);
  }
  return null;
}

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

int _skipBlockComment(String sql, int open) {
  var depth = 0;
  var i = open;
  while (i < sql.length) {
    if (sql.codeUnitAt(i) == 0x2F && _at(sql, i + 1) == 0x2A) {
      depth++;
      i += 2;
    } else if (sql.codeUnitAt(i) == 0x2A && _at(sql, i + 1) == 0x2F) {
      depth--;
      i += 2;
      if (depth == 0) return i;
    } else {
      i++;
    }
  }
  return sql.length;
}

int _at(String s, int i) => i < s.length ? s.codeUnitAt(i) : -1;

bool _isSpace(int c) => c == 0x20 || (c >= 0x09 && c <= 0x0D);

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

bool _isWordPart(int c) =>
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    _isDigit(c) ||
    c == 0x5F ||
    c >= 0x80;
