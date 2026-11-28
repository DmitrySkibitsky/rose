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
}
