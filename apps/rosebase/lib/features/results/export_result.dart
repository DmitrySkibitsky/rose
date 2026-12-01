import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/choice_menu.dart';

import '../../app/file_dialogs.dart';
import '../../core/table_export.dart';
import '../../l10n/l10n.dart';
import '../../state/query_tab.dart';
import '../../state/workspace.dart';

/// Saves the result of tab [tabId] in a file the user picks. A result
/// paused at its page size is fetched to the end first: an export holds
/// every row. [name] suggests the file name; [insertTable] is the quoted
/// table SQL INSERT statements write into.
Future<void> exportResult(
  BuildContext context,
  WidgetRef ref, {
  required String tabId,
  required String name,
  required ExportFormat format,
  required String insertTable,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final path = await ref.read(saveFileChooserProvider)(
    suggestedName: '$name.${format.extension}',
    label: exportFormatLabel(l, format),
    extension: format.extension,
  );
  // The tab may close while the user picks the file or the rows arrive.
  if (path == null || !context.mounted) return;
  final query = ref.read(queryTabProvider(tabId).notifier);
  await query.fetchAll();
  if (!context.mounted) return;
  final table = ref.read(queryTabProvider(tabId)).table;
  final dialect = query.dialect;
  if (table == null || dialect == null) return;
  final sink = File(path).openWrite();
  try {
    await exportTable(
      table,
      format,
      sink,
      insert: (
        table: insertTable,
        quoteIdentifier: dialect.quoteIdentifier,
        quoteLiteral: dialect.quoteLiteral,
      ),
    );
    await sink.flush();
  } on FileSystemException catch (e) {
    showAlert(messenger, AlertKind.error, l.cannotSave(e.message));
    return;
  } finally {
    await sink.close();
  }
  showAlert(messenger, AlertKind.success, l.savedRows(table.rowCount, path));
}

/// Saves the rows of [tab]: a table's under its name, a console's result
/// as `result`.
Future<void> exportTabResult(
  BuildContext context,
  WidgetRef ref,
  ConnectionTab tab,
  ExportFormat format,
) {
  final dialect = ref.read(queryTabProvider(tab.id).notifier).dialect;
  final (name, insertTable) = switch (tab) {
    TableTab(:final table, :final schema) => (
      table,
      dialect?.qualifiedName(table, schema: schema) ?? table,
    ),
    // A structure tab has no rows; its menu offers no export.
    ConsoleTab() || StructureTab() => (
      'result',
      dialect?.quoteIdentifier('result') ?? 'result',
    ),
  };
  return exportResult(
    context,
    ref,
    tabId: tab.id,
    name: name,
    format: format,
    insertTable: insertTable,
  );
}

String exportFormatLabel(AppLocalizations l, ExportFormat format) =>
    switch (format) {
      ExportFormat.csv => 'CSV',
      ExportFormat.tsv => 'TSV',
      ExportFormat.json => 'JSON',
      ExportFormat.sqlInserts => l.exportSqlInserts,
    };

/// A download button that offers the [ExportFormat]s.
class ExportButton extends StatelessWidget {
  const ExportButton({super.key, required this.onExport, this.enabled = true});

  final ValueChanged<ExportFormat> onExport;
  final bool enabled;

  @override
  Widget build(BuildContext context) => MenuButton<ExportFormat>(
    tooltip: context.l10n.export,
    enabled: enabled,
    icon: const Icon(Icons.download),
    onSelected: onExport,
    choices: () => [
      for (final f in ExportFormat.values)
        Choice(f, exportFormatLabel(context.l10n, f)),
    ],
  );
}
