// Access' functions and operators as SQLite functions, for translated Access
// SQL (docs/architecture/008-access.md#access-sql). A function whose
// arguments make no sense returns Null where Access stops with an error:
// package:sqlite3 reports a Dart exception without its message.

import 'dart:math' as math;

import 'package:sqlite3/sqlite3.dart';

import 'access_domain.dart';

import 'access_dates.dart';

/// Access' operators whose meaning SQLite's do not share: `+` joins text,
/// `/` always divides as reals, dates take days.
enum AccessOperator(final Object? Function(Object?, Object?) _apply) {
  add(_add),
  subtract(_subtract),
  concat(_concat),
  divide(_divide),
  intdiv(_intdiv),
  mod(_mod),
  power(_power),
  xor(_xor),
  eqv(_eqv),
  imp(_imp);

  String get sqlName => 'acc_op_$name';
}

/// The SQLite name of Access function [name] (lower case, no `$`); null if
/// Access has no such function here, and the call goes to SQLite as it is.
String? accessFunctionSqlName(String name) =>
    _functions.containsKey(name) ||
        _aggregates.containsKey(name) ||
        DomainFunction.byName.containsKey(name)
    ? 'acc_$name'
    : null;

/// Registers Access' functions and operators on [db], and its `Like` in
/// place of SQLite's.
void registerAccessFunctions(Database db) {
  for (final op in AccessOperator.values) {
    db.createFunction(
      functionName: op.sqlName,
      argumentCount: const AllowedArgumentCount(2),
      function: (args) => op._apply(args[0], args[1]),
      deterministic: true,
      // Saved queries become views, which call them.
      directOnly: false,
    );
  }
  for (final MapEntry(key: name, value: f) in _functions.entries) {
    for (final count in f.counts) {
      db.createFunction(
        functionName: 'acc_$name',
        argumentCount: count < 0
            ? const AllowedArgumentCount.any()
            : AllowedArgumentCount(count),
        function: f.apply,
        deterministic: !f.volatile,
        directOnly: false,
      );
    }
  }
  for (final MapEntry(key: name, value: f) in _aggregates.entries) {
    db.createAggregateFunction(
      functionName: 'acc_$name',
      function: f,
      argumentCount: const AllowedArgumentCount(1),
      deterministic: true,
      directOnly: false,
    );
  }
  // `x LIKE p` calls like(p, x).
  db.createFunction(
    functionName: 'like',
    argumentCount: const AllowedArgumentCount(2),
    function: (args) => _like(args[1], args[0]),
    deterministic: true,
    directOnly: false,
  );
}

final class const _Function(
  final Object? Function(List<Object?>) apply, {

  /// The argument counts it takes; -1 for any.
  final List<int> counts = const [1],
  final bool volatile = false,
});

_Function _one(Object? Function(Object?) f) => _Function((a) => f(a[0]));

_Function _text(Object? Function(String) f) => _one((v) {
  final s = _str(v);
  return s == null ? null : f(s);
});

_Function _number(Object? Function(num) f) => _one((v) {
  final n = _num(v);
  return n == null ? null : f(n);
});

_Function _datePart(int Function(DateTime) f) => _one((v) {
  final d = _date(v);
  return d == null ? null : f(d);
});

final Map<String, _Function> _functions = {
  // Null and choices.
  'iif': _Function(
    (a) => (_truth(a[0]) ?? false) ? a[1] : a[2],
    counts: const [3],
  ),
  'nz': _Function(
    (a) => a[0] ?? (a.length > 1 ? a[1] : ''),
    counts: const [1, 2],
  ),
  'isnull': _one((v) => _bool(v == null)),
  'isnumeric': _one((v) => _bool(v is num || (v is String && _num(v) != null))),
  'isdate': _one((v) => _bool(v is String && _date(v) != null)),
  'switch': _Function((a) {
    for (var i = 0; i + 1 < a.length; i += 2) {
      if (_truth(a[i]) ?? false) return a[i + 1];
    }
    return null;
  }, counts: const [-1]),
  'choose': _Function((a) {
    final i = _num(a[0])?.toDouble().roundHalfEven();
    return i == null || i < 1 || i >= a.length ? null : a[i];
  }, counts: const [-1]),

  // Text.
  'len': _text((s) => s.length),
  'left': _Function((a) {
    final (s, n) = (_str(a[0]), _int(a[1]));
    if (s == null || n == null || n < 0) return null;
    return s.substring(0, math.min(n, s.length));
  }, counts: const [2]),
  'right': _Function((a) {
    final (s, n) = (_str(a[0]), _int(a[1]));
    if (s == null || n == null || n < 0) return null;
    return s.substring(s.length - math.min(n, s.length));
  }, counts: const [2]),
  'mid': _Function((a) {
    final (s, start) = (_str(a[0]), _int(a[1]));
    if (s == null || start == null || start < 1) return null;
    final from = math.min(start - 1, s.length);
    if (a.length < 3) return s.substring(from);
    final n = _int(a[2]);
    if (n == null || n < 0) return null;
    return s.substring(from, math.min(from + n, s.length));
  }, counts: const [2, 3]),
  'ucase': _text((s) => s.toUpperCase()),
  'lcase': _text((s) => s.toLowerCase()),
  'trim': _text((s) => s.replaceAll(_edgeSpaces, '')),
  'ltrim': _text((s) => s.replaceFirst(_leadingSpaces, '')),
  'rtrim': _text((s) => s.replaceFirst(_trailingSpaces, '')),
  'space': _number((n) => ' ' * math.max(0, n.toInt())),
  'string': _Function((a) {
    final n = _int(a[0]);
    final c = a[1] is num ? String.fromCharCode(_int(a[1])!) : _str(a[1]);
    if (n == null || c == null || c.isEmpty || n < 0) return null;
    return c[0] * n;
  }, counts: const [2]),
  'strreverse': _text((s) => String.fromCharCodes(s.runes.toList().reversed)),
  'instr': _Function(_inStr, counts: const [2, 3, 4]),
  'instrrev': _Function(_inStrRev, counts: const [2, 3, 4]),
  'replace': _Function(_replace, counts: const [3, 4, 5, 6]),
  'strcomp': _Function((a) {
    final (x, y) = (_str(a[0]), _str(a[1]));
    if (x == null || y == null) return null;
    final binary = a.length > 2 && _int(a[2]) == 0;
    return (binary ? x : x.toLowerCase())
        .compareTo(binary ? y : y.toLowerCase())
        .sign;
  }, counts: const [2, 3]),
  'asc': _text((s) => s.isEmpty ? null : s.codeUnitAt(0)),
  'ascw': _text((s) => s.isEmpty ? null : s.codeUnitAt(0)),
  'chr': _number((n) => String.fromCharCode(n.toInt())),
  'chrw': _number((n) => String.fromCharCode(n.toInt())),
  'val': _one(_val),
  'str': _number((n) => n < 0 ? _numberText(n) : ' ${_numberText(n)}'),
  'hex': _number(
    (n) => n.toDouble().roundHalfEven().toRadixString(16).toUpperCase(),
  ),
  'format': _Function(
    (a) => _format(a[0], a.length > 1 ? _str(a[1]) : null),
    counts: const [1, 2],
  ),

  // Conversions.
  'cstr': _one(_str),
  'cint': _number((n) => n.toDouble().roundHalfEven()),
  'clng': _number((n) => n.toDouble().roundHalfEven()),
  'cbyte': _number((n) => n.toDouble().roundHalfEven()),
  'cdbl': _number((n) => n.toDouble()),
  'csng': _number((n) => n.toDouble()),
  'cdec': _number((n) => n.toDouble()),
  'ccur': _number((n) => _round(n.toDouble(), 4)),
  'cbool': _one((v) => _bool(_truth(v))),
  'cdate': _one((v) => _dateText(_date(v))),
  'cvar': _one((v) => v),

  // Numbers.
  'int': _number((n) => n is int ? n : n.floorToDouble().toInt()),
  'fix': _number((n) => n is int ? n : n.truncate()),
  'abs': _number((n) => n.abs()),
  'sgn': _number((n) => n.sign.toInt()),
  'round': _Function((a) {
    final n = _num(a[0]);
    final digits = a.length > 1 ? _int(a[1]) : 0;
    if (n == null || digits == null || digits < 0) return null;
    return digits == 0
        ? n.toDouble().roundHalfEven()
        : _round(n.toDouble(), digits);
  }, counts: const [1, 2]),
  'sqr': _number((n) => n < 0 ? null : math.sqrt(n)),
  'exp': _number(math.exp),
  'log': _number((n) => n <= 0 ? null : math.log(n)),
  'sin': _number(math.sin),
  'cos': _number(math.cos),
  'tan': _number(math.tan),
  'atn': _number(math.atan),

  // Dates.
  'date': _Function(
    (_) => _dateText(_today()),
    counts: const [0],
    volatile: true,
  ),
  'now': _Function((_) => _dateText(_now()), counts: const [0], volatile: true),
  'time': _Function(
    (_) => _dateText(_timeOf(_now())),
    counts: const [0],
    volatile: true,
  ),
  'year': _datePart((d) => d.year),
  'month': _datePart((d) => d.month),
  'day': _datePart((d) => d.day),
  'hour': _datePart((d) => d.hour),
  'minute': _datePart((d) => d.minute),
  'second': _datePart((d) => d.second),
  'weekday': _Function((a) {
    final d = _date(a[0]);
    final first = a.length > 1 ? _firstDay(a[1]) : 1;
    return d == null || first == null ? null : _weekday(d, first);
  }, counts: const [1, 2]),
  'dateserial': _Function((a) {
    var (y, m, d) = (_int(a[0]), _int(a[1]), _int(a[2]));
    if (y == null || m == null || d == null) return null;
    if (y >= 0 && y < 100) y += y < 30 ? 2000 : 1900;
    return _dateText(DateTime.utc(y, m, d));
  }, counts: const [3]),
  'timeserial': _Function((a) {
    final (h, m, s) = (_int(a[0]), _int(a[1]), _int(a[2]));
    if (h == null || m == null || s == null) return null;
    return _dateText(
      accessEpoch.add(Duration(hours: h, minutes: m, seconds: s)),
    );
  }, counts: const [3]),
  'datevalue': _one((v) {
    final d = _date(v);
    return d == null ? null : _dateText(DateTime.utc(d.year, d.month, d.day));
  }),
  'timevalue': _one((v) {
    final d = _date(v);
    return d == null ? null : _dateText(_timeOf(d));
  }),
  'dateadd': _Function(_dateAdd, counts: const [3]),
  'datediff': _Function(_dateDiff, counts: const [3, 4, 5]),
  'datepart': _Function(_datePartOf, counts: const [2, 3, 4]),
  'monthname': _Function((a) {
    final m = _int(a[0]);
    if (m == null || m < 1 || m > 12) return null;
    final name = englishMonths[m - 1];
    return a.length > 1 && (_truth(a[1]) ?? false)
        ? name.substring(0, 3)
        : name;
  }, counts: const [1, 2]),
  'weekdayname': _Function((a) {
    final w = _int(a[0]);
    final first = a.length > 2 ? _firstDay(a[2]) : 1;
    if (w == null || first == null || w < 1 || w > 7) return null;
    final name = englishWeekdays[(w - 1 + first - 1) % 7];
    return a.length > 1 && (_truth(a[1]) ?? false)
        ? name.substring(0, 3)
        : name;
  }, counts: const [1, 2, 3]),
};

final Map<String, AggregateFunction<Object?>> _aggregates = {
  'first': const _First(last: false),
  'last': const _First(last: true),
  'var': const _Variance(population: false, root: false),
  'varp': const _Variance(population: true, root: false),
  'stdev': const _Variance(population: false, root: true),
  'stdevp': const _Variance(population: true, root: true),
};

/// First and Last: the value of the first or last row, Null included.
final class const _First({required final bool last})
    implements AggregateFunction<Object?> {
  @override
  AggregateContext<Object?> createContext() => AggregateContext(_none);

  @override
  void step(List<Object?> arguments, AggregateContext<Object?> context) {
    if (last || identical(context.value, _none)) context.value = arguments[0];
  }

  @override
  Object? finalize(AggregateContext<Object?> context) =>
      identical(context.value, _none) ? null : context.value;
}

const _none = Object();

/// Var, VarP, StDev and StDevP, by Welford's method.
final class const _Variance({
  required final bool population,
  required final bool root,
}) implements AggregateFunction<Object?> {
  @override
  AggregateContext<Object?> createContext() =>
      AggregateContext<Object?>((0, 0.0, 0.0));

  @override
  void step(List<Object?> arguments, AggregateContext<Object?> context) {
    final x = _num(arguments[0])?.toDouble();
    if (x == null) return;
    var (n, mean, m2) = context.value! as (int, double, double);
    n++;
    final delta = x - mean;
    mean += delta / n;
    m2 += delta * (x - mean);
    context.value = (n, mean, m2);
  }

  @override
  Object? finalize(AggregateContext<Object?> context) {
    final (n, _, m2) = context.value! as (int, double, double);
    final divisor = population ? n : n - 1;
    if (divisor < 1) return null;
    final variance = m2 / divisor;
    return root ? math.sqrt(variance) : variance;
  }
}

// Values. The copy holds numbers, text, dates as text and blobs.

num? _num(Object? v) => switch (v) {
  num n => n,
  String s when isAccessDateText(s) => switch (parseAccessDate(s)) {
    final d? => accessSerial(d),
    null => null,
  },
  String s => num.tryParse(s.trim()),
  _ => null,
};

int? _int(Object? v) => _num(v)?.toDouble().roundHalfEven();

String? _str(Object? v) => switch (v) {
  String s => s,
  num n => _numberText(n),
  _ => null,
};

/// [n] as Access writes a number: at most 15 significant digits, no
/// trailing zeros, `1E+21` for large ones.
String _numberText(num n) {
  if (n is int) return '$n';
  final d = n.toDouble();
  if (d.isNaN || d.isInfinite) return '$d';
  if (d == d.truncateToDouble() && d.abs() < 1e15) return '${d.toInt()}';
  final [mantissa, ...exponent] = d.toStringAsPrecision(15).split('e');
  final digits = mantissa.contains('.')
      ? mantissa.replaceFirst(RegExp(r'\.?0+$'), '')
      : mantissa;
  if (exponent.isEmpty) return digits;
  final e = int.parse(exponent.single);
  return '${digits}E${e < 0 ? '-' : '+'}${e.abs().toString().padLeft(2, '0')}';
}

bool? _truth(Object? v) => switch (v) {
  num n => n != 0,
  String s when s.toLowerCase() == 'true' => true,
  String s when s.toLowerCase() == 'false' => false,
  String s => switch (num.tryParse(s.trim())) {
    final n? => n != 0,
    null => null,
  },
  _ => null,
};

/// Yes/No columns hold 1 and 0 in the copy, and so do the functions.
int? _bool(bool? b) => b == null ? null : (b ? 1 : 0);

DateTime? _date(Object? v) => switch (v) {
  String s => parseAccessDate(s),
  num n => fromAccessSerial(n.toDouble()),
  _ => null,
};

String? _dateText(DateTime? d) => d == null ? null : formatAccessDate(d);

DateTime? _dateValue(Object? v) =>
    v is String && isAccessDateText(v) ? parseAccessDate(v) : null;

DateTime _now() {
  final now = DateTime.now();
  return DateTime.utc(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
  );
}

DateTime _today() {
  final now = _now();
  return DateTime.utc(now.year, now.month, now.day);
}

DateTime _timeOf(DateTime d) =>
    accessEpoch.add(d.difference(DateTime.utc(d.year, d.month, d.day)));

extension on double {
  /// Rounds a half to the even neighbour, as Access does.
  int roundHalfEven() {
    final floor = floorToDouble();
    final diff = this - floor;
    final down = diff < 0.5 || (diff == 0.5 && floor % 2 == 0);
    return (down ? floor : floor + 1).toInt();
  }
}

double _round(double n, int digits) {
  final scale = math.pow(10, digits).toDouble();
  return (n * scale).roundHalfEven() / scale;
}

// Operators.

num _sum(num a, num b) => a + b;

Object? _add(Object? a, Object? b) {
  if (a == null || b == null) return null;
  if (a is String &&
      b is String &&
      !isAccessDateText(a) &&
      !isAccessDateText(b)) {
    return a + b;
  }
  if (_dateValue(a) case final d?) return _shift(d, _num(b));
  if (_dateValue(b) case final d?) return _shift(d, _num(a));
  final (x, y) = (_num(a), _num(b));
  return x == null || y == null ? null : _sum(x, y);
}

Object? _subtract(Object? a, Object? b) {
  if (a == null || b == null) return null;
  if (_dateValue(a) case final d?) {
    if (_dateValue(b) case final e?) return accessSerial(d) - accessSerial(e);
    final n = _num(b);
    return _shift(d, n == null ? null : -n);
  }
  final (x, y) = (_num(a), _num(b));
  return x == null || y == null ? null : x - y;
}

String? _shift(DateTime d, num? days) =>
    days == null ? null : _dateText(fromAccessSerial(accessSerial(d) + days));

Object? _concat(Object? a, Object? b) =>
    a == null && b == null ? null : '${_str(a) ?? ''}${_str(b) ?? ''}';

Object? _divide(Object? a, Object? b) {
  final (x, y) = (_num(a), _num(b));
  return x == null || y == null || y == 0 ? null : x / y;
}

Object? _intdiv(Object? a, Object? b) {
  final (x, y) = (_int(a), _int(b));
  return x == null || y == null || y == 0 ? null : x ~/ y;
}

Object? _mod(Object? a, Object? b) {
  final (x, y) = (_int(a), _int(b));
  return x == null || y == null || y == 0 ? null : x.remainder(y);
}

Object? _power(Object? a, Object? b) {
  final (x, y) = (_num(a), _num(b));
  if (x == null || y == null) return null;
  final result = math.pow(x, y).toDouble();
  return result.isNaN ? null : result;
}

Object? _xor(Object? a, Object? b) {
  final (x, y) = (_truth(a), _truth(b));
  return x == null || y == null ? null : _bool(x != y);
}

Object? _eqv(Object? a, Object? b) {
  final (x, y) = (_truth(a), _truth(b));
  return x == null || y == null ? null : _bool(x == y);
}

Object? _imp(Object? a, Object? b) {
  final (x, y) = (_truth(a), _truth(b));
  if (x == false || y == true) return 1;
  if (x == true && y == false) return 0;
  return null;
}

// Text.

final _edgeSpaces = RegExp(r'^ +| +$');
final _leadingSpaces = RegExp(r'^ +');
final _trailingSpaces = RegExp(r' +$');

/// Text comparison is Access' default in queries: without regard to case.
bool _binary(List<Object?> a, int at) => a.length > at && _int(a[at]) == 0;

Object? _inStr(List<Object?> a) {
  final hasStart = a.length > 2;
  final start = hasStart ? _int(a[0]) : 1;
  final s = _str(a[hasStart ? 1 : 0]);
  final find = _str(a[hasStart ? 2 : 1]);
  if (s == null || find == null || start == null || start < 1) return null;
  if (start > s.length) return 0;
  if (find.isEmpty) return start;
  final binary = _binary(a, 3);
  return (binary ? s : s.toLowerCase()).indexOf(
        binary ? find : find.toLowerCase(),
        start - 1,
      ) +
      1;
}

Object? _inStrRev(List<Object?> a) {
  final (s, find) = (_str(a[0]), _str(a[1]));
  final start = a.length > 2 ? _int(a[2]) : -1;
  if (s == null || find == null || start == null) return null;
  final end = start < 0 ? s.length : start;
  if (end > s.length) return 0;
  if (find.isEmpty) return end;
  if (end < find.length) return 0;
  final binary = _binary(a, 3);
  return (binary ? s : s.toLowerCase()).lastIndexOf(
        binary ? find : find.toLowerCase(),
        end - find.length,
      ) +
      1;
}

/// Replace(text, find, with, start, count, compare): from `start` on only,
/// as Access returns it.
Object? _replace(List<Object?> a) {
  final (s, find, replacement) = (_str(a[0]), _str(a[1]), _str(a[2]));
  final start = a.length > 3 ? _int(a[3]) : 1;
  final count = a.length > 4 ? _int(a[4]) : -1;
  if (s == null || find == null || replacement == null) return null;
  if (start == null || count == null || start < 1) return null;
  if (start > s.length) return '';
  final rest = s.substring(start - 1);
  if (find.isEmpty || count == 0) return rest;
  final pattern = RegExp(
    RegExp.escape(find),
    caseSensitive: a.length <= 5 || _binary(a, 5),
  );
  var replaced = 0;
  return rest.replaceAllMapped(pattern, (m) {
    if (count >= 0 && replaced >= count) return m[0]!;
    replaced++;
    return replacement;
  });
}

Object? _val(Object? v) {
  final s = _str(v)?.replaceAll(RegExp(r'\s'), '');
  if (s == null) return null;
  final match = RegExp(r'^[+-]?(?:\d+\.?\d*|\.\d+)(?:[eEdD][+-]?\d+)?')
      .firstMatch(s);
  if (match == null) return 0;
  final text = match[0]!.replaceAll(RegExp('[dD]'), 'e');
  return int.tryParse(text) ?? double.parse(text);
}

final _likeCache = <String, RegExp>{};

/// Access' Like: `*`, `?`, `#` for a digit, `[a-z]` and `[!a-z]`, without
/// regard to case.
Object? _like(Object? value, Object? pattern) {
  final (s, p) = (_str(value), _str(pattern));
  if (s == null || p == null) return null;
  if (_likeCache.length > 64) _likeCache.clear();
  final regex = _likeCache[p] ??= _likeRegExp(p);
  return _bool(regex.hasMatch(s));
}

RegExp _likeRegExp(String pattern) {
  final out = StringBuffer('^');
  for (var i = 0; i < pattern.length; i++) {
    final c = pattern[i];
    switch (c) {
      case '*':
        out.write('.*');
      case '?':
        out.write('.');
      case '#':
        out.write('[0-9]');
      case '[':
        final end = pattern.indexOf(']', i + 1);
        if (end < 0) {
          out.write(r'\[');
          continue;
        }
        var body = pattern.substring(i + 1, end);
        i = end;
        // `[]` is the empty string.
        if (body.isEmpty) continue;
        final negated = body.length > 1 && body.startsWith('!');
        if (negated) body = body.substring(1);
        final escaped = body.replaceAllMapped(
          RegExp(r'[\\\]\[^]'),
          (m) => '\\${m[0]}',
        );
        out.write('[${negated ? '^' : ''}$escaped]');
      default:
        out.write(RegExp.escape(c));
    }
  }
  out.write(r'$');
  return RegExp(out.toString(), caseSensitive: false, dotAll: true);
}

// Dates.

/// The first day of the week of [v]: 1 for Sunday, 0 for the system's,
/// which is Sunday here.
int? _firstDay(Object? v) {
  final first = _int(v);
  if (first == null || first < 0 || first > 7) return null;
  return first == 0 ? 1 : first;
}

/// 1 for the first day of the week, [first] counting from 1 for Sunday.
int _weekday(DateTime d, int first) => (d.weekday % 7 + 1 - first + 7) % 7 + 1;

int _dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(accessEpoch).inDays;

int _weekOfYear(DateTime d, int first) {
  final january = DateTime.utc(d.year);
  final dayOfYear = _dayNumber(d) - _dayNumber(january);
  return (dayOfYear + _weekday(january, first) - 1) ~/ 7 + 1;
}

DateTime _addMonths(DateTime d, int months) {
  final total = d.year * 12 + d.month - 1 + months;
  final (year, month) = (total ~/ 12, total % 12 + 1);
  final last = DateTime.utc(year, month + 1, 0).day;
  return DateTime.utc(
    year,
    month,
    math.min(d.day, last),
    d.hour,
    d.minute,
    d.second,
    d.millisecond,
    d.microsecond,
  );
}

Object? _dateAdd(List<Object?> a) {
  final interval = _str(a[0])?.toLowerCase();
  final n = _num(a[1])?.toDouble().roundHalfEven();
  final d = _date(a[2]);
  if (interval == null || n == null || d == null) return null;
  return _dateText(switch (interval) {
    'yyyy' => _addMonths(d, n * 12),
    'q' => _addMonths(d, n * 3),
    'm' => _addMonths(d, n),
    'y' || 'd' || 'w' => d.add(Duration(days: n)),
    'ww' => d.add(Duration(days: n * 7)),
    'h' => d.add(Duration(hours: n)),
    'n' => d.add(Duration(minutes: n)),
    's' => d.add(Duration(seconds: n)),
    _ => null,
  });
}

/// DateDiff counts the boundaries between the two dates: a year's start for
/// `yyyy`, a week's first day for `ww`.
Object? _dateDiff(List<Object?> a) {
  final interval = _str(a[0])?.toLowerCase();
  final (d1, d2) = (_date(a[1]), _date(a[2]));
  final first = a.length > 3 ? _firstDay(a[3]) : 1;
  if (interval == null || d1 == null || d2 == null || first == null) {
    return null;
  }
  int quarter(DateTime d) => d.year * 4 + (d.month - 1) ~/ 3;
  int month(DateTime d) => d.year * 12 + d.month;
  int weekStart(DateTime d) => _dayNumber(d) - _weekday(d, first) + 1;
  int hour(DateTime d) => _dayNumber(d) * 24 + d.hour;
  int minute(DateTime d) => hour(d) * 60 + d.minute;
  int second(DateTime d) => minute(d) * 60 + d.second;
  return switch (interval) {
    'yyyy' => d2.year - d1.year,
    'q' => quarter(d2) - quarter(d1),
    'm' => month(d2) - month(d1),
    'y' || 'd' => _dayNumber(d2) - _dayNumber(d1),
    'w' => (_dayNumber(d2) - _dayNumber(d1)) ~/ 7,
    'ww' => (weekStart(d2) - weekStart(d1)) ~/ 7,
    'h' => hour(d2) - hour(d1),
    'n' => minute(d2) - minute(d1),
    's' => second(d2) - second(d1),
    _ => null,
  };
}

Object? _datePartOf(List<Object?> a) {
  final interval = _str(a[0])?.toLowerCase();
  final d = _date(a[1]);
  final first = a.length > 2 ? _firstDay(a[2]) : 1;
  if (interval == null || d == null || first == null) return null;
  return switch (interval) {
    'yyyy' => d.year,
    'q' => (d.month - 1) ~/ 3 + 1,
    'm' => d.month,
    'y' => _dayNumber(d) - _dayNumber(DateTime.utc(d.year)) + 1,
    'd' => d.day,
    'w' => _weekday(d, first),
    'ww' => _weekOfYear(d, first),
    'h' => d.hour,
    'n' => d.minute,
    's' => d.second,
    _ => null,
  };
}

// Format.

const _namedFormats = {
  'long date': 'dddd, mmmm d, yyyy',
  'medium date': 'dd-mmm-yy',
  'short date': 'm/d/yyyy',
  'long time': 'h:nn:ss AM/PM',
  'medium time': 'hh:nn AM/PM',
  'short time': 'hh:nn',
  'currency': r'$#,##0.00;($#,##0.00)',
  'fixed': '0.00',
  'standard': '#,##0.00',
  'percent': '0.00%',
  'scientific': '0.00E+00',
};

/// Format(value, format): the named formats, and custom ones for dates,
/// numbers and the case of text.
Object? _format(Object? value, String? format) {
  if (value == null) return null;
  final named = format?.toLowerCase();
  switch (named) {
    case null || '' || 'general number':
      return _str(value) ?? '';
    case 'general date':
      return _generalDate(_date(value));
    case 'yes/no' || 'true/false' || 'on/off':
      final truth = _truth(value);
      if (truth == null) return _str(value);
      final [yes, no] = named.split('/');
      return _capitalized(truth ? yes : no);
  }
  final pattern = _namedFormats[named] ?? format!;
  final number = value is num || (value is String && !isAccessDateText(value))
      ? _num(value)
      : null;
  if (number != null && pattern.contains(RegExp('[0#]'))) {
    return _formatNumber(number.toDouble(), pattern);
  }
  if (_date(value) case final d? when pattern.contains(_dateTokens)) {
    return _formatDate(d, pattern);
  }
  final text = _str(value) ?? '';
  if (pattern.startsWith('>')) return text.toUpperCase();
  if (pattern.startsWith('<')) return text.toLowerCase();
  return text;
}

String _capitalized(String s) => s[0].toUpperCase() + s.substring(1);

final _dateTokens = RegExp('[ymdhnswqc]|am/pm|a/p', caseSensitive: false);

String _generalDate(DateTime? d) {
  if (d == null) return '';
  final hasTime = d.hour != 0 || d.minute != 0 || d.second != 0;
  if (_dayNumber(d) == 0 && hasTime) return _formatDate(d, 'h:nn:ss AM/PM');
  return _formatDate(d, hasTime ? 'm/d/yyyy h:nn:ss AM/PM' : 'm/d/yyyy');
}

String _formatDate(DateTime d, String format) {
  final out = StringBuffer();
  final lower = format.toLowerCase();
  final twelveHours = lower.contains('am/pm') || lower.contains('a/p');
  var afterHour = false;
  for (var i = 0; i < format.length;) {
    final rest = lower.substring(i);
    final c = format[i];
    if (c == '"') {
      final end = format.indexOf('"', i + 1);
      out.write(format.substring(i + 1, end < 0 ? format.length : end));
      i = end < 0 ? format.length : end + 1;
      continue;
    }
    if (c == r'\' && i + 1 < format.length) {
      out.write(format[i + 1]);
      i += 2;
      continue;
    }
    if (rest.startsWith('am/pm')) {
      final mark = d.hour < 12 ? 'AM' : 'PM';
      out.write(format.startsWith('am', i) ? mark.toLowerCase() : mark);
      i += 5;
      continue;
    }
    if (rest.startsWith('a/p')) {
      final mark = d.hour < 12 ? 'A' : 'P';
      out.write(format[i] == 'a' ? mark.toLowerCase() : mark);
      i += 3;
      continue;
    }
    final run = RegExp(r'^(.)\1*').firstMatch(rest)![0]!;
    final letter = run[0];
    final n = run.length;
    final hour = twelveHours ? (d.hour % 12 == 0 ? 12 : d.hour % 12) : d.hour;
    String? text;
    switch (letter) {
      case 'y':
        text = n >= 4
            ? d.year.toString().padLeft(4, '0')
            : n >= 2
            ? (d.year % 100).toString().padLeft(2, '0')
            : '${_dayNumber(d) - _dayNumber(DateTime.utc(d.year)) + 1}';
      case 'q':
        text = '${(d.month - 1) ~/ 3 + 1}';
      case 'm':
        final minute =
            n <= 2 && (afterHour || RegExp(r'^m{1,2}[^a-z"]*s').hasMatch(rest));
        text = minute
            ? _pad(d.minute, n)
            : n >= 4
            ? englishMonths[d.month - 1]
            : n == 3
            ? englishMonths[d.month - 1].substring(0, 3)
            : _pad(d.month, n);
      case 'd':
        final weekday = englishWeekdays[d.weekday % 7];
        text = n >= 4
            ? weekday
            : n == 3
            ? weekday.substring(0, 3)
            : _pad(d.day, n);
      case 'w':
        text = n >= 2 ? '${_weekOfYear(d, 1)}' : '${_weekday(d, 1)}';
      case 'h':
        text = _pad(hour, n);
      case 'n':
        text = _pad(d.minute, n);
      case 's':
        text = _pad(d.second, n);
      case 'c':
        text = _generalDate(d);
    }
    if (text == null) {
      out.write(c);
      i++;
      continue;
    }
    afterHour = letter == 'h';
    out.write(text);
    i += n;
  }
  return out.toString();
}

String _pad(int value, int width) =>
    value.toString().padLeft(math.min(width, 2), '0');

/// A custom number format: up to four sections (positive, negative, zero,
/// Null), digits `0` and `#`, `,` for thousands, `.`, `%` and `E+00`.
String _formatNumber(double n, String format) {
  final sections = _sections(format);
  var section = sections.first;
  var sign = n < 0 ? '-' : '';
  if (n < 0 && sections.length > 1 && sections[1].isNotEmpty) {
    section = sections[1];
    sign = '';
  } else if (n == 0 && sections.length > 2 && sections[2].isNotEmpty) {
    section = sections[2];
  }
  final first = section.indexOf(RegExp('[0#.]'));
  final last = section.lastIndexOf(RegExp('[0#]'));
  if (first < 0 || last < first) return _literalText(section);
  final prefix = section.substring(0, first);
  final body = section.substring(first, last + 1);
  final suffix = section.substring(last + 1);
  var value = n.abs();
  if ('$prefix$suffix'.contains('%')) value *= 100;
  return '$sign${_literalText(prefix)}${_digits(value, body)}'
      '${_literalText(suffix)}';
}

List<String> _sections(String format) {
  final sections = <String>[];
  var start = 0;
  var quoted = false;
  for (var i = 0; i < format.length; i++) {
    if (format[i] == '"') quoted = !quoted;
    if (format[i] == ';' && !quoted) {
      sections.add(format.substring(start, i));
      start = i + 1;
    }
  }
  return sections..add(format.substring(start));
}

String _literalText(String text) =>
    text.replaceAllMapped(RegExp(r'"([^"]*)"|\\(.)'), (m) => m[1] ?? m[2]!);

String _digits(double value, String body) {
  final exponent = RegExp('[eE]([+-])(0+)').firstMatch(body);
  final mantissa = exponent == null ? body : body.substring(0, exponent.start);
  final dot = mantissa.indexOf('.');
  final integer = dot < 0 ? mantissa : mantissa.substring(0, dot);
  final fraction = dot < 0 ? '' : mantissa.substring(dot + 1);
  final minInteger = '0'.allMatches(integer).length;
  final minFraction = '0'.allMatches(fraction).length;
  final maxFraction = RegExp('[0#]').allMatches(fraction).length;
  var power = 0;
  if (exponent != null && value != 0) {
    power = (math.log(value) / math.ln10).floor();
    value /= math.pow(10, power);
    if (double.parse(value.toStringAsFixed(maxFraction)) >= 10) {
      value /= 10;
      power++;
    }
  }
  final fixed = value.toStringAsFixed(maxFraction).split('.');
  var whole = fixed[0];
  var part = fixed.length > 1 ? fixed[1] : '';
  while (part.length > minFraction && part.endsWith('0')) {
    part = part.substring(0, part.length - 1);
  }
  if (whole == '0' && minInteger == 0) whole = '';
  whole = whole.padLeft(minInteger, '0');
  if (integer.contains(',')) {
    whole = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  }
  final text = '$whole${dot < 0 ? '' : '.$part'}';
  if (exponent == null) return text;
  final sign = power < 0 ? '-' : (exponent[1] == '+' ? '+' : '');
  final digits = power.abs().toString().padLeft(exponent[2]!.length, '0');
  return '${text}E$sign$digits';
}
