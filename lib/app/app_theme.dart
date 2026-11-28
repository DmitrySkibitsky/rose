import 'package:material_ui/material_ui.dart';

import '../state/color_themes.dart';

/// The app's theme in [colorTheme]'s colours. Material roles a palette does
/// not name come from a scheme seeded with its accent.
///
/// Built once per scheme: a new but equal theme on every rebuild of the app
/// would still differ by its [CodeColors] and rebuild every widget that
/// reads the theme.
ThemeData appTheme(ColorTheme colorTheme) =>
    _themes[colorTheme] ??= _build(colorTheme);

final _themes = <ColorTheme, ThemeData>{};

ThemeData _build(ColorTheme colorTheme) {
  final p = colorTheme.palette;
  final brightness = colorTheme.brightness;
  // Dark surfaces need bigger steps to look apart.
  final step = switch (brightness) {
    Brightness.light => 0.025,
    Brightness.dark => 0.05,
  };
  Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
  final colors =
      ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: p.accent,
        onPrimary: _onColor(p.accent),
        primaryContainer: mix(p.background, p.accent, 0.3),
        onPrimaryContainer: p.foreground,
        secondaryContainer: mix(p.background, p.accent, 0.2),
        onSecondaryContainer: p.foreground,
        error: p.error,
        onError: _onColor(p.error),
        errorContainer: mix(p.background, p.error, 0.2),
        onErrorContainer: p.foreground,
        surface: p.background,
        onSurface: p.foreground,
        onSurfaceVariant: p.muted,
        surfaceDim: p.panel,
        surfaceBright: p.background,
        surfaceContainerLowest: p.background,
        surfaceContainerLow: mix(p.background, p.panel, 0.5),
        surfaceContainer: p.panel,
        surfaceContainerHigh: mix(p.panel, p.foreground, step),
        surfaceContainerHighest: mix(p.panel, p.foreground, step * 2),
        outline: mix(p.muted, p.background, 0.3),
        outlineVariant: p.border,
        inverseSurface: p.foreground,
        onInverseSurface: p.background,
        surfaceTint: p.accent,
      );
  return ThemeData(
    colorScheme: colors,
    visualDensity: VisualDensity.compact,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.selection,
      selectionHandleColor: p.accent,
    ),
    extensions: [CodeColors.of(p)],
  );
}

Color _onColor(Color background) =>
    switch (ThemeData.estimateBrightnessForColor(background)) {
      Brightness.light => Colors.black,
      Brightness.dark => Colors.white,
    };

/// Syntax highlighting styles of the SQL editor, keyed by the highlighter's
/// scope names.
@immutable
class CodeColors extends ThemeExtension<CodeColors> {
  const CodeColors(this.styles);

  factory CodeColors.of(Palette p) {
    TextStyle c(Color color) => TextStyle(color: color);
    return CodeColors({
      'root': c(p.foreground),
      'keyword': c(p.keyword),
      'doctag': c(p.keyword),
      'string': c(p.string),
      'symbol': c(p.string),
      'number': c(p.number),
      'comment': TextStyle(color: p.comment, fontStyle: FontStyle.italic),
      'built_in': c(p.function),
      'title': c(p.function),
      'type': c(p.type),
      'literal': c(p.constant),
      'variable': c(p.constant),
      'meta': c(p.constant),
      'operator': c(p.operator),
    });
  }

  /// The styles in [context]'s theme; a theme without them (a test's)
  /// gets the default scheme of its brightness.
  static Map<String, TextStyle> stylesOf(BuildContext context) {
    final theme = Theme.of(context);
    return (theme.extension<CodeColors>() ??
            CodeColors.of(ColorTheme.defaultFor(theme.brightness).palette))
        .styles;
  }

  final Map<String, TextStyle> styles;

  @override
  CodeColors copyWith({Map<String, TextStyle>? styles}) =>
      CodeColors(styles ?? this.styles);

  @override
  CodeColors lerp(CodeColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
