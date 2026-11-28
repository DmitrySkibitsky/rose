import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/database_connection.dart';
import '../drivers/schema.dart';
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
      final connection = await ref.read(connectionOpenerProvider)(profile);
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

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _last.then((_) => task());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<String>> listSchemas() => _serial(_connection.listSchemas);

  Future<List<SchemaObject>> listObjects({String? schema}) =>
      _serial(() => _connection.listObjects(schema: schema));

  Future<TableDetails> describeTable(String name, {String? schema}) =>
      _serial(() => _connection.describeTable(name, schema: schema));

  Future<String> tableDdl(String name, {String? schema}) =>
      _serial(() => _connection.tableDdl(name, schema: schema));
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
  return switch (ref.watch(schemasProvider(profileId))) {
    AsyncData(:final value) =>
      profile.visibleSchemas(profile.schemaChoices(value)).length > 1,
    _ => switch (profile.shownSchemas) {
      null => profile.defaultSchema == null,
      final shown => {...shown, ?profile.defaultSchema}.length > 1,
    },
  };
});
