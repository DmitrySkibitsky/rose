import 'dart:math' as math;

import 'table_data.dart';

/// Text copied from a table range, and how much of the range it covers.
class TsvCopy {
  const TsvCopy({
    required this.text,
    required this.rows,
    required this.columns,
    required this.requestedRows,
  });

  final String text;

  /// Rows and columns in [text] (without the header line).
  final int rows;
  final int columns;

  /// Rows in the requested range; more than [rows] when it was cut.
  final int requestedRows;

  bool get truncated => rows < requestedRows;
}

/// Copies rows `[firstRow, lastRow]` and columns `[firstColumn, lastColumn]`
/// as tab-separated values, the format spreadsheets paste into cells.
///
/// NULL becomes an empty field. A value with a tab, a line break or a
/// double quote is quoted, with inner quotes doubled. At most [maxCells]
/// cells are copied: a larger range is cut to its first rows.
TsvCopy copyAsTsv(
  TableData data, {
  required int firstRow,
  required int lastRow,
  required int firstColumn,
  required int lastColumn,
  bool includeHeader = false,
  int maxCells = 1000000,
}) {
  final columns = lastColumn - firstColumn + 1;
  final requestedRows = lastRow - firstRow + 1;
  final rows = math.min(requestedRows, math.max(1, maxCells ~/ columns));
  final out = StringBuffer();

  void writeRow(String Function(int column) cell) {
    for (var c = firstColumn; c <= lastColumn; c++) {
      if (c > firstColumn) out.write('\t');
      out.write(_escape(cell(c)));
    }
    out.write('\n');
  }

  if (includeHeader) writeRow((c) => data.columns[c].name);
  for (var r = firstRow; r < firstRow + rows; r++) {
    writeRow((c) => data.isNull(r, c) ? '' : data.format(r, c));
  }
  return TsvCopy(
    text: out.toString(),
    rows: rows,
    columns: columns,
    requestedRows: requestedRows,
  );
}

String _escape(String value) {
  for (var i = 0; i < value.length; i++) {
    final c = value.codeUnitAt(i);
    if (c == 0x09 || c == 0x0A || c == 0x0D || c == 0x22) {
      return '"${value.replaceAll('"', '""')}"';
    }
  }
  return value;
}
