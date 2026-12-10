import 'table_data.dart';

/// Which columns of a result show, and in what order: the pinned ones
/// first, in the order they were pinned, then the others in the result's
/// order, without the hidden ones. Columns are the result's indexes.
class const ColumnArrangement({
  final List<int> pinned = const [],
  final Set<int> hidden = const {},
}) {
  static const none = ColumnArrangement();

  bool get isEmpty => pinned.isEmpty && hidden.isEmpty;

  bool isPinned(int column) => pinned.contains(column);

  /// The result's columns as they show, of [columnCount].
  List<int> order(int columnCount) => [
    for (final c in pinned)
      if (c < columnCount && !hidden.contains(c)) c,
    for (var c = 0; c < columnCount; c++)
      if (!pinned.contains(c) && !hidden.contains(c)) c,
  ];

  /// How many of [order]'s first columns are pinned.
  int pinnedCount(int columnCount) => [
    for (final c in pinned)
      if (c < columnCount && !hidden.contains(c)) c,
  ].length;

  ColumnArrangement pin(int column) => isPinned(column)
      ? this
      : ColumnArrangement(pinned: [...pinned, column], hidden: hidden);

  ColumnArrangement unpin(int column) => ColumnArrangement(
    pinned: [
      for (final c in pinned)
        if (c != column) c,
    ],
    hidden: hidden,
  );

  /// Pins every column of [order] up to [column] (that order's index),
  /// keeping the columns pinned already.
  ColumnArrangement pinUpTo(List<int> order, int column) {
    var result = this;
    for (var i = 0; i <= column && i < order.length; i++) {
      result = result.pin(order[i]);
    }
    return result;
  }

  ColumnArrangement hide(int column) =>
      ColumnArrangement(pinned: pinned, hidden: {...hidden, column});

  /// Hides every column of [columnCount] but [column].
  ColumnArrangement hideAllBut(int column, int columnCount) =>
      ColumnArrangement(
        pinned: pinned,
        hidden: {
          for (var c = 0; c < columnCount; c++)
            if (c != column) c,
        },
      );

  ColumnArrangement showAll() => ColumnArrangement(pinned: pinned);

  ColumnArrangement show(int column) => hidden.contains(column)
      ? ColumnArrangement(pinned: pinned, hidden: {...hidden}..remove(column))
      : this;

  ColumnArrangement unpinAll() => ColumnArrangement(hidden: hidden);
}

/// [base]'s columns [columns] (its indexes), in that order; the rows are
/// [base]'s.
class ColumnView._(
  final TableData base,

  /// The [base] column each column of the view shows.
  final List<int> columnsOfBase,
) implements TableData {
  this : columns = [for (final c in columnsOfBase) base.columns[c]];

  /// A view of [base] that grows with it, when it does.
  factory(TableData base, List<int> columns) => base is GrowingTableData
      ? _GrowingColumnView(base, columns)
      : ColumnView._(base, columns);

  @override
  final List<ColumnSpec> columns;

  @override
  int get rowCount => base.rowCount;

  @override
  bool isNull(int row, int column) => base.isNull(row, columnsOfBase[column]);

  @override
  String format(int row, int column) => base.format(row, columnsOfBase[column]);
}

class _GrowingColumnView(GrowingTableData super.base, super.columnsOfBase)
    extends ColumnView
    implements GrowingTableData {
  this : super._();

  GrowingTableData get _growing => base as GrowingTableData;

  @override
  Stream<int> get rowCountChanges => _growing.rowCountChanges;

  @override
  bool get isComplete => _growing.isComplete;

  @override
  Object? get error => _growing.error;
}
