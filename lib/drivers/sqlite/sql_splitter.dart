/// Character range of one statement in a script: `[start, end)`, from its
/// first token to its terminating `;` (or the end of the text).
typedef StatementRange = ({int start, int end});

/// Splits a script into statements the way SQLite reads them, so each can
/// be prepared only after the previous one ran (a `CREATE TABLE` must
/// exist before an `INSERT` into it compiles).
///
/// A `;` ends a statement unless it is inside a string, a quoted
/// identifier, a comment, or the `BEGIN … END` body of a trigger. Ranges
/// with nothing but whitespace and comments are dropped.
List<StatementRange> splitSqliteStatements(String sql) {
  final ranges = <StatementRange>[];
  var start = -1; // first token of the current statement, -1 if none yet
  var words = 0; // keywords seen at the start of the statement (up to 3)
  var isTrigger = false;
  var inBody = false; // inside a trigger's BEGIN … END
  var caseDepth = 0;
  var lastWasEnd = false; // the last token was the END closing a body

  void finish(int end) {
    if (start >= 0) ranges.add((start: start, end: end));
    start = -1;
    words = 0;
    isTrigger = false;
    inBody = false;
    caseDepth = 0;
    lastWasEnd = false;
  }

  var i = 0;
  while (i < sql.length) {
    final c = sql.codeUnitAt(i);

    if (_isSpace(c)) {
      i++;
      continue;
    }
    if (c == 0x2D && _at(sql, i + 1) == 0x2D) {
      // -- line comment
      final newline = sql.indexOf('\n', i);
      i = newline < 0 ? sql.length : newline + 1;
      continue;
    }
    if (c == 0x2F && _at(sql, i + 1) == 0x2A) {
      // /* block comment */
      final close = sql.indexOf('*/', i + 2);
      i = close < 0 ? sql.length : close + 2;
      continue;
    }

    if (c == 0x3B) {
      // ;
      if (inBody && !lastWasEnd) {
        i++;
        continue;
      }
      // A lone ; (no tokens before it) is not a statement.
      if (start >= 0) finish(i + 1);
      i++;
      continue;
    }

    if (start < 0) start = i;

    if (c == 0x27 || c == 0x22 || c == 0x60) {
      // 'string', "identifier", `identifier`; a doubled quote escapes it.
      i = _skipQuoted(sql, i, c);
      lastWasEnd = false;
      continue;
    }
    if (c == 0x5B) {
      // [identifier]
      final close = sql.indexOf(']', i + 1);
      i = close < 0 ? sql.length : close + 1;
      lastWasEnd = false;
      continue;
    }
    if (_isWordStart(c)) {
      var j = i + 1;
      while (j < sql.length && _isWordPart(sql.codeUnitAt(j))) {
        j++;
      }
      final word = sql.substring(i, j).toUpperCase();
      if (words < 3) {
        words++;
        // CREATE [TEMP | TEMPORARY] TRIGGER
        if (word == 'TRIGGER') isTrigger = true;
      }
      lastWasEnd = false;
      if (isTrigger) {
        if (word == 'BEGIN' && !inBody) {
          inBody = true;
        } else if (inBody && word == 'CASE') {
          caseDepth++;
        } else if (inBody && word == 'END') {
          if (caseDepth > 0) {
            caseDepth--;
          } else {
            lastWasEnd = true;
          }
        }
      }
      i = j;
      continue;
    }
    lastWasEnd = false;
    i++;
  }
  finish(sql.length);
  return ranges;
}

int _skipQuoted(String sql, int open, int quote) {
  var i = open + 1;
  while (i < sql.length) {
    if (sql.codeUnitAt(i) == quote) {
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

bool _isWordStart(int c) =>
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c >= 0x80;

bool _isWordPart(int c) =>
    _isWordStart(c) || (c >= 0x30 && c <= 0x39) || c == 0x24;
