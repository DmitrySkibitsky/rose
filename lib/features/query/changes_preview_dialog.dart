import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../l10n/l10n.dart';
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
      title: Text(context.l10n.pendingChangesTitle),
      content: SizedBox(
        width: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(switch (mode) {
              TransactionMode.auto => context.l10n.pendingChangesAuto(
                statements.length,
              ),
              TransactionMode.manual => context.l10n.pendingChangesManual(
                statements.length,
              ),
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
          child: Text(context.l10n.copy),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.submit),
        ),
      ],
    );
  }
}
