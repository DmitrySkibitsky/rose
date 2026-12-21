import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';
import '../../state/profiles.dart';

/// Opens the list of [choices] under the widget of [context] to pick the
/// schemas the tree shows for [profile]. Every change is saved as it is
/// made; the profile's default schema stays shown.
Future<void> showSchemaPicker(
  BuildContext context,
  WidgetRef ref, {
  required ConnectionProfile profile,
  required List<String> choices,
}) {
  final l = context.l10n;
  final pinned = profile.defaultSchema;
  final shown = profile.visibleSchemas(choices);
  Choice<String> choice(String s) => Choice(
    s,
    s,
    detail: s == pinned ? l.defaultSchemaTag : null,
    enabled: s != pinned,
  );
  final noun = profile.driver.schemaNoun;
  // Read now: the count that opened the list may leave the tree first.
  final profiles = ref.read(profilesProvider.notifier);
  return showCheckMenu<String>(
    context,
    groups: [
      // The schemas shown at the start keep their place while they are
      // ticked and unticked, so rows never move under the pointer. Not
      // worth a group of their own when they are all.
      if (shown.length < choices.length) ...[
        CheckGroup(
          shown.map(choice).toList(),
          heading: switch (noun) {
            .schemas => l.shownSchemas,
            .databases => l.shownDatabases,
          },
        ),
        CheckGroup(
          choices.map(choice).toList(),
          heading: switch (noun) {
            .schemas => l.allSchemas,
            .databases => l.allDatabases,
          },
        ),
      ] else
        CheckGroup(choices.map(choice).toList()),
    ],
    checked: shown.toSet(),
    onChanged: (checked) => profiles.showSchemas(profile.id, [
      for (final s in choices)
        if (checked.contains(s) && s != pinned) s,
    ]),
  );
}
