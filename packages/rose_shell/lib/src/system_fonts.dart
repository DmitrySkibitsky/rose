import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rose_ui/rose_ui.dart';

import 'messages.g.dart';

/// The desktop's font families, from the shell's plugin
/// (`packages/rose_shell/linux/system_fonts.cc`, `windows/system_fonts.cpp`,
/// `macos/rose_shell/Sources/rose_shell/SystemFonts.swift`). A family is
/// null where the desktop does not name one.
class const SystemFonts({final String? interface, final String? monospace}) {
  static final _api = FontsApi();

  /// Asks the runner; none are known where it does not answer (a test).
  static Future<SystemFonts> load() async {
    try {
      final fonts = await _api.defaults();
      return SystemFonts(
        interface: fonts.interfaceFont,
        monospace: fonts.monospaceFont,
      );
    } on PlatformException {
      return const SystemFonts();
    }
  }

  /// Every installed family, sorted by name; none where the runner does
  /// not answer.
  static Future<List<FontFamily>> families() async {
    final List<FontFamilyInfo> list;
    try {
      list = await _api.families();
    } on PlatformException {
      return const [];
    }
    return [
      for (final family in list)
        FontFamily(family.name, monospace: family.monospace),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// The families the settings pick, the bundled ones where a setting is
  /// the default (null): Inter for the interface, JetBrains Mono for the
  /// grid's data and for code. The desktop's are chosen by name, as any
  /// other installed family.
  AppFonts resolve({String? interface, String? grid, String? code}) => AppFonts(
    interface: interface ?? AppFonts.inter,
    grid: grid ?? AppFonts.jetBrainsMono,
    code: code ?? AppFonts.jetBrainsMono,
  );
}

/// An installed font family.
class const FontFamily(
  final String name, {

  /// Whether every character is as wide as the others.
  final bool monospace = false,
}) {}

/// The desktop's fonts, loaded before the app starts; tests replace them.
final systemFontsProvider = Provider<SystemFonts>((ref) => const SystemFonts());

/// The installed families, listed when a font picker first needs them;
/// tests replace them.
final fontFamiliesProvider = FutureProvider<List<FontFamily>>(
  (ref) => SystemFonts.families(),
);
