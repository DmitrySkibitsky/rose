import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../state/table_editor.dart';

/// Shows the statements that would write the pending changes; true when
/// the user chose to submit them.
Future<bool> showChangesPreview(
  BuildContext context, {
  required List<String> statements,
  required TransactionMode mode,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) =>
          ChangesPreviewDialog(statements: statements, mode: mode),
    ) ??
    false;

class ChangesPreviewDialog extends StatelessWidget {
  const ChangesPreviewDialog({
    super.key,
    required this.statements,
    required this.mode,
  });

  final List<String> statements;
  final TransactionMode mode;

  String get _script => statements.map((s) => '$s;').join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Pending changes'),
      content: SizedBox(
        width: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(switch (mode) {
              TransactionMode.auto =>
                '${statements.length} statements, written in one '
                    'transaction and committed.',
              TransactionMode.manual =>
                '${statements.length} statements, written into the open '
                    'transaction; commit or roll it back later.',
            }, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: SelectableText(
                    _script,
                    style: TextStyle(fontFamily: AppFonts.of(context).code),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: _script)),
          child: const Text('Copy'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
