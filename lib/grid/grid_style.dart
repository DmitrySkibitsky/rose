import 'package:material_ui/material_ui.dart';

/// Colors and metrics of the data grid.
@immutable
class GridStyle {
  const GridStyle({
    required this.background,
    required this.alternateRow,
    required this.header,
    required this.gutter,
    required this.gridLine,
    required this.text,
    required this.mutedText,
    required this.nullText,
    required this.selectionFill,
    required this.selectionBorder,
    this.rowHeight = 28,
    this.headerHeight = 44,
    this.cellPadding = 8,
    this.fontSize = 13,
  });

  /// Colors from [theme]; [fontSize] and [rowHeight] in logical pixels.
  /// The header fits a name line and a type line at that font size.
  factory GridStyle.fromTheme(
    ThemeData theme, {
    double fontSize = 13,
    double rowHeight = 28,
  }) {
    final s = theme.colorScheme;
    return GridStyle(
      fontSize: fontSize,
      rowHeight: rowHeight,
      headerHeight: (fontSize * 2.6 + 10).roundToDouble(),
      background: s.surface,
      alternateRow: s.surfaceContainerLow,
      header: s.surfaceContainerHigh,
      gutter: s.surfaceContainer,
      gridLine: s.outlineVariant.withValues(alpha: 0.6),
      text: s.onSurface,
      mutedText: s.onSurfaceVariant,
      nullText: s.outline,
      selectionFill: s.primary.withValues(alpha: 0.16),
      selectionBorder: s.primary,
    );
  }

  final Color background;
  final Color alternateRow;
  final Color header;
  final Color gutter;
  final Color gridLine;
  final Color text;
  final Color mutedText;
  final Color nullText;
  final Color selectionFill;
  final Color selectionBorder;

  final double rowHeight;
  final double headerHeight;
  final double cellPadding;
  final double fontSize;

  @override
  bool operator ==(Object other) =>
      other is GridStyle &&
      other.background == background &&
      other.alternateRow == alternateRow &&
      other.header == header &&
      other.gutter == gutter &&
      other.gridLine == gridLine &&
      other.text == text &&
      other.mutedText == mutedText &&
      other.nullText == nullText &&
      other.selectionFill == selectionFill &&
      other.selectionBorder == selectionBorder &&
      other.rowHeight == rowHeight &&
      other.headerHeight == headerHeight &&
      other.cellPadding == cellPadding &&
      other.fontSize == fontSize;

  @override
  int get hashCode => Object.hash(
    background,
    alternateRow,
    header,
    gutter,
    gridLine,
    text,
    mutedText,
    nullText,
    selectionFill,
    selectionBorder,
    rowHeight,
    headerHeight,
    cellPadding,
    fontSize,
  );
}
