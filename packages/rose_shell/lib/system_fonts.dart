import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_ui/app_theme.dart';

/// The desktop's font families, from the shell's Linux plugin
/// (`packages/rose_shell/linux/system_fonts.cc`). A family is null where the desktop
/// does not name one, and on other platforms.
class SystemFonts {
  const SystemFonts({this.interface, this.monospace});

  final String? interface;
  final String? monospace;

  static const _channel = MethodChannel('rose/system_fonts');

  /// Asks the runner; none are known where it does not answer (a test).
  static Future<SystemFonts> load() async {
    try {
      final fonts = await _channel.invokeMapMethod<String, String?>('defaults');
      return SystemFonts(
        interface: fonts?['interface'],
        monospace: fonts?['monospace'],
      );
    } on MissingPluginException {
      return const SystemFonts();
    } on PlatformException {
      return const SystemFonts();
    }
  }

  /// Every installed family, sorted by name; none where the runner does
  /// not answer.
  static Future<List<FontFamily>> families() async {
    final List<List<Object?>>? list;
    try {
      list = await _channel.invokeListMethod<List<Object?>>('families');
    } on MissingPluginException {
      return const [];
    }
    return [
      for (final family in list ?? const <List<Object?>>[])
        if (family case [final String name, final bool monospace])
          FontFamily(name, monospace: monospace),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// The families the settings pick, with these where a setting is the
  /// system default (null): the interface font for the interface and the
  /// grid, the monospace font for code.
  AppFonts resolve({String? interface, String? grid, String? code}) => AppFonts(
    interface: interface ?? this.interface,
    grid: grid ?? this.interface,
    code: code ?? monospace ?? AppFonts.monospace,
  );
}

/// An installed font family.
class FontFamily {
  const FontFamily(this.name, {this.monospace = false});

  final String name;

  /// Whether every character is as wide as the others.
  final bool monospace;
}

/// The desktop's fonts, loaded before the app starts; tests replace them.
final systemFontsProvider = Provider<SystemFonts>((ref) => const SystemFonts());

/// The installed families, listed when a font picker first needs them;
/// tests replace them.
final fontFamiliesProvider = FutureProvider<List<FontFamily>>(
  (ref) => SystemFonts.families(),
);
