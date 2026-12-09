enum SortDirection {
  ascending('ASC'),
  descending('DESC');

  const SortDirection(this.keyword);

  /// How ORDER BY writes it.
  final String keyword;

  /// The direction a click on a column's sort icon goes to from [current]:
  /// ascending, descending, then not sorted.
  static SortDirection? after(SortDirection? current) => switch (current) {
    null => ascending,
    ascending => descending,
    descending => null,
  };
}

/// How a column is sorted: its `direction`, and its `order` among the
/// sorted columns (from 1) when there are several, null when it is the
/// only one.
typedef ColumnSort = ({SortDirection direction, int? order});
