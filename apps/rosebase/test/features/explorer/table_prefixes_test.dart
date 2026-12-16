import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/features/explorer/explorer_panel.dart';

void main() {
  List<SchemaObject> tables(List<String> names) => [
    for (final name in names) SchemaObject(name, .table),
  ];

  test('a large folder groups tables under the longest start they share', () {
    final objects = tables([
      'z_import_temp_members',
      'z_import_temp_member_address',
      'z_import_temp_contractor_sites',
      'z_import_legacy_ids',
      'z_import_cross_reports',
      'z_import_additional_mappings',
      'users',
      'orders',
    ]);
    final prefixes = tablePrefixes(objects, minFolder: 5);
    String? of(String name) =>
        prefixes[objects.firstWhere((o) => o.name == name)];
    expect(of('z_import_temp_members'), 'z_import_temp_');
    expect(of('z_import_temp_member_address'), 'z_import_temp_');
    expect(of('z_import_legacy_ids'), 'z_import_');
    expect(of('users'), isNull, reason: 'no start shared by three');
  });

  test('a table goes with the tables named after it', () {
    final objects = tables([
      'z_members',
      'z_members_log',
      'z_members_list',
      'z_member_status_a',
      'z_member_status_b',
      'z_member_status_c',
      'users',
    ]);
    final prefixes = tablePrefixes(objects, minFolder: 5);
    expect(prefixes[objects.first], 'z_members_');
    expect(prefixes[objects[3]], 'z_member_status_');
  });

  test('a small folder, or a start every table has, groups nothing', () {
    final names = ['app_users', 'app_orders', 'app_items', 'app_logs'];
    expect(tablePrefixes(tables(names)), isEmpty, reason: 'small folder');
    expect(
      tablePrefixes(tables(names), minFolder: 1),
      isEmpty,
      reason: 'all share app_',
    );
  });
}
