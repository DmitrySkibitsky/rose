import 'dart:math' as math;

/// Position of a cell in the grid.
typedef CellPosition = ({int row, int column});

/// What a selection covers besides the rectangle between its corners.
enum SelectionKind {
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
  const GridSelection({
    required this.anchor,
    required this.focus,
    this.kind = SelectionKind.cells,
  });

  GridSelection.cell(CellPosition cell)
    : anchor = cell,
      focus = cell,
      kind = SelectionKind.cells;

  final CellPosition anchor;
  final CellPosition focus;
  final SelectionKind kind;

  /// Moves the focus, keeping the anchor and the kind.
  GridSelection extendTo(CellPosition cell) =>
      GridSelection(anchor: anchor, focus: cell, kind: kind);

  /// Selected rows, inclusive, in a table of [rowCount] rows.
  ({int first, int last}) rowRange(int rowCount) => switch (kind) {
    SelectionKind.columns ||
    SelectionKind.all => (first: 0, last: rowCount - 1),
    _ => (
      first: math.min(anchor.row, focus.row),
      last: math.max(anchor.row, focus.row),
    ),
  };

  /// Selected columns, inclusive, in a table of [columnCount] columns.
  ({int first, int last}) columnRange(int columnCount) => switch (kind) {
    SelectionKind.rows ||
    SelectionKind.all => (first: 0, last: columnCount - 1),
    _ => (
      first: math.min(anchor.column, focus.column),
      last: math.max(anchor.column, focus.column),
    ),
  };

  bool get isSingleCell => kind == SelectionKind.cells && anchor == focus;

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
sealed class GridHit {
  const GridHit();
}

class CellHit extends GridHit {
  const CellHit(this.cell);
  final CellPosition cell;
}

/// A row number in the gutter.
class RowHeaderHit extends GridHit {
  const RowHeaderHit(this.row);
  final int row;
}

/// A column header, away from its edges.
class ColumnHeaderHit extends GridHit {
  const ColumnHeaderHit(this.column);
  final int column;
}

/// A column's sort icon, at the right end of its header.
class ColumnSortHit extends GridHit {
  const ColumnSortHit(this.column);
  final int column;
}

/// A row's sort icon, at the right end of its header in the gutter.
class RowSortHit extends GridHit {
  const RowSortHit(this.row);
  final int row;
}

/// The right edge of a gutter of row headers: dragging it resizes the
/// gutter.
class GutterEdgeHit extends GridHit {
  const GutterEdgeHit();
}

/// The right edge of a column header: dragging it resizes the column.
class ColumnEdgeHit extends GridHit {
  const ColumnEdgeHit(this.column);
  final int column;
}

/// The top-left corner above the row numbers.
class CornerHit extends GridHit {
  const CornerHit();
}

/// Empty space, e.g. below the last row.
class NoHit extends GridHit {
  const NoHit();
}
