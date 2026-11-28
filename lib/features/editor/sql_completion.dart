/// SQL completion from the statement around the caret: keywords, tables,
/// and columns of the tables the statement refers to (by name or alias).
///
/// It works on tokens, not a full SQL parser: enough for the common
/// shapes (`FROM a x, b AS y JOIN c ON …`, `UPDATE t SET`, `INSERT INTO t`)
/// and forgiving with half-written statements.
library;

import '../../drivers/sql_dialect.dart';

enum SuggestionKind { keyword, table, column }

class Suggestion {
  const Suggestion(this.word, this.kind, [this.detail = '']);

  final String word;
  final SuggestionKind kind;

  /// A column's type, or a table's schema.
  final String detail;

  @override
  bool operator ==(Object other) =>
      other is Suggestion && other.word == word && other.kind == kind;

  @override
  int get hashCode => Object.hash(word, kind);

  @override
  String toString() => '${kind.name}:$word';
}

/// What completion knows about the database, read synchronously while
/// typing. Columns of a table may not be loaded yet: [columnsOf] returns
/// null and starts loading them for the next keystroke.
abstract interface class CompletionSource {
  List<String> get tables;

  List<({String name, String type})>? columnsOf(String table);
}

/// The identifier being typed at [caret] and the one before its dot.
({String input, String? qualifier, int start}) wordAt(String text, int caret) {
  var start = caret;
  while (start > 0 && _isIdentifierPart(text.codeUnitAt(start - 1))) {
    start--;
  }
  final input = text.substring(start, caret);
  String? qualifier;
  if (start > 0 && text.codeUnitAt(start - 1) == 0x2E) {
    var q = start - 1;
    final quote = q > 0 ? text.codeUnitAt(q - 1) : 0;
    if (quote == 0x22 || quote == 0x60) {
      // "quoted name" or `quoted name`.
      final open = text.lastIndexOf(String.fromCharCode(quote), q - 2);
      if (open >= 0) qualifier = text.substring(open + 1, q - 1);
    } else {
      while (q > 0 && _isIdentifierPart(text.codeUnitAt(q - 1))) {
        q--;
      }
      if (q < start - 1) qualifier = text.substring(q, start - 1);
    }
  }
  return (input: input, qualifier: qualifier, start: start);
}

/// Tables a statement refers to, by every name it can be reached with:
/// lower-cased alias or table name → table name as written (without
/// quotes; `schema.table` keeps its schema).
Map<String, String> tableReferences(String statement) {
  final tokens = _tokens(statement);
  final refs = <String, String>{};
  var i = 0;
  while (i < tokens.length) {
    final upper = tokens[i].toUpperCase();
    if (!const {'FROM', 'JOIN', 'UPDATE', 'INTO'}.contains(upper)) {
      i++;
      continue;
    }
    i++;
    // A FROM list: table [AS] alias, table [AS] alias, …
    while (i < tokens.length && _isName(tokens[i])) {
      final table = _unquote(tokens[i]);
      refs[table.toLowerCase()] = table;
      refs[table.split('.').last.toLowerCase()] = table;
      i++;
      if (i < tokens.length && tokens[i].toUpperCase() == 'AS') i++;
      if (i < tokens.length && _isName(tokens[i])) {
        refs[_unquote(tokens[i]).toLowerCase()] = table;
        i++;
      }
      if (upper == 'FROM' && i < tokens.length && tokens[i] == ',') {
        i++;
        continue;
      }
      break;
    }
  }
  return refs;
}

/// Suggestions for the caret at [caret] in [statement].
List<Suggestion> suggest({
  required String statement,
  required int caret,
  required CompletionSource source,
  required List<String> keywords,
}) {
  final word = wordAt(statement, caret);
  final input = word.input.toLowerCase();
  bool matches(String candidate) =>
      candidate.toLowerCase().startsWith(input) &&
      candidate.toLowerCase() != input;

  final refs = tableReferences(statement);
  List<Suggestion> columnsOf(String table) => [
    for (final c in source.columnsOf(table) ?? const [])
      if (matches(c.name)) Suggestion(c.name, SuggestionKind.column, c.type),
  ];

  // alias.  → that table's columns, even before typing anything.
  final qualifier = word.qualifier;
  if (qualifier != null) {
    final table = refs[qualifier.toLowerCase()];
    return table == null ? const [] : columnsOf(table);
  }
  if (input.isEmpty) return const [];

  final tables = [
    for (final t in source.tables)
      if (matches(t)) Suggestion(t, SuggestionKind.table),
  ];
  if (_expectsTable(statement.substring(0, word.start))) return tables;

  final columns = <Suggestion>{
    for (final table in refs.values.toSet()) ...columnsOf(table),
  };
  return [
    ...columns,
    for (final k in keywords)
      if (matches(k)) Suggestion(k, SuggestionKind.keyword),
    ...tables,
  ];
}

/// Columns for the word at [caret] in [text], a WHERE or ORDER BY clause
/// of one table's query, and where the text they replace starts: an
/// opening quote before the word is replaced with it. Nothing inside a
/// string literal.
({List<Suggestion> suggestions, int start}) suggestColumns(
  String text,
  int caret,
  List<({String name, String type})> columns,
) {
  final word = wordAt(text, caret);
  final before = text.substring(0, word.start);
  if (_count(before, "'").isOdd) return (suggestions: const [], start: caret);
  var start = word.start;
  if (start > 0) {
    final quote = text[start - 1];
    if ((quote == '"' || quote == '`') && _count(before, quote).isOdd) {
      start--;
    }
  }
  final input = word.input.toLowerCase();
  if (input.isEmpty && start == word.start) {
    return (suggestions: const [], start: start);
  }
  return (
    suggestions: [
      for (final c in columns)
        if (c.name.toLowerCase().startsWith(input) &&
            c.name.toLowerCase() != input)
          Suggestion(c.name, SuggestionKind.column, c.type),
    ],
    start: start,
  );
}

int _count(String text, String char) => char.allMatches(text).length;

/// [name] as it goes into SQL: bare when [dialect] reads it back as the
/// same name and it is no keyword, quoted otherwise.
String typedName(String name, SqlDialect dialect) =>
    dialect.readsBare(name) && !_keywords.contains(name.toUpperCase())
    ? name
    : dialect.quoteIdentifier(name);

final _keywords = sqlKeywords.toSet();

/// Whether the text before the word ends where a table name goes.
bool _expectsTable(String before) {
  final tokens = _tokens(before);
  if (tokens.isEmpty) return false;
  final last = tokens.last.toUpperCase();
  if (const {'FROM', 'JOIN', 'UPDATE', 'INTO', 'TABLE'}.contains(last)) {
    return true;
  }
  if (last != ',') return false;
  // A comma inside a FROM list: the last clause keyword decides.
  for (var i = tokens.length - 1; i >= 0; i--) {
    final t = tokens[i].toUpperCase();
    if (t == 'FROM') return true;
    if (_clauses.contains(t)) return false;
  }
  return false;
}

const _clauses = {
  'SELECT',
  'WHERE',
  'ON',
  'SET',
  'GROUP',
  'ORDER',
  'HAVING',
  'LIMIT',
  'VALUES',
  'RETURNING',
  'UNION',
  'JOIN',
};

/// Words that end a table reference instead of naming an alias.
const _notAliases = {
  'WHERE',
  'JOIN',
  'ON',
  'LEFT',
  'RIGHT',
  'INNER',
  'OUTER',
  'FULL',
  'CROSS',
  'NATURAL',
  'GROUP',
  'ORDER',
  'LIMIT',
  'OFFSET',
  'SET',
  'VALUES',
  'USING',
  'WINDOW',
  'HAVING',
  'UNION',
  'EXCEPT',
  'INTERSECT',
  'RETURNING',
  'AS',
  'SELECT',
  'DEFAULT',
  'LATERAL',
  'FETCH',
  'FOR',
  'WITH',
};

bool _isName(String token) =>
    token.isNotEmpty &&
    (token.startsWith('"') ||
        token.startsWith('`') ||
        _isIdentifierStart(token.codeUnitAt(0))) &&
    !_notAliases.contains(token.toUpperCase());

String _unquote(String name) => name.replaceAll(RegExp('["`]'), '');

/// Identifiers (with `.` parts, "quotes" and `backticks`), commas and
/// parentheses; strings and comments are skipped.
List<String> _tokens(String sql) => [
  for (final m in _tokenPattern.allMatches(sql))
    if (m.group(1) != null) m.group(1)!,
];

final _tokenPattern = RegExp(
  r"'(?:[^']|'')*'|--[^\n]*|/\*[\s\S]*?\*/"
  r'|((?:"[^"]*"|`[^`]*`|[A-Za-z_\u0080-￿][\w$\u0080-￿]*)'
  r'(?:\.(?:"[^"]*"|`[^`]*`|[A-Za-z_\u0080-￿][\w$\u0080-￿]*))*|[(),;])',
);

bool _isIdentifierStart(int c) =>
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x5F ||
    c >= 0x80;

bool _isIdentifierPart(int c) =>
    _isIdentifierStart(c) || (c >= 0x30 && c <= 0x39) || c == 0x24;

/// Keywords offered while typing, upper case.
const sqlKeywords = [
  'SELECT',
  'FROM',
  'WHERE',
  'AND',
  'OR',
  'NOT',
  'NULL',
  'IS',
  'IN',
  'BETWEEN',
  'LIKE',
  'EXISTS',
  'AS',
  'DISTINCT',
  'JOIN',
  'LEFT',
  'RIGHT',
  'INNER',
  'OUTER',
  'FULL',
  'CROSS',
  'ON',
  'USING',
  'GROUP',
  'BY',
  'ORDER',
  'ASC',
  'DESC',
  'HAVING',
  'LIMIT',
  'OFFSET',
  'UNION',
  'ALL',
  'EXCEPT',
  'INTERSECT',
  'INSERT',
  'INTO',
  'VALUES',
  'UPDATE',
  'SET',
  'DELETE',
  'CREATE',
  'TABLE',
  'VIEW',
  'INDEX',
  'DROP',
  'ALTER',
  'ADD',
  'COLUMN',
  'PRIMARY',
  'KEY',
  'FOREIGN',
  'REFERENCES',
  'UNIQUE',
  'DEFAULT',
  'CHECK',
  'CASE',
  'WHEN',
  'THEN',
  'ELSE',
  'END',
  'WITH',
  'RETURNING',
  'BEGIN',
  'COMMIT',
  'ROLLBACK',
  'TRUE',
  'FALSE',
  'COUNT',
  'SUM',
  'AVG',
  'MIN',
  'MAX',
  'COALESCE',
  'CAST',
];
