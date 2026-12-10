import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/object_change.dart';
import '../editor/sql_highlight.dart';

/// Asks to confirm [change], showing the statement that makes it, and runs
/// it.
Future<void> showObjectChangeDialog(
  BuildContext context, {
  required ConnectionProfile profile,
  required ChangeTarget target,
  required ObjectChange change,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _ObjectChangeDialog(profile: profile, target: target, change: change),
);

class const _ObjectChangeDialog({
  required final ConnectionProfile profile,
  required final ChangeTarget target,
  required final ObjectChange change,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ObjectChangeDialog> createState() =>
      _ObjectChangeDialogState();
}

class _ObjectChangeDialogState() extends ConsumerState<_ObjectChangeDialog> {
  bool _cascade = false;

  ObjectChangeNotifier get _runner => ref.read(objectChangeProvider.notifier);

  Future<void> _run() async {
    final made = await _runner.run(
      widget.profile,
      [widget.target],
      widget.change,
      cascade: _cascade,
    );
    if (made.isNotEmpty && mounted) Navigator.of(context).pop();
  }

  /// The question, what is lost, and what CASCADE adds.
  (String title, String warning, String cascade) _words(AppLocalizations l) {
    switch (widget.target) {
      case ObjectTarget(:final object) when widget.change == .truncate:
        return (
          l.truncateTitle(object.name),
          l.truncateWarning,
          l.truncateCascade,
        );
      case ObjectTarget(:final object) when object.kind == .view:
        return (l.dropViewTitle(object.name), l.dropViewWarning, l.dropCascade);
      case ObjectTarget(:final object):
        return (
          l.dropTableTitle(object.name),
          l.dropTableWarning,
          l.dropCascade,
        );
      case SchemaTarget(:final name):
        return switch (widget.profile.driver.schemaNoun) {
          .schemas => (
            l.dropSchemaTitle(name),
            l.dropSchemaWarning,
            l.dropSchemaCascade,
          ),
          .databases => (
            l.dropDatabaseTitle(name),
            name == widget.profile.defaultSchema
                ? '${l.dropDatabaseWarning} ${l.dropDefaultDatabaseWarning(name)}'
                : l.dropDatabaseWarning,
            l.dropSchemaCascade,
          ),
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final (:running, :error) = ref.watch(objectChangeProvider);
    final dialect = widget.profile.driver.structure;
    final (title, warning, cascadeLabel) = _words(l);
    final sql = dialect.script([
      for (final (sql: sql, targets: _) in dialect.changes(
        [widget.target],
        widget.change,
        cascade: _cascade,
      ))
        sql,
    ]);
    return ConfirmDialog(
      title: title,
      warning: warning,
      confirmLabel: switch (widget.change) {
        .drop => l.dropConfirm,
        .truncate => l.truncateConfirm,
      },
      onConfirm: _run,
      running: running,
      onStop: _runner.cancel,
      error: error,
      content: Column(
        crossAxisAlignment: .stretch,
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
          if (dialect.has(.cascade)) ...[
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _cascade,
              onChanged: running
                  ? null
                  : (v) => setState(() => _cascade = v ?? false),
              controlAffinity: .leading,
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
