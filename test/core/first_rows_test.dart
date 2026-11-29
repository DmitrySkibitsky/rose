import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/chunked_table.dart';
import 'package:wingbase/core/first_rows.dart';
import 'package:wingbase/core/synthetic_table.dart';

void main() {
  test('only the first rows show, and whether more follow is known', () async {
    final first = buildSyntheticTable(rows: 3, columns: 2);
    final base = ChunkedTable(first.columns)..append(first);
    final page = FirstRows(base, 4);
    final counts = <int>[];
    final done = page.rowCountChanges.listen(counts.add).asFuture<void>();
    expect((page.rowCount, page.hasMore), (3, false));

    base
      ..append(buildSyntheticTable(rows: 2, columns: 2, firstRowId: 4))
      ..complete();
    await done;
    expect((page.rowCount, page.hasMore), (4, true));
    expect(page.format(3, 0), '4');
    expect(counts.last, 4);
    expect(page.isComplete, isTrue);
  });

  test('a window shows its rows as they arrive, from its offset', () async {
    final first = buildSyntheticTable(rows: 3, columns: 2);
    final base = ChunkedTable(first.columns)..append(first);
    final window = RowWindow(base, 2, 3);
    final counts = <int>[];
    final done = window.rowCountChanges.listen(counts.add).asFuture<void>();
    expect(window.rowCount, 1);
    expect(window.format(0, 0), '3');

    base
      ..append(buildSyntheticTable(rows: 4, columns: 2, firstRowId: 4))
      ..complete();
    await done;
    expect(window.rowCount, 3);
    expect(window.format(2, 0), '5');
    expect(counts.last, 3);
    expect(RowWindow(base, 5, null).rowCount, 2);
    expect(RowWindow(base, 9, 3).rowCount, 0);
  });
}
