import 'sorting.dart';

/// One term of an ORDER BY clause written by the user.
class SortTerm {
  const SortTerm._(this.expression, this.direction, this.nulls, this.text);

  /// A term that sorts on a column, [written] as ORDER BY should name it.
  SortTerm.column(String written, SortDirection direction)
    : this._(written, direction, '', '$written ${direction.keyword}');

  /// What is sorted on, as written: a column, or any expression.
  final String expression;
  final SortDirection direction;

  /// ` NULLS FIRST`, ` NULLS LAST` or empty.
  final String nulls;

  /// The whole term as written, comments left out.
  final String text;

  /// Whether the term sorts on [column] alone: its name, maybe qualified,
  /// bare in any case or quoted exactly.
  bool sorts(String column) {
    final name = _columnName(expression);
    if (name == null) return false;
    return name.quoted
        ? name.name == column
        : name.name.toLowerCase() == column.toLowerCase();
  }

  SortTerm withDirection(SortDirection value) => SortTerm._(
    expression,
    value,
    nulls,
    '$expression ${value.keyword}$nulls',
  );
}

/// The terms of [orderBy], an ORDER BY clause without its keywords. A term
/// with no direction sorts ascending, as SQL does.
List<SortTerm> parseOrderBy(String orderBy) => [
  for (final term in _splitTerms(orderBy))
    if (_term.firstMatch(term) case final match?)
      SortTerm._(
        match[1]!,
        match[2]?.toUpperCase() == 'DESC'
            ? SortDirection.descending
            : SortDirection.ascending,
        match[3] == null
            ? ''
            : ' ${match[3]!.replaceAll(_space, ' ').toUpperCase()}',
        term,
      ),
];

String formatOrderBy(List<SortTerm> terms) =>
    terms.map((t) => t.text).join(', ');

/// [orderBy] with [column] sorted in [direction], or no longer sorted when
/// it is null. A column not sorted yet is added as [written]. The other
/// terms are dropped unless [keepOthers]; those kept stay as written.
String sortColumn(
  String orderBy,
  String column, {
  required String written,
  required SortDirection? direction,
  bool keepOthers = false,
}) {
  final terms = parseOrderBy(orderBy);
  final index = terms.indexWhere((t) => t.sorts(column));
  return formatOrderBy([
    for (final (i, term) in terms.indexed)
      if (i == index) ...[
        if (direction != null) term.withDirection(direction),
      ] else if (keepOthers)
        term,
    if (index < 0 && direction != null) SortTerm.column(written, direction),
  ]);
}

/// How [orderBy] sorts each of [columns], null for a column it does not
/// sort on. The order is the term's place in [orderBy].
List<ColumnSort?> columnSorts(String orderBy, List<String> columns) {
  final terms = parseOrderBy(orderBy);
  return [
    for (final column in columns)
      switch (terms.indexWhere((t) => t.sorts(column))) {
        < 0 => null,
        final i => (
          direction: terms[i].direction,
          order: terms.length > 1 ? i + 1 : null,
        ),
      },
  ];
}

final _space = RegExp(r'\s+');

final _term = RegExp(
  r'^(.*?)(?:\s+(asc|desc))?(?:\s+(nulls\s+(?:first|last)))?$',
  caseSensitive: false,
  dotAll: true,
);

/// [orderBy]'s terms, split at the commas outside parentheses, strings and
/// quoted names, trimmed and with comments left out; empty terms are
/// skipped.
List<String> _splitTerms(String orderBy) {
  final terms = <String>[];
  final term = StringBuffer();
  var depth = 0;
  var i = 0;
  void end() {
    final text = term.toString().trim();
    if (text.isNotEmpty) terms.add(text);
    term.clear();
  }

  while (i < orderBy.length) {
    final c = orderBy[i];
    final close = _quotes[c];
    if (close != null) {
      final end = _quotedEnd(orderBy, i, close);
      term.write(orderBy.substring(i, end));
      i = end;
    } else if (orderBy.startsWith('--', i)) {
      final eol = orderBy.indexOf('\n', i);
      term.write(' ');
      i = eol < 0 ? orderBy.length : eol;
    } else if (orderBy.startsWith('/*', i)) {
      final close = orderBy.indexOf('*/', i + 2);
      term.write(' ');
      i = close < 0 ? orderBy.length : close + 2;
    } else {
      if (c == '(') depth++;
      if (c == ')' && depth > 0) depth--;
      if (c == ',' && depth == 0) {
        end();
      } else {
        term.write(c);
      }
      i++;
    }
  }
  end();
  return terms;
}

/// What closes a string or quoted name opened by each character.
const _quotes = {"'": "'", '"': '"', '`': '`', '[': ']'};

/// Where the string or quoted name opened at [start] ends: after its
/// closing [close], which doubled stands for itself (but not in `[...]`).
int _quotedEnd(String text, int start, String close) {
  var i = start + 1;
  while (i < text.length) {
    if (text[i] == close) {
      if (close != ']' && i + 1 < text.length && text[i + 1] == close) {
        i += 2;
        continue;
      }
      return i + 1;
    }
    i++;
  }
  return text.length;
}

const _part =
    r'(?:[\p{L}_][\p{L}\p{N}_$]*|"(?:[^"]|"")*"|`(?:[^`]|``)*`|\[[^\]]*\])';
final _qualifiedName = RegExp('^$_part(?:\\s*\\.\\s*$_part)*\$', unicode: true);
final _lastPart = RegExp('$_part\$', unicode: true);

/// The column [expression] names, unquoted, or null when it is not a
/// column's (maybe qualified) name.
({String name, bool quoted})? _columnName(String expression) {
  if (!_qualifiedName.hasMatch(expression)) return null;
  final part = _lastPart.firstMatch(expression)![0]!;
  return switch (part[0]) {
    '"' => (
      name: part.substring(1, part.length - 1).replaceAll('""', '"'),
      quoted: true,
    ),
    '`' => (
      name: part.substring(1, part.length - 1).replaceAll('``', '`'),
      quoted: true,
    ),
    '[' => (name: part.substring(1, part.length - 1), quoted: true),
    _ => (name: part, quoted: false),
  };
}
