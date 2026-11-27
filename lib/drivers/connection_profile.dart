import 'package:path/path.dart' as p;

enum DriverKind { sqlite }

/// What to connect to and how: a saved data source.
class ConnectionProfile {
  const ConnectionProfile({
    required this.id,
    required this.name,
    required this.driver,
    this.path,
    this.lastUsed,
  });

  /// A profile for a SQLite file, named after it.
  factory ConnectionProfile.sqliteFile(String path, {String? id}) =>
      ConnectionProfile(
        id: id ?? 'sqlite:$path',
        name: p.basename(path),
        driver: DriverKind.sqlite,
        path: path,
      );

  final String id;
  final String name;
  final DriverKind driver;

  /// The database file, for SQLite.
  final String? path;

  /// A second line for the tree: where the data source is.
  String? get description => path;

  /// When the profile was last opened, for ordering recent sources.
  final DateTime? lastUsed;

  ConnectionProfile copyWith({String? name, DateTime? lastUsed}) =>
      ConnectionProfile(
        id: id,
        name: name ?? this.name,
        driver: driver,
        path: path,
        lastUsed: lastUsed ?? this.lastUsed,
      );

  @override
  bool operator ==(Object other) =>
      other is ConnectionProfile &&
      other.id == id &&
      other.name == name &&
      other.driver == driver &&
      other.path == path &&
      other.lastUsed == lastUsed;

  @override
  int get hashCode => Object.hash(id, name, driver, path, lastUsed);
}
