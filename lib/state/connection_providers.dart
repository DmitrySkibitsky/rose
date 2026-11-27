import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';
import '../drivers/database_connection.dart';
import '../drivers/sqlite/sqlite_connection.dart';

/// Opens a connection for a profile.
typedef ConnectionOpener = Future<DatabaseConnection> Function(
  ConnectionProfile profile,
);

/// How connections are opened; tests override it with fakes.
final connectionOpenerProvider = Provider<ConnectionOpener>(
  (ref) => openConnection,
);

Future<DatabaseConnection> openConnection(ConnectionProfile profile) {
  switch (profile.driver) {
    case DriverKind.sqlite:
      return SqliteConnection.open(profile.path!);
  }
}
