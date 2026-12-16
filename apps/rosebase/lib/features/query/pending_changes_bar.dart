import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import 'rows_toolbar.dart';

/// The band over the rows while a table tab has changes not written yet:
/// how many and of what kind, and the buttons that show their statements,
/// revert them and submit them. Nothing while there are none.
class const PendingChangesBar(final RowsEditing editing, {super.key})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = editing.state;
    final edits = state.table?.edits;
    if (edits == null || edits.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final shades = Shades.of(context);
    final text = Theme.of(context).textTheme.bodyMedium;
    final keymap = ref.watch(keymapProvider);
    final idle = !state.busy;
    final cells = edits.updated.values.fold(0, (n, row) => n + row.length);
    final detail = [
      if (cells > 0) l.pendingCells(cells),
      if (edits.inserted.isNotEmpty) l.pendingAddedRows(edits.inserted.length),
      if (edits.deleted.isNotEmpty) l.pendingDeletedRows(edits.deleted.length),
    ].join(' · ');
    final submitKeys = keymap.primary(DbCommand.runQuery)?.label;
    final small = Theme.of(context).textTheme.bodySmall;
    final compact = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10),
      ),
      textStyle: WidgetStatePropertyAll(small),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: shades.warningSoft,
        border: Border(bottom: BorderSide(color: shades.line)),
      ),
      child: Row(
        spacing: 8,
        children: [
          StatusDot(shades.warning),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: l.pendingChanges(edits.count),
                    style: const TextStyle(fontWeight: .w600),
                  ),
                  TextSpan(
                    text: '  ·  $detail',
                    style: TextStyle(color: shades.secondary),
                  ),
                ],
              ),
              style: text,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          OutlinedButton(
            style: compact,
            onPressed: idle ? editing.onPreview : null,
            child: Text(l.showSqlButton),
          ),
          OutlinedButton(
            style: compact,
            onPressed: idle ? editing.onRevert : null,
            child: Text(l.revertButton),
          ),
          FilledButton(
            style: compact,
            onPressed: idle ? editing.onSubmit : null,
            child: Row(
              mainAxisSize: .min,
              spacing: 6,
              children: [
                Text(l.submitTooltip),
                if (submitKeys != null)
                  Opacity(opacity: 0.75, child: Text(submitKeys)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
