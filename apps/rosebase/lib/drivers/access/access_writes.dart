// What a statement changes in the copy, written into the Access file before
// the copy keeps it (docs/architecture/008-access.md#writing-rows).

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../schema.dart';
import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_row_writer.dart';
import 'jet_table.dart';
import 'jet_table_writer.dart';

/// The temporary table the copy's triggers record changed rows in.
const _changes = 'temp.access_changes';

/// The savepoint a statement outside a transaction runs in, so that the
/// copy keeps its change only once the file has it.
const _savepoint = 'access_write';

/// Why the file at [path], open as [jet], cannot be written at all; null
/// when it can.
TableWriteBlock? accessFileWriteBlock(String path, JetDatabase jet) {
  if (jet.version.layout == .jet3) return .oldFormat;
  if (jet.file.encrypted) return .encrypted;
  if (_lockFileOf(path) != null) return .openInAccess;
  return null;
}

/// The lock file Access keeps beside a database it has open.
String? _lockFileOf(String path) {
  for (final extension in const ['.laccdb', '.ldb']) {
    final lock = p.setExtension(path, extension);
    if (File(lock).existsSync()) return lock;
  }
  return null;
}

/// Records the copy's changes and writes them into the file: around each
/// statement outside a transaction, and before each `COMMIT`.
class AccessWrites(
  final String path,
  final JetDatabase jet,
  final Database db, {

  /// Makes a table the copy holds again from the file, when the two may
  /// differ after a write that failed half-way.
  required final void Function(String table) reload,

  /// Whether another connection or program wrote the file since this one
  /// read it: the copy's rows may then be stale.
  required final bool Function() changedElsewhere,

  /// Tells that this connection wrote the file.
  required final void Function() written,
}) {
  /// Rowid in the copy to the row's first place in the file, by table.
  final _places = <String, Map<int, JetRowId>>{};
  var _backedUp = false;

  void start() {
    db.execute(
      'CREATE TABLE $_changes '
      '(tbl TEXT NOT NULL, id INTEGER NOT NULL, op TEXT NOT NULL)',
    );
  }

  /// Notes that row [rowid] of the copy of [table] is the file's row at
  /// [place].
  void placed(String table, int rowid, JetRowId place) =>
      (_places[table.toLowerCase()] ??= {})[rowid] = place;

  /// Triggers that record the changes to the copy of [table], whose name
  /// in SQL is [quoted].
  void track(String table, String quoted) {
    final name = table.replaceAll("'", "''");
    for (final (event, row, op) in const [
      ('INSERT', 'new', 'i'),
      ('UPDATE', 'old', 'u'),
      ('DELETE', 'old', 'd'),
    ]) {
      final trigger = quoted.replaceFirst('"', '"access_${op}_');
      db.execute(
        'CREATE TEMP TRIGGER $trigger AFTER $event ON main.$quoted '
        "BEGIN INSERT INTO $_changes VALUES ('$name', $row.rowid, '$op'); END",
      );
    }
  }

  /// Runs [statement] through [run], writing what it changes into the
  /// file: at once outside a transaction, at its `COMMIT` inside one.
  void guard(String statement, void Function() run) {
    final word = RegExp(r'^\s*([A-Za-z]+)')
        .firstMatch(statement)
        ?.group(1)
        ?.toUpperCase();
    switch (word) {
      case 'COMMIT' || 'END':
        if (!db.autocommit) _flush();
        run();
      case 'RELEASE':
        run();
        // Releasing the savepoint that began the transaction commits it.
        if (db.autocommit) _flushAfterCommit();
      case 'BEGIN' || 'SAVEPOINT' || 'ROLLBACK':
        run();
      case 'CREATE' || 'DROP' || 'ALTER':
        throw const SqlException(
          "An Access table's definition cannot be changed here",
        );
      default:
        if (!db.autocommit) {
          run();
          return;
        }
        db.execute('SAVEPOINT $_savepoint');
        try {
          run();
          _flush();
          db.execute('RELEASE $_savepoint');
        } on Object {
          db.execute('ROLLBACK TO $_savepoint');
          db.execute('RELEASE $_savepoint');
          rethrow;
        }
    }
  }

  /// The copy committed changes the file has not seen: written now, or the
  /// tables read again from the file.
  void _flushAfterCommit() {
    try {
      _flush();
    } on SqlException {
      final tables = {
        for (final row in db.select('SELECT DISTINCT tbl FROM $_changes'))
          row['tbl'] as String,
      };
      db.execute('DELETE FROM $_changes');
      tables.forEach(reload);
      rethrow;
    }
  }

  /// Writes the recorded changes into the file, all of them or none.
  void _flush() {
    final changes = db.select('SELECT tbl, id FROM $_changes ORDER BY rowid');
    if (changes.isEmpty) return;
    if (changedElsewhere()) {
      // Writing the copy's rows would undo what was written meanwhile.
      throw const SqlException(
        'The file was changed elsewhere since it was read: '
        'roll back, read the rows again and repeat the change',
      );
    }
    if (_lockFileOf(path) != null) {
      throw const SqlException(
        'Access has the file open; close it there to save changes here',
      );
    }
    final byTable = <String, List<int>>{};
    for (final row in changes) {
      final ids = byTable.putIfAbsent(row['tbl'] as String, () => []);
      final id = row['id'] as int;
      if (!ids.contains(id)) ids.add(id);
    }
    _backUp();
    final placedNow = <(String, int, JetRowId)>[];
    final removed = <(String, int)>[];
    final autoNumbers = <(String, String, int, Object)>[];
    try {
      for (final MapEntry(key: name, value: ids) in byTable.entries) {
        final table = jet.table(name)!;
        if (jetTableWriteSupport(table, jet.version) case final reason?) {
          throw SqlException(
            'Table $name cannot be changed here (${reason.name})',
          );
        }
        final places = _places[name.toLowerCase()] ??= {};
        final writer = JetTableWriter(jet.file, table);
        final quoted = '"${name.replaceAll('"', '""')}"';
        for (final id in ids) {
          final current = db.select(
            'SELECT * FROM main.$quoted WHERE rowid = ?',
            [id],
          );
          final place = places[id];
          if (place == null) {
            if (current.isEmpty) continue;
            final values = current.single.values.toList();
            for (final (i, c) in table.columns.indexed) {
              if (c.required && !c.autoNumber && values[i] == null) {
                throw SqlException('Column ${c.name} of $name needs a value');
              }
              if (!c.autoNumber) continue;
              if (values[i] case final int given) {
                writer.noteAutoNumber(given);
              } else if (values[i] == null) {
                final Object number = c.type == .guid
                    ? JetTableWriter.newGuid()
                    : writer.nextAutoNumber();
                values[i] = number;
                autoNumbers.add((quoted, c.name, id, number));
              }
            }
            placedNow.add((name, id, writer.insert(values)));
          } else if (current.isEmpty) {
            writer.delete(place);
            removed.add((name, id));
          } else {
            final old = table.storedRowAt(jet.file, place.page, place.row);
            if (old == null) {
              throw SqlException('A row of $name is gone from the file');
            }
            final values = current.single.values.toList();
            for (final (i, c) in table.columns.indexed) {
              if (c.required && values[i] == null) {
                throw SqlException('Column ${c.name} of $name needs a value');
              }
            }
            writer.update(place, old, values);
          }
        }
        writer.finish();
      }
      jet.file.commit();
      written();
    } on JetValueException catch (e) {
      jet.file.discard();
      throw SqlException(e.message);
    } on JetFormatException catch (e) {
      jet.file.discard();
      throw SqlException(e.message);
    } on Object {
      jet.file.discard();
      rethrow;
    } finally {
      byTable.keys.forEach(jet.forget);
    }
    for (final (name, id, place) in placedNow) {
      placed(name, id, place);
    }
    for (final (name, id) in removed) {
      _places[name.toLowerCase()]?.remove(id);
    }
    for (final (quoted, column, id, number) in autoNumbers) {
      db.execute(
        'UPDATE main.$quoted SET "${column.replaceAll('"', '""')}" = ? '
        'WHERE rowid = ?',
        [number, id],
      );
    }
    db.execute('DELETE FROM $_changes');
  }

  /// Copies the file beside itself before its first change.
  void _backUp() {
    if (_backedUp) return;
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
    final backup = p.join(
      p.dirname(path),
      '${p.basenameWithoutExtension(path)} (backup $stamp)'
      '${p.extension(path)}',
    );
    try {
      File(path).copySync(backup);
    } on FileSystemException catch (e) {
      throw SqlException('The file could not be backed up: ${e.message}');
    }
    _backedUp = true;
  }

  /// Forgets every table's rows: the copy reads them all again.
  void forgetAll() => _places.clear();

  /// Forgets the rows of [table], which the copy reads again.
  void forgetTable(String table) => _places.remove(table.toLowerCase());
}

/// The reason, if any, that the rows of [table] in a file open for writing
/// cannot be written; [fileBlock] is the whole file's.
TableWriteBlock? accessTableWriteBlock(
  JetTable table,
  JetDatabase jet,
  TableWriteBlock? fileBlock,
) => fileBlock ?? jetTableWriteSupport(table, jet.version);

/// The file a linked table names, [linked], as the computer that linked it
/// wrote it (often a Windows path), found from the file at [linkingFile]:
/// the path as it is, else its last parts under the linking file's folder,
/// without regard to case. Null when there is no such file.
String? resolveLinkedFile(String linkingFile, String linked) {
  if (File(linked).existsSync()) return linked;
  final parts = linked.split(RegExp(r'[\\/]+')).where((p) => p.isNotEmpty);
  final names = parts.toList();
  final base = p.dirname(linkingFile);
  for (var k = 1; k <= names.length; k++) {
    var at = base;
    for (final part in names.sublist(names.length - k)) {
      final match = _entryIgnoringCase(at, part);
      if (match == null) {
        at = '';
        break;
      }
      at = match;
    }
    if (at.isNotEmpty && File(at).existsSync()) return at;
  }
  return null;
}

String? _entryIgnoringCase(String directory, String name) {
  final exact = p.join(directory, name);
  if (FileSystemEntity.typeSync(exact) != FileSystemEntityType.notFound) {
    return exact;
  }
  final dir = Directory(directory);
  if (!dir.existsSync()) return null;
  for (final entry in dir.listSync()) {
    if (p.basename(entry.path).toLowerCase() == name.toLowerCase()) {
      return entry.path;
    }
  }
  return null;
}
