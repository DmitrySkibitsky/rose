import 'dart:async';

import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/drivers/sql_dialect.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';

/// A real connection that is lost when the test says, as on a dropped
/// network: its session ends, so the server rolls back what it left
/// uncommitted, and every later query fails with [error].
final class LosingConnection(final DatabaseConnection _inner)
    implements DatabaseConnection {
  static const error = ConnectionLost('connection lost: by the test');

  /// Statements that lose the connection: before they reach the server,
  /// or once they ran when [after].
  bool Function(String sql)? loseAt;
  bool after = false;

  final _lost = Completer<ConnectionLost>();

  /// Loses the connection now, between queries.
  Future<void> lose() async {
    if (_lost.isCompleted) return;
    _lost.complete(error);
    await _inner.close();
  }

  @override
  Future<ConnectionLost> get lost => _lost.future;

  @override
  Stream<QueryEvent> execute(String sql, {int fetchLimit = defaultFetchLimit}) {
    if (_lost.isCompleted) return Stream.error(error);
    if (!(loseAt?.call(sql) ?? false)) {
      return _inner.execute(sql, fetchLimit: fetchLimit);
    }
    Stream<QueryEvent> lostAt() async* {
      if (after) await _inner.execute(sql).drain<void>();
      await lose();
      throw error;
    }

    return lostAt();
  }

  @override
  String get name => _inner.name;

  @override
  SqlDialect get dialect => _inner.dialect;

  @override
  Future<List<String>> listSchemas() => _inner.listSchemas();

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) =>
      _inner.listObjects(schema: schema);

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) =>
      _inner.describeTable(name, schema: schema);

  @override
  Future<String> tableDdl(String name, {String? schema}) =>
      _inner.tableDdl(name, schema: schema);

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) =>
      _inner.tableStructure(name, schema: schema);

  @override
  Future<List<IncomingReference>> referencesTo(String name, {String? schema}) =>
      _inner.referencesTo(name, schema: schema);

  @override
  void fetchMore({int? limit}) => _inner.fetchMore(limit: limit);

  @override
  void cancel() => _inner.cancel();

  @override
  Future<void> close() => _inner.close();
}
