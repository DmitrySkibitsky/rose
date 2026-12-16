import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../core/table_edits.dart';

/// Colors and metrics of the data grid.
@immutable
class const GridStyle({
  required final Color background,
  required final Color alternateRow,
  required final Color header,
  required final Color gutter,
  required final Color gridLine,
  required final Color text,
  required final Color mutedText,
  required final Color nullText,
  required final Color selectionFill,
  required final Color selectionBorder,

  /// The current cell's frame while the grid does not have the keyboard.
  required final Color inactiveSelectionBorder,

  /// Backgrounds of cells with changes not written to the database yet.
  required final Color modifiedFill,
  required final Color insertedFill,
  required final Color deletedFill,
  final double rowHeight = 28,
  final double headerHeight = 32,
  final double cellPadding = 8,
  final double fontSize = 13,
  final String? fontFamily,

  /// The height of the font's capitals, in logical pixels; null while it is
  /// unknown (`CapHeights`).
  final double? capHeight,
}) {
  /// Colors from [theme]; [fontSize], [rowHeight] and [capHeight] in
  /// logical pixels, [fontFamily] null for Flutter's default.
  /// A row is never lower than a line of [fontSize] needs, and the header
  /// fits one line: a column's name and type side by side.
  factory fromTheme(
    ThemeData theme, {
    double fontSize = 13,
    double rowHeight = 28,
    String? fontFamily,
    double? capHeight,
  }) {
    final s = theme.colorScheme;
    final shades =
        theme.extension<Shades>() ??
        Shades.from(ColorTheme.everforestLight.palette, .light);
    final status = StatusColors.ofTheme(theme);
    return GridStyle(
      fontSize: fontSize,
      fontFamily: fontFamily,
      capHeight: capHeight,
      rowHeight: max(rowHeight, minRowHeight(fontSize)),
      headerHeight: headerHeightFor(fontSize),
      background: shades.background,
      alternateRow: shades.alternateRow,
      header: shades.panel,
      gutter: shades.panel,
      gridLine: shades.line,
      text: shades.text,
      mutedText: shades.muted,
      nullText: shades.muted,
      selectionFill: s.primary.withValues(alpha: 0.16),
      selectionBorder: s.primary,
      inactiveSelectionBorder: s.outline,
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

  /// The background of a cell with [change], wherever the cell is shown;
  /// null without one.
  Color? changeFill(CellChange change) => switch (change) {
    .none => null,
    .modified => modifiedFill,
    .inserted => insertedFill,
    .deleted => deletedFill,
  };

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
      other.inactiveSelectionBorder == inactiveSelectionBorder &&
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
    inactiveSelectionBorder,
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
