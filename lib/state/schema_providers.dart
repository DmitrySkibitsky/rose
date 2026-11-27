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

/// Schemas of a profile; empty for databases without schemas.
final schemasProvider = FutureProvider.autoDispose.family<List<String>, String>(
  (ref, profileId) async {
    final connection = await ref.watch(
      schemaConnectionProvider(profileId).future,
    );
    return connection.listSchemas();
  },
);

/// Tables and views of a profile's schema (or of the whole database).
final schemaObjectsProvider = FutureProvider.autoDispose
    .family<List<SchemaObject>, ({String profileId, String? schema})>((
      ref,
      key,
    ) async {
      final connection = await ref.watch(
        schemaConnectionProvider(key.profileId).future,
      );
      return connection.listObjects(schema: key.schema);
    });

/// Columns and indexes of a table or view.
final tableDetailsProvider = FutureProvider.autoDispose
    .family<TableDetails, ({String profileId, String? schema, String table})>((
      ref,
      key,
    ) async {
      final connection = await ref.watch(
        schemaConnectionProvider(key.profileId).future,
      );
      return connection.describeTable(key.table, schema: key.schema);
    });
