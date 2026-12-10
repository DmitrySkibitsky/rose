/// A condition on a cell's value that a cell's menu adds to the rows'
/// filter.
enum ValueFilter() {
  equal,
  notEqual,

  /// Text that holds the value.
  contains,
  isNull,
  isNotNull;

  /// The filters that fit a cell holding [value] (null for NULL); [text]
  /// for a text column. LIKE is offered only for a value without its
  /// wildcards: escaping them differs from database to database.
  static List<ValueFilter> forValue(String? value, {required bool text}) =>
      value == null
      ? const [isNull, isNotNull]
      : [
          equal,
          notEqual,
          if (text && !value.contains('%') && !value.contains('_')) contains,
        ];

  /// The condition on [column], written as SQL names it, for [value] (null
  /// for NULL), with [literal] quoting a value.
  String condition(
    String column,
    String? value,
    String Function(String value) literal,
  ) => switch (this) {
    equal => '$column = ${literal(value!)}',
    notEqual => '$column <> ${literal(value!)}',
    contains => '$column LIKE ${literal('%${value!}%')}',
    isNull => '$column IS NULL',
    isNotNull => '$column IS NOT NULL',
  };
}

final _or = RegExp(r'\bor\b', caseSensitive: false);

/// [where] with [condition] added: the rows must pass both. A filter with
/// an OR is put in parentheses, so that AND does not bind tighter.
String addCondition(String where, String condition) {
  final current = where.trim();
  if (current.isEmpty) return condition;
  return _or.hasMatch(current)
      ? '($current) AND $condition'
      : '$current AND $condition';
}
