import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/drivers/sql_dialect.dart';

void main() {
  const d = PostgresDialect();

  test('a table query adds WHERE and ORDER BY only when given', () {
    expect(d.selectAll('t', schema: 's'), 'SELECT * FROM "s"."t"');
    expect(
      d.selectAll('t', where: ' a > 1 ', orderBy: 'b DESC'),
      'SELECT * FROM "t" WHERE a > 1 ORDER BY b DESC',
    );
    expect(
      d.selectAll('t', where: '  ', orderBy: 'b'),
      'SELECT * FROM "t" ORDER BY b',
    );
  });

  test('a count keeps the WHERE', () {
    expect(
      d.countAll('t', where: 'a > 1'),
      'SELECT COUNT(*) FROM "t" WHERE a > 1',
    );
  });

  test('PostgreSQL reads a bare name in lower case only', () {
    expect(d.readsBare('total_2'), isTrue);
    expect(d.readsBare('Total'), isFalse);
    expect(const SqliteDialect().readsBare(r'Total$'), isTrue);
    expect(const MariaDbDialect().readsBare('2nd'), isFalse);
  });
}
