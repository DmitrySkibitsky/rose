/// Database-agnostic description of a tabular result set.
///
/// The grid only talks to [TableData], so the same widget can later render
/// rows coming from PostgreSQL, SQLite or a synthetic generator.
library;

/// Logical type of a column, used for formatting and alignment.
enum ColumnKind {
  integer('int8'),
  decimal('numeric'),

  /// Floating point, e.g. SQLite REAL.
  real('real'),
  text('text'),
  boolean('bool'),
  timestamp('timestamp'),
  blob('blob');

  const ColumnKind(this.label);

  /// Short type name shown in the grid header.
  final String label;

  /// Numeric values are right-aligned, like in most database tools.
  bool get isNumeric => this == integer || this == decimal || this == real;
}

/// Metadata of a single result column.
class ColumnSpec {
  const ColumnSpec({
    required this.name,
    required this.kind,
    this.nullable = false,
  });

  final String name;
  final ColumnKind kind;
  final bool nullable;
}

/// Read-only access to a result set by (row, column) coordinates.
///
/// Implementations must be cheap to query: the grid calls [isNull] and
/// [format] only for cells that become visible, but it may do so for
/// hundreds of cells per frame while scrolling.
abstract interface class TableData {
  int get rowCount;

  List<ColumnSpec> get columns;

  bool isNull(int row, int column);

  /// Display text of a non-null cell.
  String format(int row, int column);
}

/// A table whose rows arrive over time, e.g. a query result being fetched.
///
/// Columns are fixed; only [rowCount] grows. Rows already present never
/// change, so anything cached per cell stays valid.
abstract interface class GrowingTableData implements TableData {
  /// Emits the new row count after rows are added, and once more when the
  /// table is complete; closes after that.
  Stream<int> get rowCountChanges;

  bool get isComplete;

  /// Why loading stopped early, or null.
  Object? get error;
}
