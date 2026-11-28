import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/file_dialogs.dart';
import '../../core/table_export.dart';
import '../../state/query_tab.dart';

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
  final path = await ref.read(saveFileChooserProvider)(
    suggestedName: '$name.${format.extension}',
    label: format.label,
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
    messenger.showSnackBar(
      SnackBar(content: Text('Cannot save: ${e.message}')),
    );
    return;
  } finally {
    await sink.close();
  }
  messenger.showSnackBar(
    SnackBar(content: Text('Saved ${table.rowCount} rows to $path')),
  );
}

/// A download button that offers the [ExportFormat]s.
class ExportButton extends StatelessWidget {
  const ExportButton({super.key, required this.onExport, this.enabled = true});

  final ValueChanged<ExportFormat> onExport;
  final bool enabled;

  @override
  Widget build(BuildContext context) => PopupMenuButton<ExportFormat>(
    tooltip: 'Export',
    enabled: enabled,
    iconSize: 18,
    icon: const Icon(Icons.download),
    onSelected: onExport,
    itemBuilder: (_) => [
      for (final f in ExportFormat.values)
        PopupMenuItem(
          value: f,
          height: UiFont.of(context).scale(32),
          child: Text(f.label),
        ),
    ],
  );
}
