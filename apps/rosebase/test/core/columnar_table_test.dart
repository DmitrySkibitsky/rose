import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/column_vector.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/core/table_data.dart';

void main() {
  group('NullMask', () {
    test('marks individual rows', () {
      final mask = NullMask(20)
        ..setNull(0)
        ..setNull(9)
        ..setNull(19);
      expect(
        [
          for (var i = 0; i < 20; i++)
            if (mask.isNull(i)) i,
        ],
        [0, 9, 19],
      );
    });
  });

  test('formatTimestamp renders UTC date and time', () {
    // 2020-01-02 03:04:05 UTC
    expect(formatTimestamp(1577934245 * 1000000), '2020-01-02 03:04:05');
  });

  group('buildSyntheticTable', () {
    final table = buildSyntheticTable(rows: 500, columns: 25);

    test('has requested shape', () {
      expect(table.rowCount, 500);
      expect(table.columns, hasLength(25));
      expect(table.cellCount, 500 * 25);
    });

    test('id column is sequential and never null', () {
      expect(table.columns.first.name, 'id');
      for (var r = 0; r < table.rowCount; r++) {
        expect(table.isNull(r, 0), isFalse);
        expect(table.format(r, 0), '${r + 1}');
      }
    });

    test('only nullable columns contain nulls', () {
      for (var c = 0; c < table.columns.length; c++) {
        final hasNulls = [
          for (var r = 0; r < table.rowCount; r++) table.isNull(r, c),
        ].any((v) => v);
        if (!table.columns[c].nullable) expect(hasNulls, isFalse);
      }
      expect(table.columns.where((c) => c.nullable), isNotEmpty);
    });

    test('covers every column kind', () {
      expect(
        table.columns.map((c) => c.kind).toSet(),
        ColumnKind.values.toSet(),
      );
    });

    test('is deterministic for a seed', () {
      final again = buildSyntheticTable(rows: 500, columns: 25);
      for (var c = 0; c < 25; c++) {
        expect(again.format(123, c), table.format(123, c));
      }
    });
  });

  test('generateSyntheticTable runs on an isolate', () async {
    final table = await generateSyntheticTable(rows: 100, columns: 10);
    expect(table.rowCount, 100);
    expect(table.sizeInBytes, greaterThan(0));
  });
}
