import 'package:material_ui/material_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';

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

/// What a data source's row, tabs and consoles are washed with: faint
/// enough that text over it reads as on the surface.
Color sourceWash(BuildContext context, SourceColor color) =>
    sourceColor(context, color).withValues(alpha: 0.12);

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
