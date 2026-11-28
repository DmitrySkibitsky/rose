import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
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
      title: Text('DDL of ${schema == null ? table : '$schema.$table'}'),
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
          _ => const Text('Reading…'),
        },
      ),
      actions: [
        TextButton(
          onPressed: ddl.hasValue
              ? () => Clipboard.setData(ClipboardData(text: ddl.value!))
              : null,
          child: const Text('Copy'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
