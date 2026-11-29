import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The colours a [ColorTheme] is built from; `app/app_theme.dart` derives
/// the rest of the interface's colours from them.
@immutable
class Palette {
  const Palette({
    required this.background,
    required this.panel,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.accent,
    required this.selection,
    required this.error,
    this._warning,
    this._success,
    required this.keyword,
    required this.string,
    required this.number,
    required this.comment,
    required this.function,
    required this.type,
    required this.constant,
    required this.operator,
  });

  /// The editor's and the grid's background.
  final Color background;

  /// Side panels, tab bars, the grid's row numbers.
  final Color panel;
  final Color foreground;

  /// Secondary text: descriptions, column types.
  final Color muted;
  final Color border;
  final Color accent;

  /// Behind selected text.
  final Color selection;
  final Color error;

  /// What needs attention without having failed; the theme's own or an
  /// amber that reads on its background.
  Color get warning =>
      _warning ??
      switch (ThemeData.estimateBrightnessForColor(background)) {
        Brightness.light => const Color(0xFF9A6700),
        Brightness.dark => const Color(0xFFD29922),
      };
  final Color? _warning;

  /// What went well, such as a connection test; the theme's own or a green
  /// that reads on its background.
  Color get success =>
      _success ??
      switch (ThemeData.estimateBrightnessForColor(background)) {
        Brightness.light => const Color(0xFF1A7F37),
        Brightness.dark => const Color(0xFF3FB950),
      };
  final Color? _success;

  // Syntax highlighting.
  final Color keyword;
  final Color string;
  final Color number;
  final Color comment;

  /// Built-in functions.
  final Color function;
  final Color type;

  /// NULL, TRUE, FALSE.
  final Color constant;
  final Color operator;

  /// This palette for the high-contrast mode: the backgrounds stay, every
  /// colour drawn on them moves away from them in lightness, keeping its
  /// hue, until it has at least the WCAG contrast ratio its role needs
  /// against both the background and the panel. A colour that already has
  /// it is kept, so a high-contrast scheme changes little.
  Palette contrasted() {
    // The ratios: 7 is WCAG AAA for text, 4.5 AA, 3 for lines and controls.
    Color text(Color c, double ratio) =>
        _withContrast(c, [background, panel], ratio);
    return Palette(
      background: background,
      panel: panel,
      foreground: text(foreground, 12),
      muted: text(muted, 7),
      border: text(border, 3),
      accent: text(accent, 4.5),
      selection: selection,
      error: text(error, 7),
      warning: text(warning, 7),
      success: text(success, 7),
      keyword: text(keyword, 7),
      string: text(string, 7),
      number: text(number, 7),
      comment: text(comment, 4.5),
      function: text(function, 7),
      type: text(type, 7),
      constant: text(constant, 7),
      operator: text(operator, 7),
    );
  }

  /// [color] with the lightness closest to its own at which its contrast
  /// against each of [backgrounds] is at least [ratio]; black or white when
  /// none reaches it.
  static Color _withContrast(
    Color color,
    List<Color> backgrounds,
    double ratio,
  ) {
    double worst(Color c) =>
        backgrounds.map((b) => contrastRatio(c, b)).reduce(min);
    if (worst(color) >= ratio) return color;
    final hsl = HSLColor.fromColor(color);
    // Away from the backgrounds: darker on a light theme, lighter on a
    // dark one.
    final target = switch (ThemeData.estimateBrightnessForColor(
      backgrounds.first,
    )) {
      Brightness.light => 0.0,
      Brightness.dark => 1.0,
    };
    final extreme = hsl.withLightness(target).toColor();
    if (worst(extreme) < ratio) return extreme;
    // Contrast grows monotonically on the way to the extreme.
    var (near, far) = (hsl.lightness, target);
    for (var i = 0; i < 20; i++) {
      final mid = (near + far) / 2;
      if (worst(hsl.withLightness(mid).toColor()) >= ratio) {
        far = mid;
      } else {
        near = mid;
      }
    }
    return hsl.withLightness(far).toColor();
  }
}

/// WCAG contrast ratio of two opaque colours, from 1 to 21.
double contrastRatio(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// The colour schemes the settings offer, each for the light or the dark
/// theme. The palettes follow the schemes' published colours.
enum ColorTheme {
  rosebaseLight(
    'Rosebase Light',
    Brightness.light,
    Palette(
      background: Color(0xFFF8F9FF),
      panel: Color(0xFFECEDF4),
      foreground: Color(0xFF191C20),
      muted: Color(0xFF43474E),
      border: Color(0xFFC3C6CF),
      accent: Color(0xFF39608F),
      selection: Color(0x4039608F),
      error: Color(0xFFBA1A1A),
      keyword: Color(0xFF000080),
      string: Color(0xFF008000),
      number: Color(0xFF0000FF),
      comment: Color(0xFF808080),
      function: Color(0xFF191C20),
      type: Color(0xFF000080),
      constant: Color(0xFF000080),
      operator: Color(0xFF191C20),
    ),
  ),
  classicLight(
    'Classic Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFFFFFF),
      panel: Color(0xFFF7F8FA),
      foreground: Color(0xFF080808),
      muted: Color(0xFF6C707E),
      border: Color(0xFFEBECF0),
      accent: Color(0xFF3574F0),
      selection: Color(0xFFA6D2FF),
      error: Color(0xFFDB3B4B),
      keyword: Color(0xFF0033B3),
      string: Color(0xFF067D17),
      number: Color(0xFF1750EB),
      comment: Color(0xFF8C8C8C),
      function: Color(0xFF00627A),
      type: Color(0xFF0033B3),
      constant: Color(0xFF0033B3),
      operator: Color(0xFF080808),
    ),
  ),
  oneLight(
    'One Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFAFAFA),
      panel: Color(0xFFEAEAEB),
      foreground: Color(0xFF383A42),
      muted: Color(0xFF696C77),
      border: Color(0xFFDBDBDC),
      accent: Color(0xFF4078F2),
      selection: Color(0xFFE5E5E6),
      error: Color(0xFFE45649),
      keyword: Color(0xFFA626A4),
      string: Color(0xFF50A14F),
      number: Color(0xFF986801),
      comment: Color(0xFFA0A1A7),
      function: Color(0xFF4078F2),
      type: Color(0xFFC18401),
      constant: Color(0xFF986801),
      operator: Color(0xFF0184BC),
    ),
  ),
  githubLight(
    'GitHub Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFFFFFF),
      panel: Color(0xFFF6F8FA),
      foreground: Color(0xFF1F2328),
      muted: Color(0xFF59636E),
      border: Color(0xFFD1D9E0),
      accent: Color(0xFF0969DA),
      selection: Color(0xFFB6E3FF),
      error: Color(0xFFD1242F),
      keyword: Color(0xFFCF222E),
      string: Color(0xFF0A3069),
      number: Color(0xFF0550AE),
      comment: Color(0xFF59636E),
      function: Color(0xFF8250DF),
      type: Color(0xFF953800),
      constant: Color(0xFF0550AE),
      operator: Color(0xFF1F2328),
    ),
  ),
  solarizedLight(
    'Solarized Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFDF6E3),
      panel: Color(0xFFEEE8D5),
      foreground: Color(0xFF657B83),
      muted: Color(0xFF93A1A1),
      border: Color(0xFFDDD6C1),
      accent: Color(0xFF268BD2),
      selection: Color(0xFFD9D2BD),
      error: Color(0xFFDC322F),
      keyword: Color(0xFF859900),
      string: Color(0xFF2AA198),
      number: Color(0xFFD33682),
      comment: Color(0xFF93A1A1),
      function: Color(0xFF268BD2),
      type: Color(0xFFB58900),
      constant: Color(0xFFCB4B16),
      operator: Color(0xFF657B83),
    ),
  ),
  gruvboxLight(
    'Gruvbox Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFBF1C7),
      panel: Color(0xFFEBDBB2),
      foreground: Color(0xFF3C3836),
      muted: Color(0xFF7C6F64),
      border: Color(0xFFBDAE93),
      accent: Color(0xFF076678),
      selection: Color(0xFFD5C4A1),
      error: Color(0xFF9D0006),
      keyword: Color(0xFF9D0006),
      string: Color(0xFF79740E),
      number: Color(0xFF8F3F71),
      comment: Color(0xFF928374),
      function: Color(0xFF427B58),
      type: Color(0xFFB57614),
      constant: Color(0xFF8F3F71),
      operator: Color(0xFFAF3A03),
    ),
  ),
  catppuccinLatte(
    'Catppuccin Latte',
    Brightness.light,
    Palette(
      background: Color(0xFFEFF1F5),
      panel: Color(0xFFE6E9EF),
      foreground: Color(0xFF4C4F69),
      muted: Color(0xFF6C6F85),
      border: Color(0xFFCCD0DA),
      accent: Color(0xFF8839EF),
      selection: Color(0xFFBCC0CC),
      error: Color(0xFFD20F39),
      keyword: Color(0xFF8839EF),
      string: Color(0xFF40A02B),
      number: Color(0xFFFE640B),
      comment: Color(0xFF7C7F93),
      function: Color(0xFF1E66F5),
      type: Color(0xFFDF8E1D),
      constant: Color(0xFFFE640B),
      operator: Color(0xFF04A5E5),
    ),
  ),
  rosePineDawn(
    'Rosé Pine Dawn',
    Brightness.light,
    Palette(
      background: Color(0xFFFAF4ED),
      panel: Color(0xFFF2E9E1),
      foreground: Color(0xFF575279),
      muted: Color(0xFF797593),
      border: Color(0xFFDFDAD9),
      accent: Color(0xFF286983),
      selection: Color(0xFFDFDAD9),
      error: Color(0xFFB4637A),
      keyword: Color(0xFF286983),
      string: Color(0xFFEA9D34),
      number: Color(0xFFEA9D34),
      comment: Color(0xFF9893A5),
      function: Color(0xFFD7827E),
      type: Color(0xFF56949F),
      constant: Color(0xFFD7827E),
      operator: Color(0xFF797593),
    ),
  ),
  tokyoNightDay(
    'Tokyo Night Day',
    Brightness.light,
    Palette(
      background: Color(0xFFE1E2E7),
      panel: Color(0xFFD0D5E3),
      foreground: Color(0xFF3760BF),
      muted: Color(0xFF6172B0),
      border: Color(0xFFC4C8DA),
      accent: Color(0xFF2E7DE9),
      selection: Color(0xFFB7C1E3),
      error: Color(0xFFF52A65),
      keyword: Color(0xFF9854F1),
      string: Color(0xFF587539),
      number: Color(0xFFB15C00),
      comment: Color(0xFF848CB5),
      function: Color(0xFF2E7DE9),
      type: Color(0xFF007197),
      constant: Color(0xFFB15C00),
      operator: Color(0xFF006A83),
    ),
  ),
  ayuLight(
    'Ayu Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFAFAFA),
      panel: Color(0xFFF3F4F5),
      foreground: Color(0xFF5C6166),
      muted: Color(0xFF8A9199),
      border: Color(0xFFE7EAED),
      accent: Color(0xFFFA8D3E),
      selection: Color(0xFFD1E4F4),
      error: Color(0xFFE65050),
      keyword: Color(0xFFFA8D3E),
      string: Color(0xFF86B300),
      number: Color(0xFFA37ACC),
      comment: Color(0xFFADAEB1),
      function: Color(0xFFF2AE49),
      type: Color(0xFF399EE6),
      constant: Color(0xFFA37ACC),
      operator: Color(0xFFED9366),
    ),
  ),
  everforestLight(
    'Everforest Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFDF6E3),
      panel: Color(0xFFF4F0D9),
      foreground: Color(0xFF5C6A72),
      muted: Color(0xFF829181),
      border: Color(0xFFE6E2CC),
      accent: Color(0xFF8DA101),
      selection: Color(0xFFE6E9C4),
      error: Color(0xFFF85552),
      keyword: Color(0xFFF85552),
      string: Color(0xFF35A77C),
      number: Color(0xFFDF69BA),
      comment: Color(0xFF939F91),
      function: Color(0xFF8DA101),
      type: Color(0xFFDFA000),
      constant: Color(0xFFDF69BA),
      operator: Color(0xFFF57D26),
    ),
  ),
  quietLight(
    'Quiet Light',
    Brightness.light,
    Palette(
      background: Color(0xFFF5F5F5),
      panel: Color(0xFFEBEBEB),
      foreground: Color(0xFF333333),
      muted: Color(0xFF777777),
      border: Color(0xFFDDDDDD),
      accent: Color(0xFF705697),
      selection: Color(0xFFC9D0D9),
      error: Color(0xFFAA3731),
      keyword: Color(0xFF4B83CD),
      string: Color(0xFF448C27),
      number: Color(0xFFAB6526),
      comment: Color(0xFFAAAAAA),
      function: Color(0xFFAA3731),
      type: Color(0xFF7A3E9D),
      constant: Color(0xFFAB6526),
      operator: Color(0xFF777777),
    ),
  ),
  highContrastLight(
    'High Contrast Light',
    Brightness.light,
    Palette(
      background: Color(0xFFFFFFFF),
      panel: Color(0xFFF2F2F2),
      foreground: Color(0xFF000000),
      muted: Color(0xFF292929),
      border: Color(0xFF0F4A85),
      accent: Color(0xFF0F4A85),
      selection: Color(0xFFADD6FF),
      error: Color(0xFFB5200D),
      keyword: Color(0xFF0F4A85),
      string: Color(0xFF006400),
      number: Color(0xFF096D48),
      comment: Color(0xFF515151),
      function: Color(0xFF5E2CBC),
      type: Color(0xFF185E73),
      constant: Color(0xFF0F4A85),
      operator: Color(0xFF000000),
    ),
  ),
  rosebaseDark(
    'Rosebase Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF111418),
      panel: Color(0xFF1D2024),
      foreground: Color(0xFFE1E2E8),
      muted: Color(0xFFC3C6CF),
      border: Color(0xFF43474E),
      accent: Color(0xFFA3C9FE),
      selection: Color(0x40A3C9FE),
      error: Color(0xFFFFB4AB),
      keyword: Color(0xFFC678DD),
      string: Color(0xFF98C379),
      number: Color(0xFFD19A66),
      comment: Color(0xFF5C6370),
      function: Color(0xFFE6C07B),
      type: Color(0xFFE6C07B),
      constant: Color(0xFF56B6C2),
      operator: Color(0xFFE1E2E8),
    ),
  ),
  classicDark(
    'Classic Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF2B2B2B),
      panel: Color(0xFF3C3F41),
      foreground: Color(0xFFA9B7C6),
      muted: Color(0xFF8C8C8C),
      border: Color(0xFF515151),
      accent: Color(0xFF3592C4),
      selection: Color(0xFF214283),
      error: Color(0xFFFF6B68),
      keyword: Color(0xFFCC7832),
      string: Color(0xFF6A8759),
      number: Color(0xFF6897BB),
      comment: Color(0xFF808080),
      function: Color(0xFFFFC66D),
      type: Color(0xFFCC7832),
      constant: Color(0xFFCC7832),
      operator: Color(0xFFA9B7C6),
    ),
  ),
  oneDark(
    'One Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF282C34),
      panel: Color(0xFF21252B),
      foreground: Color(0xFFABB2BF),
      muted: Color(0xFF7F848E),
      border: Color(0xFF3E4452),
      accent: Color(0xFF61AFEF),
      selection: Color(0xFF3E4451),
      error: Color(0xFFE06C75),
      keyword: Color(0xFFC678DD),
      string: Color(0xFF98C379),
      number: Color(0xFFD19A66),
      comment: Color(0xFF5C6370),
      function: Color(0xFF61AFEF),
      type: Color(0xFFE5C07B),
      constant: Color(0xFFD19A66),
      operator: Color(0xFF56B6C2),
    ),
  ),
  githubDark(
    'GitHub Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF0D1117),
      panel: Color(0xFF161B22),
      foreground: Color(0xFFE6EDF3),
      muted: Color(0xFF9198A1),
      border: Color(0xFF30363D),
      accent: Color(0xFF4493F8),
      selection: Color(0xFF264F78),
      error: Color(0xFFF85149),
      keyword: Color(0xFFFF7B72),
      string: Color(0xFFA5D6FF),
      number: Color(0xFF79C0FF),
      comment: Color(0xFF9198A1),
      function: Color(0xFFD2A8FF),
      type: Color(0xFFFFA657),
      constant: Color(0xFF79C0FF),
      operator: Color(0xFFE6EDF3),
    ),
  ),
  solarizedDark(
    'Solarized Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF002B36),
      panel: Color(0xFF073642),
      foreground: Color(0xFF839496),
      muted: Color(0xFF657B83),
      border: Color(0xFF1A4A56),
      accent: Color(0xFF268BD2),
      selection: Color(0xFF274642),
      error: Color(0xFFDC322F),
      keyword: Color(0xFF859900),
      string: Color(0xFF2AA198),
      number: Color(0xFFD33682),
      comment: Color(0xFF586E75),
      function: Color(0xFF268BD2),
      type: Color(0xFFB58900),
      constant: Color(0xFFCB4B16),
      operator: Color(0xFF839496),
    ),
  ),
  gruvboxDark(
    'Gruvbox Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF282828),
      panel: Color(0xFF3C3836),
      foreground: Color(0xFFEBDBB2),
      muted: Color(0xFFA89984),
      border: Color(0xFF504945),
      accent: Color(0xFF83A598),
      selection: Color(0xFF504945),
      error: Color(0xFFFB4934),
      keyword: Color(0xFFFB4934),
      string: Color(0xFFB8BB26),
      number: Color(0xFFD3869B),
      comment: Color(0xFF928374),
      function: Color(0xFF8EC07C),
      type: Color(0xFFFABD2F),
      constant: Color(0xFFD3869B),
      operator: Color(0xFFFE8019),
    ),
  ),
  catppuccinFrappe(
    'Catppuccin Frappé',
    Brightness.dark,
    Palette(
      background: Color(0xFF303446),
      panel: Color(0xFF292C3C),
      foreground: Color(0xFFC6D0F5),
      muted: Color(0xFFA5ADCE),
      border: Color(0xFF414559),
      accent: Color(0xFFCA9EE6),
      selection: Color(0xFF51576D),
      error: Color(0xFFE78284),
      keyword: Color(0xFFCA9EE6),
      string: Color(0xFFA6D189),
      number: Color(0xFFEF9F76),
      comment: Color(0xFF949CBB),
      function: Color(0xFF8CAAEE),
      type: Color(0xFFE5C890),
      constant: Color(0xFFEF9F76),
      operator: Color(0xFF99D1DB),
    ),
  ),
  catppuccinMacchiato(
    'Catppuccin Macchiato',
    Brightness.dark,
    Palette(
      background: Color(0xFF24273A),
      panel: Color(0xFF1E2030),
      foreground: Color(0xFFCAD3F5),
      muted: Color(0xFFA5ADCB),
      border: Color(0xFF363A4F),
      accent: Color(0xFFC6A0F6),
      selection: Color(0xFF494D64),
      error: Color(0xFFED8796),
      keyword: Color(0xFFC6A0F6),
      string: Color(0xFFA6DA95),
      number: Color(0xFFF5A97F),
      comment: Color(0xFF939AB7),
      function: Color(0xFF8AADF4),
      type: Color(0xFFEED49F),
      constant: Color(0xFFF5A97F),
      operator: Color(0xFF91D7E3),
    ),
  ),
  catppuccinMocha(
    'Catppuccin Mocha',
    Brightness.dark,
    Palette(
      background: Color(0xFF1E1E2E),
      panel: Color(0xFF181825),
      foreground: Color(0xFFCDD6F4),
      muted: Color(0xFFA6ADC8),
      border: Color(0xFF313244),
      accent: Color(0xFFCBA6F7),
      selection: Color(0xFF45475A),
      error: Color(0xFFF38BA8),
      keyword: Color(0xFFCBA6F7),
      string: Color(0xFFA6E3A1),
      number: Color(0xFFFAB387),
      comment: Color(0xFF9399B2),
      function: Color(0xFF89B4FA),
      type: Color(0xFFF9E2AF),
      constant: Color(0xFFFAB387),
      operator: Color(0xFF89DCEB),
    ),
  ),
  rosePine(
    'Rosé Pine',
    Brightness.dark,
    Palette(
      background: Color(0xFF191724),
      panel: Color(0xFF1F1D2E),
      foreground: Color(0xFFE0DEF4),
      muted: Color(0xFF908CAA),
      border: Color(0xFF403D52),
      accent: Color(0xFFC4A7E7),
      selection: Color(0xFF403D52),
      error: Color(0xFFEB6F92),
      keyword: Color(0xFF31748F),
      string: Color(0xFFF6C177),
      number: Color(0xFFF6C177),
      comment: Color(0xFF6E6A86),
      function: Color(0xFFEBBCBA),
      type: Color(0xFF9CCFD8),
      constant: Color(0xFFEBBCBA),
      operator: Color(0xFF908CAA),
    ),
  ),
  tokyoNight(
    'Tokyo Night',
    Brightness.dark,
    Palette(
      background: Color(0xFF1A1B26),
      panel: Color(0xFF16161E),
      foreground: Color(0xFFA9B1D6),
      muted: Color(0xFF787C99),
      border: Color(0xFF292E42),
      accent: Color(0xFF7AA2F7),
      selection: Color(0xFF2E3C64),
      error: Color(0xFFF7768E),
      keyword: Color(0xFFBB9AF7),
      string: Color(0xFF9ECE6A),
      number: Color(0xFFFF9E64),
      comment: Color(0xFF565F89),
      function: Color(0xFF7AA2F7),
      type: Color(0xFF2AC3DE),
      constant: Color(0xFFFF9E64),
      operator: Color(0xFF89DDFF),
    ),
  ),
  ayuMirage(
    'Ayu Mirage',
    Brightness.dark,
    Palette(
      background: Color(0xFF1F2430),
      panel: Color(0xFF1C212B),
      foreground: Color(0xFFCCCAC2),
      muted: Color(0xFF707A8C),
      border: Color(0xFF343B4A),
      accent: Color(0xFFFFCC66),
      selection: Color(0xFF33415E),
      error: Color(0xFFFF6666),
      keyword: Color(0xFFFFAD66),
      string: Color(0xFFD5FF80),
      number: Color(0xFFDFBFFF),
      comment: Color(0xFF6E7C8F),
      function: Color(0xFFFFD173),
      type: Color(0xFF73D0FF),
      constant: Color(0xFFDFBFFF),
      operator: Color(0xFFF29E74),
    ),
  ),
  ayuDark(
    'Ayu Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF0D1017),
      panel: Color(0xFF0B0E14),
      foreground: Color(0xFFBFBDB6),
      muted: Color(0xFF6C7380),
      border: Color(0xFF1E232B),
      accent: Color(0xFFE6B450),
      selection: Color(0xFF273747),
      error: Color(0xFFD95757),
      keyword: Color(0xFFFF8F40),
      string: Color(0xFFAAD94C),
      number: Color(0xFFD2A6FF),
      comment: Color(0xFF5A6673),
      function: Color(0xFFFFB454),
      type: Color(0xFF59C2FF),
      constant: Color(0xFFD2A6FF),
      operator: Color(0xFFF29668),
    ),
  ),
  dracula(
    'Dracula',
    Brightness.dark,
    Palette(
      background: Color(0xFF282A36),
      panel: Color(0xFF21222C),
      foreground: Color(0xFFF8F8F2),
      muted: Color(0xFFA0A6C4),
      border: Color(0xFF44475A),
      accent: Color(0xFFBD93F9),
      selection: Color(0xFF44475A),
      error: Color(0xFFFF5555),
      keyword: Color(0xFFFF79C6),
      string: Color(0xFFF1FA8C),
      number: Color(0xFFBD93F9),
      comment: Color(0xFF6272A4),
      function: Color(0xFF50FA7B),
      type: Color(0xFF8BE9FD),
      constant: Color(0xFFBD93F9),
      operator: Color(0xFFFF79C6),
    ),
  ),
  monokai(
    'Monokai',
    Brightness.dark,
    Palette(
      background: Color(0xFF272822),
      panel: Color(0xFF1E1F1C),
      foreground: Color(0xFFF8F8F2),
      muted: Color(0xFF90908A),
      border: Color(0xFF3E3D32),
      accent: Color(0xFF66D9EF),
      selection: Color(0xFF49483E),
      error: Color(0xFFF92672),
      keyword: Color(0xFFF92672),
      string: Color(0xFFE6DB74),
      number: Color(0xFFAE81FF),
      comment: Color(0xFF75715E),
      function: Color(0xFFA6E22E),
      type: Color(0xFF66D9EF),
      constant: Color(0xFFAE81FF),
      operator: Color(0xFFF92672),
    ),
  ),
  nord(
    'Nord',
    Brightness.dark,
    Palette(
      background: Color(0xFF2E3440),
      panel: Color(0xFF3B4252),
      foreground: Color(0xFFD8DEE9),
      muted: Color(0xFFA0A8B7),
      border: Color(0xFF434C5E),
      accent: Color(0xFF88C0D0),
      selection: Color(0xFF434C5E),
      error: Color(0xFFBF616A),
      keyword: Color(0xFF81A1C1),
      string: Color(0xFFA3BE8C),
      number: Color(0xFFB48EAD),
      comment: Color(0xFF616E88),
      function: Color(0xFF88C0D0),
      type: Color(0xFF8FBCBB),
      constant: Color(0xFF81A1C1),
      operator: Color(0xFF81A1C1),
    ),
  ),
  nightOwl(
    'Night Owl',
    Brightness.dark,
    Palette(
      background: Color(0xFF011627),
      panel: Color(0xFF01111D),
      foreground: Color(0xFFD6DEEB),
      muted: Color(0xFF8BA3B8),
      border: Color(0xFF1D3B53),
      accent: Color(0xFF82AAFF),
      selection: Color(0xFF1D3B53),
      error: Color(0xFFEF5350),
      keyword: Color(0xFFC792EA),
      string: Color(0xFFECC48D),
      number: Color(0xFFF78C6C),
      comment: Color(0xFF637777),
      function: Color(0xFF82AAFF),
      type: Color(0xFFFFCB8B),
      constant: Color(0xFFFF5874),
      operator: Color(0xFF7FDBCA),
    ),
  ),
  kanagawa(
    'Kanagawa',
    Brightness.dark,
    Palette(
      background: Color(0xFF1F1F28),
      panel: Color(0xFF16161D),
      foreground: Color(0xFFDCD7BA),
      muted: Color(0xFFA09E8E),
      border: Color(0xFF363646),
      accent: Color(0xFF7E9CD8),
      selection: Color(0xFF2D4F67),
      error: Color(0xFFE46876),
      keyword: Color(0xFF957FB8),
      string: Color(0xFF98BB6C),
      number: Color(0xFFD27E99),
      comment: Color(0xFF727169),
      function: Color(0xFF7E9CD8),
      type: Color(0xFF7AA89F),
      constant: Color(0xFFFFA066),
      operator: Color(0xFFC0A36E),
    ),
  ),
  everforestDark(
    'Everforest Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF2D353B),
      panel: Color(0xFF232A2E),
      foreground: Color(0xFFD3C6AA),
      muted: Color(0xFF9DA9A0),
      border: Color(0xFF475258),
      accent: Color(0xFFA7C080),
      selection: Color(0xFF475258),
      error: Color(0xFFE67E80),
      keyword: Color(0xFFE67E80),
      string: Color(0xFF83C092),
      number: Color(0xFFD699B6),
      comment: Color(0xFF859289),
      function: Color(0xFFA7C080),
      type: Color(0xFFDBBC7F),
      constant: Color(0xFFD699B6),
      operator: Color(0xFFE69875),
    ),
  ),
  highContrastDark(
    'High Contrast Dark',
    Brightness.dark,
    Palette(
      background: Color(0xFF000000),
      panel: Color(0xFF0C0C0C),
      foreground: Color(0xFFFFFFFF),
      muted: Color(0xFFD0D0D0),
      border: Color(0xFF6FC3DF),
      accent: Color(0xFF6FC3DF),
      selection: Color(0xFF0F4A85),
      error: Color(0xFFF48771),
      keyword: Color(0xFF569CD6),
      string: Color(0xFFCE9178),
      number: Color(0xFFB5CEA8),
      comment: Color(0xFF7CA668),
      function: Color(0xFFDCDCAA),
      type: Color(0xFF4EC9B0),
      constant: Color(0xFF569CD6),
      operator: Color(0xFFFFFFFF),
    ),
  );

  const ColorTheme(this.label, this.brightness, this.palette);

  final String label;

  /// The theme (light or dark) the scheme is for.
  final Brightness brightness;
  final Palette palette;

  static ColorTheme defaultFor(Brightness brightness) => switch (brightness) {
    Brightness.light => rosebaseLight,
    Brightness.dark => rosebaseDark,
  };

  /// The schemes for [brightness], in the order the settings list them.
  static List<ColorTheme> of(Brightness brightness) => [
    for (final t in values)
      if (t.brightness == brightness) t,
  ];

  /// The scheme stored as [name], or the default for [brightness] when it
  /// is unknown or for the other theme.
  static ColorTheme parse(String? name, Brightness brightness) =>
      switch (values.asNameMap()[name]) {
        final t? when t.brightness == brightness => t,
        _ => defaultFor(brightness),
      };
}
