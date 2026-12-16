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

  String translate() {
    final out = _sequence(nested: false);
    if (_at < tokens.length) _unexpected(tokens[_at]);
    return out;
  }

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
    final parts = <String>[];
    String? limit;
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
      switch (t.upper) {
        case 'SELECT':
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
              if (_peek?.isWord('PERCENT') ?? false) {
                _unsupported(_peek!, 'TOP … PERCENT queries');
              }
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
            parts.add('AS "${name.replaceAll('"', '""')}"');
          } else {
            parts.add('AS');
          }
        case 'TRANSFORM' || 'PIVOT':
          _unsupported(t, 'Crosstab queries');
        case 'PARAMETERS':
          _unsupported(t, 'Queries with parameters');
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
    if (limit != null) parts.add('LIMIT $limit');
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
      parts.add(_identifier(member));
      names.add(member.value ?? member.text);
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
