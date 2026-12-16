import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';

/// A font family: the bundled one, the desktop's or another installed one,
/// each shown in its own font, picked from a [SelectBox].
class const FontChoice({
  super.key,

  /// The chosen family; null is [builtIn].
  required final String? value,

  /// The bundled family the default stands for.
  required final String builtIn,

  /// The desktop's family for this use; null where it names none.
  required final String? desktop,
  required final ValueChanged<String?> onChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final families = ref.watch(fontFamiliesProvider);
    final installed = families.value ?? const <FontFamily>[];
    return SelectBox<String?>(
      value: value,
      searchHint: l.fontSearchHint,
      emptyMessage: switch (families) {
        AsyncValue(hasValue: true) => l.fontNoMatch,
        AsyncError() => l.fontListFailed,
        _ => l.loading,
      },
      choices: [
        Choice(
          null,
          AppFonts.displayName(builtIn),
          detail: l.fontBuiltIn,
          labelStyle: TextStyle(fontFamily: builtIn),
          alsoMatches: englishStrings.fontBuiltIn,
        ),
        if (desktop case final family?)
          Choice(
            family,
            family,
            detail: l.fontDesktop,
            labelStyle: TextStyle(fontFamily: family),
            alsoMatches: englishStrings.fontDesktop,
          ),
        // A family that is not (or not yet) listed still shows as chosen.
        if (value case final chosen?
            when chosen != desktop && !installed.any((f) => f.name == chosen))
          Choice(chosen, chosen, labelStyle: TextStyle(fontFamily: chosen)),
        for (final f in installed)
          if (f.name != desktop)
            Choice(
              f.name,
              f.name,
              labelStyle: TextStyle(fontFamily: f.name),
              detail: f.monospace ? l.monospaceTag : null,
            ),
      ],
      onChanged: onChanged,
    );
  }
}
