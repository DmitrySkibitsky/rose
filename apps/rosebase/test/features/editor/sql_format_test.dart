import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/features/editor/sql_format.dart';

/// [sql] without any space: what formatting must leave unchanged.
String _tokens(String sql) => sql.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('formatSql', () {
    test('puts clauses on lines, a SELECT list and conditions one a line', () {
      expect(
        formatSql(
          'select a, b from t where x = 1 and y = 2 order by a;',
          .sqlite,
        ),
        'select\n'
        '  a,\n'
        '  b\n'
        'from t\n'
        'where x = 1\n'
        '  and y = 2\n'
        'order by a;',
      );
    });

    test('keeps joins, BETWEEN and function arguments on their lines', () {
      expect(
        formatSql(
          'SELECT extract(year FROM d), count(*) OVER (PARTITION BY a ORDER BY b) '
          'FROM t LEFT OUTER JOIN u ON u.id = t.id AND u.k = 1 '
          'WHERE d BETWEEN 1 AND 2',
          .postgres,
        ),
        'SELECT\n'
        '  extract(year FROM d),\n'
        '  count(*) OVER (PARTITION BY a ORDER BY b)\n'
        'FROM t\n'
        'LEFT OUTER JOIN u ON u.id = t.id\n'
        '  AND u.k = 1\n'
        'WHERE d BETWEEN 1 AND 2',
      );
    });

    test('indents a subquery and a table\'s definitions', () {
      expect(
        formatSql('SELECT a FROM t WHERE id IN (SELECT id FROM u)', .sqlite),
        'SELECT\n'
        '  a\n'
        'FROM t\n'
        'WHERE id IN (\n'
        '    SELECT\n'
        '      id\n'
        '    FROM u\n'
        '  )',
      );
      expect(
        formatSql('CREATE TABLE t (id INTEGER, name TEXT(30));', .sqlite),
        'CREATE TABLE t (\n'
        '  id INTEGER,\n'
        '  name TEXT(30)\n'
        ');',
      );
    });

    test('puts an INSERT\'s columns and values one a line', () {
      expect(
        formatSql(
          "INSERT INTO t(a,b) VALUES (1, 'x'),(2,'y'); DELETE FROM t",
          .mariadb,
        ),
        'INSERT INTO t(\n'
        '  a,\n'
        '  b\n'
        ')\n'
        'VALUES\n'
        '  (\n'
        '    1,\n'
        "    'x'\n"
        '  ),\n'
        '  (\n'
        '    2,\n'
        "    'y'\n"
        '  );\n'
        '\n'
        'DELETE\n'
        'FROM t',
      );
    });

    test('spaces commas and parentheses alike', () {
      expect(
        formatSql('CREATE TABLE t ( a VARCHAR(30) , b INT ) ;', .sqlite),
        'CREATE TABLE t (\n  a VARCHAR(30),\n  b INT\n);',
      );
      expect(
        formatSql('select f( a ,b ) from t', .sqlite),
        'select\n  f(a, b)\nfrom t',
      );
      expect(
        compactSql('select f( a ,b )\nfrom t ;', .sqlite),
        'select f(a, b) from t;',
      );
    });

    test('leaves strings, quoted names and comments as written', () {
      const sql =
          "select 'a from b\n  where', \"from x\", `where` -- select from\n"
          "from t /* where and */ where e = E'it\\'s from'";
      final out = formatSql(sql, .postgres);
      expect(out, contains("'a from b\n  where'"));
      expect(out, contains('-- select from\n'));
      expect(out, contains("E'it\\'s from'"));
      expect(_tokens(out), _tokens(sql));
    });

    test('takes each dialect\'s strings whole', () {
      const mariadb = "select 'it\\'s where' # where\nfrom t";
      expect(
        formatSql(mariadb, .mariadb),
        "select\n  'it\\'s where' # where\nfrom t",
      );
      const access = 'select [from where] from t where d > #2024-01-31#';
      expect(
        formatSql(access, .access),
        'select\n  [from where]\nfrom t\nwhere d > #2024-01-31#',
      );
      const pg =
          r'create function f() returns int as $$ select 1; $$ language sql';
      expect(formatSql(pg, .postgres), contains(r'$$ select 1; $$'));
    });
  });

  group('compactSql', () {
    test('puts each statement on one line', () {
      expect(
        compactSql(
          'SELECT a,\n  b\nFROM t\nWHERE x = 1;\n\n\nINSERT INTO t\n  VALUES (1);',
          .sqlite,
        ),
        'SELECT a, b FROM t WHERE x = 1;\nINSERT INTO t VALUES (1);',
      );
    });

    test('keeps strings whole and a line comment\'s line break', () {
      const sql = "SELECT 'a\n  b', -- note\n  c\nFROM t;";
      expect(compactSql(sql, .sqlite), "SELECT 'a\n  b', -- note\nc FROM t;");
      expect(_tokens(compactSql(sql, .sqlite)), _tokens(sql));
    });

    test('formatting a compacted script gives it its layout again', () {
      const sql = 'select a, b from t where x = 1 and y = 2;';
      expect(
        formatSql(compactSql(formatSql(sql, .sqlite), .sqlite), .sqlite),
        formatSql(sql, .sqlite),
      );
    });
  });

  test('an offset in the code is found again after reshaping', () {
    const sql = 'select a, b from t where x = 1;\nselect 2;';
    final formatted = formatSql(sql, .sqlite);
    for (final word in ['b', 'from', 'where', 'x = 1']) {
      final at = sql.indexOf(word);
      final now = reshapedOffset(sql, formatted, at);
      expect(formatted.substring(now), startsWith(word), reason: word);
    }
  });
}
