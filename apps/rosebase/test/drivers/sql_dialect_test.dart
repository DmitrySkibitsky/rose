import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/sql_dialect.dart';

void main() {
  const d = PostgresDialect();
  const t = TableSource('t');

  test('a table query adds WHERE and ORDER BY only when given', () {
    expect(
      d.selectAll(const TableSource('t', schema: 's')),
      'SELECT * FROM "s"."t"',
    );
    expect(
      d.selectAll(t, where: ' a > 1 ', orderBy: 'b DESC'),
      'SELECT * FROM "t" WHERE a > 1 ORDER BY b DESC',
    );
    expect(
      d.selectAll(t, where: '  ', orderBy: 'b'),
      'SELECT * FROM "t" ORDER BY b',
    );
  });

  test('a page of rows has a LIMIT, and an OFFSET after the first', () {
    expect(d.selectAll(t, limit: 10), 'SELECT * FROM "t"\nLIMIT 10');
    expect(
      d.selectAll(t, where: 'a > 1 -- why', limit: 10, offset: 20),
      'SELECT * FROM "t" WHERE a > 1 -- why\nLIMIT 10 OFFSET 20',
    );
  });

  test('a count keeps the WHERE', () {
    expect(
      d.countAll(t, where: 'a > 1'),
      'SELECT COUNT(*) FROM "t" WHERE a > 1',
    );
  });

  test('a query is read as a derived table on lines of its own', () {
    expect(
      d.selectAll(
        const QuerySource('SELECT a FROM t -- all\n;'),
        where: 'a > 1',
        limit: 10,
      ),
      'SELECT * FROM (\nSELECT a FROM t -- all\n) q WHERE a > 1\nLIMIT 10',
    );
    expect(
      d.countAll(const QuerySource('SELECT 1;')),
      'SELECT COUNT(*) FROM (\nSELECT 1\n) q',
    );
  });

  test('only queries that read rows can be read again', () {
    expect(isReadQuery('SELECT * FROM t'), isTrue);
    expect(
      isReadQuery('-- note\n  with x AS (SELECT 1) SELECT * FROM x'),
      isTrue,
    );
    expect(isReadQuery('VALUES (1)'), isTrue);
    expect(
      isReadQuery('WITH d AS (DELETE FROM t RETURNING *) SELECT 1'),
      isFalse,
    );
    expect(isReadQuery('SELECT * INTO copy FROM t'), isFalse);
    expect(isReadQuery('INSERT INTO t VALUES (1) RETURNING *'), isFalse);
    expect(isReadQuery('SHOW TABLES'), isFalse);
  });

  test('PostgreSQL reads a bare name in lower case only', () {
    expect(d.readsBare('total_2'), isTrue);
    expect(d.readsBare('Total'), isFalse);
    expect(const SqliteDialect().readsBare(r'Total$'), isTrue);
    expect(const MariaDbDialect().readsBare('2nd'), isFalse);
  });

  test('tells statements that change the schema', () {
    for (final sql in [
      'create table t (id int)',
      '-- DROP\nALTER TABLE t ADD c int',
      '/* x */ DROP VIEW v',
      'RENAME TABLE a TO b',
    ]) {
      expect(isSchemaChange(sql), isTrue, reason: sql);
    }
    for (final sql in [
      'SELECT 1 -- CREATE',
      'use demo1',
      'UPDATE t SET c = 1',
    ]) {
      expect(isSchemaChange(sql), isFalse, reason: sql);
    }
  });

  test('reads the schema a statement changes to', () {
    const maria = MariaDbDialect();
    for (final (sql, schema) in [
      ('use demo1;', 'demo1'),
      ('-- first\n# then\n/* this */ USE `my``db`; SELECT 1', 'my`db'),
      ('USE`a--b`', 'a--b'),
      ('SELECT 1; USE demo1', null),
      ('used demo1', null),
    ]) {
      expect(maria.usedSchema(sql), schema, reason: sql);
    }
    const pg = PostgresDialect();
    for (final (sql, schema) in [
      ('SET search_path TO Sales, public;', 'sales'),
      ('set session search_path = "My Schema"', 'My Schema'),
      ('SET search_path TO "\$user", public', 'public'),
      ("SET search_path TO 'sales'", 'sales'),
      ('SET search_path TO DEFAULT', null),
      ('SET LOCAL search_path TO sales', null),
      ('USE sales', null),
    ]) {
      expect(pg.usedSchema(sql), schema, reason: sql);
    }
    for (final dialect in [maria, pg]) {
      for (final name in ['shop', 'public', 'My Shop']) {
        expect(dialect.usedSchema(dialect.useSchema(name)), name);
      }
    }
  });
}
