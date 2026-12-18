/// Names the editor shows before pieces of a statement: the column a value
/// goes into, the parameter an argument is for.
library;

import '../../drivers/connection_profile.dart';
import '../../drivers/sql_functions.dart';
import 'sql_tokens.dart';

/// A name to show before the piece of SQL at `offset`.
typedef SqlHint = ({int offset, String label});

/// What hints read of the database, synchronously while the editor lays
/// out its lines: null while it is not loaded, which starts loading it.
abstract interface class HintCatalog() {
  /// The columns of [table], as written (perhaps `schema.table`), in order.
  List<String>? columnNames(String table);

  /// The parameter names of each routine called [routine], as written
  /// (perhaps `schema.routine`); an unnamed parameter is ''.
  List<List<String>>? routineParameters(String routine);
}

/// The hints of [sql], one statement or more:
///
/// * an INSERT's values, or the items of its SELECT list, take the names
///   of its columns: from its column list, or from [catalog] when it has
///   none;
/// * so do the rows of a VALUES with column names
///   (`(VALUES …) AS t(a, b)`) and the body of a WITH query that names its
///   columns (`WITH t(a, b) AS (…)`);
/// * the values compared with a row of names (`(a, b) IN ((1, 2), …)`)
///   take those names;
/// * a literal passed to a function or procedure takes its parameter's
///   name, from [catalog] or the dialect's built-in functions
///   ([builtinParameters]). Only literals: the name of a column or an
///   expression passed already says what it is.
///
/// A piece that already reads as its name (`SELECT a … ` into column a)
/// gets none.
List<SqlHint> sqlHints(String sql, DriverKind driver, {HintCatalog? catalog}) {
  return _Hinter(_tokens(sql, driver), driver, catalog)._all();
}

/// The tokens of [sql] that are not space or comments, at their offsets.
List<(int, SqlToken)> _tokens(String sql, DriverKind driver) {
  final tokens = <(int, SqlToken)>[];
  var at = 0;
  for (final t in tokenizeSql(sql, driver)) {
    if (t.kind case .word || .quoted || .symbol) tokens.add((at, t));
    at += t.text.length;
  }
  return tokens;
}

/// The target and column list (null when it has none) of [head], an
/// INSERT up to its VALUES keyword; null when it is none.
({String table, List<String>? columns})? insertHead(
  String head,
  DriverKind driver,
) {
  final hinter = _Hinter(_tokens(head, driver), driver, null);
  final found = hinter._insertHead(0);
  if (found == null ||
      !hinter._word(found.next, const {'VALUES', 'VALUE'}) ||
      found.next != hinter.tokens.length - 1) {
    return null;
  }
  return (table: found.table, columns: found.columns);
}

/// The hints of [rows], text that begins with a row of a VALUES
/// (`(1, 'a'), (2, …`), by [labels]: what a long INSERT's rows far from
/// its column list are read with.
List<SqlHint> rowHints(String rows, DriverKind driver, List<String> labels) {
  final hinter = _Hinter(_tokens(rows, driver), driver, null);
  hinter._rows(0, labels);
  return hinter._found;
}

/// Words a name followed by a parenthesis comes after when it is not a
/// call: what is defined or referred to by name.
const _notCalls = {
  'INTO', 'TABLE', 'REFERENCES', 'FUNCTION', 'PROCEDURE', 'TRIGGER', //
  'VIEW', 'INDEX', 'ON', 'FROM', 'JOIN', 'UPDATE', 'TYPE', 'WITH', 'KEY',
  'RECURSIVE', 'EXISTS', 'DOMAIN', 'AGGREGATE', 'SEQUENCE',
};

/// Words a row of names compared with values comes after.
const _beforeRow = {'WHERE', 'AND', 'OR', 'NOT', 'ON', 'WHEN', 'HAVING'};

/// The words that end a SELECT list.
const _afterList = {
  'FROM', 'INTO', 'WHERE', 'GROUP', 'HAVING', 'ORDER', 'LIMIT', 'UNION', //
  'INTERSECT', 'EXCEPT', 'WINDOW', 'OFFSET', 'FETCH', 'FOR', 'RETURNING',
};

class _Hinter(
  final List<(int, SqlToken)> tokens,
  final DriverKind driver,
  final HintCatalog? catalog,
) {
  final _found = <SqlHint>[];

  /// The closing parenthesis of each opening one, by index; -1 where it
  /// does not close.
  late final List<int> _close = () {
    final close = List.filled(tokens.length, -1);
    final open = <int>[];
    for (var k = 0; k < tokens.length; k++) {
      if (_symbol(k, '(')) open.add(k);
      if (_symbol(k, ')') && open.isNotEmpty) close[open.removeLast()] = k;
    }
    return close;
  }();

  SqlToken? _at(int k) => k >= 0 && k < tokens.length ? tokens[k].$2 : null;

  bool _symbol(int k, String text) {
    final t = _at(k);
    return t != null && t.kind == .symbol && t.text == text;
  }

  bool _word(int k, Set<String> words) {
    final t = _at(k);
    return t != null && t.isWord && words.contains(t.upper);
  }

  /// A name: a word that is not a number, or a quoted name.
  bool _isName(int k) {
    final t = _at(k);
    if (t == null) return false;
    return switch (t.kind) {
      .word => !isSqlDigit(t.text.codeUnitAt(0)),
      .quoted => const {0x22, 0x60, 0x5B}.contains(t.text.codeUnitAt(0)),
      _ => false,
    };
  }

  String _name(int k) {
    final t = tokens[k].$2;
    return t.kind == .quoted && t.text.length > 1
        ? t.text.substring(1, t.text.length - 1)
        : t.text;
  }

  /// The name at [k] with what qualifies it (`a.b.c`) and the index after
  /// it; null when there is none.
  (String, int)? _qualified(int k) {
    if (!_isName(k)) return null;
    final parts = [_name(k)];
    var next = k + 1;
    while (_symbol(next, '.') && _isName(next + 1)) {
      parts.add(_name(next + 1));
      next += 2;
    }
    return (parts.join('.'), next);
  }

  /// The items between the parenthesis at [open] and its close, split at
  /// its commas, as ranges of tokens.
  List<(int, int)> _items(int open) {
    final close = _close[open];
    if (close < 0) return const [];
    return _split(open + 1, close);
  }

  /// [from] to [to] split at the commas outside parentheses.
  List<(int, int)> _split(int from, int to) {
    final items = <(int, int)>[];
    var start = from;
    for (var k = from; k < to; k++) {
      if (_symbol(k, '(') && _close[k] > 0) {
        k = _close[k];
      } else if (_symbol(k, ',')) {
        items.add((start, k));
        start = k + 1;
      }
    }
    if (to > from) items.add((start, to));
    return items;
  }

  /// Names of the items of the parenthesis at [open] when it holds only
  /// names, each perhaps qualified; null otherwise.
  List<String>? _names(int open) {
    final names = <String>[];
    for (final (from, to) in _items(open)) {
      final name = _qualified(from);
      if (name == null || name.$2 != to) return null;
      names.add(name.$1.split('.').last);
    }
    return names;
  }

  void _label(List<(int, int)> items, List<String> labels) {
    for (final (i, (from, to)) in items.indexed) {
      if (i >= labels.length || from >= to) continue;
      final label = labels[i];
      if (label.isEmpty) continue;
      // An item that ends in its name, `a`, `t.a` or `x AS a`, says it.
      if (_isName(to - 1) &&
          _name(to - 1).toLowerCase() == label.toLowerCase()) {
        continue;
      }
      _found.add((offset: tokens[from].$1, label: label));
    }
  }

  /// Where the statement part at [from] ends: a semicolon, or the
  /// parenthesis around it.
  int _end(int from) {
    for (var k = from; k < tokens.length; k++) {
      if (_symbol(k, '(') && _close[k] > 0) {
        k = _close[k];
      } else if (_symbol(k, ';') || _symbol(k, ')')) {
        return k;
      }
    }
    return tokens.length;
  }

  /// Labels what goes into [labels] between [from] and [to]: the rows of
  /// its VALUES and the lists of its SELECTs joined by UNION and the like,
  /// or a query in parentheses; not a query in its FROM, WHERE or a WITH.
  void _source(int from, int to, List<String> labels) {
    // Past the first query's list, until a set operator starts another.
    var listed = false;
    var inWith = false;
    for (var k = from; k < to; k++) {
      if (_word(k, const {'UNION', 'INTERSECT', 'EXCEPT'})) {
        listed = false;
      } else if (_word(k, const {'WITH'})) {
        inWith = true;
      } else if (_symbol(k, '(') && _close[k] > 0) {
        if (!listed &&
            !inWith &&
            _word(k + 1, const {'SELECT', 'VALUES', 'WITH'})) {
          _source(k + 1, _close[k], labels);
          listed = true;
        }
        k = _close[k];
      } else if (listed) {
        continue;
      } else if (_word(k, const {'VALUES', 'VALUE'})) {
        k = _rows(k + 1, labels) - 1;
        listed = true;
        inWith = false;
      } else if (_word(k, const {'SELECT'})) {
        var start = k + 1;
        if (_word(start, const {'ALL'})) start++;
        if (_word(start, const {'DISTINCT'})) {
          start++;
          if (_word(start, const {'ON'}) && _symbol(start + 1, '(')) {
            start = _close[start + 1] + 1;
          }
        }
        var end = start;
        while (end < to && !_word(end, _afterList)) {
          if (_symbol(end, '(') && _close[end] > 0) end = _close[end];
          end++;
        }
        _label(_split(start, end), labels);
        k = end - 1;
        listed = true;
        inWith = false;
      }
    }
  }

  List<SqlHint> _all() {
    for (var k = 0; k < tokens.length; k++) {
      if (_word(k, const {'INSERT', 'REPLACE'}) &&
          !_symbol(k + 1, '(') &&
          !_word(k - 1, const {'OR'})) {
        _insert(k);
      } else if (_symbol(k, '(')) {
        _aliasedValues(k);
        _row(k);
      } else if (_word(k, const {'AS'})) {
        _withQuery(k);
      } else if (_isName(k) && _symbol(k + 1, '(')) {
        _call(k);
      }
    }
    _found.sort((a, b) => a.offset.compareTo(b.offset));
    return _found;
  }

  /// Labels the rows of a VALUES from the one at [row]; gives the index
  /// after them.
  int _rows(int row, List<String> labels) {
    while (_symbol(row, '(')) {
      final close = _close[row];
      // The last row of a window may end past it.
      _label(close < 0 ? _split(row + 1, tokens.length) : _items(row), labels);
      if (close < 0) return tokens.length;
      row = close + 1;
      if (!_symbol(row, ',')) break;
      row++;
    }
    return row;
  }

  /// An INSERT's target, its column list if it has one, and the index
  /// after them.
  ({String table, List<String>? columns, int next})? _insertHead(int k) {
    var next = k + 1;
    // SQLite's OR REPLACE and the like, MariaDB's IGNORE and priorities.
    if (_word(next, const {'OR'})) next += 2;
    while (_word(next, const {
      'IGNORE', 'LOW_PRIORITY', 'DELAYED', 'HIGH_PRIORITY', 'INTO', //
    })) {
      next++;
    }
    final target = _qualified(next);
    if (target == null) return null;
    next = target.$2;
    if (_word(next, const {'AS'})) next += 2;
    if (_symbol(next, '(') &&
        !_word(next + 1, const {'SELECT', 'VALUES', 'WITH'})) {
      final columns = _names(next);
      if (columns == null || _close[next] < 0) return null;
      return (table: target.$1, columns: columns, next: _close[next] + 1);
    }
    return (table: target.$1, columns: null, next: next);
  }

  void _insert(int k) {
    final head = _insertHead(k);
    if (head == null) return;
    final labels = head.columns ?? catalog?.columnNames(head.table);
    if (labels == null || labels.isEmpty) return;
    _source(head.next, _end(head.next), labels);
  }

  /// `(VALUES …) AS t(a, b)`.
  void _aliasedValues(int open) {
    final close = _close[open];
    if (close < 0 || !_word(open + 1, const {'VALUES'})) return;
    var next = close + 1;
    if (_word(next, const {'AS'})) next++;
    if (!_isName(next) || !_symbol(next + 1, '(')) return;
    final labels = _names(next + 1);
    if (labels != null) _source(open + 1, close, labels);
  }

  /// `WITH t(a, b) AS (…)`, at the AS.
  void _withQuery(int as) {
    final columnsClose = as - 1;
    if (!_symbol(columnsClose, ')')) return;
    final columnsOpen = _close.indexOf(columnsClose);
    if (columnsOpen < 1 || !_isName(columnsOpen - 1)) return;
    if (!_word(columnsOpen - 2, const {'WITH', 'RECURSIVE'}) &&
        !_symbol(columnsOpen - 2, ',')) {
      return;
    }
    var body = as + 1;
    while (_word(body, const {'NOT', 'MATERIALIZED'})) {
      body++;
    }
    if (!_symbol(body, '(') || _close[body] < 0) return;
    final labels = _names(columnsOpen);
    if (labels != null) _source(body + 1, _close[body], labels);
  }

  /// `(a, b) IN ((1, 2), …)`, `(a, b) = (1, 2)`, at the row of names.
  void _row(int open) {
    final close = _close[open];
    if (close < 0) return;
    final before = _at(open - 1);
    if (before != null &&
        before.kind != .symbol &&
        !_word(open - 1, _beforeRow)) {
      return;
    }
    final items = _items(open);
    if (items.length < 2) return;
    final labels = [
      for (final (from, to) in items)
        switch (_qualified(from)) {
          (final name, final end) when end == to => name.split('.').last,
          _ => '',
        },
    ];
    if (labels.every((l) => l.isEmpty)) return;
    var next = close + 1;
    final inList =
        _word(next, const {'IN'}) ||
        (_word(next, const {'NOT'}) && _word(next + 1, const {'IN'}));
    if (_word(next, const {'NOT'})) next++;
    final compared =
        inList ||
        const {
          '=',
          '<>',
          '!=',
          '<',
          '>',
          '<=',
          '>=',
        }.any((op) => _symbol(next, op));
    if (!compared) return;
    next++;
    if (!_symbol(next, '(') || _close[next] < 0) return;
    if (_word(next + 1, const {'SELECT', 'VALUES', 'WITH'})) {
      _source(next + 1, _close[next], labels);
    } else if (inList) {
      for (final (from, to) in _items(next)) {
        if (_symbol(from, '(') && _close[from] == to - 1) {
          _label(_items(from), labels);
        }
      }
    } else {
      _label(_items(next), labels);
    }
  }

  void _call(int k) {
    final open = k + 1;
    if (_close[open] < 0) return;
    var first = k;
    while (_symbol(first - 1, '.') && _isName(first - 2)) {
      first -= 2;
    }
    if (_word(first - 1, _notCalls)) return;
    final name = [for (var i = first; i <= k; i += 2) _name(i)];
    final args = _items(open);
    if (args.isEmpty) return;
    final qualifier = name.length > 1 ? name[name.length - 2] : null;
    final signatures = [
      ...?catalog?.routineParameters(name.join('.')),
      if (qualifier == null || qualifier.toLowerCase() == 'pg_catalog')
        ...builtinParameters(driver, name.last),
    ];
    final labels = _fitting(signatures, args.length);
    if (labels == null) return;
    for (final (i, (from, to)) in args.indexed) {
      if (i < labels.length && labels[i].isNotEmpty && _isLiteral(from, to)) {
        _found.add((offset: tokens[from].$1, label: labels[i]));
      }
    }
  }

  /// The signature taking [count] arguments, else the shortest that takes
  /// more (the rest have defaults).
  static List<String>? _fitting(List<List<String>> signatures, int count) {
    List<String>? longer;
    for (final s in signatures) {
      if (s.length == count) return s;
      if (s.length > count && (longer == null || s.length < longer.length)) {
        longer = s;
      }
    }
    return longer;
  }

  /// Tokens [from] to [to] are a literal: a number, a string, NULL, TRUE or
  /// FALSE, perhaps signed, prefixed (`E'…'`, `DATE '…'`) or cast (`::`).
  bool _isLiteral(int from, int to) {
    for (var k = from; k < to; k++) {
      if (_symbol(k, '::')) {
        to = k;
        break;
      }
    }
    if (_symbol(from, '-') || _symbol(from, '+')) from++;
    if (from >= to) return false;
    bool string(int k) {
      final t = _at(k)!;
      return t.kind == .quoted &&
          (t.text.startsWith("'") || t.text.startsWith(r'$'));
    }

    final first = _at(from)!;
    if (to - from == 1) {
      if (string(from)) return true;
      if (first.isWord) {
        return isSqlDigit(first.text.codeUnitAt(0)) ||
            const {'NULL', 'TRUE', 'FALSE'}.contains(first.upper);
      }
      return false;
    }
    if (to - from == 2 && first.isWord && string(from + 1)) {
      return const {
            'E',
            'N',
            'X',
            'B',
            'U',
            'DATE',
            'TIME',
            'TIMESTAMP',
            'INTERVAL',
          }.contains(first.upper) ||
          first.text.startsWith('_');
    }
    // 1.5 is three tokens.
    for (var k = from; k < to; k++) {
      final t = _at(k)!;
      final digits = t.isWord && isSqlDigit(t.text.codeUnitAt(0));
      if (!digits && !_symbol(k, '.')) return false;
    }
    return first.isWord;
  }
}
