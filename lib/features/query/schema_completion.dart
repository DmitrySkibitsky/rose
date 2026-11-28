import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../drivers/connection_profile.dart';
import '../../state/schema_providers.dart';
import '../editor/sql_completion.dart';

/// Completion data for a console: the tables of the profile's default
/// schema, and columns loaded as statements mention their tables.
class SchemaCompletionSource implements CompletionSource {
  SchemaCompletionSource(this._ref, this.profile);

  final WidgetRef _ref;
  final ConnectionProfile profile;

  final Map<String, List<({String name, String type})>> _columns = {};
  final Set<String> _loading = {};

  @override
  List<String> tables = const [];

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
