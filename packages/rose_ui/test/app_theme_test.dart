import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

void main() {
  test('buttons, checkboxes and switches show the hand while enabled', () {
    final theme = appTheme(ColorTheme.everforestLight);
    // The theme holds a state-dependent cursor; it resolves in two steps.
    MouseCursor? of(WidgetStateProperty<MouseCursor?>? cursor, bool enabled) {
      final states = enabled ? <WidgetState>{} : {WidgetState.disabled};
      return WidgetStateProperty.resolveAs(cursor?.resolve(states), states);
    }

    for (final cursor in [
      theme.textButtonTheme.style?.mouseCursor,
      theme.filledButtonTheme.style?.mouseCursor,
      theme.outlinedButtonTheme.style?.mouseCursor,
      theme.iconButtonTheme.style?.mouseCursor,
      theme.segmentedButtonTheme.style?.mouseCursor,
      theme.checkboxTheme.mouseCursor,
      theme.switchTheme.mouseCursor,
    ]) {
      expect(of(cursor, true), SystemMouseCursors.click);
      expect(of(cursor, false), SystemMouseCursors.basic);
    }
  });

  test("a theme takes its scheme's brightness and colours", () {
    for (final t in ColorTheme.values) {
      final theme = appTheme(t);
      final p = t.palette;
      final colors = theme.colorScheme;
      expect(theme.brightness, t.brightness, reason: t.label);
      expect(colors.surface, p.background, reason: t.label);
      expect(colors.surfaceContainer, p.panel, reason: t.label);
      expect(colors.onSurface, p.foreground, reason: t.label);
      expect(colors.onSurfaceVariant, p.muted, reason: t.label);
      expect(colors.outlineVariant, p.border, reason: t.label);
      expect(colors.primary, p.accent, reason: t.label);
      expect(colors.error, p.error, reason: t.label);
      expect(theme.textSelectionTheme.selectionColor, p.selection);
      final code = theme.extension<CodeColors>()!.styles;
      expect(code['keyword']!.color, p.keyword, reason: t.label);
      expect(code['string']!.color, p.string, reason: t.label);
      expect(code['comment']!.color, p.comment, reason: t.label);
    }
  });

  test('a high-contrast theme takes the contrasted palette', () {
    for (final t in [ColorTheme.everforestLight, ColorTheme.everforestDark]) {
      final theme = appTheme(t, highContrast: true);
      final p = t.palette.contrasted();
      expect(theme.colorScheme.onSurface, p.foreground, reason: t.label);
      expect(theme.colorScheme.outlineVariant, p.border, reason: t.label);
      expect(
        theme.extension<CodeColors>()!.styles['keyword']!.color,
        p.keyword,
        reason: t.label,
      );
      expect(appTheme(t), isNot(same(theme)), reason: t.label);
    }
  });

  test('the interface font size scales text and fixed heights', () {
    final usual = appTheme(.nord);
    final large = appTheme(.nord, fontSize: 21);
    expect(usual.textTheme.bodyMedium!.fontSize, 14);
    expect(large.textTheme.bodyMedium!.fontSize, 21);
    expect(
      large.textTheme.bodySmall!.fontSize,
      usual.textTheme.bodySmall!.fontSize! * 1.5,
    );
    expect(usual.extension<UiFont>()!.scale(24), 24);
    expect(large.extension<UiFont>()!.scale(24), 36);
  });

  testWidgets("fixed heights grow with the desktop's text scaling", (
    tester,
  ) async {
    late double row;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: Theme(
          data: appTheme(.nord),
          child: Builder(
            builder: (context) {
              row = UiFont.of(context).scale(24);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(row, 36);
  });

  test('the interface text takes the interface family', () {
    const fonts = AppFonts(interface: 'Inter', grid: 'Iosevka');
    final theme = appTheme(.nord, fonts: fonts);
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Inter');
    expect(theme.textTheme.titleSmall!.fontFamily, 'Inter');
    expect(theme.extension<AppFonts>(), fonts);
    expect(
      identical(
        theme,
        appTheme(
          .nord,
          fonts: const AppFonts(interface: 'Inter', grid: 'Iosevka'),
        ),
      ),
      isTrue,
      reason: 'equal fonts share the theme',
    );
  });

  test('a scheme builds its theme once', () {
    expect(identical(appTheme(.nord), appTheme(.nord)), isTrue);
  });

  testWidgets('a theme without code colours highlights in the default '
      'scheme of its brightness', (tester) async {
    late Map<String, TextStyle> styles;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: .dark),
        home: Builder(
          builder: (context) {
            styles = CodeColors.stylesOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(styles['keyword']!.color, ColorTheme.everforestDark.palette.keyword);
  });
}
