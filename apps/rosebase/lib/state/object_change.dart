import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/schema.dart';
import '../drivers/structure/structure_dialect.dart';
import 'connection_providers.dart';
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

  /// Makes [change] to [object] over a connection of its own: it may wait
  /// for a lock, which must not hold up the tree. Returns whether it was
  /// made; the tabs and the tree then follow it.
  Future<bool> run(
    ConnectionProfile profile,
    SchemaObject object,
    ObjectChange change, {
    bool cascade = false,
  }) async {
    if (state.running) return false;
    _cancelled = false;
    state = (running: true, error: null);
    DatabaseConnection? connection;
    var made = false;
    String? error;
    try {
      connection = await ref.read(connectionOpenerProvider)(profile);
      if (!_cancelled && ref.mounted) {
        _connection = connection;
        final sql = profile.driver.structure.change(
          object,
          change,
          cascade: cascade,
        );
        await for (final event in connection.execute(sql)) {
          if (event is QueryFinished) made = !event.cancelled;
        }
      }
    } on SqlError catch (e) {
      error = e.message;
    } finally {
      _connection = null;
      await connection?.close();
    }
    if (!ref.mounted) return made;
    if (made) _follow(profile, object, change, cascade: cascade);
    state = (running: false, error: error);
    return made;
  }

  /// Stops the statement, such as one waiting for a lock.
  void cancel() {
    _cancelled = true;
    _connection?.cancel();
  }

  void _follow(
    ConnectionProfile profile,
    SchemaObject object,
    ObjectChange change, {
    required bool cascade,
  }) {
    final table = (
      profileId: profile.id,
      schema: object.schema,
      table: object.name,
    );
    final workspace = ref.read(workspaceProvider.notifier);
    switch (change) {
      case ObjectChange.drop:
        workspace.closeTable(table);
        if (cascade) {
          // What depended on it may be in any schema.
          ref.invalidate(schemaObjectsProvider);
        } else {
          ref.invalidate(
            schemaObjectsProvider((
              profileId: profile.id,
              schema: object.schema,
            )),
          );
        }
      case ObjectChange.truncate:
        final emptied = {
          table,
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
}
