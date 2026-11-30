import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../state/schema_providers.dart';
import '../editor/sql_completion.dart';

/// Completion data for a console: the tables of the profile's default
/// schema, the schemas the tree shows with their tables, and columns
/// loaded as statements mention their tables.
class SchemaCompletionSource implements CompletionSource {
  SchemaCompletionSource(this._ref, this.profile);

  final WidgetRef _ref;
  final ConnectionProfile profile;

  final Map<String, List<({String name, String type})>> _columns = {};
  final Set<String> _loading = {};

  @override
  List<String> tables = const [];

  List<String> _schemas = const [];

  /// The tables of each schema, read by the same providers as the tree's,
  /// so that both share them and a refresh of the tree reaches completion.
  final Map<String, ProviderSubscription<AsyncValue<List<SchemaObject>>>>
  _schemaObjects = {};

  @override
  List<String> get schemas => _schemas;

  /// Sets the schemas to offer; their tables start loading at once, so that
  /// `schema.` lists them as soon as the dot is typed.
  set schemas(List<String> schemas) {
    _schemas = schemas;
    _schemaObjects.removeWhere((schema, subscription) {
      if (schemas.contains(schema)) return false;
      subscription.close();
      return true;
    });
    for (final schema in schemas) {
      _schemaObjects[schema] ??= _ref.listenManual(
        schemaObjectsProvider((profileId: profile.id, schema: schema)),
        (_, _) {},
      );
    }
  }

  @override
  List<String>? tablesIn(String schema) =>
      switch (_schemaObjects[schema]?.read()) {
        AsyncData(:final value) => [
          for (final o in value)
            if (o.kind != SchemaObjectKind.routine) o.name,
        ],
        AsyncError() => const [],
        _ => null,
      };

  void dispose() {
    for (final subscription in _schemaObjects.values) {
      subscription.close();
    }
    _schemaObjects.clear();
  }

  /// The schema unqualified names resolve in.
  String? get defaultSchema => switch (profile.driver) {
    DriverKind.sqlite => null,
    DriverKind.postgres => profile.searchPath ?? 'public',
    DriverKind.mariadb => profile.database,
  };

  @override
  List<({String name, String type})>? columnsOf(String table) {
    final key = table.toLowerCase();
    final cached = _columns[key];
    if (cached != null || !_loading.add(key)) return cached;
    final dot = table.lastIndexOf('.');
    final schema = dot < 0 ? defaultSchema : table.substring(0, dot);
    final name = dot < 0 ? table : table.substring(dot + 1);
    _ref
        .read(schemaReaderProvider(profile.id).future)
        .then((reader) => reader.describeTable(name, schema: schema))
        .then(
          (details) => _columns[key] = [
            for (final c in details.columns)
              (name: c.name, type: c.declaredType),
          ],
          // An unknown table simply has no columns to offer.
          onError: (Object _) => _columns[key] = const [],
        )
        .whenComplete(() => _loading.remove(key));
    return null;
  }
}
