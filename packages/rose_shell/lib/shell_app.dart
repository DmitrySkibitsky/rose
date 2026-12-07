import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/color_themes.dart';
import 'package:rose_ui/ui_scale.dart';
import 'package:rose_ui/ui_strings.dart';

import 'app_spec.dart';
import 'keymap.dart';
import 'settings.dart';
import 'system_fonts.dart';
import 'window_geometry.dart';

/// An app of the family: its [home] in the theme, language, interface
/// scale and fonts of the shell's settings.
class ShellApp extends ConsumerWidget {
  const ShellApp({
    super.key,
    required this.home,
    required this.supportedLocales,
    this.localizationsDelegates = const [],
    this.fonts,
    this.fixedLook = false,
  });

  final Widget home;

  /// The app's languages, English first: Flutter falls back to the first
  /// when the system's language has no translation.
  final List<Locale> supportedLocales;

  /// The app's own strings; the shared widgets' and Material's follow.
  final List<LocalizationsDelegate<Object?>> localizationsDelegates;

  /// The families the app shows text in, from the desktop's and the
  /// settings; by default the interface font everywhere but code.
  final AppFonts Function(SystemFonts system, ShellSettings settings)? fonts;

  /// Shows the defaults instead of the settings: a benchmark compares
  /// runs only in a fixed look.
  final bool fixedLook;

  static AppFonts _interfaceFonts(SystemFonts system, ShellSettings settings) =>
      system.resolve(interface: settings.interfaceFont);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spec = ref.watch(appSpecProvider);
    final settings = fixedLook
        ? ShellSettings(keymap: Keymap(spec.commands))
        : ref.watch(shellSettingsProvider);
    final fonts = fixedLook
        ? const AppFonts()
        : (this.fonts ?? _interfaceFonts)(
            ref.watch(systemFontsProvider),
            settings,
          );
    ThemeData theme(ColorTheme colors) => appTheme(
      colors,
      fontSize: settings.uiFontSize,
      fonts: fonts,
      highContrast: settings.highContrast,
    );
    return MaterialApp(
      title: spec.name,
      debugShowCheckedModeBanner: false,
      locale: settings.language.locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: [
        ...localizationsDelegates,
        UiLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      themeMode: settings.themeMode,
      // Wraps the navigator, so dialogs and menus scale too.
      builder: (context, child) => WindowMinimumSize(
        scale: settings.uiScale,
        child: UiScale(scale: settings.uiScale, child: child!),
      ),
      theme: theme(settings.lightColorTheme),
      darkTheme: theme(settings.darkColorTheme),
      home: home,
    );
  }
}
