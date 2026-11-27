import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/chunked_table.dart';
import 'package:wingbase/core/synthetic_table.dart';

void main() {
  ChunkedTable tableOf(List<int> chunkSizes) {
    final first = buildSyntheticTable(rows: chunkSizes.first, columns: 6);
    final table = ChunkedTable(first.columns)..append(first);
    var next = chunkSizes.first + 1;
    for (final size in chunkSizes.skip(1)) {
      table.append(
        buildSyntheticTable(rows: size, columns: 6, firstRowId: next),
      );
      next += size;
    }
    return table;
  }

  test('rows are found across chunks of different sizes', () {
    final table = tableOf([3, 1, 5, 2]);
    expect(table.rowCount, 11);
    expect(table.chunkCount, 4);
    // Sequential, then random access.
    for (var r = 0; r < 11; r++) {
      expect(table.format(r, 0), '${r + 1}');
    }
    for (final r in [10, 0, 7, 3, 4, 9, 1]) {
      expect(table.format(r, 0), '${r + 1}');
    }
  });

  test('cells match the chunk they came from', () {
    final second = buildSyntheticTable(rows: 4, columns: 6, firstRowId: 3);
    final table = tableOf([2])..append(second);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 6; c++) {
        expect(table.isNull(r + 2, c), second.isNull(r, c));
        if (!second.isNull(r, c)) {
          expect(table.format(r + 2, c), second.format(r, c));
        }
      }
    }
  });

  test('out-of-range rows throw', () {
    final table = tableOf([2, 2]);
    expect(() => table.format(4, 0), throwsRangeError);
    expect(() => table.isNull(-1, 0), throwsRangeError);
  });

  test('reports growth and completion, then closes', () async {
    final first = buildSyntheticTable(rows: 2, columns: 3);
    final table = ChunkedTable(first.columns);
    final events = <int>[];
    final closed = table.rowCountChanges.listen(events.add).asFuture<void>();

    table
      ..append(first)
      ..append(buildSyntheticTable(rows: 0, columns: 3))
      ..append(buildSyntheticTable(rows: 3, columns: 3, firstRowId: 3))
      ..complete();
    await closed;

    expect(events, [2, 5, 5]);
    expect(table.isComplete, isTrue);
    expect(table.error, isNull);
  });

  test('rejects chunks with other columns or after completion', () {
    final table = tableOf([2]);
    expect(
      () => table.append(buildSyntheticTable(rows: 1, columns: 5)),
      throwsArgumentError,
    );
    table.complete('connection lost');
    expect(table.error, 'connection lost');
    expect(
      () => table.append(buildSyntheticTable(rows: 1, columns: 6)),
      throwsStateError,
    );
  });

  test('streamSyntheticTable delivers every row with continuous ids', () async {
    final chunks = await streamSyntheticTable(
      rows: 2500,
      columns: 4,
      chunkRows: 1000,
    ).toList();
    expect(chunks.map((c) => c.rowCount), [1000, 1000, 500]);
    expect(chunks[1].format(0, 0), '1001');
    expect(chunks[2].format(499, 0), '2500');
  });

  test('cancelling the stream stops it early', () async {
    final first = await streamSyntheticTable(
      rows: 1000000,
      columns: 4,
      chunkRows: 1000,
    ).first;
    expect(first.rowCount, 1000);
  });
}
