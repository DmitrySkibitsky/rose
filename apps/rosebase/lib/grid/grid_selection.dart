import 'dart:math' as math;

/// Position of a cell in the grid.
typedef CellPosition = ({int row, int column});

/// What a selection covers besides the rectangle between its corners.
enum SelectionKind() {
  /// The rectangle between [GridSelection.anchor] and [GridSelection.focus].
  cells,

  /// Whole rows between the anchor and focus rows (picked in the gutter).
  rows,

  /// Whole columns between the anchor and focus columns (picked in the
  /// header).
  columns,

  /// Everything, including rows that arrive later.
  all,
}

/// A rectangular selection: [anchor] stays where it started, [focus] is the
/// current cell that moves with the keyboard or the mouse.
class GridSelection {
  const new({required this.anchor, required this.focus, this.kind = .cells});

  new cell(CellPosition cell) : anchor = cell, focus = cell, kind = .cells;

  final CellPosition anchor;
  final CellPosition focus;
  final SelectionKind kind;

  /// Moves the focus, keeping the anchor and the kind.
  GridSelection extendTo(CellPosition cell) =>
      GridSelection(anchor: anchor, focus: cell, kind: kind);

  /// Selected rows, inclusive, in a table of [rowCount] rows.
  ({int first, int last}) rowRange(int rowCount) => switch (kind) {
    .columns || .all => (first: 0, last: rowCount - 1),
    _ => (
      first: math.min(anchor.row, focus.row),
      last: math.max(anchor.row, focus.row),
    ),
  };

  /// Selected columns, inclusive, in a table of [columnCount] columns.
  ({int first, int last}) columnRange(int columnCount) => switch (kind) {
    .rows || .all => (first: 0, last: columnCount - 1),
    _ => (
      first: math.min(anchor.column, focus.column),
      last: math.max(anchor.column, focus.column),
    ),
  };

  bool get isSingleCell => kind == .cells && anchor == focus;

  /// Whether [cell] is selected in a table of [rowCount] rows and
  /// [columnCount] columns.
  bool contains(
    CellPosition cell, {
    required int rowCount,
    required int columnCount,
  }) {
    final rows = rowRange(rowCount);
    final columns = columnRange(columnCount);
    return cell.row >= rows.first &&
        cell.row <= rows.last &&
        cell.column >= columns.first &&
        cell.column <= columns.last;
  }

  @override
  bool operator ==(Object other) =>
      other is GridSelection &&
      other.anchor == anchor &&
      other.focus == focus &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(anchor, focus, kind);

  @override
  String toString() => 'GridSelection($kind, $anchor → $focus)';
}

/// What is under a pointer in the grid.
sealed class const GridHit();

final class const CellHit(final CellPosition cell) extends GridHit;

/// A row number in the gutter.
final class const RowHeaderHit(final int row) extends GridHit;

/// A column header, away from its edges.
final class const ColumnHeaderHit(final int column) extends GridHit;

/// A column's sort icon, at the right end of its header.
final class const ColumnSortHit(final int column) extends GridHit;

/// A row's sort icon, at the right end of its header in the gutter.
final class const RowSortHit(final int row) extends GridHit;

/// The right edge of a gutter of row headers: dragging it resizes the
/// gutter.
final class const GutterEdgeHit() extends GridHit;

/// The right edge of a column header: dragging it resizes the column.
final class const ColumnEdgeHit(final int column) extends GridHit;

/// The top-left corner above the row numbers.
final class const CornerHit() extends GridHit;

/// Empty space, e.g. below the last row.
final class const NoHit() extends GridHit;
