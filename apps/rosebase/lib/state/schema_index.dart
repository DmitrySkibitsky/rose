import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/schema.dart';

/// What the schema of a data source has shown so far in this session.
final class const SourceIndex({
  /// The tables, views and routines of each schema read (null for a
  /// database without schemas).
  final Map<String?, List<SchemaObject>> objects = const {},

  /// The columns of each table or view read.
  final Map<({String? schema, String table}), List<ColumnInfo>> columns =
      const {},
}) {}

/// The schemas read so far, per data source, kept for a search that must
/// not read any itself: the global search never connects to a data source
/// (`docs/architecture/004-interface.md#global-search`). The schema
/// providers record what they read; a read again replaces it.
final schemaIndexProvider =
    NotifierProvider<SchemaIndex, Map<ProfileId, SourceIndex>>(SchemaIndex.new);

class SchemaIndex() extends Notifier<Map<ProfileId, SourceIndex>> {
  @override
  Map<ProfileId, SourceIndex> build() => const {};

  void recordObjects(
    ProfileId profileId,
    String? schema,
    List<SchemaObject> objects,
  ) {
    final source = state[profileId] ?? const SourceIndex();
    state = {
      ...state,
      profileId: SourceIndex(
        objects: {...source.objects, schema: objects},
        columns: source.columns,
      ),
    };
  }

  /// Forgets [schema], which is gone.
  void forgetSchema(ProfileId profileId, String schema) {
    final source = state[profileId];
    if (source == null) return;
    state = {
      ...state,
      profileId: SourceIndex(
        objects: {
          for (final MapEntry(:key, :value) in source.objects.entries)
            if (key != schema) key: value,
        },
        columns: {
          for (final MapEntry(:key, :value) in source.columns.entries)
            if (key.schema != schema) key: value,
        },
      ),
    };
  }

  void recordColumns(
    ProfileId profileId,
    ({String? schema, String table}) table,
    List<ColumnInfo> columns,
  ) {
    final source = state[profileId] ?? const SourceIndex();
    state = {
      ...state,
      profileId: SourceIndex(
        objects: source.objects,
        columns: {...source.columns, table: columns},
      ),
    };
  }
}
