import 'dart:convert';

/// What differs between databases when the app writes SQL itself.
abstract class SqlDialect {
  const SqlDialect();

  /// [name] as an identifier, quoted so any name works.
  String quoteIdentifier(String name) => '"${name.replaceAll('"', '""')}"';

  /// Whether [name] written without quotes names the same column or table.
  /// Keywords are not checked.
  bool readsBare(String name) => _bareMixedCase.hasMatch(name);

  /// [value] as a string literal.
  String quoteLiteral(String value) => "'${value.replaceAll("'", "''")}'";

  /// [table], qualified with [schema] if there is one.
  String qualifiedName(String table, {String? schema}) => schema == null
      ? quoteIdentifier(table)
      : '${quoteIdentifier(schema)}.${quoteIdentifier(table)}';

  /// A query for the rows of [table]; [where] and [orderBy] are SQL
  /// written by the user, empty for none. [limit] rows at most, after
  /// skipping [offset].
  String selectAll(
    String table, {
    String? schema,
    String where = '',
    String orderBy = '',
    int? limit,
    int offset = 0,
  }) {
    final select = [
      'SELECT * FROM ${qualifiedName(table, schema: schema)}',
      if (where.trim().isNotEmpty) 'WHERE ${where.trim()}',
      if (orderBy.trim().isNotEmpty) 'ORDER BY ${orderBy.trim()}',
    ].join(' ');
    // On a line of its own: a line comment that ends the user's WHERE or
    // ORDER BY must not swallow it.
    return limit == null
        ? select
        : '$select\nLIMIT $limit${offset > 0 ? ' OFFSET $offset' : ''}';
  }

  /// A query for the number of rows [selectAll] would return.
  String countAll(String table, {String? schema, String where = ''}) => [
    'SELECT COUNT(*) FROM ${qualifiedName(table, schema: schema)}',
    if (where.trim().isNotEmpty) 'WHERE ${where.trim()}',
  ].join(' ');

  /// An INSERT of one row with every column at its default; [target] is
  /// already quoted.
  String insertDefaults(String target) => 'INSERT INTO $target DEFAULT VALUES';
}

class SqliteDialect extends SqlDialect {
  const SqliteDialect();
}

class PostgresDialect extends SqlDialect {
  const PostgresDialect();

  /// PostgreSQL folds a bare name to lower case.
  @override
  bool readsBare(String name) => _bareLowerCase.hasMatch(name);
}

class MariaDbDialect extends SqlDialect {
  const MariaDbDialect();

  @override
  String quoteIdentifier(String name) => '`${name.replaceAll('`', '``')}`';

  /// A backslash in a string literal is an escape, unless the session's
  /// sql_mode has NO_BACKSLASH_ESCAPES: a value with one is written in hex,
  /// which reads the same in both modes.
  @override
  String quoteLiteral(String value) => value.contains(r'\')
      ? "_utf8mb4 X'${[for (final b in utf8.encode(value)) b.toRadixString(16).padLeft(2, '0')].join()}'"
      : super.quoteLiteral(value);

  @override
  String insertDefaults(String target) => 'INSERT INTO $target () VALUES ()';
}

final _bareMixedCase = RegExp(r'^[A-Za-z_][A-Za-z0-9_$]*$');
final _bareLowerCase = RegExp(r'^[a-z_][a-z0-9_$]*$');
