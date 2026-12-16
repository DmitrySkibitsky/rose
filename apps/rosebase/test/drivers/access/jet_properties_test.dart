import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_properties.dart';

const _data = 'test/drivers/access/data';

void main() {
  test('every property map of the test files is written back as it was', () {
    var compared = 0;
    for (final entry in Directory(_data).listSync(recursive: true)) {
      final path = entry.path;
      if (!(path.endsWith('.accdb') || path.endsWith('.mdb')) ||
          p.split(path).contains('encrypted') ||
          path.contains('V1997')) {
        continue;
      }
      final db = JetDatabase.open(path);
      try {
        for (final o in db.objects) {
          final bytes = o.properties;
          if (bytes == null || bytes.length < 4) continue;
          expect(
            JetPropertyMaps.read(db.file, bytes).encode(),
            bytes,
            reason: '$path ${o.name}',
          );
          compared++;
        }
      } finally {
        db.close();
      }
    }
    expect(compared, greaterThan(100));
  });

  test('a property set is read as Access would read it', () {
    final db = JetDatabase.open('$_data/common1V2010.accdb');
    addTearDown(db.close);
    final object = db.objects.firstWhere((o) => o.name == 'Table2');
    final maps = JetPropertyMaps.read(db.file, object.properties)
      ..set('a', 'Required', .boolean, Uint8List.fromList([1]))
      ..set(
        'a',
        'DefaultValue',
        .memo,
        Uint8List.fromList('"x"'.codeUnits.expand((u) => [u, 0]).toList()),
      );
    final read = JetProperties.parse(db.file, maps.encode());
    expect(read.columns['a']!['Required'], 1);
    expect(read.columns['a']!['DefaultValue'], '"x"');
    // The others are as they were.
    final before = JetProperties.parse(db.file, object.properties!);
    for (final MapEntry(:key, :value) in before.columns.entries) {
      for (final p in value.entries) {
        if (key == 'a' && (p.key == 'Required' || p.key == 'DefaultValue')) {
          continue;
        }
        expect(read.columns[key]![p.key], p.value, reason: '$key ${p.key}');
      }
    }
  });
}
