import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/column_view.dart';
import 'package:rosebase/core/first_rows.dart';
import 'package:rosebase/core/synthetic_table.dart';
import 'package:rosebase/core/table_data.dart';

void main() {
  group('a column arrangement', () {
    test('shows the pinned columns first, then the rest, without hidden', () {
      final arrangement = ColumnArrangement.none.pin(3).pin(1).hide(2);
      expect(arrangement.order(5), [3, 1, 0, 4]);
      expect(arrangement.pinnedCount(5), 2);
    });

    test('a hidden pinned column is not counted among the pinned', () {
      final arrangement = ColumnArrangement.none.pin(3).hide(3);
      expect(arrangement.order(4), [0, 1, 2]);
      expect(arrangement.pinnedCount(4), 0);
    });

    test('pins up to a column in the order shown', () {
      final arrangement = ColumnArrangement.none.pin(4);
      final order = arrangement.order(5);
      expect(order, [4, 0, 1, 2, 3]);
      final pinned = arrangement.pinUpTo(order, 2);
      expect(pinned.order(5), [4, 0, 1, 2, 3]);
      expect(pinned.pinnedCount(5), 3);
    });

    test('unpinning puts a column back in its place', () {
      final arrangement = ColumnArrangement.none.pin(2).pin(0).unpin(2);
      expect(arrangement.order(3), [0, 1, 2]);
      expect(arrangement.pinnedCount(3), 1);
    });

    test('hides the others and shows them again', () {
      final only = ColumnArrangement.none.pin(1).hideAllBut(2, 4);
      expect(only.order(4), [2]);
      final all = only.showAll();
      expect(all.order(4), [1, 0, 2, 3]);
      expect(all.isEmpty, isFalse);
      expect(all.unpin(1).isEmpty, isTrue);
    });

    test('ignores columns the result does not have', () {
      final arrangement = ColumnArrangement.none.pin(7).hide(9);
      expect(arrangement.order(2), [0, 1]);
      expect(arrangement.pinnedCount(2), 0);
    });
  });

  group('a column view', () {
    final base = buildSyntheticTable(rows: 3, columns: 4);

    test("shows the base's columns in its order", () {
      final view = ColumnView(base, [2, 0]);
      expect(view.columns, [base.columns[2], base.columns[0]]);
      expect(view.rowCount, 3);
      for (var row = 0; row < 3; row++) {
        expect(view.format(row, 0), base.format(row, 2));
        expect(view.isNull(row, 1), base.isNull(row, 0));
      }
      expect(view, isNot(isA<GrowingTableData>()));
    });

    test('grows with a growing base', () async {
      final rows = StreamController<int>();
      final growing = _Growing(base, rows.stream);
      final view = ColumnView(RowWindow(growing, 1, null), [1]);
      expect(view, isA<GrowingTableData>());
      final grown = (view as GrowingTableData).rowCountChanges.first;
      rows.add(3);
      expect(await grown, 2);
      expect((view as GrowingTableData).isComplete, isFalse);
      expect(view.format(0, 0), base.format(1, 1));
      await rows.close();
    });
  });
}

class _Growing implements GrowingTableData {
  _Growing(this._base, this.rowCountChanges);

  final TableData _base;

  @override
  final Stream<int> rowCountChanges;

  @override
  bool get isComplete => false;

  @override
  Object? get error => null;

  @override
  int get rowCount => _base.rowCount;

  @override
  List<ColumnSpec> get columns => _base.columns;

  @override
  bool isNull(int row, int column) => _base.isNull(row, column);

  @override
  String format(int row, int column) => _base.format(row, column);
}
