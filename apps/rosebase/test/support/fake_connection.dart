import 'dart:async';

import 'package:rosebase/core/chunk_builder.dart';
import 'package:rosebase/core/columnar_table.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';

/// A connection whose query events the test pushes by hand.
class FakeConnection() implements DatabaseConnection {
  @override
  String get name => 'fake.sqlite';

  @override
  SqlDialect dialect = const SqliteDialect();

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

  String ddl = '';

  Map<String, TableStructure> structures = const {};

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) async =>
      structures[schema == null ? name : '$schema.$name'] ??
      (throw SqlException('No table named $name'));

  /// The keys of [structures] that point at [name].
  @override
  Future<List<IncomingReference>> referencesTo(
    String name, {
    String? schema,
  }) async => [
    for (final MapEntry(key: path, value: table) in structures.entries)
      if (path.contains('.') ? path.split('.').first : null
          case final String? from)
        for (final key in table.foreignKeys)
          if (key.targetTable == name && (key.targetSchema ?? from) == schema)
            IncomingReference(
              schema: from == schema ? null : from,
              table: table.name,
              key: key,
            ),
  ];

  @override
  Future<String> tableDdl(String name, {String? schema}) async => ddl;

  StreamController<QueryEvent>? query;
  String? lastSql;
  int? lastFetchLimit;

  /// Every statement asked for, in order.
  final executed = <String>[];

  /// Statements it finishes by itself, each changing one row.
  bool Function(String sql)? changesOneRow;

  /// Statements that fail as if the connection was lost.
  bool Function(String sql)? losesAt;

  /// Statements that fail with a [SqlException] of their own.
  bool Function(String sql)? failsAt;
  final fetches = <int?>[];
  var cancels = 0;
  var closed = false;

  @override
  Stream<QueryEvent> execute(String sql, {int fetchLimit = defaultFetchLimit}) {
    lastSql = sql;
    lastFetchLimit = fetchLimit;
    executed.add(sql);
    // The fake is every opener's connection: the statement fails as lost,
    // but [lost] stays for the test to complete, or the tree would open
    // the same lost connection again and again.
    if (_lost.isCompleted || (losesAt?.call(sql) ?? false)) {
      return Stream.error(const ConnectionLost('connection lost'));
    }
    if (failsAt?.call(sql) ?? false) {
      return Stream.error(SqlException('failed: $sql'));
    }
    final controller = StreamController<QueryEvent>();
    if (changesOneRow?.call(sql) ?? false) {
      scheduleMicrotask(() {
        controller.add(
          const QueryFinished(
            rows: 0,
            affectedRows: 1,
            statements: 1,
            elapsed: Duration.zero,
          ),
        );
        unawaited(controller.close());
      });
    } else {
      query = controller;
    }
    return controller.stream;
  }

  @override
  void fetchMore({int? limit}) => fetches.add(limit);

  @override
  void cancel() => cancels++;

  @override
  Future<void> close() async => closed = true;

  final _lost = Completer<ConnectionLost>();

  @override
  Future<ConnectionLost> get lost => _lost.future;

  /// Loses the connection between queries.
  void lose([ConnectionLost error = const ConnectionLost('connection lost')]) =>
      _lost.complete(error);

  void emit(QueryEvent event) => query!.add(event);

  void fail(SqlException error) {
    query!.addError(error);
    unawaited(query!.close());
  }

  void finish({int rows = 0, int affected = 0, bool cancelled = false}) {
    query!.add(
      QueryFinished(
        rows: rows,
        affectedRows: affected,
        statements: 1,
        elapsed: const Duration(milliseconds: 5),
        cancelled: cancelled,
      ),
    );
    unawaited(query!.close());
  }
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
