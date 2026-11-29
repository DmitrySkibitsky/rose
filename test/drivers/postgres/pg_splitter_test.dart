import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/postgres/pg_splitter.dart';

List<String> split(String sql) => [
  for (final r in splitPostgresStatements(sql)) sql.substring(r.start, r.end),
];

void main() {
  test('splits on semicolons', () {
    expect(split('SELECT 1; SELECT 2'), ['SELECT 1;', 'SELECT 2']);
  });

  test('strings, identifiers and comments keep their semicolons', () {
    expect(
      split(
        "SELECT 'a;b', \"c;d\" -- e;f\n/* g; /* nested; */ h; */ FROM t; "
        "SELECT 'it''s;'",
      ),
      [
        "SELECT 'a;b', \"c;d\" -- e;f\n/* g; /* nested; */ h; */ FROM t;",
        "SELECT 'it''s;'",
      ],
    );
  });

  test('E strings use backslash escapes', () {
    expect(split(r"SELECT E'a\';b'; SELECT 2"), [
      r"SELECT E'a\';b';",
      'SELECT 2',
    ]);
  });

  test('a word ending in e before a quote is not an E string', () {
    expect(split(r"SELECT some'x\';y'; SELECT 2"), [
      r"SELECT some'x\';",
      "y'; SELECT 2",
    ]);
  });

  test('dollar quoting keeps a function body together', () {
    const fn =
        r'CREATE FUNCTION f() RETURNS int AS $body$ BEGIN RETURN 1; END; '
        r'$body$ LANGUAGE plpgsql;';
    expect(split('$fn SELECT f();'), [fn, 'SELECT f();']);
    expect(split(r'SELECT $$a;b$$; SELECT 2'), [
      r'SELECT $$a;b$$;',
      'SELECT 2',
    ]);
  });

  test(r'$1 is a parameter, not a dollar quote', () {
    expect(split(r'SELECT $1; SELECT 2'), [r'SELECT $1;', 'SELECT 2']);
  });

  test('comments and blanks alone are not statements', () {
    expect(split('-- nothing\n/* here */ ;  ;'), isEmpty);
  });
}
