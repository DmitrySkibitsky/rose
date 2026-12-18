import 'database_connection.dart';
import 'query_all.dart';

/// The parameter names of the routines of [schema] (the session's when
/// null), by routine name in lower case: a list for each routine of that
/// name, as overloads and a function and a procedure can share one.
Future<Map<String, List<List<String>>>> readRoutineParameters(
  DatabaseConnection connection, {
  String? schema,
}) async {
  final sql = connection.dialect.routineParametersQuery(schema);
  if (sql == null) return const {};
  final rows = await queryAll(connection, sql);
  final byKey = <String, (String, List<String>)>{};
  for (var r = 0; r < rows.rowCount; r++) {
    final routine = byKey[rows.format(r, 0)] ??= (rows.format(r, 1), []);
    routine.$2.add(rows.format(r, 2));
  }
  final byName = <String, List<List<String>>>{};
  for (final (name, parameters) in byKey.values) {
    (byName[name.toLowerCase()] ??= []).add(parameters);
  }
  return byName;
}
