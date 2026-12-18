import 'dart:convert';

/// Where [SqlDialect.selectAll] reads rows from.
sealed class const RowSource();

/// A table or view, qualified with [schema] if there is one.
final class const TableSource(final String table, {final String? schema})
    extends RowSource;

/// The rows of a query the user wrote, read as a derived table; see
/// [isReadQuery] for which queries can be.
final class const QuerySource(final String sql) extends RowSource;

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

/// Whether [sql], or the first statement of it, ends a transaction or goes
/// back in it.
bool endsTransaction(String sql) =>
    isCommit(sql) || const {'ROLLBACK', 'ABORT'}.contains(_firstWord(sql));

/// What kind of statement [sql] is, as a console names it: its first word,
/// two for CREATE, ALTER and DROP (CREATE TABLE); empty when it has none.
String statementKind(String sql) {
  final words = RegExp(r'[A-Za-z_]+')
      .allMatches(
        _withoutComments(sql.length > 400 ? sql.substring(0, 400) : sql),
      )
      .map((m) => m.group(0)!.toUpperCase())
      .take(2)
      .toList();
  return switch (words) {
    ['CREATE' || 'ALTER' || 'DROP', final what] => '${words.first} $what',
    [final first, ...] => first,
    [] => '',
  };
}

/// Whether [sql], one statement, changes rows: its result is the number of
/// rows it changed.
bool changesRows(String sql) => const {
  'INSERT',
  'UPDATE',
  'DELETE',
  'MERGE',
  'REPLACE',
  'UPSERT',
}.contains(_firstWord(sql));

String? _firstWord(String sql) =>
    RegExp(r'[A-Za-z]+')
        .firstMatch(_withoutComments(sql))
        ?.group(0)
        ?.toUpperCase();

String _withoutComments(String sql) =>
    sql.replaceAll(RegExp(r'--[^\n]*|/\*[\s\S]*?\*/'), ' ');

/// What differs between databases when the app writes SQL itself.
abstract class const SqlDialect() {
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

  /// A session has a schema that unqualified names are looked up in, and can
  /// change it ([useSchema]).
  bool get hasSchemas => false;

  /// A query for the parameters a call passes to the routines of [schema]
  /// (the session's when null): rows of a routine's key, its name and a
  /// parameter's name ('' when it has none), each routine's in order. Null
  /// for databases without routines.
  String? routineParametersQuery(String? schema) => null;

  /// The statement that makes [schema] the session's.
  String useSchema(String schema) =>
      throw UnsupportedError('$runtimeType has no schemas');

  /// The schema that [sql], or the first statement of it, makes the
  /// session's; null for any other statement.
  String? usedSchema(String sql) => null;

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

  /// The statement that shows how the database would run [statement], one
  /// statement without its closing semicolon, as rows.
  String explain(String statement) => 'EXPLAIN QUERY PLAN $statement';

  /// An INSERT of one row with every column at its default; [target] is
  /// already quoted.
  String insertDefaults(String target) => 'INSERT INTO $target DEFAULT VALUES';
}

class const SqliteDialect() extends SqlDialect;

class const PostgresDialect() extends SqlDialect {
  @override
  String explain(String statement) => 'EXPLAIN $statement';

  /// PostgreSQL folds a bare name to lower case.
  @override
  bool readsBare(String name) => _bareLowerCase.hasMatch(name);

  @override
  bool get hasSchemas => true;

  /// `public` stays on the path, for the extensions installed there.
  /// A function's OUT parameters are not passed, a procedure's are.
  @override
  String routineParametersQuery(String? schema) =>
      'SELECT p.oid::text, p.proname, a.name '
      'FROM pg_proc p JOIN pg_namespace ns ON ns.oid = p.pronamespace '
      'CROSS JOIN LATERAL unnest(p.proargnames, coalesce(p.proargmodes, '
      "array_fill('i'::\"char\", ARRAY[coalesce(cardinality(p.proargnames), 0)]))) "
      'WITH ORDINALITY AS a(name, mode, n) '
      'WHERE ns.nspname = '
      '${schema == null ? 'current_schema()' : quoteLiteral(schema)} '
      "AND p.prokind IN ('f', 'p') "
      "AND (a.mode IN ('i', 'b', 'v') OR (p.prokind = 'p' AND a.mode = 'o')) "
      'ORDER BY p.oid, a.n';

  @override
  String useSchema(String schema) => [
    'SET search_path TO ${quoteIdentifier(schema)}',
    if (schema != 'public') 'public',
  ].join(', ');

  @override
  String? usedSchema(String sql) {
    final path = _setSearchPath.matchAsPrefix(sql)?.group(1);
    if (path == null) return null;
    for (final item in path.split(',')) {
      final name = item.trim();
      final quote = name.startsWith('"') || name.startsWith("'")
          ? name[0]
          : null;
      final schema = quote != null && name.length > 1 && name.endsWith(quote)
          ? name.substring(1, name.length - 1).replaceAll(quote * 2, quote)
          : name.toLowerCase();
      // The user's own schema, which most databases do not have.
      if (schema == r'$user') continue;
      return schema.isEmpty || (quote == null && schema == 'default')
          ? null
          : schema;
    }
    return null;
  }
}

class const MariaDbDialect() extends SqlDialect {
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

  @override
  String explain(String statement) => 'EXPLAIN $statement';

  @override
  bool get hasSchemas => true;

  @override
  String useSchema(String schema) => 'USE ${quoteIdentifier(schema)}';

  /// Position 0 is a function's result.
  @override
  String routineParametersQuery(String? schema) =>
      "SELECT CONCAT(ROUTINE_TYPE, ' ', SPECIFIC_NAME), SPECIFIC_NAME, "
      "COALESCE(PARAMETER_NAME, '') FROM information_schema.PARAMETERS "
      'WHERE SPECIFIC_SCHEMA = '
      '${schema == null ? 'DATABASE()' : quoteLiteral(schema)} '
      'AND ORDINAL_POSITION > 0 '
      'ORDER BY SPECIFIC_NAME, ROUTINE_TYPE, ORDINAL_POSITION';

  @override
  String? usedSchema(String sql) {
    final use = _use.matchAsPrefix(sql);
    return use?.group(1)?.replaceAll('``', '`') ?? use?.group(2);
  }
}

/// Blank space and comments before a statement.
const _lead = r'(?:\s|--[^\n]*\n|#[^\n]*\n|/\*[\s\S]*?\*/)*';

final _use = RegExp(
  '$_lead'
  r'USE(?:\s+|(?=`))(?:`((?:[^`]|``)+)`|([^\s;`#]+))',
  caseSensitive: false,
);

final _setSearchPath = RegExp(
  '$_lead'
  r'SET\s+(?:SESSION\s+)?search_path\s*(?:=|\bTO\b)\s*([^;]+)',
  caseSensitive: false,
);

final _bareMixedCase = RegExp(r'^[A-Za-z_][A-Za-z0-9_$]*$');
final _bareLowerCase = RegExp(r'^[a-z_][a-z0-9_$]*$');
