import 'dart:async';

import 'columnar_table.dart';
import 'table_data.dart';

/// A [GrowingTableData] made of [ColumnarTable] chunks appended as they
/// arrive.
class ChunkedTable implements GrowingTableData {
  ChunkedTable(this.columns);

  @override
  final List<ColumnSpec> columns;

  final List<ColumnarTable> _chunks = [];
  final List<int> _starts = [];
  final StreamController<int> _changes = StreamController.broadcast();
  int _rowCount = 0;
  bool _complete = false;
  Object? _error;

  // Painting reads rows in order, so the chunk of the previous lookup is
  // usually the right one again.
  int _lastChunk = 0;

  @override
  int get rowCount => _rowCount;

  @override
  Stream<int> get rowCountChanges => _changes.stream;

  @override
  bool get isComplete => _complete;

  @override
  Object? get error => _error;

  int get chunkCount => _chunks.length;

  int get cellCount => _rowCount * columns.length;

  int get sizeInBytes => _chunks.fold(0, (sum, c) => sum + c.sizeInBytes);

  void append(ColumnarTable chunk) {
    if (_complete) throw StateError('table is complete');
    if (chunk.columns.length != columns.length) {
      throw ArgumentError(
        'chunk has ${chunk.columns.length} columns, expected ${columns.length}',
      );
    }
    if (chunk.rowCount == 0) return;
    _starts.add(_rowCount);
    _chunks.add(chunk);
    _rowCount += chunk.rowCount;
    _changes.add(_rowCount);
  }

  /// Marks the table as complete; [error] says why it ended early.
  void complete([Object? error]) {
    if (_complete) return;
    _complete = true;
    _error = error;
    _changes.add(_rowCount);
    unawaited(_changes.close());
  }

  @override
  bool isNull(int row, int column) {
    final chunk = _chunkOf(row);
    return _chunks[chunk].isNull(row - _starts[chunk], column);
  }

  @override
  String format(int row, int column) {
    final chunk = _chunkOf(row);
    return _chunks[chunk].format(row - _starts[chunk], column);
  }

  int _chunkOf(int row) {
    RangeError.checkValidIndex(row, this, 'row', _rowCount);
    final last = _lastChunk;
    if (row >= _starts[last] && row < _starts[last] + _chunks[last].rowCount) {
      return last;
    }
    var lo = 0;
    var hi = _starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_starts[mid] <= row) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return _lastChunk = lo;
  }
}
