/// Lays SQL out for reading, or compacts it to a statement a line. Only
/// the space between tokens changes: strings, quoted names, comments, the
/// case of words and the tokens themselves stay as written, so the
/// statements mean what they meant.
library;

import '../../drivers/connection_profile.dart';

/// [sql] laid out for reading: each statement on lines of its own, apart
/// from the next by a blank line; its clauses (SELECT, FROM, JOIN, WHERE…)
/// begin lines; the items of a SELECT list, of SET and of a CREATE TABLE's
/// definitions, and the conditions joined by AND and OR, one a line,
/// indented; a subquery indented further.
String formatSql(String sql, DriverKind driver) =>
    _Formatter(_tokenize(sql, driver)).run();

/// [sql] with each statement on one line: the line breaks and runs of
/// spaces in it become one space. A line comment keeps the line break that
/// ends it.
String compactSql(String sql, DriverKind driver) {
  final out = StringBuffer();
  // Whether the output ends a line or a space: it needs no space more.
  var apart = true;
  var depth = 0;
  void write(String text) {
    out.write(text);
    final last = text.codeUnitAt(text.length - 1);
    apart = last == 0x0A || last == 0x20;
  }

  String? last;
  for (final token in _tokenize(sql, driver)) {
    if (token.kind == .space) continue;
    // As formatSql spaces commas and parentheses.
    final space = switch (token.text) {
      ',' || ';' || ')' => false,
      _ when last == '(' => false,
      _ => token.spaced || last == ',',
    };
    if (space && !apart) write(' ');
    last = token.text;
    write(token.text);
    switch (token.text) {
      case '(':
        depth++;
      case ')' when depth > 0:
        depth--;
      case ';' when depth == 0:
        write('\n');
    }
    if (token.kind == .lineComment) write('\n');
  }
  return _trimLines(out.toString());
}

/// Where the code at [offset] in [original] is in [reshaped], which
/// differs from it only in space ([formatSql], [compactSql]): after as
/// many characters other than space.
int reshapedOffset(String original, String reshaped, int offset) {
  var code = 0;
  final end = offset.clamp(0, original.length);
  for (var i = 0; i < end; i++) {
    if (!_isSpace(original.codeUnitAt(i))) code++;
  }
  var at = 0;
  while (at < reshaped.length && code > 0) {
    if (!_isSpace(reshaped.codeUnitAt(at))) code--;
    at++;
  }
  // On to the code itself, past the space before it.
  while (at < reshaped.length && _isSpace(reshaped.codeUnitAt(at))) {
    at++;
  }
  return at;
}

/// [text] without spaces at the ends of its lines and of the whole.
String _trimLines(String text) =>
    text.split('\n').map((l) => l.trimRight()).join('\n').trim();

enum _Kind() {
  space,
  word,
  quoted,
  lineComment,
  blockComment,
  symbol,
}

/// A piece of SQL; [spaced] when space came before it.
final class const _Token(
  final _Kind kind,
  final String text, {
  final bool spaced = false,
}) {
  bool get isWord => kind == .word;
  String get upper => text.toUpperCase();
}

/// [sql]'s tokens, space included, by [driver]'s rules for strings, quoted
/// names and comments.
List<_Token> _tokenize(String sql, DriverKind driver) {
  final tokens = <_Token>[];
  var i = 0;
  var spaced = false;
  final n = sql.length;
  int unit(int at) => at < n ? sql.codeUnitAt(at) : -1;
  void add(_Kind kind, int start) {
    tokens.add(_Token(kind, sql.substring(start, i), spaced: spaced));
    spaced = false;
  }

  /// To the [close] that ends a quoted token opened at i; [backslash]
  /// escapes, and a doubled [close] is the character itself.
  void quoted(int close, {required bool backslash}) {
    i++;
    while (i < n) {
      final c = sql.codeUnitAt(i);
      if (backslash && c == 0x5C) {
        i += 2;
        continue;
      }
      i++;
      if (c == close) {
        if (unit(i) == close) {
          i++;
          continue;
        }
        return;
      }
    }
  }

  while (i < n) {
    final c = sql.codeUnitAt(i);
    final start = i;
    if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0x0C) {
      while (i < n && _isSpace(sql.codeUnitAt(i))) {
        i++;
      }
      tokens.add(_Token(.space, sql.substring(start, i)));
      spaced = true;
      continue;
    }
    // -- comment, and # in MariaDB.
    if ((c == 0x2D && unit(i + 1) == 0x2D) ||
        (c == 0x23 && driver == .mariadb)) {
      while (i < n && sql.codeUnitAt(i) != 0x0A) {
        i++;
      }
      // A comment ends where the line does; the \r of a \r\n stays out.
      var end = i;
      if (end > start && sql.codeUnitAt(end - 1) == 0x0D) end--;
      tokens.add(
        _Token(.lineComment, sql.substring(start, end), spaced: spaced),
      );
      spaced = false;
      i = end;
      continue;
    }
    if (c == 0x2F && unit(i + 1) == 0x2A) {
      final end = sql.indexOf('*/', i + 2);
      i = end < 0 ? n : end + 2;
      add(.blockComment, start);
      continue;
    }
    if (c == 0x27) {
      // A string; MariaDB escapes with backslashes, PostgreSQL in E'…'.
      final escaped =
          driver == .mariadb ||
          (driver == .postgres &&
              tokens.isNotEmpty &&
              !spaced &&
              tokens.last.isWord &&
              tokens.last.upper == 'E');
      quoted(0x27, backslash: escaped);
      add(.quoted, start);
      continue;
    }
    if (c == 0x22) {
      quoted(0x22, backslash: driver == .mariadb);
      add(.quoted, start);
      continue;
    }
    if (c == 0x60) {
      quoted(0x60, backslash: false);
      add(.quoted, start);
      continue;
    }
    if (c == 0x5B && (driver == .sqlite || driver == .access)) {
      final end = sql.indexOf(']', i + 1);
      i = end < 0 ? n : end + 1;
      add(.quoted, start);
      continue;
    }
    if (c == 0x23 && driver == .access) {
      // An Access date literal, #2024-01-31#.
      final end = sql.indexOf('#', i + 1);
      final line = sql.indexOf('\n', i + 1);
      if (end > 0 && (line < 0 || end < line)) {
        i = end + 1;
        add(.quoted, start);
        continue;
      }
    }
    if (c == 0x24 && driver == .postgres) {
      // $tag$ … $tag$, the body of a function among others.
      var j = i + 1;
      while (j < n &&
          _isWordPart(sql.codeUnitAt(j)) &&
          sql.codeUnitAt(j) != 0x24) {
        j++;
      }
      if (unit(j) == 0x24 && !_isDigit(unit(i + 1))) {
        final tag = sql.substring(i, j + 1);
        final end = sql.indexOf(tag, j + 1);
        i = end < 0 ? n : end + tag.length;
        add(.quoted, start);
        continue;
      }
    }
    if (_isWordPart(c)) {
      while (i < n && _isWordPart(sql.codeUnitAt(i))) {
        i++;
      }
      add(.word, start);
      continue;
    }
    i++;
    // Operators of two characters stay together: <=, >=, <>, !=, ||, ::.
    const pairs = {'<=', '>=', '<>', '!=', '||', '::', '->', '=>', ':='};
    if (i < n && pairs.contains(sql.substring(start, i + 1))) i++;
    add(.symbol, start);
  }
  return tokens;
}

bool _isSpace(int c) =>
    c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0x0C;

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

/// Letters, digits, _, $ and characters past ASCII: names, keywords and
/// numbers.
bool _isWordPart(int c) =>
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c == 0x24 ||
    c > 0x7F;

/// Keywords that begin a clause on a line of its own, the first word of
/// each; [_clauseWords] says which words go with it.
const _clauses = {
  'SELECT',
  'FROM',
  'WHERE',
  'GROUP',
  'ORDER',
  'HAVING',
  'LIMIT',
  'OFFSET',
  'UNION',
  'INTERSECT',
  'EXCEPT',
  'VALUES',
  'SET',
  'RETURNING',
  'WINDOW',
  'JOIN',
  'LEFT',
  'RIGHT',
  'FULL',
  'INNER',
  'CROSS',
  'NATURAL',
  'STRAIGHT_JOIN',
};

/// What follows a clause's first word for it to be one: GROUP BY, not a
/// column named group; LEFT JOIN, not the function left().
bool _clauseWords(List<String> words) => switch (words) {
  ['GROUP' || 'ORDER', 'BY', ...] => true,
  ['GROUP' || 'ORDER', ...] => false,
  ['LEFT' || 'RIGHT' || 'FULL', 'OUTER', 'JOIN', ...] => true,
  ['LEFT' || 'RIGHT' || 'FULL' || 'INNER' || 'CROSS', 'JOIN', ...] => true,
  ['LEFT' || 'RIGHT' || 'FULL' || 'INNER' || 'CROSS', ...] => false,
  ['NATURAL', ...] => words.contains('JOIN'),
  [_, ...] => true,
  [] => false,
};

/// Where a list's items go one a line.
enum _List() {
  /// None: the items stay on the line.
  none,

  /// SELECT's items, SET's assignments.
  clause,

  /// The definitions of CREATE TABLE ( … ).
  definitions,
}

/// An open parenthesis, or the statement's top.
final class _Level(
  final int indent, {
  final bool block = false,

  /// The indent of the line that closes a [block].
  final int closeIndent = 0,
}) {
  /// The clause the level is in, by its first word.
  String? clause;

  /// The indent of the level's clauses.
  int clauseIndent = 0;

  _List list = .none;
}

final class _Formatter(final List<_Token> tokens) {
  static const _unit = '  ';
  final _out = StringBuffer();
  final _levels = <_Level>[_Level(0)];
  bool _lineStart = true;

  /// The statement's first three words, to tell CREATE TABLE and CREATE
  /// TEMPORARY TABLE.
  final _head = <String>[];

  String run() {
    final words = [
      for (final t in tokens)
        if (t.kind != .space) t,
    ];
    for (var i = 0; i < words.length; i++) {
      _emit(words, i);
    }
    return _trimLines(_out.toString());
  }

  _Level get _level => _levels.last;

  /// In parentheses that are not a subquery's or a table's definitions:
  /// a function's arguments, OVER ( … ), a list of values. Their words
  /// begin no lines: the FROM of extract(year FROM d) is no clause.
  bool get _inline => _levels.length > 1 && !_level.block;

  /// Starts a line, unless one is started; either way it takes [indent].
  void _newLine(int indent) {
    if (!_lineStart) _out.write('\n');
    _indent = indent;
    _lineStart = true;
  }

  /// The indent of the line started: written with its first token, so that
  /// the last [_newLine] before it decides.
  int _indent = 0;

  void _write(_Token token) {
    if (_lineStart) {
      _out.write(_unit * _indent);
    } else if (_spaceBefore(token)) {
      _out.write(' ');
    }
    _out.write(token.text);
    _lineStart = false;
    _lastWord = token.isWord ? token.upper : null;
    _lastText = token.text;
  }

  /// A space after a comma, none before a comma, a semicolon or a closing
  /// parenthesis nor after an opening one; elsewhere as written.
  bool _spaceBefore(_Token token) {
    if (token.kind == .lineComment || token.kind == .blockComment) {
      return true;
    }
    if (token.text == '(' && _lastWord == 'VALUES') return true;
    if (const {',', ';', ')'}.contains(token.text)) return false;
    if (_lastText == '(') return false;
    return _lastText == ',' || token.spaced;
  }

  /// The text of the last token written.
  String? _lastText;

  /// The last token written, upper-cased, when it was a word.
  String? _lastWord;

  /// The upper-cased words from [i] on, comments passed over, at most
  /// three.
  static List<String> _wordsFrom(List<_Token> words, int i) => [
    for (final t
        in words
            .skip(i)
            .where((t) => t.kind != .lineComment && t.kind != .blockComment)
            .take(3))
      if (t.isWord) t.upper else '',
  ];

  void _emit(List<_Token> words, int i) {
    final token = words[i];
    final level = _level;
    switch (token.kind) {
      case .lineComment:
        _write(token);
        _newLine(_indentAfterComment());
        return;
      case .blockComment || .quoted:
        _write(token);
        return;
      case .space:
        return;
      case .word || .symbol:
    }
    if (token.text == ';') {
      _write(const _Token(.symbol, ';'));
      _out.write('\n\n');
      _lineStart = true;
      _indent = 0;
      _levels
        ..clear()
        ..add(_Level(0));
      _head.clear();
      return;
    }
    if (token.isWord && _head.length < 3) _head.add(token.upper);

    if (token.text == '(') {
      final next = _wordsFrom(words, i + 1);
      final subquery =
          next.isNotEmpty && (next[0] == 'SELECT' || next[0] == 'WITH');
      final top = _levels.length == 1;
      // A table's definitions, an INSERT's columns, a row of VALUES: one
      // item a line.
      final definitions =
          top &&
          level.clause == null &&
          ((_head.first == 'CREATE' && _head.contains('TABLE')) ||
              _head.first == 'INSERT' ||
              _head.first == 'REPLACE');
      final row = top && level.clause == 'VALUES';
      _write(token);
      if (subquery) {
        final inner = _Level(
          level.clauseIndent + 2,
          block: true,
          closeIndent: level.clauseIndent + 1,
        )..clauseIndent = level.clauseIndent + 2;
        _levels.add(inner);
        _newLine(inner.indent);
      } else if (row) {
        // VALUES (, its values under it, and ), ( between rows.
        final inner =
            _Level(
                level.clauseIndent + 1,
                block: true,
                closeIndent: level.clauseIndent,
              )
              ..clauseIndent = level.clauseIndent
              ..list = .definitions;
        _levels.add(inner);
        _newLine(inner.indent);
      } else if (definitions) {
        // One a line, as a clause's items are.
        final inner =
            _Level(
                level.clauseIndent + 1,
                block: true,
                closeIndent: level.clauseIndent,
              )
              ..clauseIndent = level.clauseIndent
              ..list = .definitions;
        _levels.add(inner);
        _newLine(inner.indent);
      } else {
        _levels.add(_Level(level.indent)..clauseIndent = level.clauseIndent);
      }
      return;
    }
    if (token.text == ')') {
      if (_levels.length > 1) {
        final closed = _levels.removeLast();
        if (closed.block) {
          _newLine(closed.closeIndent);
          _write(const _Token(.symbol, ')'));
          return;
        }
      }
      _write(token);
      return;
    }
    if (token.text == ',') {
      _write(token);
      if (level.list != .none) {
        _newLine(level.clauseIndent + 1);
      }
      return;
    }
    if (token.isWord) {
      final upper = token.upper;
      final ahead = _wordsFrom(words, i);
      if (_clauses.contains(upper) &&
          _clauseWords(ahead) &&
          !_inline &&
          !_continuesClause(upper)) {
        _newLine(level.clauseIndent);
        _write(token);
        level
          ..clause = upper
          ..list = switch (upper) {
            'SELECT' || 'SET' => .clause,
            _ => .none,
          };
        if (upper == 'SELECT' && _isPlainSelect(ahead)) {
          _newLine(level.clauseIndent + 1);
        }
        return;
      }
      if ((upper == 'AND' || upper == 'OR') &&
          (level.clause == 'WHERE' ||
              level.clause == 'HAVING' ||
              level.clause == 'JOIN' ||
              level.clause == 'LEFT' ||
              level.clause == 'RIGHT' ||
              level.clause == 'FULL' ||
              level.clause == 'INNER') &&
          !_inline &&
          !_inBetween(words, i)) {
        _newLine(level.clauseIndent + 1);
        _write(token);
        return;
      }
    }
    _write(token);
  }

  /// SELECT's items start the next line unless a DISTINCT or the like
  /// comes first, which stays beside it.
  static bool _isPlainSelect(List<String> ahead) =>
      ahead.length < 2 || !const {'DISTINCT', 'ALL', 'TOP'}.contains(ahead[1]);

  /// The JOIN of LEFT JOIN, which goes on its line.
  bool _continuesClause(String upper) =>
      upper == 'JOIN' &&
      const {
        'LEFT',
        'RIGHT',
        'FULL',
        'INNER',
        'CROSS',
        'NATURAL',
        'OUTER',
      }.contains(_lastWord);

  /// The AND of x BETWEEN a AND b, which joins no conditions.
  static bool _inBetween(List<_Token> words, int i) {
    for (var j = i - 1, seen = 0; j >= 0 && seen < 6; j--) {
      final t = words[j];
      if (!t.isWord) continue;
      seen++;
      final upper = t.upper;
      if (upper == 'BETWEEN') return true;
      if (upper == 'AND' || upper == 'OR' || _clauses.contains(upper)) {
        return false;
      }
    }
    return false;
  }

  int _indentAfterComment() => switch (_level.clause) {
    null => _level.clauseIndent,
    _ => _level.clauseIndent + 1,
  };
}
