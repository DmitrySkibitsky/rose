// Access SQL to SQLite's: what differs is rewritten, the rest passes
// through (docs/architecture/008-access.md#access-sql).

import '../database_connection.dart';
import 'access_dates.dart';
import 'access_domain.dart';
import 'access_functions.dart';

/// Translates one Access SQL statement into SQLite's. Throws a
/// [SqlException] whose offset is in [statement] for what has no SQLite
/// counterpart.
String translateAccessSql(String statement) =>
    _Translator(statement, _tokenize(statement)).translate();

enum _Kind() {
  word,
  bracketed,
  string,
  number,
  date,
  symbol,
}

final class const _Token(
  final _Kind kind,
  final String text,
  final int start, {

  /// The value of a string, the name in a bracketed name, a date's text.
  final String? value,
}) {
  String get upper => text.toUpperCase();
  bool isWord(String word) => kind == .word && upper == word;
  bool isSymbol(String symbol) => kind == .symbol && text == symbol;
}

List<_Token> _tokenize(String sql) {
  final tokens = <_Token>[];
  var i = 0;
  Never fail(String message, int at) => throw SqlException(message, offset: at);
  while (i < sql.length) {
    final c = sql[i];
    final start = i;
    if (c.trim().isEmpty) {
      i++;
    } else if (sql.startsWith('--', i)) {
      final end = sql.indexOf('\n', i);
      i = end < 0 ? sql.length : end + 1;
    } else if (sql.startsWith('/*', i)) {
      final end = sql.indexOf('*/', i + 2);
      if (end < 0) fail('Unterminated comment', start);
      i = end + 2;
    } else if (c == '[') {
      final end = sql.indexOf(']', i + 1);
      if (end < 0) fail('Unterminated name: no ]', start);
      i = end + 1;
      tokens.add(
        _Token(
          .bracketed,
          sql.substring(start, i),
          start,
          value: sql.substring(start + 1, end),
        ),
      );
    } else if (c == "'" || c == '"') {
      final value = StringBuffer();
      i++;
      while (true) {
        if (i >= sql.length) fail('Unterminated string', start);
        if (sql[i] == c) {
          if (i + 1 < sql.length && sql[i + 1] == c) {
            value.write(c);
            i += 2;
            continue;
          }
          i++;
          break;
        }
        value.write(sql[i++]);
      }
      tokens.add(
        _Token(
          .string,
          sql.substring(start, i),
          start,
          value: value.toString(),
        ),
      );
    } else if (c == '#') {
      final end = sql.indexOf('#', i + 1);
      if (end < 0) fail('Unterminated date: no closing #', start);
      i = end + 1;
      tokens.add(
        _Token(
          .date,
          sql.substring(start, i),
          start,
          value: sql.substring(start + 1, end),
        ),
      );
    } else if (_number.matchAsPrefix(sql, i) case final m?
        when _isDigit(c) || (c == '.' && !_followsName(tokens))) {
      i = m.end;
      tokens.add(_Token(.number, m[0]!, start));
    } else if (_word.matchAsPrefix(sql, i) case final m?) {
      i = m.end;
      tokens.add(_Token(.word, m[0]!, start));
    } else {
      final symbol = _symbols.firstWhere(
        (s) => sql.startsWith(s, i),
        orElse: () => fail('Unexpected character $c', start),
      );
      i += symbol.length;
      tokens.add(_Token(.symbol, symbol, start));
    }
  }
  return tokens;
}

bool _isDigit(String c) => (c.codeUnitAt(0) ^ 0x30) <= 9;

/// Whether a `.` here separates a name from its member, as in `t.5`.
bool _followsName(List<_Token> tokens) =>
    tokens.isNotEmpty &&
    (tokens.last.kind == .word ||
        tokens.last.kind == .bracketed ||
        tokens.last.isSymbol(')'));

final _number = RegExp(r'(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?');
final _word = RegExp(r'[\p{L}_][\p{L}\p{N}_$]*', unicode: true);
const _symbols = [
  '<=', '>=', '<>', '!=', '==', '||', //
  '=', '<', '>', '+', '-', '*', '/', r'\', '^', '&', '%',
  '(', ')', ',', '.', '!', ';', '?',
];

/// Words of clauses and operators: never a name or a function. Any other
/// word is a name, written as it is.
const _clauseWords = {
  'SELECT', 'FROM', 'WHERE', 'GROUP', 'BY', 'HAVING', 'ORDER', 'ASC', //
  'DESC', 'AS', 'ON', 'USING', 'JOIN', 'INNER', 'LEFT', 'RIGHT', 'OUTER',
  'FULL', 'CROSS', 'NATURAL', 'UNION', 'ALL', 'INTERSECT', 'EXCEPT',
  'DISTINCT', 'DISTINCTROW', 'TOP', 'PERCENT', 'INTO', 'VALUES', 'SET',
  'INSERT', 'UPDATE', 'DELETE', 'CREATE', 'DROP', 'ALTER', 'TABLE',
  'INDEX', 'VIEW', 'WITH', 'OWNERACCESS', 'OPTION', 'LIMIT', 'OFFSET',
  'TRANSFORM', 'PIVOT', 'PARAMETERS', 'WHEN', 'THEN', 'ELSE', 'END',
  'ESCAPE', 'COLLATE', 'PRAGMA', 'EXPLAIN', 'BEGIN', 'COMMIT', 'ROLLBACK',
  // Operators: they end the operand before them.
  'AND', 'OR', 'XOR', 'EQV', 'IMP', 'MOD', 'NOT', 'LIKE', 'ALIKE', 'IS',
  'IN', 'BETWEEN',
};

class _Translator(final String sql, final List<_Token> tokens) {
  var _at = 0;

  /// The parameters the statement declares, in lower case: a reference to
  /// one reads its value ([parameterFunction]).
  final _parameters = <String>{};

  /// The aliases of the SELECT list being read, by lower-case name, with
  /// their expressions: Access lets a later column use an earlier one's
  /// alias; null outside a SELECT list.
  Map<String, String>? _aliases;

  String translate() {
    if (_actionQuery() case final rewritten?) return rewritten;
    _at = 0;
    final out = _sequence(nested: false);
    if (_at < tokens.length) _unexpected(tokens[_at]);
    return out;
  }

  /// An UPDATE or DELETE of Access' own forms, which SQLite does not
  /// have: one whose source joins tables, and a DELETE that lists what it
  /// deletes (`DELETE T.* FROM T`). The rows to change are found by a
  /// SELECT over the whole source; null for any other statement.
  String? _actionQuery() {
    if (_peek?.isWord('PARAMETERS') ?? false) {
      _at++;
      _declareParameters();
    }
    final start = _at;
    final verb = _peek;
    if (verb == null || !(verb.isWord('UPDATE') || verb.isWord('DELETE'))) {
      return null;
    }
    // The statement's clauses: where SET, FROM and WHERE are, outside
    // parentheses.
    int? at(String word, int from) {
      var depth = 0;
      for (var i = from; i < tokens.length; i++) {
        final t = tokens[i];
        if (t.isSymbol('(')) depth++;
        if (t.isSymbol(')')) depth--;
        if (depth == 0 && t.isWord(word)) return i;
      }
      return null;
    }

    var end = tokens.length;
    while (end > start && tokens[end - 1].isSymbol(';')) {
      end--;
    }
    List<_Token> part(int from, int to) => tokens.sublist(from, to);
    String run(List<_Token> part, String Function(_Translator) read) {
      final t = _Translator(sql, part).._parameters.addAll(_parameters);
      final out = read(t);
      if (t._at < part.length) t._unexpected(part[t._at]);
      return out;
    }

    String clauses(List<_Token> p) => run(p, (t) => t._sequence(nested: false));
    if (verb.isWord('UPDATE')) {
      final set = at('SET', start + 1);
      if (set == null) return null;
      final source = part(start + 1, set);
      if (!_joins(source)) return null;
      final where = at('WHERE', set + 1);
      final assignments = _split(part(set + 1, where ?? end));
      String? target;
      final columns = <String>[];
      final values = <String>[];
      for (final a in assignments) {
        // `T.c = expression`: the table must be named, the source has
        // several.
        if (a.length < 5 ||
            !a[1].isSymbol('.') ||
            !a[3].isSymbol('=') ||
            a[0].kind == .symbol ||
            a[2].kind == .symbol) {
          throw SqlException(
            'In an UPDATE of joined tables, name the table of each column '
            'it sets',
            offset: a.first.start,
          );
        }
        final table = a[0].value ?? a[0].text;
        if (target != null && target.toLowerCase() != table.toLowerCase()) {
          _unsupported(a[0], 'UPDATEs of several tables');
        }
        target = table;
        columns.add(_quoted(a[2].value ?? a[2].text));
        values.add(run(a.sublist(4), (t) => t._expression()));
      }
      final real = _tableOf(source, target!);
      final rows = [
        'SELECT ${_quoted(target)}.rowid AS "__rid"',
        for (final (i, v) in values.indexed) ', ($v) AS "__v$i"',
        ' FROM ${clauses(source)}',
        if (where != null) ' WHERE ${clauses(part(where + 1, end))}',
      ].join();
      return 'UPDATE ${_quoted(real)} SET '
          '${[for (final (i, c) in columns.indexed) '$c = "__j"."__v$i"'].join(', ')} '
          'FROM ($rows) AS "__j" WHERE ${_quoted(real)}.rowid = "__j"."__rid"';
    }
    final from = at('FROM', start + 1);
    if (from == null) return null;
    final listed = part(start + 1, from);
    final where = at('WHERE', from + 1);
    final source = part(from + 1, where ?? end);
    final condition = where == null
        ? ''
        : ' WHERE ${clauses(part(where + 1, end))}';
    if (!_joins(source)) {
      return 'DELETE FROM ${clauses(source)}$condition';
    }
    // `DELETE T.* FROM T INNER JOIN …`: the rows of T the source finds.
    if (listed.length < 3 || !listed[1].isSymbol('.')) {
      throw SqlException(
        'In a DELETE from joined tables, name the table: DELETE T.* FROM …',
        offset: verb.start,
      );
    }
    final target = listed.first.value ?? listed.first.text;
    final real = _tableOf(source, target);
    return 'DELETE FROM ${_quoted(real)} WHERE rowid IN '
        '(SELECT ${_quoted(target)}.rowid FROM ${clauses(source)}$condition)';
  }

  /// Whether [source], a FROM clause's tokens, has more than one table.
  static bool _joins(List<_Token> source) =>
      source.any((t) => t.isWord('JOIN') || t.isSymbol(','));

  /// [tokens] cut at the commas outside parentheses.
  static List<List<_Token>> _split(List<_Token> tokens) {
    final out = <List<_Token>>[[]];
    var depth = 0;
    for (final t in tokens) {
      if (t.isSymbol('(')) depth++;
      if (t.isSymbol(')')) depth--;
      if (depth == 0 && t.isSymbol(',')) {
        out.add([]);
      } else {
        out.last.add(t);
      }
    }
    return out;
  }

  /// The table [name] stands for in [source]: itself, or the table it is
  /// an alias of (`Heats AS H`, `Heats H`).
  static String _tableOf(List<_Token> source, String name) {
    bool isName(_Token? t) =>
        t != null &&
        (t.kind == .bracketed ||
            (t.kind == .word && !_clauseWords.contains(t.upper)));
    for (var i = 0; i + 1 < source.length; i++) {
      final table = source[i];
      if (!isName(table) || (i > 0 && source[i - 1].isSymbol('.'))) continue;
      if (i + 1 < source.length && source[i + 1].isSymbol('.')) continue;
      var aliasAt = i + 1;
      if (source[aliasAt].isWord('AS')) aliasAt++;
      if (aliasAt >= source.length || !isName(source[aliasAt])) continue;
      final alias = source[aliasAt].value ?? source[aliasAt].text;
      if (alias.toLowerCase() == name.toLowerCase()) {
        return table.value ?? table.text;
      }
    }
    return name;
  }

  static String _quoted(String name) => '"${name.replaceAll('"', '""')}"';

  _Token? get _peek => _at < tokens.length ? tokens[_at] : null;
  _Token? _peekAt(int ahead) =>
      _at + ahead < tokens.length ? tokens[_at + ahead] : null;
  _Token _next() {
    if (_at >= tokens.length) {
      throw SqlException('Incomplete statement', offset: sql.length);
    }
    return tokens[_at++];
  }

  /// Whether [t], the next token, is a clause's or an operator's word;
  /// Left and Right are functions as well.
  bool _isClauseWord(_Token t) =>
      _clauseWords.contains(t.upper) &&
      !((_peekAt(1)?.isSymbol('(') ?? false) &&
          accessFunctionSqlName(t.text.toLowerCase()) != null);

  bool _acceptWord(String word) {
    if (_peek?.isWord(word) ?? false) {
      _at++;
      return true;
    }
    return false;
  }

  bool _acceptSymbol(String symbol) {
    if (_peek?.isSymbol(symbol) ?? false) {
      _at++;
      return true;
    }
    return false;
  }

  void _expectSymbol(String symbol) {
    if (!_acceptSymbol(symbol)) {
      final t = _peek;
      throw SqlException('Expected $symbol', offset: t?.start ?? sql.length);
    }
  }

  Never _unexpected(_Token t) =>
      throw SqlException('Unexpected ${t.text}', offset: t.start);

  Never _unsupported(_Token t, String what) =>
      throw SqlException('$what are not supported', offset: t.start);

  /// Clauses and expressions up to a closing parenthesis, if [nested], or
  /// the end. `TOP n` becomes a `LIMIT` at the end of its query.
  String _sequence({required bool nested}) {
    // A function's arguments see the list's aliases; a subquery's SELECT
    // starts its own, and the list's are back after it.
    final outer = _aliases;
    try {
      return _clauses(nested: nested);
    } finally {
      _aliases = outer;
    }
  }

  String _clauses({required bool nested}) {
    final parts = <String>[];
    String? limit;
    var percent = false;
    var compound = false;
    for (var t = _peek; t != null; t = _peek) {
      if (t.isSymbol(')')) {
        if (nested) break;
        _unexpected(t);
      }
      if (t.isSymbol(';')) {
        // One statement at a time: the runner splits the script.
        _at++;
        continue;
      }
      if (t.isSymbol(',')) {
        _at++;
        if (parts.isEmpty) _unexpected(t);
        parts.last = '${parts.last},';
        continue;
      }
      if (t.kind != .word || !_isClauseWord(t)) {
        parts.add(_expression());
        continue;
      }
      _at++;
      if (const {
        'FROM', 'WHERE', 'GROUP', 'HAVING', 'ORDER', 'UNION', 'INTERSECT', //
        'EXCEPT', 'INTO', 'SET', 'VALUES',
      }.contains(t.upper)) {
        _aliases = null;
      }
      switch (t.upper) {
        case 'SELECT':
          _aliases = {};
          parts.add('SELECT');
          for (var m = _peek; m != null && m.kind == .word; m = _peek) {
            if (m.upper == 'DISTINCTROW') {
              // Distinct whole rows of the tables: the rows of one table
              // are distinct already.
              _at++;
            } else if (m.upper == 'DISTINCT' || m.upper == 'ALL') {
              _at++;
              parts.add(m.upper);
            } else if (m.upper == 'TOP') {
              _at++;
              final n = _next();
              if (n.kind != .number) _unexpected(n);
              percent = _acceptWord('PERCENT');
              if (compound) _unsupported(m, 'TOP in a UNION');
              limit = n.text;
            } else {
              break;
            }
          }
        case 'UNION' || 'INTERSECT' || 'EXCEPT':
          if (limit != null) _unsupported(t, 'TOP in a UNION');
          compound = true;
          parts.add(t.upper);
        case 'SET':
          parts.add('SET ${_assignments()}');
        case 'AS':
          // An alias may be any word in Access, `join` too: always quoted.
          final alias = _peek;
          if (alias != null &&
              (alias.kind == .word ||
                  alias.kind == .bracketed ||
                  alias.kind == .string)) {
            _at++;
            final name = alias.value ?? alias.text;
            if (_aliases case final aliases? when parts.isNotEmpty) {
              aliases[name.toLowerCase()] = parts.last;
            }
            parts.add('AS "${name.replaceAll('"', '""')}"');
          } else {
            parts.add('AS');
          }
        case 'TRANSFORM' || 'PIVOT':
          _unsupported(t, 'Crosstab queries');
        case 'PARAMETERS':
          _declareParameters();
        case 'WITH' when _peek?.isWord('OWNERACCESS') ?? false:
          _at++;
          if (!_acceptWord('OPTION')) _unexpected(_next());
        case 'NOT':
          _at--;
          parts.add(_expression());
        case 'IN':
          _unsupported(t, 'Tables in other databases');
        case 'AND' ||
            'OR' ||
            'XOR' ||
            'EQV' ||
            'IMP' ||
            'MOD' ||
            'LIKE' ||
            'ALIKE' ||
            'IS' ||
            'BETWEEN':
          _unexpected(t);
        default:
          parts.add(t.upper);
      }
    }
    if (limit != null) {
      // TOP n PERCENT: n in a hundred of the rows, rounded up, as Access.
      final rows = percent
          ? '(SELECT CAST(COUNT(*) * $limit / 100.0 AS INTEGER) + '
                '(COUNT(*) * $limit / 100.0 > CAST(COUNT(*) * $limit / 100.0 '
                'AS INTEGER)) FROM (${parts.join(' ')}))'
          : limit;
      parts.add('LIMIT $rows');
    }
    return parts.join(' ');
  }

  /// `SET a = 1, t.b = 2` of an UPDATE: SQLite takes the column without its
  /// table.
  String _assignments() {
    final out = <String>[];
    do {
      final target = _next();
      if (target.kind != .word && target.kind != .bracketed) {
        _unexpected(target);
      }
      final name = _name(target).split('.').last;
      _expectSymbol('=');
      out.add('$name = ${_expression()}');
    } while (_acceptSymbol(','));
    return out.join(', ');
  }

  // Access' operator precedence, loosest first.

  String _expression() => _imp();

  String _imp() {
    var left = _eqv();
    while (_acceptWord('IMP')) {
      left = '${AccessOperator.imp.sqlName}($left, ${_eqv()})';
    }
    return left;
  }

  String _eqv() {
    var left = _xor();
    while (_acceptWord('EQV')) {
      left = '${AccessOperator.eqv.sqlName}($left, ${_xor()})';
    }
    return left;
  }

  String _xor() {
    var left = _or();
    while (_acceptWord('XOR')) {
      left = '${AccessOperator.xor.sqlName}($left, ${_or()})';
    }
    return left;
  }

  String _or() {
    var left = _and();
    while (_acceptWord('OR')) {
      left = '($left OR ${_and()})';
    }
    return left;
  }

  String _and() {
    var left = _not();
    while (_acceptWord('AND')) {
      left = '($left AND ${_not()})';
    }
    return left;
  }

  String _not() {
    if (_acceptWord('NOT')) return '(NOT ${_not()})';
    return _comparison();
  }

  String _comparison() {
    var left = _concatenation();
    for (var t = _peek; t != null; t = _peek) {
      if (t.kind == .symbol && _comparisons.containsKey(t.text)) {
        _at++;
        left = '($left ${_comparisons[t.text]} ${_concatenation()})';
        continue;
      }
      if (t.kind != .word) break;
      final negated = t.upper == 'NOT';
      final operator = negated ? _peekAt(1) : t;
      if (operator == null || operator.kind != .word) break;
      final not = negated ? 'NOT ' : '';
      switch (operator.upper) {
        case 'LIKE' || 'ALIKE':
          _at += negated ? 2 : 1;
          left = '($left ${not}LIKE ${_concatenation()})';
        case 'BETWEEN':
          _at += negated ? 2 : 1;
          final low = _concatenation();
          if (!_acceptWord('AND')) _unexpected(_next());
          left = '($left ${not}BETWEEN $low AND ${_concatenation()})';
        case 'IN':
          if (!negated && (_peekAt(1)?.kind == .string)) {
            // `FROM t IN 'other.mdb'`
            _unsupported(t, 'Tables in other databases');
          }
          _at += negated ? 2 : 1;
          _expectSymbol('(');
          final list = _sequence(nested: true);
          _expectSymbol(')');
          left = '($left ${not}IN ($list))';
        case 'IS' when !negated:
          _at++;
          final isNot = _acceptWord('NOT') ? 'NOT ' : '';
          if (!_acceptWord('NULL')) _unexpected(_next());
          left = '($left IS ${isNot}NULL)';
        default:
          return left;
      }
    }
    return left;
  }

  String _concatenation() {
    var left = _additive();
    while (true) {
      if (_acceptSymbol('&')) {
        left = '${AccessOperator.concat.sqlName}($left, ${_additive()})';
      } else if (_acceptSymbol('||')) {
        left = '($left || ${_additive()})';
      } else {
        return left;
      }
    }
  }

  String _additive() {
    var left = _modulo();
    while (true) {
      if (_acceptSymbol('+')) {
        left = '${AccessOperator.add.sqlName}($left, ${_modulo()})';
      } else if (_acceptSymbol('-')) {
        left = '${AccessOperator.subtract.sqlName}($left, ${_modulo()})';
      } else {
        return left;
      }
    }
  }

  String _modulo() {
    var left = _integerDivision();
    while (_acceptWord('MOD')) {
      left = '${AccessOperator.mod.sqlName}($left, ${_integerDivision()})';
    }
    return left;
  }

  String _integerDivision() {
    var left = _multiplicative();
    while (_acceptSymbol(r'\')) {
      left = '${AccessOperator.intdiv.sqlName}($left, ${_multiplicative()})';
    }
    return left;
  }

  String _multiplicative() {
    var left = _unary();
    while (true) {
      if (_acceptSymbol('*')) {
        left = '($left * ${_unary()})';
      } else if (_acceptSymbol('/')) {
        left = '${AccessOperator.divide.sqlName}($left, ${_unary()})';
      } else if (_acceptSymbol('%')) {
        left = '($left % ${_unary()})';
      } else {
        return left;
      }
    }
  }

  String _unary() {
    if (_acceptSymbol('-')) return '(- ${_unary()})';
    if (_acceptSymbol('+')) return _unary();
    return _power();
  }

  String _power() {
    var left = _postfix();
    while (_acceptSymbol('^')) {
      // `2 ^ -1` is allowed; `-2 ^ 2` is -(2 ^ 2).
      final right = _acceptSymbol('-') ? '(- ${_postfix()})' : _postfix();
      left = '${AccessOperator.power.sqlName}($left, $right)';
    }
    return left;
  }

  String _postfix() {
    var value = _primary();
    if (_acceptWord('COLLATE')) value = '$value COLLATE ${_next().text}';
    return value;
  }

  String _primary() {
    final t = _next();
    switch (t.kind) {
      case .number:
        return t.text;
      case .string:
        return _literal(t.value!);
      case .date:
        final date = parseAccessDate(t.value!);
        if (date == null) {
          throw SqlException('Not a date: ${t.text}', offset: t.start);
        }
        return _literal(formatAccessDate(date));
      case .symbol:
        if (t.text == '*' || t.text == '?') return t.text;
        if (t.text == '(') {
          final inner = _sequence(nested: true);
          _expectSymbol(')');
          return '($inner)';
        }
        _unexpected(t);
      case .bracketed:
        return _name(t);
      case .word:
        switch (t.upper) {
          case 'NULL':
            return 'NULL';
          // Yes/No columns hold 1 and 0 in the copy, so True is 1; Yes and
          // No are Access' words for them too.
          case 'TRUE' || 'YES':
            return '1';
          case 'FALSE' || 'NO':
            return '0';
          case 'EXISTS':
            _expectSymbol('(');
            final query = _sequence(nested: true);
            _expectSymbol(')');
            return 'EXISTS ($query)';
          case 'CASE':
            return _case();
        }
        _at--;
        if (_isClauseWord(t)) _unexpected(t);
        _at++;
        if (_peek?.isSymbol('(') ?? false) return _call(t);
        return _name(t);
    }
  }

  String _case() {
    final parts = ['CASE'];
    if (!(_peek?.isWord('WHEN') ?? false)) parts.add(_expression());
    while (_acceptWord('WHEN')) {
      parts.add('WHEN ${_expression()}');
      if (!_acceptWord('THEN')) _unexpected(_next());
      parts.add('THEN ${_expression()}');
    }
    if (_acceptWord('ELSE')) parts.add('ELSE ${_expression()}');
    if (!_acceptWord('END')) _unexpected(_next());
    return '${parts.join(' ')} END';
  }

  /// A function call: Access' own functions run as the `acc_` functions of
  /// [registerAccessFunctions], any other is SQLite's.
  String _call(_Token name) {
    _expectSymbol('(');
    final arguments = _sequence(nested: true);
    _expectSymbol(')');
    final key = name.text.toLowerCase().replaceAll(r'$', '');
    final function = accessFunctionSqlName(key) ?? name.text;
    return '$function($arguments)';
  }

  /// `PARAMETERS name type, …;`: the names, kept for their references; the
  /// declaration itself has no counterpart.
  void _declareParameters() {
    var depth = 0;
    var first = true;
    for (var t = _peek; t != null; t = _peek) {
      _at++;
      if (t.isSymbol('(')) depth++;
      if (t.isSymbol(')')) depth--;
      if (depth == 0 && t.isSymbol(';')) return;
      if (depth == 0 && t.isSymbol(',')) {
        first = true;
        continue;
      }
      if (first && (t.kind == .bracketed || t.kind == .word)) {
        final next = _peek;
        // Forms![f]![c] is a form's control, read as one.
        if (!(next?.isSymbol('!') ?? false) &&
            !(next?.isSymbol('.') ?? false)) {
          _parameters.add((t.value ?? t.text).toLowerCase());
        }
      }
      first = false;
    }
  }

  /// A name and its members: `t.c`, `[t].[c]`, `t.*`; `Forms!f!c` reads
  /// the control of an open form ([formValueFunction]).
  String _name(_Token first) {
    final parts = [_identifier(first)];
    final names = [first.value ?? first.text];
    while ((_peek?.isSymbol('.') ?? false) || (_peek?.isSymbol('!') ?? false)) {
      _at++;
      final member = _next();
      if (member.isSymbol('*')) {
        parts.add('*');
        break;
      }
      if (member.kind != .word && member.kind != .bracketed) {
        _unexpected(member);
      }
      // A member may be a word SQLite keeps for itself, `Units.Order`.
      parts.add(
        member.kind == .word && _sqliteKeywords.contains(member.upper)
            ? '"${member.text}"'
            : _identifier(member),
      );
      names.add(member.value ?? member.text);
    }
    if (names.length == 1 && _parameters.contains(names.first.toLowerCase())) {
      return '$parameterFunction(${_literal(names.first)})';
    }
    if (names.length == 1) {
      if (_aliases?[names.first.toLowerCase()] case final expression?) {
        return '($expression)';
      }
    }
    if (names.length >= 3 && names.first.toLowerCase() == 'forms') {
      // Forms!Main!Sub.Form!Control is the subform's control.
      return '$formValueFunction(${_literal(names[1])}, '
          '${_literal(names.last)})';
    }
    return parts.join('.');
  }

  String _identifier(_Token t) =>
      t.kind == .bracketed ? '"${t.value!.replaceAll('"', '""')}"' : t.text;
}

const _comparisons = {
  '=': '=',
  '==': '=',
  '<>': '<>',
  '!=': '<>',
  '<': '<',
  '>': '>',
  '<=': '<=',
  '>=': '>=',
};

String _literal(String value) => "'${value.replaceAll("'", "''")}'";

/// [sql] with each crosstab query in it, the whole statement or one in
/// parentheses (a subquery, a report's source in its query), put as the
/// Access SQL [build] makes of it.
String expandCrosstabs(String sql, String Function(AccessCrosstab) build) {
  if (parseCrosstab(sql) case final crosstab?) return build(crosstab);
  final tokens = _tokenize(sql);
  var out = sql;
  // From the last, so that the offsets of those before stay.
  for (var i = tokens.length - 2; i >= 0; i--) {
    if (!tokens[i].isSymbol('(') || !tokens[i + 1].isWord('TRANSFORM')) {
      continue;
    }
    var depth = 0;
    for (var j = i; j < tokens.length; j++) {
      if (tokens[j].isSymbol('(')) depth++;
      if (tokens[j].isSymbol(')') && --depth == 0) {
        final inner = sql.substring(tokens[i + 1].start, tokens[j].start);
        out =
            '${out.substring(0, tokens[i].start + 1)}'
            '${build(parseCrosstab(inner)!)}'
            '${out.substring(tokens[j].start)}';
        break;
      }
    }
  }
  return out;
}

/// [sql] as a crosstab query; null for any other.
AccessCrosstab? parseCrosstab(String sql) {
  final tokens = _tokenize(sql);
  // Its parameters go before it, and before each query made of it.
  const prefix = '';
  if (tokens.isNotEmpty && tokens.first.isWord('PARAMETERS')) {
    final end = tokens.indexWhere((t) => t.isSymbol(';'));
    if (end < 0) return null;
    final rest = end + 1 < tokens.length ? tokens[end + 1].start : sql.length;
    final declared = '${sql.substring(0, rest).trim()} ';
    return switch (parseCrosstab(sql.substring(rest))) {
      final crosstab? => crosstab._withPrefix(declared),
      null => null,
    };
  }
  if (tokens.isEmpty || !tokens.first.isWord('TRANSFORM')) return null;
  var depth = 0;
  int? select;
  int? pivot;
  int? inList;
  for (final (i, t) in tokens.indexed) {
    if (t.isSymbol('(')) depth++;
    if (t.isSymbol(')')) depth--;
    if (depth != 0 || t.kind != .word) continue;
    if (select == null && t.upper == 'SELECT') select = i;
    if (t.upper == 'PIVOT') pivot = i;
    if (pivot != null &&
        i > pivot &&
        t.upper == 'IN' &&
        (i + 1 < tokens.length && tokens[i + 1].isSymbol('('))) {
      inList = i;
    }
  }
  if (select == null || pivot == null || pivot < select) {
    throw SqlException('A crosstab query needs SELECT and PIVOT', offset: 0);
  }
  String text(int from, int to) => from >= to
      ? ''
      : sql
            .substring(
              tokens[from].start,
              to < tokens.length ? tokens[to].start : sql.length,
            )
            .trim();
  final transform = text(1, select).replaceFirst(
    RegExp(r'\s+AS\s+(\[[^\]]*\]|\w+)\s*$', caseSensitive: false),
    '',
  );
  final call = RegExp(
    r'^(\w+)\s*\((.*)\)$',
    dotAll: true,
  ).firstMatch(transform);
  if (call == null) {
    throw SqlException(
      'A crosstab query whose value is not one aggregate, '
      '$transform, is not supported',
      offset: tokens[1].start,
    );
  }
  // The query's clauses after FROM: its source and conditions, for the
  // pivot's values without the grouping.
  var from = select;
  depth = 0;
  for (var i = select; i < pivot; i++) {
    final t = tokens[i];
    if (t.isSymbol('(')) depth++;
    if (t.isSymbol(')')) depth--;
    if (depth == 0 && t.isWord('FROM')) {
      from = i;
      break;
    }
  }
  var groups = pivot;
  depth = 0;
  for (var i = from; i < pivot; i++) {
    final t = tokens[i];
    if (t.isSymbol('(')) depth++;
    if (t.isSymbol(')')) depth--;
    if (depth == 0 &&
        (t.isWord('GROUP') || t.isWord('HAVING') || t.isWord('ORDER'))) {
      groups = i;
      break;
    }
  }
  List<String>? listed;
  if (inList != null) {
    final inside = <String>[];
    var start = inList + 2;
    depth = 0;
    for (var i = inList + 2; i < tokens.length; i++) {
      final t = tokens[i];
      if (t.isSymbol('(')) depth++;
      if (t.isSymbol(')')) {
        if (depth == 0) {
          inside.add(text(start, i));
          break;
        }
        depth--;
      }
      if (depth == 0 && t.isSymbol(',')) {
        inside.add(text(start, i));
        start = i + 1;
      }
    }
    listed = inside;
  }
  return AccessCrosstab._(
    prefix: prefix,
    function: call[1]!,
    argument: call[2]!.trim(),
    select: (head: text(select, from), source: text(from, pivot)),
    from: text(from, groups),
    pivot: text(
      pivot + 1,
      inList ?? tokens.length,
    ).replaceFirst(RegExp(r';\s*$'), ''),
    listed: listed,
  );
}

/// A crosstab query, `TRANSFORM aggregate SELECT … PIVOT expression
/// [IN (values)]`, in parts: its columns are the pivot's values, which
/// Access reads from the data unless the query lists them
/// (docs/architecture/008-access.md#crosstab-queries).
final class const AccessCrosstab._({
  /// Its `PARAMETERS …;`, or nothing.
  required final String prefix,

  /// The aggregate of its values, such as `Sum`, and what it aggregates.
  required final String function,
  required final String argument,

  /// Its row headings up to FROM, and the clauses from FROM on.
  required final ({String head, String source}) select,

  /// The clauses from FROM to its grouping: where its rows come from.
  required final String from,
  required final String pivot,

  /// The values its `IN` lists, as Access SQL literals; null when the data
  /// gives them.
  required final List<String>? listed,
}) {
  /// The Access SQL of the pivot's values in the data, in the order Access
  /// gives the columns.
  String get valuesQuery =>
      '${prefix}SELECT DISTINCT ($pivot) AS [pivot] $from ORDER BY 1';

  AccessCrosstab _withPrefix(String prefix) => AccessCrosstab._(
    prefix: prefix,
    function: function,
    argument: argument,
    select: select,
    from: from,
    pivot: pivot,
    listed: listed,
  );

  /// The Access SQL of the query, a column for each of [values] (Access
  /// SQL literals, `Null` for none), named [names].
  String query(List<String> values, List<String> names) {
    final argument = this.argument == '*' ? '1' : this.argument;
    final columns = [
      for (final (i, v) in values.indexed)
        ', $function(IIf(${v == 'Null' ? '($pivot) Is Null' : '($pivot) = $v'}, '
            '$argument, Null)) AS [${names[i].replaceAll(']', '')}]',
    ];
    return '$prefix${select.head}${columns.join()} ${select.source}';
  }
}

/// [value], from a pivot's values in the copy, as an Access SQL literal,
/// and the name Access gives its column: `<>` for Null.
({String literal, String name}) crosstabValue(Object? value) => switch (value) {
  null => (literal: 'Null', name: '<>'),
  num n => (literal: '$n', name: '$n'),
  _ => (literal: '"${'$value'.replaceAll('"', '""')}"', name: '$value'),
};

/// SQLite's keywords (sqlite.org/lang_keywords.html): a column of that
/// name needs quotes there, which Access does not ask for after a dot.
const _sqliteKeywords = {
  'ABORT',
  'ACTION',
  'ADD',
  'AFTER',
  'ALL',
  'ALTER',
  'ALWAYS',
  'ANALYZE',
  'AND',
  'AS',
  'ASC',
  'ATTACH',
  'AUTOINCREMENT',
  'BEFORE',
  'BEGIN',
  'BETWEEN',
  'BY',
  'CASCADE',
  'CASE',
  'CAST',
  'CHECK',
  'COLLATE',
  'COLUMN',
  'COMMIT',
  'CONFLICT',
  'CONSTRAINT',
  'CREATE',
  'CROSS',
  'CURRENT',
  'CURRENT_DATE',
  'CURRENT_TIME',
  'CURRENT_TIMESTAMP',
  'DATABASE',
  'DEFAULT',
  'DEFERRABLE',
  'DEFERRED',
  'DELETE',
  'DESC',
  'DETACH',
  'DISTINCT',
  'DO',
  'DROP',
  'EACH',
  'ELSE',
  'END',
  'ESCAPE',
  'EXCEPT',
  'EXCLUDE',
  'EXCLUSIVE',
  'EXISTS',
  'EXPLAIN',
  'FAIL',
  'FILTER',
  'FIRST',
  'FOLLOWING',
  'FOR',
  'FOREIGN',
  'FROM',
  'FULL',
  'GENERATED',
  'GLOB',
  'GROUP',
  'GROUPS',
  'HAVING',
  'IF',
  'IGNORE',
  'IMMEDIATE',
  'IN',
  'INDEX',
  'INDEXED',
  'INITIALLY',
  'INNER',
  'INSERT',
  'INSTEAD',
  'INTERSECT',
  'INTO',
  'IS',
  'ISNULL',
  'JOIN',
  'KEY',
  'LAST',
  'LEFT',
  'LIKE',
  'LIMIT',
  'MATCH',
  'MATERIALIZED',
  'NATURAL',
  'NO',
  'NOT',
  'NOTHING',
  'NOTNULL',
  'NULL',
  'NULLS',
  'OF',
  'OFFSET',
  'ON',
  'OR',
  'ORDER',
  'OTHERS',
  'OUTER',
  'OVER',
  'PARTITION',
  'PLAN',
  'PRAGMA',
  'PRECEDING',
  'PRIMARY',
  'QUERY',
  'RAISE',
  'RANGE',
  'RECURSIVE',
  'REFERENCES',
  'REGEXP',
  'REINDEX',
  'RELEASE',
  'RENAME',
  'REPLACE',
  'RESTRICT',
  'RETURNING',
  'RIGHT',
  'ROLLBACK',
  'ROW',
  'ROWS',
  'SAVEPOINT',
  'SELECT',
  'SET',
  'TABLE',
  'TEMP',
  'TEMPORARY',
  'THEN',
  'TIES',
  'TO',
  'TRANSACTION',
  'TRIGGER',
  'UNBOUNDED',
  'UNION',
  'UNIQUE',
  'UPDATE',
  'USING',
  'VACUUM',
  'VALUES',
  'VIEW',
  'VIRTUAL',
  'WHEN',
  'WHERE',
  'WINDOW',
  'WITH',
  'WITHOUT',
};
