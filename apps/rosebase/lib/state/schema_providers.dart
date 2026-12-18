import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/form_design.dart';
import '../drivers/macro.dart';
import '../drivers/routine_parameters.dart';
import '../drivers/schema.dart';
import '../drivers/structure/table_structure.dart';
import 'connection_providers.dart';
import 'profiles.dart';
import 'schema_index.dart';

/// A connection per profile for reading the schema, separate from the
/// query tabs' connections: a connection runs one query at a time, and the
/// tree must not wait for a long query. Closed when no part of the tree
/// needs it.
final schemaConnectionProvider = FutureProvider.autoDispose
    .family<DatabaseConnection, ProfileId>((ref, profileId) async {
      final profile = ref
          .read(profilesProvider)
          .firstWhere((p) => p.id == profileId);
      final watch = Stopwatch()..start();
      final opening = ref.read(connectionOpenerProvider)(profile);
      // Registered before the wait: the provider may be released while the
      // connection opens, and the connection must still be closed.
      ref.onDispose(
        () => unawaited(opening.then((c) => c.close(), onError: (Object _) {})),
      );
      final connection = await opening;
      _logSlow('${profile.name}: connect', watch);
      // The tree's next read connects again instead of failing for good.
      unawaited(
        connection.lost.then((_) {
          if (ref.mounted) ref.invalidateSelf();
        }),
      );
      return connection;
    });

/// Reads the schema over one connection, one request at a time: the tree
/// and completion ask concurrently, and a connection runs one query at a
/// time.
class SchemaReader(final DatabaseConnection _connection) {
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

  Future<List<IncomingReference>> referencesTo(String name, {String? schema}) =>
      _serial(
        'references to $schema.$name',
        () => _connection.referencesTo(name, schema: schema),
      );

  /// The parameters of the routines of [schema] ([readRoutineParameters]).
  Future<Map<String, List<List<String>>>> routineParameters({String? schema}) =>
      _serial(
        'routine parameters of $schema',
        () => readRoutineParameters(_connection, schema: schema),
      );

  Future<String> tableDdl(String name, {String? schema}) => _serial(
    'DDL of $schema.$name',
    () => _connection.tableDdl(name, schema: schema),
  );

  /// Named macro [name]; null when there is none or no macros at all.
  Future<Macro?> macro(String name) => _serial(
    'macro $name',
    () async => switch (_connection) {
      final FormSource forms => forms.macro(name),
      _ => null,
    },
  );

  /// VBA module [name]; null when there is none or no VBA at all.
  Future<VbaModule?> module(String name) => _serial(
    'module $name',
    () async => switch (_connection) {
      final FormSource forms => forms.module(name),
      _ => null,
    },
  );

  /// The statement routine [name] runs, to open in a console: an Access
  /// file's action query; null where the database does not give one.
  Future<String?> routineSource(String name) => _serial(
    'routine $name',
    () async => switch (_connection) {
      final FormSource forms => forms.actionQuery(name),
      _ => null,
    },
  );

  /// The design of report [name]; only a [FormSource] has reports.
  Future<FormDesign> reportDesign(String name) => _serial(
    'report $name',
    () => switch (_connection) {
      final FormSource forms => forms.reportDesign(name),
      _ => throw SqlException('${_connection.name} has no reports'),
    },
  );

  /// The design of form [name]; only a [FormSource] has forms.
  Future<FormDesign> formDesign(String name) => _serial(
    'form $name',
    () => switch (_connection) {
      final FormSource forms => forms.formDesign(name),
      _ => throw SqlException('${_connection.name} has no forms'),
    },
  );
}

final schemaReaderProvider = FutureProvider.autoDispose
    .family<SchemaReader, ProfileId>(
      (ref, profileId) async => SchemaReader(
        await ref.watch(schemaConnectionProvider(profileId).future),
      ),
    );

/// What is to be read again: everything of a profile, of one of its schemas
/// (null for a database without schemas), or of one table.
typedef SchemaScope = ({
  ProfileId profileId,
  ({String? name})? schema,
  String? table,
});

/// Asks for a part of the schema to be read again, over the same
/// connection. What is shown of it follows; the rest stays unread.
final schemaRefreshProvider = NotifierProvider<SchemaRefresh, SchemaScope?>(
  SchemaRefresh.new,
);

class SchemaRefresh() extends Notifier<SchemaScope?> {
  @override
  SchemaScope? build() => null;

  /// The same scope twice is two requests.
  @override
  bool updateShouldNotify(SchemaScope? previous, SchemaScope? next) => true;

  void profile(ProfileId profileId) =>
      state = (profileId: profileId, schema: null, table: null);

  void schema(ProfileId profileId, String? schema) =>
      state = (profileId: profileId, schema: (name: schema), table: null);

  void table(ProfileId profileId, SchemaObject object) => state = (
    profileId: profileId,
    schema: (name: object.schema),
    table: object.name,
  );
}

/// Reads the provider of [ref] again when [covers] its part of the schema.
/// Invalidated rather than rebuilt by a dependency, it shows what it had
/// meanwhile.
void _followRefresh(Ref ref, bool Function(SchemaScope scope) covers) =>
    ref.listen(schemaRefreshProvider, (_, scope) {
      if (scope != null && covers(scope)) ref.invalidateSelf();
    });

void _followTableRefresh(
  Ref ref,
  ({ProfileId profileId, String? schema, String table}) key,
) => _followRefresh(
  ref,
  (scope) =>
      scope.profileId == key.profileId &&
      (scope.schema == null || scope.schema == (name: key.schema)) &&
      (scope.table == null || scope.table == key.table),
);

/// Schemas of a profile; empty for databases without schemas.
final schemasProvider = FutureProvider.autoDispose
    .family<List<String>, ProfileId>((ref, profileId) async {
      _followRefresh(
        ref,
        (scope) => scope.profileId == profileId && scope.schema == null,
      );
      final reader = await ref.watch(schemaReaderProvider(profileId).future);
      return reader.listSchemas();
    });

/// Tables and views of a profile's schema (or of the whole database).
final schemaObjectsProvider = FutureProvider.autoDispose
    .family<List<SchemaObject>, ({ProfileId profileId, String? schema})>((
      ref,
      key,
    ) async {
      _followRefresh(
        ref,
        (scope) =>
            scope.profileId == key.profileId &&
            scope.table == null &&
            (scope.schema == null || scope.schema == (name: key.schema)),
      );
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      final objects = await reader.listObjects(schema: key.schema);
      if (ref.mounted) {
        ref
            .read(schemaIndexProvider.notifier)
            .recordObjects(key.profileId, key.schema, objects);
      }
      return objects;
    });

/// Columns and indexes of a table or view.
final tableDetailsProvider = FutureProvider.autoDispose
    .family<
      TableDetails,
      ({ProfileId profileId, String? schema, String table})
    >((ref, key) async {
      _followTableRefresh(ref, key);
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      final details = await reader.describeTable(key.table, schema: key.schema);
      if (ref.mounted) {
        ref.read(schemaIndexProvider.notifier).recordColumns(key.profileId, (
          schema: key.schema,
          table: key.table,
        ), details.columns);
      }
      return details;
    });

/// A table's definition: its keys and foreign keys as well as its columns.
final tableStructureProvider = FutureProvider.autoDispose
    .family<
      TableStructure,
      ({ProfileId profileId, String? schema, String table})
    >((ref, key) async {
      _followTableRefresh(ref, key);
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.tableStructure(key.table, schema: key.schema);
    });

/// The foreign keys of other tables that point at a table.
final incomingReferencesProvider = FutureProvider.autoDispose
    .family<
      List<IncomingReference>,
      ({ProfileId profileId, String? schema, String table})
    >((ref, key) async {
      // The keys belong to the referencing tables: a refresh of any table
      // of the schema reads them again.
      _followRefresh(
        ref,
        (scope) =>
            scope.profileId == key.profileId &&
            (scope.schema == null || scope.schema == (name: key.schema)),
      );
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.referencesTo(key.table, schema: key.schema);
    });

/// The design of a form of a data source's file.
final formDesignProvider = FutureProvider.autoDispose
    .family<FormDesign, ({ProfileId profileId, String form})>((ref, key) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.formDesign(key.form);
    });

/// A VBA module of a data source's file; null when there is none.
final vbaModuleProvider = FutureProvider.autoDispose
    .family<VbaModule?, ({ProfileId profileId, String module})>((
      ref,
      key,
    ) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.module(key.module);
    });

/// Where VBA procedure `procedure` is and its code: in `module`, or in the
/// first module that has it for null; null when none has.
final vbaProcedureProvider = FutureProvider.autoDispose
    .family<
      ({String module, String code})?,
      ({ProfileId profileId, String? module, String procedure})
    >((ref, key) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      final names = key.module != null
          ? [key.module!]
          : [
              for (final o in await reader.listObjects())
                if (o.kind == .module) o.name,
            ];
      for (final name in names) {
        final module = await reader.module(name);
        if (module == null) continue;
        if (vbaProcedure(module.source, key.procedure) case final code?) {
          return (module: module.name, code: code);
        }
      }
      return null;
    });

/// The design of a report of a data source's file.
final reportDesignProvider = FutureProvider.autoDispose
    .family<FormDesign, ({ProfileId profileId, String report})>((
      ref,
      key,
    ) async {
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.reportDesign(key.report);
    });

/// The statements that create a table or view.
final tableDdlProvider = FutureProvider.autoDispose
    .family<String, ({ProfileId profileId, String? schema, String table})>((
      ref,
      key,
    ) async {
      _followTableRefresh(ref, key);
      final reader = await ref.watch(
        schemaReaderProvider(key.profileId).future,
      );
      return reader.tableDdl(key.table, schema: key.schema);
    });

/// The schemas the tree shows for `profileId`, its default one first;
/// empty for databases without schemas, null until they are read.
final visibleSchemasProvider = Provider.autoDispose
    .family<List<String>?, ProfileId>((ref, profileId) {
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

/// Whether the tree shows more than one schema of `profileId`: only then
/// does a table's name need its schema to be told apart. Until the schemas
/// are read, the profile's choice decides.
final showsSeveralSchemasProvider = Provider.autoDispose
    .family<bool, ProfileId>((ref, profileId) {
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
