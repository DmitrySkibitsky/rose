import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/state/color_themes.dart';

void main() {
  test('every scheme has a background of its own brightness', () {
    for (final t in ColorTheme.values) {
      expect(
        ThemeData.estimateBrightnessForColor(t.palette.background),
        t.brightness,
        reason: t.label,
      );
    }
  });

  test('every scheme has text readable on its background', () {
    for (final t in ColorTheme.values) {
      expect(
        contrastRatio(t.palette.foreground, t.palette.background),
        greaterThanOrEqualTo(4),
        reason: t.label,
      );
    }
  });

  test('every scheme has warning and success colours that read on it', () {
    for (final t in ColorTheme.values) {
      for (final color in [t.palette.warning, t.palette.success]) {
        expect(
          contrastRatio(color, t.palette.background),
          greaterThanOrEqualTo(3),
          reason: t.label,
        );
      }
    }
  });

  test('the high-contrast mode makes warning and success contrast too', () {
    for (final t in ColorTheme.values) {
      final p = t.palette.contrasted();
      for (final color in [p.warning, p.success]) {
        expect(
          contrastRatio(color, p.background),
          greaterThanOrEqualTo(7 - 1e-6),
          reason: t.label,
        );
      }
    }
  });

  test('the schemes of a brightness are only those for it', () {
    for (final b in Brightness.values) {
      expect(ColorTheme.of(b), isNotEmpty);
      expect(ColorTheme.of(b).map((t) => t.brightness), everyElement(b));
      expect(ColorTheme.of(b), contains(ColorTheme.defaultFor(b)));
    }
    expect(
      ColorTheme.of(Brightness.light),
      contains(ColorTheme.solarizedLight),
    );
    expect(ColorTheme.of(Brightness.dark), contains(ColorTheme.dracula));
  });

  test('a stored scheme for the other brightness or unknown is the '
      'default', () {
    expect(ColorTheme.parse('nord', Brightness.dark), ColorTheme.nord);
    expect(
      ColorTheme.parse('nord', Brightness.light),
      ColorTheme.everforestLight,
    );
    expect(
      ColorTheme.parse('gone', Brightness.dark),
      ColorTheme.everforestDark,
    );
    expect(
      ColorTheme.parse(null, Brightness.light),
      ColorTheme.everforestLight,
    );
  });

  test('the high-contrast palette reaches the ratio of each role against '
      'the background and the panel', () {
    for (final t in ColorTheme.values) {
      final p = t.palette.contrasted();
      expect(p.background, t.palette.background, reason: t.label);
      expect(p.panel, t.palette.panel, reason: t.label);
      for (final (color, ratio) in [
        (p.foreground, 12.0),
        (p.muted, 7.0),
        (p.keyword, 7.0),
        (p.string, 7.0),
        (p.comment, 4.5),
        (p.accent, 4.5),
        (p.border, 3.0),
      ]) {
        // Some ratios cannot be reached on a mid-grey panel: the colour is
        // then as far from it as it goes.
        final lightness = HSLColor.fromColor(color).lightness;
        if (lightness == 0 || lightness == 1) continue;
        for (final back in [p.background, p.panel]) {
          expect(
            contrastRatio(color, back),
            greaterThanOrEqualTo(ratio - 0.01),
            reason: '${t.label}: $color on $back',
          );
        }
      }
    }
  });

  test('the high-contrast palette keeps colours that already contrast and '
      'the hue of those it changes', () {
    final dark = ColorTheme.highContrastDark.palette;
    expect(dark.contrasted().foreground, dark.foreground);
    expect(dark.contrasted().string, dark.string);

    final light = ColorTheme.solarizedLight.palette;
    final keyword = light.contrasted().keyword;
    expect(keyword, isNot(light.keyword));
    expect(
      HSLColor.fromColor(keyword).hue,
      closeTo(HSLColor.fromColor(light.keyword).hue, 1),
    );
  });
}
