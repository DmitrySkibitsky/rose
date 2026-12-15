// Offsets of the structures that differ between Jet 3 and the later formats,
// as mdbtools' HACKING.md describes them (docs/architecture/008-access.md).

/// The two page layouts: Jet 3 (Access 97) and Jet 4, which every later
/// Access version keeps.
enum JetLayout({
  required final int pageSize,

  /// Where a data page keeps its row count; the row offsets follow it.
  required final int rowCountOffset,

  /// Table definition header.
  required final int tableRowsOffset,
  required final int tableVarColumnsOffset,
  required final int tableColumnsOffset,
  required final int tableLogicalIndexesOffset,
  required final int tableRealIndexesOffset,
  required final int tableUsageMapOffset,
  required final int tableColumnsStart,
  required final int realIndexEntrySize,

  /// A column's block in the table definition.
  required final int columnEntrySize,
  required final int columnNumberOffset,
  required final int columnVarOffset,
  required final int columnPrecisionOffset,
  required final int columnFlagsOffset,
  required final int columnFixedOffset,
  required final int columnSizeOffset,

  /// A real index's block: its columns, then its flags.
  required final int realIndexBlockSize,
  required final int realIndexColumnsOffset,
  required final int realIndexFlagsOffset,

  /// A logical index's block.
  required final int logicalIndexBlockSize,
  required final int logicalIndexRealOffset,
  required final int logicalIndexTypeOffset,

  /// Bytes of a name's length.
  required final int nameLengthSize,

  /// Bytes of a row's column count, var column count and var offsets.
  required final int rowCountSize,

  /// Bytes of the header that the header's RC4 mask covers, from 0x18.
  required final int headerMaskLength,
}) {
  jet3(
    pageSize: 2048,
    rowCountOffset: 8,
    tableRowsOffset: 12,
    tableVarColumnsOffset: 23,
    tableColumnsOffset: 25,
    tableLogicalIndexesOffset: 27,
    tableRealIndexesOffset: 31,
    tableUsageMapOffset: 35,
    tableColumnsStart: 43,
    realIndexEntrySize: 8,
    columnEntrySize: 18,
    columnNumberOffset: 1,
    columnVarOffset: 3,
    columnPrecisionOffset: 11,
    columnFlagsOffset: 13,
    columnFixedOffset: 14,
    columnSizeOffset: 16,
    realIndexBlockSize: 39,
    realIndexColumnsOffset: 0,
    realIndexFlagsOffset: 38,
    logicalIndexBlockSize: 20,
    logicalIndexRealOffset: 4,
    logicalIndexTypeOffset: 19,
    nameLengthSize: 1,
    rowCountSize: 1,
    headerMaskLength: 126,
  ),
  jet4(
    pageSize: 4096,
    rowCountOffset: 12,
    tableRowsOffset: 16,
    tableVarColumnsOffset: 43,
    tableColumnsOffset: 45,
    tableLogicalIndexesOffset: 47,
    tableRealIndexesOffset: 51,
    tableUsageMapOffset: 55,
    tableColumnsStart: 63,
    realIndexEntrySize: 12,
    columnEntrySize: 25,
    columnNumberOffset: 5,
    columnVarOffset: 7,
    columnPrecisionOffset: 11,
    columnFlagsOffset: 15,
    columnFixedOffset: 21,
    columnSizeOffset: 23,
    realIndexBlockSize: 52,
    realIndexColumnsOffset: 4,
    realIndexFlagsOffset: 46,
    logicalIndexBlockSize: 28,
    logicalIndexRealOffset: 8,
    logicalIndexTypeOffset: 23,
    nameLengthSize: 2,
    rowCountSize: 2,
    headerMaskLength: 128,
  );

  /// Where a data page's row offsets start.
  int get rowOffsetsStart => rowCountOffset + 2;
}

/// The file format, from the byte at 0x14 of the first page.
enum JetVersion(final int code, final String label, final JetLayout layout) {
  jet3(0, 'Access 97', .jet3),
  jet4(1, 'Access 2000–2003', .jet4),
  ace12(2, 'Access 2007', .jet4),
  ace14(3, 'Access 2010', .jet4),
  ace15(4, 'Access 2013', .jet4),
  ace16(5, 'Access 2016', .jet4),
  ace17(6, 'Access 2019', .jet4);

  /// Access 2007 and later, whose password encryption is Office's.
  bool get isAce => code >= ace12.code;

  static JetVersion? fromCode(int code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return null;
  }
}
