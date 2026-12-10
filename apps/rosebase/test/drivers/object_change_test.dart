import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/structure_dialect.dart';

void main() {
  const table = SchemaObject('t', .table, schema: 's');
  const view = SchemaObject('v', .view, schema: 's');

  /// The only statement that makes [change] to [object].
  String sql(
    DriverKind driver,
    SchemaObject object,
    ObjectChange change, {
    bool cascade = false,
  }) => driver.structure
      .changes([ObjectTarget(object)], change, cascade: cascade)
      .single
      .sql;

  test('each database drops and truncates in its own words', () {
    for (final (driver, dropTable, dropView, truncate) in [
      (
        DriverKind.sqlite,
        'DROP TABLE "s"."t"',
        'DROP VIEW "s"."v"',
        'DELETE FROM "s"."t"',
      ),
      (
        DriverKind.postgres,
        'DROP TABLE "s"."t"',
        'DROP VIEW "s"."v"',
        'TRUNCATE TABLE "s"."t"',
      ),
      (
        DriverKind.mariadb,
        'DROP TABLE `s`.`t`',
        'DROP VIEW `s`.`v`',
        'TRUNCATE TABLE `s`.`t`',
      ),
    ]) {
      expect(sql(driver, table, .drop), dropTable);
      expect(sql(driver, view, .drop), dropView);
      expect(sql(driver, table, .truncate), truncate);
    }
  });

  test('only PostgreSQL cascades', () {
    expect(DriverKind.values.where((d) => d.structure.has(.cascade)), [
      DriverKind.postgres,
    ]);
    expect(
      sql(.postgres, table, .drop, cascade: true),
      'DROP TABLE "s"."t" CASCADE',
    );
  });

  test('a schema is a database where the server calls it so', () {
    const targets = [SchemaTarget('a"b'), SchemaTarget('c`d')];
    List<String> drop(DriverKind driver) => [
      for (final change in driver.structure.changes(targets, .drop)) change.sql,
    ];
    expect(drop(.postgres), ['DROP SCHEMA "a""b", "c`d"']);
    expect(drop(.mariadb), ['DROP DATABASE `a"b`', 'DROP DATABASE `c``d`']);
  });

  test('several objects go in one statement only where it is made whole, '
      'views before the tables they read', () {
    const other = SchemaObject('u', .table, schema: 's');
    const targets = [
      ObjectTarget(table),
      ObjectTarget(view),
      ObjectTarget(other),
    ];
    List<String> sqlOf(DriverKind driver, ObjectChange change) => [
      for (final c in driver.structure.changes(
        change == .truncate ? [targets.first, targets.last] : targets,
        change,
      ))
        c.sql,
    ];
    expect(sqlOf(.postgres, .drop), [
      'DROP VIEW "s"."v"',
      'DROP TABLE "s"."t", "s"."u"',
    ]);
    expect(sqlOf(.postgres, .truncate), ['TRUNCATE TABLE "s"."t", "s"."u"']);
    expect(sqlOf(.mariadb, .drop), [
      'DROP VIEW `s`.`v`',
      'DROP TABLE `s`.`t`',
      'DROP TABLE `s`.`u`',
    ]);
    expect(sqlOf(.sqlite, .truncate), [
      'DELETE FROM "s"."t"',
      'DELETE FROM "s"."u"',
    ]);
  });
}
