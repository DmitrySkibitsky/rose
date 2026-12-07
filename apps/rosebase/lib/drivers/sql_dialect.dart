import 'dart:convert';

/// Where [SqlDialect.selectAll] reads rows from.
sealed class RowSource {
  const RowSource();
}

/// A table or view, qualified with [schema] if there is one.
final class TableSource extends RowSource {
  const TableSource(this.table, {this.schema});

  final String table;
  final String? schema;
}

/// The rows of a query the user wrote, read as a derived table; see
/// [isReadQuery] for which queries can be.
final class QuerySource extends RowSource {
  const QuerySource(this.sql);

  final String sql;
}

/// Whether [sql], one statement, only reads rows, so that it may run again
/// and be read as a derived table: SELECT, VALUES and TABLE, and WITH
/// without data-modifying statements.
bool isReadQuery(String sql) {
  final first = _firstWord(sql);
  final modifies = RegExp(
    r'\b(INSERT|UPDATE|DELETE|MERGE|INTO)\b',
    caseSensitive: false,
  ).hasMatch(sql);
  return switch (first) {
    'SELECT' || 'WITH' => !modifies,
    'VALUES' || 'TABLE' => true,
    _ => false,
  };
}

/// Whether [sql], one statement, may add, change or remove tables, views or
/// other objects.
bool isSchemaChange(String sql) =>
    const {'CREATE', 'ALTER', 'DROP', 'RENAME'}.contains(_firstWord(sql));

/// Whether [sql], one statement, commits a transaction.
bool isCommit(String sql) => const {'COMMIT', 'END'}.contains(_firstWord(sql));

String? _firstWord(String sql) =>
    RegExp(r'[A-Za-z]+')
        .firstMatch(_withoutComments(sql))
        ?.group(0)
        ?.toUpperCase();

String _withoutComments(String sql) =>
    sql.replaceAll(RegExp(r'--[^\n]*|/\*[\s\S]*?\*/'), ' ');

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

  /// What a query reads [source] from: a query goes on lines of its own, so
  /// that a line comment at its end does not swallow what follows, without
  /// its closing semicolon.
  String _from(RowSource source) => switch (source) {
    TableSource(:final table, :final schema) => qualifiedName(
      table,
      schema: schema,
    ),
    QuerySource(:final sql) =>
      '(\n${sql.trim().replaceFirst(RegExp(r';+$'), '').trimRight()}\n) q',
  };

  /// A query for the rows of [source]; [where] and [orderBy] are SQL
  /// written by the user, empty for none. [limit] rows at most, after
  /// skipping [offset].
  String selectAll(
    RowSource source, {
    String where = '',
    String orderBy = '',
    int? limit,
    int offset = 0,
  }) {
    final select = [
      'SELECT * FROM ${_from(source)}',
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
  String countAll(RowSource source, {String where = ''}) => [
    'SELECT COUNT(*) FROM ${_from(source)}',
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
