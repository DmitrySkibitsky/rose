import 'dart:async';

import 'package:wingbase/core/chunk_builder.dart';
import 'package:wingbase/core/columnar_table.dart';
import 'package:wingbase/drivers/database_connection.dart';
import 'package:wingbase/drivers/schema.dart';
import 'package:wingbase/drivers/sql_dialect.dart';

/// A connection whose query events the test pushes by hand.
class FakeConnection implements DatabaseConnection {
  @override
  String get name => 'fake.sqlite';

  @override
  SqlDialect get dialect => const SqliteDialect();

  List<String> schemas = const [];
  List<SchemaObject> objects = const [];
  Map<String, TableDetails> details = const {};

  var schemaReads = 0;

  @override
  Future<List<String>> listSchemas() async => schemas;

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) async {
    schemaReads++;
    return [
      for (final o in objects)
        if (o.schema == schema) o,
    ];
  }

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async =>
      details[schema == null ? name : '$schema.$name']!;

  StreamController<QueryEvent>? query;
  String? lastSql;
  final fetches = <int?>[];
  var cancels = 0;
  var closed = false;

  @override
  Stream<QueryEvent> execute(String sql, {int fetchLimit = defaultFetchLimit}) {
    lastSql = sql;
    final controller = query = StreamController<QueryEvent>();
    return controller.stream;
  }

  @override
  void fetchMore({int? limit}) => fetches.add(limit);

  @override
  void cancel() => cancels++;

  @override
  Future<void> close() async => closed = true;

  void emit(QueryEvent event) => query!.add(event);

  void fail(SqlError error) => query!
    ..addError(error)
    ..close();

  void finish({int rows = 0, int affected = 0, bool cancelled = false}) =>
      query!
        ..add(
          QueryFinished(
            rows: rows,
            affectedRows: affected,
            statements: 1,
            elapsed: const Duration(milliseconds: 5),
            cancelled: cancelled,
          ),
        )
        ..close();
}

/// A chunk with an integer `id` and a text `name` column.
ColumnarTable people(List<(int, String)> rows) {
  final builder = ResultChunkBuilder(['id', 'name']);
  for (final (id, name) in rows) {
    builder.columns[0].addInt(id);
    builder.columns[1].addText(name);
  }
  return builder.build();
}
