import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/app_theme.dart';

import '../core/table_edits.dart';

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
    required this.modifiedFill,
    required this.insertedFill,
    required this.deletedFill,
    this.rowHeight = 28,
    this.headerHeight = 32,
    this.cellPadding = 8,
    this.fontSize = 13,
    this.fontFamily,
    this.capHeight,
  });

  /// Colors from [theme]; [fontSize], [rowHeight] and [capHeight] in
  /// logical pixels, [fontFamily] null for Flutter's default.
  /// A row is never lower than a line of [fontSize] needs, and the header
  /// fits one line: a column's name and type side by side.
  factory GridStyle.fromTheme(
    ThemeData theme, {
    double fontSize = 13,
    double rowHeight = 28,
    String? fontFamily,
    double? capHeight,
  }) {
    final s = theme.colorScheme;
    final status = StatusColors.ofTheme(theme);
    return GridStyle(
      fontSize: fontSize,
      fontFamily: fontFamily,
      capHeight: capHeight,
      rowHeight: max(rowHeight, minRowHeight(fontSize)),
      headerHeight: headerHeightFor(fontSize),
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
      modifiedFill: status.info.withValues(alpha: 0.3),
      insertedFill: status.success.withValues(alpha: 0.3),
      deletedFill: status.error.withValues(alpha: 0.25),
    );
  }

  /// The header's height for [fontSize], its bottom line included, in
  /// logical pixels.
  static double headerHeightFor(double fontSize) =>
      (fontSize * 1.5 + 12).roundToDouble();

  /// The lowest row a line of [fontSize] fits in, with the cell editor's
  /// frame, in logical pixels.
  static double minRowHeight(double fontSize) =>
      (fontSize * 1.4).ceilToDouble() + 2;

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

  /// Backgrounds of cells with changes not written to the database yet.
  final Color modifiedFill;
  final Color insertedFill;
  final Color deletedFill;

  /// The background of a cell with [change], wherever the cell is shown;
  /// null without one.
  Color? changeFill(CellChange change) => switch (change) {
    CellChange.none => null,
    CellChange.modified => modifiedFill,
    CellChange.inserted => insertedFill,
    CellChange.deleted => deletedFill,
  };

  final double rowHeight;
  final double headerHeight;
  final double cellPadding;
  final double fontSize;
  final String? fontFamily;

  /// The height of the font's capitals, in logical pixels; null while it is
  /// unknown (`CapHeights`).
  final double? capHeight;

  /// From a row's top to the top of a line of its text, [lineHeight] high
  /// with its baseline [baseline] below its top, in logical pixels. The
  /// capitals and figures are centred in the row above its grid line, so
  /// that the text looks centred whatever room the font keeps for
  /// descenders; the whole line is, while the cap height is unknown.
  double lineTop(double lineHeight, double baseline) => switch (capHeight) {
    final cap? => (rowHeight - 1 + cap) / 2 - baseline,
    null => (rowHeight - lineHeight) / 2,
  };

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
      other.modifiedFill == modifiedFill &&
      other.insertedFill == insertedFill &&
      other.deletedFill == deletedFill &&
      other.rowHeight == rowHeight &&
      other.headerHeight == headerHeight &&
      other.cellPadding == cellPadding &&
      other.fontSize == fontSize &&
      other.fontFamily == fontFamily &&
      other.capHeight == capHeight;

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
    modifiedFill,
    insertedFill,
    deletedFill,
    rowHeight,
    headerHeight,
    cellPadding,
    fontSize,
    fontFamily,
    capHeight,
  );
}
