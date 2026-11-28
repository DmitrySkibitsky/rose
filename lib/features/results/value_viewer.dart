import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../core/table_data.dart';
import '../../grid/column_fitting.dart';
import '../../grid/grid_selection.dart';
import '../../l10n/l10n.dart';
import 'value_presentation.dart';

/// Side panel with the full value of the current cell: long text wraps,
/// JSON is pretty-printed.
class ValueViewer extends StatefulWidget {
  const ValueViewer({
    super.key,
    required this.data,
    required this.cell,
    this.onClose,
  });

  final TableData data;
  final CellPosition? cell;
  final VoidCallback? onClose;

  @override
  State<ValueViewer> createState() => _ValueViewerState();
}

class _ValueViewerState extends State<ValueViewer> {
  bool _raw = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cell = widget.cell;
    final colors = theme.colorScheme;
    final mono = TextStyle(
      fontFamily: AppFonts.of(context).code,
      fontSize: 13,
      height: 1.4,
      color: colors.onSurface,
    );

    if (cell == null ||
        cell.row >= widget.data.rowCount ||
        cell.column >= widget.data.columns.length) {
      return _frame(
        context,
        title: context.l10n.valueTitle,
        subtitle: '',
        child: Center(
          child: Text(
            context.l10n.selectCell,
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    final spec = widget.data.columns[cell.column];
    final subtitle = context.l10n.valueSubtitle(spec.kind.label, cell.row + 1);
    if (widget.data.isNull(cell.row, cell.column)) {
      return _frame(
        context,
        title: spec.name,
        subtitle: subtitle,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            nullCellText,
            style: mono.copyWith(color: colors.outline),
          ),
        ),
      );
    }

    final value = presentValue(
      widget.data.format(cell.row, cell.column),
      raw: _raw,
    );
    final footer = [
      context.l10n.characterCount(value.length),
      if (value.truncated) context.l10n.showingFirst(value.text.length),
    ].join(' · ');

    return _frame(
      context,
      title: spec.name,
      subtitle: subtitle,
      actions: [
        if (value.isJson)
          TextButton(
            onPressed: () => setState(() => _raw = !_raw),
            child: Text(_raw ? context.l10n.formatJson : context.l10n.rawValue),
          ),
      ],
      footer: footer,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: SelectableText(value.text, style: mono),
      ),
    );
  }

  Widget _frame(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Widget child,
    List<Widget> actions = const [],
    String? footer,
  }) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty)
                        Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                ...actions,
                if (widget.onClose != null)
                  IconButton(
                    tooltip: context.l10n.close,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: widget.onClose,
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: child),
          if (footer != null) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(footer, style: theme.textTheme.bodySmall),
            ),
          ],
        ],
      ),
    );
  }
}
