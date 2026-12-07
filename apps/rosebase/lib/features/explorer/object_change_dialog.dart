import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/confirm_dialog.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/object_change.dart';
import '../editor/sql_highlight.dart';

/// Asks to confirm [change], showing the statement that makes it, and runs
/// it.
Future<void> showObjectChangeDialog(
  BuildContext context, {
  required ConnectionProfile profile,
  required SchemaObject object,
  required ObjectChange change,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _ObjectChangeDialog(profile: profile, object: object, change: change),
);

class _ObjectChangeDialog extends ConsumerStatefulWidget {
  const _ObjectChangeDialog({
    required this.profile,
    required this.object,
    required this.change,
  });

  final ConnectionProfile profile;
  final SchemaObject object;
  final ObjectChange change;

  @override
  ConsumerState<_ObjectChangeDialog> createState() =>
      _ObjectChangeDialogState();
}

class _ObjectChangeDialogState extends ConsumerState<_ObjectChangeDialog> {
  bool _cascade = false;

  ObjectChangeNotifier get _runner => ref.read(objectChangeProvider.notifier);

  Future<void> _run() async {
    final made = await _runner.run(
      widget.profile,
      widget.object,
      widget.change,
      cascade: _cascade,
    );
    if (made && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final (:running, :error) = ref.watch(objectChangeProvider);
    final dialect = widget.profile.driver.structure;
    final name = widget.object.name;
    final isView = widget.object.kind == SchemaObjectKind.view;
    final (title, warning, cascadeLabel, confirm) = switch (widget.change) {
      ObjectChange.drop => (
        isView ? l.dropViewTitle(name) : l.dropTableTitle(name),
        isView ? l.dropViewWarning : l.dropTableWarning,
        l.dropCascade,
        l.dropConfirm,
      ),
      ObjectChange.truncate => (
        l.truncateTitle(name),
        l.truncateWarning,
        l.truncateCascade,
        l.truncateConfirm,
      ),
    };
    final sql = dialect.script([
      dialect.change(widget.object, widget.change, cascade: _cascade),
    ]);
    return ConfirmDialog(
      title: title,
      warning: warning,
      confirmLabel: confirm,
      onConfirm: _run,
      running: running,
      onStop: _runner.cancel,
      error: error,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText.rich(
            highlightSql(
              context,
              widget.profile.driver,
              sql,
              style: TextStyle(
                fontFamily: AppFonts.of(context).code,
                fontSize: theme.textTheme.bodyMedium?.fontSize,
                height: 1.4,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (dialect.has(StructureFeature.cascade)) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _cascade,
              onChanged: running
                  ? null
                  : (v) => setState(() => _cascade = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(cascadeLabel, style: theme.textTheme.bodyMedium),
            ),
          ],
        ],
      ),
    );
  }
}
