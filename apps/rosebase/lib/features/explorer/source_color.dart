import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';
import '../../state/profiles.dart';

/// [color] in a shade that reads on the theme's surface.
Color sourceColor(BuildContext context, SourceColor color) {
  final swatch = switch (color) {
    .red => Colors.red,
    .orange => Colors.orange,
    .yellow => Colors.amber,
    .green => Colors.green,
    .teal => Colors.teal,
    .blue => Colors.blue,
    .purple => Colors.purple,
    .pink => Colors.pink,
    .grey => Colors.blueGrey,
  };
  return Theme.of(context).brightness == .dark
      ? swatch.shade300
      : swatch.shade700;
}

String sourceColorLabel(AppLocalizations l, SourceColor color) =>
    switch (color) {
      .red => l.colourRed,
      .orange => l.colourOrange,
      .yellow => l.colourYellow,
      .green => l.colourGreen,
      .teal => l.colourTeal,
      .blue => l.colourBlue,
      .purple => l.colourPurple,
      .pink => l.colourPink,
      .grey => l.colourGrey,
    };

/// A data source named as the tab column's titles name it: its colour as a
/// short bar, as the tree marks it, then its name.
class const SourceLabel(final ConnectionProfile profile, {super.key})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mark = ref.watch(profileColorProvider(profile.id));
    return Row(
      mainAxisSize: .min,
      spacing: 7,
      children: [
        Container(
          width: 3,
          height: UiFont.of(context).scale(12),
          decoration: BoxDecoration(
            color: mark == null
                ? Shades.of(context).muted
                : sourceColor(context, mark),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(child: SectionTitle(profile.name)),
      ],
    );
  }
}
