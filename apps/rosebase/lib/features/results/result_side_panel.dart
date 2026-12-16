import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../core/table_data.dart';
import '../../core/table_edits.dart';
import '../../grid/cell_editor.dart';
import '../../grid/column_fitting.dart';
import '../../grid/grid_selection.dart';
import '../../grid/grid_style.dart';
import '../../l10n/l10n.dart';
import 'table_inspector.dart';
import 'value_presentation.dart';
import 'value_viewer.dart';

/// A tab of the result's side panel.
enum SidePanelTab() {
  /// Every column of the current row.
  record,

  /// The current cell's full value.
  value,

  /// A table's columns and indexes.
  structure,

  /// The tables a table's foreign keys point to.
  relations;

  String label(AppLocalizations l) => switch (this) {
    record => l.recordTitle,
    value => l.valueTitle,
    structure => l.structureTitle,
    relations => l.relationsTitle,
  };
}

/// The panel beside the result's grid: the current row as a list of
/// fields, or the current cell's value.
///
/// [data] and [cell] are in the result's coordinates, whichever way the
/// grid shows it.
class const ResultSidePanel({
  super.key,
  required final TableData data,
  required final CellPosition? cell,
  required final SidePanelTab tab,
  required final ValueChanged<SidePanelTab> onTab,

  /// A field of the Record tab was clicked or left: the grid goes to that
  /// column of the current row, taking the keyboard when `keyboard`.
  required final void Function(int column, {required bool keyboard})
  onSelectColumn,

  /// Makes the record's fields editable, by the grid's rules.
  final CellEditing? editing,

  /// The cells' changes not written yet, tinted as in the grid.
  final CellChange Function(CellPosition cell)? change,
  final VoidCallback? onClose,

  /// The grid's header height beside the panel, in logical pixels, so
  /// that both lines meet ([Panel.headerHeight]).
  final double? headerHeight,

  /// The table the rows are of, for the Structure and Relations tabs; null
  /// for a query's result, which has neither.
  final InspectedTable? table,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final table = this.table;
    final tabs = [
      for (final t in SidePanelTab.values)
        if (table != null || (t != .structure && t != .relations)) t,
    ];
    final tab = tabs.contains(this.tab) ? this.tab : SidePanelTab.record;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Panel(
        headerHeight: headerHeight,
        headerPadding: const EdgeInsets.only(left: 4, right: 4),
        header: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  for (final t in tabs)
                    Flexible(
                      child: PanelTab(
                        label: t.label(l),
                        selected: t == tab,
                        onTap: () => onTab(t),
                      ),
                    ),
                ],
              ),
            ),
            if (onClose != null)
              IconButton(
                tooltip: l.close,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
          ],
        ),
        body: switch (tab) {
          .record => RecordView(
            data: data,
            cell: cell,
            onSelectColumn: onSelectColumn,
            editing: editing,
            change: change,
            onOpenValue: () => onTab(.value),
          ),
          .value => ValueViewer(data: data, cell: cell),
          .structure => TableStructureSummary(table!),
          .relations => TableRelations(table!),
        },
      ),
    );
  }
}

/// The Record tab: each column of [cell]'s row, its name above its value;
/// [cell]'s column is outlined and kept in view. With [editing], a click
/// on a field edits it in the grid's [CellEditor], by the grid's rules.
class const RecordView({
  super.key,
  required final TableData data,
  required final CellPosition? cell,
  required final void Function(int column, {required bool keyboard})
  onSelectColumn,
  final CellEditing? editing,
  final CellChange Function(CellPosition cell)? change,

  /// Shows the current field's whole value.
  final VoidCallback? onOpenValue,
}) extends StatefulWidget {
  /// Logical pixels per field: fixed, so that the current one can be
  /// scrolled to without laying out the others.
  static const fieldExtent = 58.0;

  @override
  State<RecordView> createState() => _RecordViewState();
}

class _RecordViewState() extends State<RecordView> {
  final ScrollController _scroll = GlidingScrollController();

  /// The field being edited and its edit.
  CellPosition? _editing;
  CellEdit? _edit;

  /// Highlighted JSON fields of the shown row by column: the panel
  /// rebuilds on every selection change, mostly with the same row.
  final Map<
    int,
    ({
      String value,
      TextStyle style,
      Map<String, TextStyle> colors,
      TextSpan? span,
    })
  >
  _spans = {};

  /// [value] of [column] highlighted when it is JSON, else null; [shown]
  /// is the part of it on the field's line.
  TextSpan? _json(int column, String value, String shown, TextStyle style) {
    final colors = CodeColors.stylesOf(context);
    if (_spans[column] case final s?
        when s.value == value && s.style == style && s.colors == colors) {
      return s.span;
    }
    final span = isJsonValue(value)
        ? highlightJson(shown, style, colors)
        : null;
    _spans[column] = (value: value, style: style, colors: colors, span: span);
    return span;
  }

  /// A value is shown on one line: the first characters are enough, and a
  /// long one would be laid out whole otherwise.
  static const _shownChars = 500;

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(RecordView old) {
    super.didUpdateWidget(old);
    if (old.cell?.column != widget.cell?.column) _reveal();
    // Another row, or a table that cannot be edited now: an edit still
    // open there is dropped, as the grid drops one.
    if (_editing case final editing?
        when editing.row != widget.cell?.row || widget.editing == null) {
      _editing = null;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _edit?.dispose();
    super.dispose();
  }

  /// Goes to [column] in the grid, and edits its field when it can be.
  void _open(int column) {
    final row = widget.cell?.row;
    if (row == null) return;
    final cell = (row: row, column: column);
    final editing = widget.editing;
    final editable = editing != null && editing.canEditCell(cell);
    _finish(commit: true);
    widget.onSelectColumn(column, keyboard: !editable);
    if (!editable) return;
    _edit?.dispose();
    _edit = CellEdit.of(
      widget.data,
      cell,
      kind: editing.temporalKind?.call(cell),
    );
    setState(() => _editing = cell);
  }

  void _finish({required bool commit}) {
    final cell = _editing;
    final edit = _edit;
    if (cell == null || edit == null) return;
    setState(() => _editing = null);
    if (commit) widget.editing?.setValue(cell, edit.value);
  }

  /// Ends an edit as the grid does: Enter and Escape give it the keyboard
  /// back, Tab goes on to the next field.
  void _ended(CellPosition cell, CellEditEnd end) {
    if (_editing != cell) return;
    _finish(commit: end.commits);
    final columns = widget.data.columns.length;
    switch (end) {
      case .commit || .cancel:
        widget.onSelectColumn(cell.column, keyboard: true);
      case .next || .previous:
        _open(
          (cell.column + (end == .previous ? -1 : 1)).clamp(0, columns - 1),
        );
      case .left:
        break;
    }
  }

  /// Scrolls the current field into view after the next layout.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final column = widget.cell?.column;
      if (!mounted || column == null || !_scroll.hasClients) return;
      final p = _scroll.position;
      final top = Panel.inset + column * RecordView.fieldExtent;
      final bottom = top + RecordView.fieldExtent;
      if (top < p.pixels) {
        _scroll.jumpTo(top - Panel.inset);
      } else if (bottom > p.pixels + p.viewportDimension) {
        _scroll.jumpTo(
          (bottom - p.viewportDimension + Panel.inset).clamp(
            0.0,
            p.maxScrollExtent,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cell = widget.cell;
    final data = widget.data;
    if (cell == null || cell.row >= data.rowCount) {
      return Center(
        child: Text(context.l10n.selectCell, style: theme.textTheme.bodySmall),
      );
    }
    final mono = TextStyle(
      fontFamily: AppFonts.of(context).code,
      fontSize: 13,
      color: theme.colorScheme.onSurface,
    );
    final style = GridStyle.fromTheme(
      theme,
      fontSize: mono.fontSize!,
      fontFamily: mono.fontFamily,
    );
    return Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(vertical: Panel.inset),
        itemExtent: RecordView.fieldExtent,
        itemCount: data.columns.length,
        itemBuilder: (context, column) => _field(
          context,
          data.columns[column],
          column,
          current: column == cell.column,
          mono: mono,
          style: style,
        ),
      ),
    );
  }

  Widget _field(
    BuildContext context,
    ColumnSpec spec,
    int column, {
    required bool current,
    required TextStyle mono,
    required GridStyle style,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final row = widget.cell!.row;
    final cell = (row: row, column: column);
    final isNull = widget.data.isNull(row, column);
    final value = isNull ? nullCellText : widget.data.format(row, column);
    final text =
        (value.length > _shownChars ? value.substring(0, _shownChars) : value)
            .replaceAll(RegExp(r'\s*\n\s*'), ' ');
    final json = isNull ? null : _json(column, value, text, mono);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          SizedBox(
            height: 22,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    spec.name,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  spec.kind.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                ),
              ],
            ),
          ),
          if (_editing == cell && _edit != null)
            SizedBox(
              height: 28,
              child: CellEditor(
                key: ObjectKey(_edit),
                edit: _edit!,
                style: style,
                textStyle: mono,
                textInset: 8 - CellEditor.frame,
                onEnd: (end) => _ended(cell, end),
              ),
            )
          else
            Material(
              color: switch (widget.change?.call(cell)) {
                final change? => switch (style.changeFill(change)) {
                  final fill? => Color.alphaBlend(
                    fill,
                    colors.surfaceContainerHighest,
                  ),
                  null => colors.surfaceContainerHighest,
                },
                null => colors.surfaceContainerHighest,
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Corners.item),
                side: current
                    ? BorderSide(color: colors.primary, width: 1.5)
                    : BorderSide(color: colors.outlineVariant),
              ),
              child: InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                borderRadius: BorderRadius.circular(Corners.item),
                onTap: () => _open(column),
                child: SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          json ?? TextSpan(text: text),
                          style: isNull
                              ? mono.copyWith(
                                  color: colors.outline,
                                  fontStyle: .italic,
                                )
                              : mono,
                          maxLines: 1,
                          softWrap: false,
                          overflow: .ellipsis,
                        ),
                      ),
                      if (current && widget.onOpenValue != null)
                        IconButton(
                          tooltip: context.l10n.openInValueTab,
                          iconSize: 14,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 28,
                            height: 28,
                          ),
                          icon: const Icon(Icons.open_in_full),
                          onPressed: widget.onOpenValue,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
