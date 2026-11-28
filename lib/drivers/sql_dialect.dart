/// What differs between databases when the app writes SQL itself.
abstract class SqlDialect {
  const SqlDialect();

  /// [name] as an identifier, quoted so any name works.
  String quoteIdentifier(String name) => '"${name.replaceAll('"', '""')}"';

  /// [value] as a string literal.
  String quoteLiteral(String value) => "'${value.replaceAll("'", "''")}'";

  /// [table], qualified with [schema] if there is one.
  String qualifiedName(String table, {String? schema}) => schema == null
      ? quoteIdentifier(table)
      : '${quoteIdentifier(schema)}.${quoteIdentifier(table)}';

  /// A query for every row of [table].
  String selectAll(String table, {String? schema}) =>
      'SELECT * FROM ${qualifiedName(table, schema: schema)}';
}

class SqliteDialect extends SqlDialect {
  const SqliteDialect();
}

class PostgresDialect extends SqlDialect {
  const PostgresDialect();
}
