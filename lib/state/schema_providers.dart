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

/// Tables and views of a profile.
final schemaObjectsProvider = FutureProvider.autoDispose
    .family<List<SchemaObject>, String>((ref, profileId) async {
      final connection = await ref.watch(
        schemaConnectionProvider(profileId).future,
      );
      return connection.listObjects();
    });

/// Columns and indexes of a table or view.
final tableDetailsProvider = FutureProvider.autoDispose
    .family<TableDetails, ({String profileId, String table})>((ref, key) async {
      final connection = await ref.watch(
        schemaConnectionProvider(key.profileId).future,
      );
      return connection.describeTable(key.table);
    });
