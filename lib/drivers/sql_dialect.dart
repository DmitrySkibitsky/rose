/// What differs between databases when the app writes SQL itself.
abstract class SqlDialect {
  const SqlDialect();

  /// [name] as an identifier, quoted so any name works.
  String quoteIdentifier(String name) => '"${name.replaceAll('"', '""')}"';

  /// [value] as a string literal.
  String quoteLiteral(String value) => "'${value.replaceAll("'", "''")}'";

  /// A query for every row of [table].
  String selectAll(String table) => 'SELECT * FROM ${quoteIdentifier(table)}';
}

class SqliteDialect extends SqlDialect {
  const SqliteDialect();
}
