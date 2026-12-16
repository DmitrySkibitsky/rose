import 'jet_file.dart';

import 'dart:typed_data';

import 'jet_format.dart';
import 'jet_properties.dart';
import 'jet_table.dart';

/// What a catalog entry is, by `MSysObjects.Type`.
enum JetObjectType(final int code) {
  table(1),
  linkedOdbcTable(4),
  query(5),
  linkedTable(6);

  static JetObjectType? fromCode(int code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }
}

/// A row of the catalog.
final class const JetObject({
  required final String name,
  required final JetObjectType type,

  /// For a table, the page of its definition.
  required final int id,

  /// Marked as the system's or hidden.
  required final bool system,

  /// The `LvProp` value of its catalog row; null for none.
  final Uint8List? properties,

  /// A linked table's file, as the computer that linked it named it, and
  /// its name there.
  final String? linkedFile,
  final String? foreignName,
}) {}

/// The catalog's definition is always on page 2.
const _catalogPage = 2;

/// System objects carry one of these in `MSysObjects.Flags`.
const _systemFlags = 0x80000002;

/// An open Access database file.
class JetDatabase._(final JetFile file, List<JetObject> catalog) {
  /// Every table, linked table and query the catalog names, system
  /// objects included.
  List<JetObject> get objects => _objects;
  var _objects = catalog;

  final _tables = <String, JetTable>{};

  JetVersion get version => file.version;

  /// Opens the file at [path], for [writable] also for writing; throws
  /// [JetFormatException] if it cannot be read.
  static JetDatabase open(
    String path, {
    bool writable = false,
    String? password,
  }) {
    final file = JetFile.open(path, writable: writable, password: password);
    try {
      return JetDatabase._(file, _readCatalog(file));
    } on Object {
      file.close();
      rethrow;
    }
  }

  /// The user's own tables, sorted by name.
  List<JetObject> get userTables => [
    for (final o in objects)
      if (o.type == .table && !o.system) o,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Tables linked from other Access files, sorted by name.
  List<JetObject> get linkedTables => [
    for (final o in objects)
      if (o.type == .linkedTable && !o.system && o.linkedFile != null) o,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// The definition of table [name], found without regard to case as Access
  /// does; null if there is no such table.
  JetTable? table(String name) {
    final key = name.toLowerCase();
    final cached = _tables[key];
    if (cached != null) return cached;
    for (final o in objects) {
      if (o.type == .table && o.name.toLowerCase() == key) {
        final properties = o.properties;
        return _tables[key] = JetTable.read(
          file,
          o.name,
          o.id,
          properties == null ? null : JetProperties.parse(file, properties),
        );
      }
    }
    return null;
  }

  /// Reads table [name]'s definition again on its next use: a change
  /// moved its counters.
  void forget(String name) => _tables.remove(name.toLowerCase());

  /// Reads the file afresh, its catalog too: another connection or
  /// program changed it, or this one added or dropped a table.
  void forgetAll() {
    file.forgetPages();
    _tables.clear();
    _objects = _readCatalog(file);
  }

  /// Reads the catalog again from the pages as they are, changes not yet
  /// written included: this connection changed an object's row.
  void forgetCatalog() {
    _tables.clear();
    _objects = _readCatalog(file);
  }

  void close() => file.close();
}

List<JetObject> _readCatalog(JetFile file) {
  final catalog = JetTable.read(file, 'MSysObjects', _catalogPage);
  int column(String name) {
    final i = catalog.columns.indexWhere((c) => c.name == name);
    if (i < 0) {
      throw JetFormatException('The catalog has no $name column');
    }
    return i;
  }

  final id = column('Id');
  final name = column('Name');
  final type = column('Type');
  final flags = column('Flags');
  final properties = column('LvProp');
  final database = column('Database');
  final foreign = column('ForeignName');
  return [
    for (final row in catalog.rows(file))
      if (JetObjectType.fromCode((row[type] as int?) ?? 0)
          case final objectType?)
        if (row[name] case final String objectName)
          JetObject(
            name: objectName,
            type: objectType,
            id: ((row[id] as int?) ?? 0) & 0x00FFFFFF,
            system:
                ((row[flags] as int?) ?? 0) & _systemFlags != 0 ||
                objectName.startsWith('MSys'),
            properties: objectType == .table
                ? row[properties] as Uint8List?
                : null,
            linkedFile: objectType == .linkedTable
                ? row[database] as String?
                : null,
            foreignName: objectType == .linkedTable
                ? row[foreign] as String?
                : null,
          ),
  ];
}
