import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../l10n/l10n.dart';
import '../../state/object_change.dart';
import '../../state/profiles.dart';
import '../editor/sql_highlight.dart';

/// Asks to confirm [change] to [targets], all tables and views or all
/// schemas, showing the statements that make it, and runs them.
Future<void> showObjectChangeDialog(
  BuildContext context, {
  required ConnectionProfile profile,
  required List<ChangeTarget> targets,
  required ObjectChange change,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _ObjectChangeDialog(profile: profile, targets: targets, change: change),
);

class const _ObjectChangeDialog({
  required final ConnectionProfile profile,
  required final List<ChangeTarget> targets,
  required final ObjectChange change,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ObjectChangeDialog> createState() =>
      _ObjectChangeDialogState();
}

class _ObjectChangeDialogState() extends ConsumerState<_ObjectChangeDialog> {
  bool _cascade = false;

  /// What the change is still to be made to.
  late List<ChangeTarget> _left = widget.targets;

  ObjectChangeNotifier get _runner => ref.read(objectChangeProvider.notifier);

  Future<void> _run() async {
    final made = await _runner.run(
      // As it is now: an earlier try may have dropped its default database.
      ref
          .read(profilesProvider)
          .firstWhere(
            (p) => p.id == widget.profile.id,
            orElse: () => widget.profile,
          ),
      _left,
      widget.change,
      cascade: _cascade,
    );
    if (!mounted) return;
    final left = [..._left.where((t) => !made.contains(t))];
    if (left.isEmpty) {
      Navigator.of(context).pop();
    } else {
      setState(() => _left = left);
    }
  }

  /// The question, what is lost, and what CASCADE adds.
  (String title, String warning, String cascade) _words(AppLocalizations l) =>
      switch (_left) {
        [final target] => _wordsForOne(l, target),
        final several => _wordsForSeveral(l, several),
      };

  (String, String, String) _wordsForOne(
    AppLocalizations l,
    ChangeTarget target,
  ) => switch (target) {
    ObjectTarget(:final object) when widget.change == .truncate => (
      l.truncateTitle(object.name),
      l.truncateWarning,
      l.truncateCascade,
    ),
    ObjectTarget(:final object) when object.kind == .view => (
      l.dropViewTitle(object.name),
      l.dropViewWarning,
      l.dropCascade,
    ),
    ObjectTarget(:final object) => (
      l.dropTableTitle(object.name),
      l.dropTableWarning,
      l.dropCascade,
    ),
    SchemaTarget(:final name) => switch (widget.profile.driver.schemaNoun) {
      .schemas => (
        l.dropSchemaTitle(name),
        l.dropSchemaWarning,
        l.dropSchemaCascade,
      ),
      .databases => (
        l.dropDatabaseTitle(name),
        _withDefault(l, l.dropDatabaseWarning),
        l.dropSchemaCascade,
      ),
    },
  };

  (String, String, String) _wordsForSeveral(
    AppLocalizations l,
    List<ChangeTarget> targets,
  ) {
    final count = targets.length;
    if (widget.change == .truncate) {
      return (
        l.truncateTablesTitle(count),
        l.truncateSeveralWarning,
        l.truncateCascade,
      );
    }
    final kinds = {
      for (final target in targets)
        if (target case ObjectTarget(:final object)) object.kind,
    };
    if (kinds.isEmpty) {
      return (
        switch (widget.profile.driver.schemaNoun) {
          .schemas => l.dropSchemasTitle(count),
          .databases => l.dropDatabasesTitle(count),
        },
        _withDefault(l, l.dropSeveralWarning),
        l.dropSchemaCascade,
      );
    }
    return (
      kinds.length > 1
          ? l.dropTablesAndViewsTitle(count)
          : kinds.single == .view
          ? l.dropViewsTitle(count)
          : l.dropTablesTitle(count),
      l.dropSeveralWarning,
      l.dropCascade,
    );
  }

  /// [warning], and that the data source loses its default database when
  /// that is among what is dropped.
  String _withDefault(AppLocalizations l, String warning) {
    final name = widget.profile.defaultSchema;
    return name != null && _left.contains(SchemaTarget(name))
        ? '$warning ${l.dropDefaultDatabaseWarning(name)}'
        : warning;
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
        _left,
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
          if (_left.length < widget.targets.length) ...[
            Alert(
              kind: .info,
              message: l.changePartlyMade(
                widget.targets.length - _left.length,
                widget.targets.length,
              ),
            ),
            const SizedBox(height: 8),
          ],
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
