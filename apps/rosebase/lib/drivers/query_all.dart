import '../core/chunked_table.dart';
import '../core/table_data.dart';
import 'database_connection.dart';

/// Runs [sql] and collects every row: for small internal queries such as
/// reading the schema, never for user queries.
Future<TableData> queryAll(DatabaseConnection connection, String sql) async {
  ChunkedTable? table;
  List<String>? names;
  await for (final event in connection.execute(sql, fetchLimit: 1 << 30)) {
    switch (event) {
      case QueryColumns():
        names = event.names;
      case QueryRows(:final chunk):
        (table ??= ChunkedTable(chunk.columns)).append(chunk);
      case QueryPaused() || QueryStatementFinished() || QueryFinished():
        break;
    }
  }
  return table ??
      ChunkedTable([
        for (final name in names ?? const <String>[])
          ColumnSpec(name: name, kind: ColumnKind.text),
      ]);
}
