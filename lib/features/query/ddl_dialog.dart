import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../l10n/l10n.dart';
import '../../state/schema_providers.dart';

/// Shows the statements that create a table or view.
Future<void> showDdlDialog(
  BuildContext context, {
  required String profileId,
  required String? schema,
  required String table,
}) => showDialog<void>(
  context: context,
  builder: (_) => DdlDialog(profileId: profileId, schema: schema, table: table),
);

class DdlDialog extends ConsumerWidget {
  const DdlDialog({
    super.key,
    required this.profileId,
    required this.schema,
    required this.table,
  });

  final String profileId;
  final String? schema;
  final String table;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final ddl = ref.watch(
      tableDdlProvider((profileId: profileId, schema: schema, table: table)),
    );
    return AlertDialog(
      title: Text(
        context.l10n.ddlTitle(schema == null ? table : '$schema.$table'),
      ),
      content: SizedBox(
        width: 760,
        child: switch (ddl) {
          AsyncData(:final value) => ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 480),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(8),
                child: SelectableText(
                  value,
                  style: TextStyle(fontFamily: AppFonts.of(context).code),
                ),
              ),
            ),
          ),
          AsyncError(:final error) => Text(
            '$error',
            style: TextStyle(color: theme.colorScheme.error),
          ),
          _ => Text(context.l10n.reading),
        },
      ),
      actions: [
        TextButton(
          onPressed: ddl.hasValue
              ? () => Clipboard.setData(ClipboardData(text: ddl.value!))
              : null,
          child: Text(context.l10n.copy),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.close),
        ),
      ],
    );
  }
}
