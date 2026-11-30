import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/sqlite/sql_splitter.dart';

List<String> split(String sql) => [
  for (final r in splitSqliteStatements(sql)) sql.substring(r.start, r.end),
];

void main() {
  test('splits on semicolons and trims surrounding space', () {
    expect(split('SELECT 1;  SELECT 2 ;\n'), ['SELECT 1;', 'SELECT 2 ;']);
  });

  test('a last statement without a semicolon still counts', () {
    expect(split('SELECT 1; SELECT 2'), ['SELECT 1;', 'SELECT 2']);
  });

  test('semicolons in strings, identifiers and comments do not split', () {
    expect(
      split(
        "SELECT 'a;b', \"c;d\", `e;f`, [g;h] -- i;j\n"
        "/* k;l */ FROM t; SELECT 'it''s;'",
      ),
      [
        "SELECT 'a;b', \"c;d\", `e;f`, [g;h] -- i;j\n/* k;l */ FROM t;",
        "SELECT 'it''s;'",
      ],
    );
  });

  test('comments and blanks alone are not statements', () {
    expect(split('-- nothing here\n/* or here */ ;  ;'), isEmpty);
  });

  test('a leading comment is not part of the statement', () {
    final sql = '-- note\nSELECT 1;';
    expect(splitSqliteStatements(sql).single.start, sql.indexOf('SELECT'));
  });

  test('a trigger body keeps its semicolons', () {
    const trigger =
        'CREATE TEMP TRIGGER t AFTER INSERT ON a BEGIN '
        'UPDATE b SET n = CASE WHEN 1 THEN 2 END; '
        'INSERT INTO c VALUES (1); END;';
    expect(split('$trigger SELECT 1;'), [trigger, 'SELECT 1;']);
  });

  test('unterminated quotes and comments run to the end', () {
    expect(split("SELECT 'open; SELECT 2"), ["SELECT 'open; SELECT 2"]);
    expect(split('SELECT 1 /* open; SELECT 2'), ['SELECT 1 /* open; SELECT 2']);
  });
}
