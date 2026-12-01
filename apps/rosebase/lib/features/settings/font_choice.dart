import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/system_fonts.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/controls.dart';

import '../../l10n/l10n.dart';

/// A font family: the system's or an installed one, each shown in its own
/// font, picked from a [SelectBox].
class FontChoice extends ConsumerWidget {
  const FontChoice({
    super.key,
    required this.value,
    required this.system,
    required this.onChanged,
  });

  /// The chosen family; null is the system's.
  final String? value;

  /// The family the system's stands for; null where the desktop names
  /// none and Flutter's default applies.
  final String? system;

  final ValueChanged<String?> onChanged;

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
          l.systemDefault,
          detail: system,
          labelStyle: TextStyle(fontFamily: system),
          alsoMatches: englishStrings.systemDefault,
        ),
        // A family that is not (or not yet) listed still shows as chosen.
        if (value case final chosen?
            when !installed.any((f) => f.name == chosen))
          Choice(chosen, chosen, labelStyle: TextStyle(fontFamily: chosen)),
        for (final f in installed)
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
