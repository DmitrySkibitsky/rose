import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/structure/structure_dialect.dart';
import 'connection_providers.dart';
import 'profiles.dart';
import 'schema_index.dart';
import 'schema_providers.dart';
import 'workspace.dart';

typedef ObjectChangeState = ({bool running, String? error});

/// Runs the [ObjectChange] a dialog asks the user to confirm.
final objectChangeProvider =
    NotifierProvider.autoDispose<ObjectChangeNotifier, ObjectChangeState>(
      ObjectChangeNotifier.new,
    );

class ObjectChangeNotifier() extends Notifier<ObjectChangeState> {
  DatabaseConnection? _connection;
  bool _cancelled = false;

  @override
  ObjectChangeState build() => (running: false, error: null);

  /// Makes [change] to [targets] over a connection of its own: it may wait
  /// for a lock, which must not hold up the tree. Returns those it was
  /// made to, which the tabs and the tree then follow; a failure of one
  /// does not stop the others, and the state says why the rest failed.
  Future<List<ChangeTarget>> run(
    ConnectionProfile profile,
    List<ChangeTarget> targets,
    ObjectChange change, {
    bool cascade = false,
  }) async {
    if (state.running) return const [];
    _cancelled = false;
    state = (running: true, error: null);
    DatabaseConnection? connection;
    final made = <ChangeTarget>[];
    final errors = <String>{};
    var lost = false;
    try {
      connection = await ref.read(connectionOpenerProvider)(profile);
      _connection = connection;
      var waiting = profile.driver.structure.changes(
        targets,
        change,
        cascade: cascade,
      );
      while (waiting.isNotEmpty) {
        final failed = <TargetChange>[];
        errors.clear();
        for (final statement in waiting) {
          if (_cancelled || !ref.mounted) break;
          try {
            if (await _execute(connection, statement.sql)) {
              made.addAll(statement.targets);
            }
          } on ConnectionLost {
            rethrow;
          } on SqlException catch (e) {
            failed.add(statement);
            errors.add(e.message);
          }
        }
        // One may have been held back by another that is gone now, such as
        // a table by the foreign key of one dropped after it.
        if (failed.length == waiting.length) break;
        waiting = failed;
      }
    } on SqlException catch (e) {
      lost = e is ConnectionLost;
      errors
        ..clear()
        ..add(e.message);
    } finally {
      _connection = null;
      await connection?.close();
    }
    if (!ref.mounted) return made;
    _follow(profile, made, change, cascade: cascade);
    // The statement it was lost in may have been made.
    if (lost) ref.invalidate(schemasProvider(profile.id));
    if (lost) ref.invalidate(schemaObjectsProvider);
    state = (
      running: false,
      error: errors.isEmpty || _cancelled ? null : errors.join('\n'),
    );
    return made;
  }

  /// Whether [sql] ran to its end, not stopped by [cancel].
  static Future<bool> _execute(
    DatabaseConnection connection,
    String sql,
  ) async {
    var made = false;
    await for (final event in connection.execute(sql)) {
      if (event is QueryFinished) made = !event.cancelled;
    }
    return made;
  }

  /// Stops the statement, such as one waiting for a lock, and runs none
  /// after it.
  void cancel() {
    _cancelled = true;
    _connection?.cancel();
  }

  void _follow(
    ConnectionProfile profile,
    List<ChangeTarget> made,
    ObjectChange change, {
    required bool cascade,
  }) {
    if (made.isEmpty) return;
    final tables = {
      for (final target in made)
        if (target case ObjectTarget(:final object))
          (profileId: profile.id, schema: object.schema, table: object.name),
    };
    switch (change) {
      case .drop:
        final workspace = ref.read(workspaceProvider.notifier);
        tables.forEach(workspace.closeTable);
        for (final schema in {for (final t in tables) t.schema}) {
          ref.invalidate(
            schemaObjectsProvider((profileId: profile.id, schema: schema)),
          );
        }
        _followSchemas(profile, [
          for (final target in made)
            if (target case SchemaTarget(:final name)) name,
        ]);
        // What depended on them may be in any schema.
        if (cascade) ref.invalidate(schemaObjectsProvider);
      case .truncate:
        final emptied = {
          ...tables,
          if (cascade)
            for (final tab
                in ref.read(workspaceProvider).tabs.whereType<TableTab>())
              if (tab.profile.id == profile.id)
                (profileId: profile.id, schema: tab.schema, table: tab.table),
        };
        for (final t in emptied) {
          ref.read(tableWritesProvider(t).notifier).wrote();
        }
    }
  }

  void _followSchemas(ConnectionProfile profile, List<String> dropped) {
    if (dropped.isEmpty) return;
    for (final schema in dropped) {
      ref.read(workspaceProvider.notifier).closeSchema(profile.id, schema);
      ref.read(schemaIndexProvider.notifier).forgetSchema(profile.id, schema);
    }
    if (dropped.contains(profile.defaultSchema)) {
      ref.read(profilesProvider.notifier).clearDatabase(profile.id);
      ref.invalidate(schemaConnectionProvider(profile.id));
    } else {
      ref.invalidate(schemasProvider(profile.id));
    }
  }
}
