/// SQL split into tokens by a dialect's rules for strings, quoted names
/// and comments: what the formatter and the editor's hints read.
library;

import '../../drivers/connection_profile.dart';

enum SqlTokenKind() {
  space,
  word,
  quoted,
  lineComment,
  blockComment,
  symbol,
}

/// A piece of SQL; [spaced] when space came before it.
final class const SqlToken(
  final SqlTokenKind kind,
  final String text, {
  final bool spaced = false,
}) {
  bool get isWord => kind == .word;
  String get upper => text.toUpperCase();
}

/// [sql]'s tokens, space included, by [driver]'s rules for strings, quoted
/// names and comments.
List<SqlToken> tokenizeSql(String sql, DriverKind driver) {
  final tokens = <SqlToken>[];
  var spaced = false;
  scanSql(sql, driver, (kind, start, end) {
    if (kind == .space) {
      tokens.add(SqlToken(.space, sql.substring(start, end)));
      spaced = true;
    } else {
      tokens.add(SqlToken(kind, sql.substring(start, end), spaced: spaced));
      spaced = false;
    }
  });
  return tokens;
}

/// Gives [onToken] each token of [sql] from [from], space included, by
/// [driver]'s rules, as its kind and its range: [tokenizeSql] without a
/// string for each, for reading many megabytes.
void scanSql(
  String sql,
  DriverKind driver,
  void Function(SqlTokenKind kind, int start, int end) onToken, {
  int from = 0,
}) {
  var i = from;
  final n = sql.length;
  // The token before, for PostgreSQL's E'…'.
  var lastKind = SqlTokenKind.space;
  var lastStart = 0;
  int unit(int at) => at < n ? sql.codeUnitAt(at) : -1;
  void add(SqlTokenKind kind, int start) {
    onToken(kind, start, i);
    lastKind = kind;
    lastStart = start;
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
      while (i < n && isSqlSpace(sql.codeUnitAt(i))) {
        i++;
      }
      add(.space, start);
      continue;
    }
    // -- comment, and # in MariaDB.
    if ((c == 0x2D && unit(i + 1) == 0x2D) ||
        (c == 0x23 && driver == .mariadb)) {
      while (i < n && sql.codeUnitAt(i) != 0x0A) {
        i++;
      }
      // A comment ends where the line does; the \r of a \r\n stays out.
      if (i > start && sql.codeUnitAt(i - 1) == 0x0D) i--;
      add(.lineComment, start);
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
              lastKind == .word &&
              start - lastStart == 1 &&
              (sql.codeUnitAt(lastStart) | 0x20) == 0x65);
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
          isSqlWordPart(sql.codeUnitAt(j)) &&
          sql.codeUnitAt(j) != 0x24) {
        j++;
      }
      if (unit(j) == 0x24 && !isSqlDigit(unit(i + 1))) {
        final tag = sql.substring(i, j + 1);
        final end = sql.indexOf(tag, j + 1);
        i = end < 0 ? n : end + tag.length;
        add(.quoted, start);
        continue;
      }
    }
    if (isSqlWordPart(c)) {
      while (i < n && isSqlWordPart(sql.codeUnitAt(i))) {
        i++;
      }
      add(.word, start);
      continue;
    }
    i++;
    if (_pairs(c, unit(i))) i++;
    add(.symbol, start);
  }
}

/// Operators of two characters stay together: <=, >=, <>, !=, ||, ::, ->,
/// =>, :=.
bool _pairs(int a, int b) => switch ((a, b)) {
  (0x3C, 0x3D) || (0x3E, 0x3D) || (0x3C, 0x3E) || (0x21, 0x3D) => true,
  (0x7C, 0x7C) || (0x3A, 0x3A) || (0x2D, 0x3E) || (0x3D, 0x3E) => true,
  (0x3A, 0x3D) => true,
  _ => false,
};

bool isSqlSpace(int c) =>
    c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0x0C;

bool isSqlDigit(int c) => c >= 0x30 && c <= 0x39;

/// Letters, digits, _, $ and characters past ASCII: names, keywords and
/// numbers.
bool isSqlWordPart(int c) =>
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c == 0x24 ||
    c > 0x7F;
