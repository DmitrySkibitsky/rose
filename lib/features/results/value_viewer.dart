import 'package:material_ui/material_ui.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/re_highlight.dart';

import '../../app/app_theme.dart';
import '../../app/panel.dart';
import '../../core/table_data.dart';
import '../../grid/column_fitting.dart';
import '../../grid/grid_selection.dart';
import '../../l10n/l10n.dart';
import 'value_presentation.dart';

/// Side panel with the full value of the current cell: long text wraps,
/// JSON is pretty-printed and highlighted.
class ValueViewer extends StatefulWidget {
  const ValueViewer({
    super.key,
    required this.data,
    required this.cell,
    this.onClose,
    this.headerHeight,
  });

  final TableData data;
  final CellPosition? cell;
  final VoidCallback? onClose;

  /// The grid's header height beside the panel, in logical pixels, so
  /// that both lines meet ([Panel.headerHeight]).
  final double? headerHeight;

  @override
  State<ValueViewer> createState() => _ValueViewerState();
}

class _ValueViewerState extends State<ValueViewer> {
  bool _raw = false;

  /// The last highlighted text: the panel rebuilds on every selection
  /// change, mostly with the same value.
  ({
    String text,
    TextStyle style,
    Map<String, TextStyle> colors,
    TextSpan span,
  })?
  _highlighted;

  TextSpan _json(BuildContext context, String text, TextStyle style) {
    final colors = CodeColors.stylesOf(context);
    if (_highlighted case final h?
        when h.text == text && h.style == style && h.colors == colors) {
      return h.span;
    }
    final renderer = TextSpanRenderer(style, colors);
    _jsonHighlighter.highlight(code: text, language: 'json').render(renderer);
    final span = renderer.span ?? TextSpan(text: text, style: style);
    _highlighted = (text: text, style: style, colors: colors, span: span);
    return span;
  }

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
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: () => setState(() => _raw = !_raw),
            child: Text(_raw ? context.l10n.formatJson : context.l10n.rawValue),
          ),
      ],
      footer: footer,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: value.isJson
            ? SelectableText.rich(_json(context, value.text, mono))
            : SelectableText(value.text, style: mono),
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
      child: Panel(
        headerHeight: widget.headerHeight,
        header: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                  ],
                ],
              ),
            ),
            ...actions,
            if (widget.onClose != null)
              IconButton(
                tooltip: context.l10n.close,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close),
                onPressed: widget.onClose,
              ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: child),
            if (footer != null) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(footer, style: theme.textTheme.bodySmall),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final _jsonHighlighter = Highlight()..registerLanguage('json', langJson);
