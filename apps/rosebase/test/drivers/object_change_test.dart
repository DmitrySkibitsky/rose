import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/structure/structure_dialect.dart';

void main() {
  const table = SchemaObject('t', SchemaObjectKind.table, schema: 's');
  const view = SchemaObject('v', SchemaObjectKind.view, schema: 's');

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
      final dialect = driver.structure;
      expect(dialect.change(table, ObjectChange.drop), dropTable);
      expect(dialect.change(view, ObjectChange.drop), dropView);
      expect(dialect.change(table, ObjectChange.truncate), truncate);
    }
  });

  test('only PostgreSQL cascades', () {
    expect(
      DriverKind.values.where((d) => d.structure.has(StructureFeature.cascade)),
      [DriverKind.postgres],
    );
    expect(
      DriverKind.postgres.structure.change(
        table,
        ObjectChange.drop,
        cascade: true,
      ),
      'DROP TABLE "s"."t" CASCADE',
    );
  });
}
