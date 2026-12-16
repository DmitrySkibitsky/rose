import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'controls.dart';

/// The window of every app of the family: its title bar, the content, and
/// a status bar under it.
class const WindowFrame({
  super.key,
  required final Widget titleBar,
  required final Widget child,
  final Widget? statusBar,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      titleBar,
      Expanded(child: child),
      ?statusBar,
    ],
  );
}

/// The layout every pane of the workspace shares: a header band, a line
/// under it, and the body.
///
/// Bands of panes side by side are equally high, so their lines meet; the
/// body keeps its content [inset] from the pane's edges and from the line,
/// so the first items of neighbouring panes are level too.
class const Panel({
  super.key,
  required final Widget header,
  required final Widget body,
  final EdgeInsets headerPadding = PanelHeader.titlePadding,

  /// The band's height with its line, in logical pixels, for a pane that
  /// stands beside something else, such as the grid's header; null for
  /// the height every pane shares.
  final double? headerHeight,

  /// The band's colour; null for the content's.
  final Color? headerColor,
}) extends StatelessWidget {
  /// Space between a pane's edges (or its line) and the content of its
  /// body, and between cards in it, in logical pixels. Content that scrolls
  /// takes it as the scroll view's padding.
  static const inset = 6.0;

  /// The height of a field in a band, such as a search field: the band's
  /// less [PanelHeader.fieldMargin] above and below. Fields of the same
  /// kind in a body are as high.
  static double fieldHeight(BuildContext context) =>
      PanelHeader._contentHeight(context) - 2 * PanelHeader.fieldMargin;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      PanelHeader(
        padding: headerPadding,
        bandHeight: switch (headerHeight) {
          final height? => height - 1,
          null => null,
        },
        color: headerColor,
        child: header,
      ),
      const Divider(height: 1),
      Expanded(child: body),
    ],
  );
}

/// A pane's header band: its title and buttons, a table's toolbar or a
/// search field. Draws no line; [Panel] adds it.
class const PanelHeader({
  super.key,
  required final Widget child,
  final EdgeInsets padding = titlePadding,

  /// Logical pixels, the line not included; null for [height]'s.
  final double? bandHeight,

  /// Null for the content's colour.
  final Color? color,
}) extends StatelessWidget {
  /// Text from the left edge, buttons from the right one.
  static const titlePadding = EdgeInsets.only(left: 12, right: 4);

  /// A field that fills a band: [Panel.inset] from its sides, so that it
  /// lines up with the body's items, and close to its top and bottom.
  static const fieldPadding = EdgeInsets.symmetric(
    horizontal: Panel.inset,
    vertical: fieldMargin,
  );

  /// Above and below a field in a band, in logical pixels.
  static const fieldMargin = 3.0;

  static double _contentHeight(BuildContext context) =>
      UiFont.of(context).scale(34);

  /// The band's height at [context], the line not included.
  static double height(BuildContext context) => _contentHeight(context);

  @override
  Widget build(BuildContext context) => Container(
    height: bandHeight ?? height(context),
    // The content's colour: the active tab over a pane joins it.
    color: color ?? Theme.of(context).colorScheme.surface,
    padding: padding,
    alignment: Alignment.centerLeft,
    child: child,
  );
}

/// A tab of a strip in a panel's band, such as the one under a console's
/// editor: its title, highlighted when shown.
class const PanelTab({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Material(
        color: selected ? colors.chosenItem : Colors.transparent,
        borderRadius: BorderRadius.circular(Corners.item),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(Corners.item),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
