import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/database_connection.dart';
import '../drivers/schema.dart';
import '../drivers/structure/table_structure.dart';
import 'connection_providers.dart';
import 'profiles.dart';

/// A connection per profile for reading the schema, separate from the
/// query tabs' connections: a connection runs one query at a time, and the
/// tree must not wait for a long query. Closed when no part of the tree
/// needs it.
final schemaConnectionProvider = FutureProvider.autoDispose
    .family<DatabaseConnection, String>((ref, profileId) async {
      final profile = ref
          .read(profilesProvider)
          .firstWhere((p) => p.id == profileId);
      final watch = Stopwatch()..start();
      final connection = await ref.read(connectionOpenerProvider)(profile);
      _logSlow('${profile.name}: connect', watch);
      ref.onDispose(connection.close);
      return connection;
    });

/// Reads the schema over one connection, one request at a time: the tree
/// and completion ask concurrently, and a connection runs one query at a
/// time.
class SchemaReader {
  SchemaReader(this._connection);

  final DatabaseConnection _connection;
  Future<void> _last = Future.value();

  Future<T> _serial<T>(String what, Future<T> Function() task) {
    final queued = Stopwatch()..start();
    final result = _last.then((_) {
      final running = Stopwatch()..start();
      return task().whenComplete(
        () => _logSlow(
          '${_connection.name}: $what (queued ${queued.elapsedMilliseconds - running.elapsedMilliseconds} ms)',
          running,
        ),
      );
    });
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<String>> listSchemas() =>
      _serial('list schemas', _connection.listSchemas);

  Future<List<SchemaObject>> listObjects({String? schema}) => _serial(
    'list objects of $schema',
    () => _connection.listObjects(schema: schema),
  );

  Future<TableDetails> describeTable(String name, {String? schema}) => _serial(
    'describe $schema.$name',
    () => _connection.describeTable(name, schema: schema),
  );

  Future<TableStructure> tableStructure(String name, {String? schema}) =>
      _serial(
        'structure of $schema.$name',
        () => _connection.tableStructure(name, schema: schema),
      );

  Future<String> tableDdl(String name, {String? schema}) => _serial(
    'DDL of $schema.$name',
    () => _connection.tableDdl(name, schema: schema),
  );
}

final schemaReaderProvider = FutureProvider.autoDispose
    .family<SchemaReader, String>(
      (ref, profileId) async => SchemaReader(
        await ref.watch(schemaConnectionProvider(profileId).future),
      ),
    );

/// Schemas of a profile; empty for databases without schemas.
final schemasProvider = FutureProvider.autoDispose.family<List<String>, String>(
  (ref, profileId) async {
    final reader = await ref.watch(schemaReaderProvider(profileId).future);
    return reader.listSchemas();
  },
);

/// Tables and views of a profile's schema (or of the whole database).
final schemaObjectsProvider = FutureProvider.autoDispose
    .family<List<SchemaObject>, ({String profileId, String? schema})>((
      ref,
      key,
    ) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.listObjects(schema: key.schema);
    });

/// Columns and indexes of a table or view.
final tableDetailsProvider = FutureProvider.autoDispose
    .family<TableDetails, ({String profileId, String? schema, String table})>((
      ref,
      key,
    ) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.describeTable(key.table, schema: key.schema);
    });

/// The statements that create a table or view.
final tableDdlProvider = FutureProvider.autoDispose
    .family<String, ({String profileId, String? schema, String table})>((
      ref,
      key,
    ) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.tableDdl(key.table, schema: key.schema);
    });

/// The schemas the tree shows for [profileId], its default one first;
/// empty for databases without schemas, null until they are read.
final visibleSchemasProvider = Provider.autoDispose
    .family<List<String>?, String>((ref, profileId) {
      final profile = ref.watch(
        profilesProvider.select(
          (profiles) => profiles.where((p) => p.id == profileId).firstOrNull,
        ),
      );
      return switch ((profile, ref.watch(schemasProvider(profileId)))) {
        (final profile?, AsyncData(:final value)) => profile.visibleSchemas(
          profile.schemaChoices(value),
        ),
        _ => null,
      };
    });

/// Whether the tree shows more than one schema of [profileId]: only then
/// does a table's name need its schema to be told apart. Until the schemas
/// are read, the profile's choice decides.
final showsSeveralSchemasProvider = Provider.autoDispose.family<bool, String>((
  ref,
  profileId,
) {
  final profile = ref.watch(
    profilesProvider.select(
      (profiles) => profiles.where((p) => p.id == profileId).firstOrNull,
    ),
  );
  if (profile == null) return false;
  return switch (ref.watch(visibleSchemasProvider(profileId))) {
    final visible? => visible.length > 1,
    null => switch (profile.shownSchemas) {
      null => profile.defaultSchema == null,
      final shown => {...shown, ?profile.defaultSchema}.length > 1,
    },
  };
});

/// In debug builds, names a schema request that took long enough to notice:
/// the tree and completion wait for these.
void _logSlow(String what, Stopwatch watch) {
  if (kDebugMode && watch.elapsedMilliseconds >= 200) {
    debugPrint('slow schema read: $what took ${watch.elapsedMilliseconds} ms');
  }
}
