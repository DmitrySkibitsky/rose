import 'package:material_ui/material_ui.dart';

import 'color_themes.dart';

/// The app's theme in [colorTheme]'s colours. Material roles a palette does
/// not name come from a scheme seeded with its accent.
///
/// Built once per scheme, size and fonts: a new but equal theme on every
/// rebuild of the app would still differ by its [CodeColors] and rebuild
/// every widget that reads the theme.
///
/// [fontSize] is the body text's size in logical pixels; other text keeps
/// its proportion to it (see [UiFont]). The interface text is in
/// [fonts]' interface family. [highContrast] uses [Palette.contrasted].
ThemeData appTheme(
  ColorTheme colorTheme, {
  double fontSize = UiFont.base,
  AppFonts fonts = const AppFonts(),
  bool highContrast = false,
}) => _themes[(colorTheme, fontSize, fonts, highContrast)] ??= _build(
  colorTheme,
  fontSize,
  fonts,
  highContrast,
);

final _themes = <(ColorTheme, double, AppFonts, bool), ThemeData>{};

ThemeData _build(
  ColorTheme colorTheme,
  double fontSize,
  AppFonts fonts,
  bool highContrast,
) {
  final p = highContrast ? colorTheme.palette.contrasted() : colorTheme.palette;
  final brightness = colorTheme.brightness;
  // Dark surfaces need bigger steps to look apart.
  final step = switch (brightness) {
    .light => 0.025,
    .dark => 0.05,
  };
  Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
  final colors =
      ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: brightness,
        dynamicSchemeVariant: .fidelity,
      ).copyWith(
        primary: p.accent,
        onPrimary: p.onAccent ?? _onColor(p.accent),
        primaryContainer: mix(p.background, p.accent, 0.3),
        onPrimaryContainer: p.foreground,
        // Every role a widget may ask for comes from the palette: Material
        // would derive the rest from the seed, in colours the scheme has
        // not got.
        secondary: p.accent,
        onSecondary: p.onAccent ?? _onColor(p.accent),
        secondaryContainer: mix(p.background, p.accent, 0.2),
        onSecondaryContainer: p.foreground,
        // Strings outside the editor (a VBA module) take the scheme's.
        tertiary: p.string,
        onTertiary: _onColor(p.string),
        tertiaryContainer: mix(p.background, p.string, 0.2),
        onTertiaryContainer: p.foreground,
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
        surfaceContainerHigh: p.chrome ?? mix(p.panel, p.foreground, step),
        surfaceContainerHighest:
            p.hover ?? mix(p.panel, p.foreground, step * 2),
        outline: mix(p.muted, p.background, 0.3),
        outlineVariant: p.border,
        inverseSurface: p.foreground,
        onInverseSurface: p.background,
        surfaceTint: p.accent,
      );
  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Corners.control),
  );
  // Material marks a focused button only with a faint overlay; a frame in
  // the accent shows where the keyboard is
  // (`docs/architecture/004-interface.md#moving-without-a-mouse`).
  final focusFrame = WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused)
        ? BorderSide(color: colors.primary, width: 1.5)
        : null,
  );
  // Material leaves the arrow over what can be clicked on the desktop
  // (`WidgetStateMouseCursor.adaptiveClickable`); the apps show the hand,
  // over every widget that acts on a click.
  const clickable = WidgetStatePropertyAll<MouseCursor?>(
    WidgetStateMouseCursor.clickable,
  );
  final buttons = ButtonStyle(
    shape: WidgetStatePropertyAll(control),
    side: focusFrame,
    mouseCursor: clickable,
  );
  // Buttons that are not the main action read in the text colour: the
  // accent is kept for what is chosen, ticked or focused, and for the
  // main action (a filled button), so that it stands out where it is.
  final quietButtons = buttons.copyWith(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? colors.onSurface.withValues(alpha: 0.38)
          : colors.onSurface,
    ),
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: color, width: width),
      );
  final menu = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Corners.control),
    side: BorderSide(color: colors.outlineVariant),
  );
  final theme = ThemeData(
    colorScheme: colors,
    fontFamily: fonts.interface,
    visualDensity: VisualDensity.compact,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.selection,
      selectionHandleColor: p.accent,
    ),
    // These borders win over a field's own `border`: a field without a
    // frame sets `enabledBorder` and `focusedBorder` to InputBorder.none.
    inputDecorationTheme: InputDecorationThemeData(
      border: field(colors.outlineVariant),
      enabledBorder: field(colors.outlineVariant),
      focusedBorder: field(colors.primary, 1.5),
      errorBorder: field(colors.error),
      focusedErrorBorder: field(colors.error, 1.5),
    ),
    textButtonTheme: TextButtonThemeData(style: quietButtons),
    outlinedButtonTheme: OutlinedButtonThemeData(style: quietButtons),
    filledButtonTheme: FilledButtonThemeData(style: buttons),
    elevatedButtonTheme: ElevatedButtonThemeData(style: buttons),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickable,
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Corners.item),
          ),
        ),
        side: focusFrame,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        mouseCursor: clickable,
        shape: WidgetStatePropertyAll(control),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineVariant)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: menu,
      color: colors.surfaceContainerLow,
      elevation: 3,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        shape: WidgetStatePropertyAll(menu),
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerLow),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.card),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.card),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    listTileTheme: ListTileThemeData(
      mouseCursor: WidgetStateMouseCursor.clickable,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.item),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      mouseCursor: clickable,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    switchTheme: const SwitchThemeData(mouseCursor: clickable),
    radioTheme: const RadioThemeData(mouseCursor: clickable),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: BorderRadius.circular(Corners.item),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),
    extensions: [
      CodeColors.of(p),
      StatusColors.of(p),
      Shades.from(p, brightness),
      UiFont(fontSize),
      fonts,
    ],
  );
  // A theme's text styles get their sizes only in Theme.of, merged from the
  // typography's geometry; merged here first, they can be scaled.
  TextTheme scaled(TextTheme text) => theme.typography.englishLike
      .merge(text)
      .apply(fontSizeFactor: fontSize / UiFont.base);
  return theme.copyWith(
    textTheme: scaled(theme.textTheme),
    primaryTextTheme: scaled(theme.primaryTextTheme),
  );
}

/// The interface's body text size. Fixed heights of rows and bars are
/// given for the base size and grow and shrink with the text through
/// [scale]; the data grid and the SQL editor have a font size of their own.
@immutable
final class const UiFont(
  /// In logical pixels.
  final double size,
) extends ThemeExtension<UiFont> {
  /// The body text size the theme's text styles are designed for.
  static const base = 14.0;

  /// [height], given for the base size, at this size, in whole logical
  /// pixels.
  double scale(double height) => (height * size / base).roundToDouble();

  /// The size of smaller text (labels, key caps, the status bar) given as
  /// [px] beside body text of 12.5, at this size: it keeps that ratio.
  double text(double px) => size * px / 12.5;

  /// The size in [context]'s theme, grown by the desktop's text scaling,
  /// which Flutter applies to every text: rows and fields sized with
  /// [scale] then grow with their text instead of cutting it. A theme
  /// without one (a test's) has the base size.
  static UiFont of(BuildContext context) {
    final font = Theme.of(context).extension<UiFont>() ?? const UiFont(base);
    final scaled = MediaQuery.textScalerOf(context).scale(font.size);
    return scaled == font.size ? font : UiFont(scaled);
  }

  @override
  UiFont copyWith({double? size}) => UiFont(size ?? this.size);

  @override
  UiFont lerp(UiFont? other, double t) =>
      other == null ? this : UiFont(size + (other.size - size) * t);
}

/// Font families of the interface, the data grid and SQL text (the editor,
/// DDL, values), as the settings and the desktop pick them.
@immutable
final class const AppFonts({
  /// Null is Flutter's default family.
  final String? interface,
  final String? grid,
  final String code = monospace,
}) extends ThemeExtension<AppFonts> {
  /// Fontconfig's alias of the system's default monospace family.
  static const monospace = 'monospace';

  /// The families bundled with the apps (`packages/rose_ui/fonts/`): the
  /// interface's and the data's and code's by default.
  static const inter = 'packages/rose_ui/Inter';
  static const jetBrainsMono = 'packages/rose_ui/JetBrains Mono';

  /// [family] as the user knows it: a bundled one without its package.
  static String displayName(String family) =>
      family.startsWith('packages/rose_ui/')
      ? family.substring('packages/rose_ui/'.length)
      : family;

  /// The families in [context]'s theme; a theme without them (a test's)
  /// has the defaults.
  static AppFonts of(BuildContext context) =>
      Theme.of(context).extension<AppFonts>() ?? const AppFonts();

  @override
  AppFonts copyWith({String? interface, String? grid, String? code}) =>
      AppFonts(
        interface: interface ?? this.interface,
        grid: grid ?? this.grid,
        code: code ?? this.code,
      );

  @override
  AppFonts lerp(AppFonts? other, double t) =>
      other == null || t < 0.5 ? this : other;

  @override
  bool operator ==(Object other) =>
      other is AppFonts &&
      other.interface == interface &&
      other.grid == grid &&
      other.code == code;

  @override
  int get hashCode => Object.hash(interface, grid, code);
}

/// Every colour of the apps' design, by role, for the widgets drawn after
/// it: a scheme's own where its palette gives them (`Palette.chrome` and
/// the rest), derived from its other colours where not.
@immutable
final class const Shades({
  /// The content: the grid, the editor, dialogs.
  required final Color background,

  /// Side panels, the grid's header and row numbers.
  required final Color panel,

  /// The window's bars: title, tabs, status.
  required final Color chrome,

  /// Behind what the pointer is over.
  required final Color hover,
  required final Color line,
  required final Color text,
  required final Color secondary,
  required final Color muted,
  required final Color accent,
  required final Color onAccent,
  required final Color accentSoft,
  required final Color warning,
  required final Color warningSoft,
  required final Color danger,
  required final Color link,

  /// SQL words in the interface (WHERE, ORDER BY).
  required final Color keyword,
  required final Color selection,
  required final Color alternateRow,
}) extends ThemeExtension<Shades> {
  factory from(Palette p, Brightness brightness) {
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final step = switch (brightness) {
      .light => 0.025,
      .dark => 0.05,
    };
    return Shades(
      background: p.background,
      panel: p.panel,
      chrome: p.chrome ?? mix(p.panel, p.foreground, step),
      hover: p.hover ?? mix(p.panel, p.foreground, step * 2),
      line: p.border,
      text: p.foreground,
      secondary: p.secondary ?? mix(p.foreground, p.muted, 0.5),
      muted: p.muted,
      accent: p.accent,
      onAccent: p.onAccent ?? _onColor(p.accent),
      accentSoft: p.accentSoft ?? mix(p.background, p.accent, 0.18),
      warning: p.warning,
      warningSoft: p.warningSoft ?? mix(p.background, p.warning, 0.2),
      danger: p.error,
      link: p.link ?? p.function,
      keyword: p.keyword,
      selection: p.selection,
      alternateRow: p.alternateRow ?? mix(p.background, p.panel, 0.4),
    );
  }

  /// The theme's; a theme without them (a test's) gets those of the
  /// default light scheme.
  static Shades of(BuildContext context) =>
      Theme.of(context).extension<Shades>() ??
      Shades.from(ColorTheme.everforestLight.palette, .light);

  @override
  Shades copyWith() => this;

  @override
  Shades lerp(Shades? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// Corner radii of the interface, in logical pixels.
abstract final class Corners() {
  /// Buttons, fields, drop-downs and menus.
  static const control = 8.0;

  /// An item of a list: a tab, a tree node, a settings category.
  static const item = 6.0;

  /// A group of rows, such as the settings of a category, and dialogs.
  static const card = 10.0;
}

Color _onColor(Color background) =>
    switch (ThemeData.estimateBrightnessForColor(background)) {
      .light => Colors.black,
      .dark => Colors.white,
    };

/// The colours of what the app tells the user, by how it went: an
/// `Alert`'s icon, frame and tint (`alert.dart`), a statement's outcome.
@immutable
final class const StatusColors({
  required final Color info,
  required final Color success,
  required final Color warning,
  required final Color error,
}) extends ThemeExtension<StatusColors> {
  factory of(Palette p) => StatusColors(
    info: p.accent,
    success: p.success,
    warning: p.warning,
    error: p.error,
  );

  /// The colours in [context]'s theme; a theme without them (a test's)
  /// gets the default scheme's of its brightness.
  static StatusColors from(BuildContext context) => ofTheme(Theme.of(context));

  static StatusColors ofTheme(ThemeData theme) =>
      theme.extension<StatusColors>() ??
      StatusColors.of(ColorTheme.defaultFor(theme.brightness).palette);

  @override
  StatusColors copyWith({
    Color? info,
    Color? success,
    Color? warning,
    Color? error,
  }) => StatusColors(
    info: info ?? this.info,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(
          info: Color.lerp(info, other.info, t)!,
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
          error: Color.lerp(error, other.error, t)!,
        );
}

/// Syntax highlighting styles of the SQL editor and of JSON values, keyed
/// by the highlighter's scope names.
@immutable
final class const CodeColors(final Map<String, TextStyle> styles)
    extends ThemeExtension<CodeColors> {
  factory of(Palette p) {
    TextStyle c(Color color) => TextStyle(color: color);
    return CodeColors({
      'root': c(p.foreground),
      'keyword': c(p.keyword),
      'doctag': c(p.keyword),
      'string': c(p.string),
      'symbol': c(p.string),
      // JSON object keys.
      'attr': c(p.keyword),
      'number': c(p.number),
      'comment': TextStyle(color: p.comment, fontStyle: .italic),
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

  @override
  CodeColors copyWith({Map<String, TextStyle>? styles}) =>
      CodeColors(styles ?? this.styles);

  @override
  CodeColors lerp(CodeColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
