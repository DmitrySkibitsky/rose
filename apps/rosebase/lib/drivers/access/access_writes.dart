// What a statement changes in the copy, written into the Access file before
// the copy keeps it (docs/architecture/008-access.md#writing-rows).

import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../schema.dart';
import 'access_sql.dart';
import 'jet_complex.dart';
import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_relationships.dart';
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
  final Database db, {

  /// Where a table of the copy is written: the database file holding
  /// it (the file's own, or the one a link names), its path, and its name
  /// there.
  required final ({JetDatabase jet, String path, String name}) Function(
    String name,
  )
  sourceOf,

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

  /// The files backed up by this connection, by path.
  final _backedUp = <String>{};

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
    final byTable = <String, List<int>>{};
    for (final row in changes) {
      final ids = byTable.putIfAbsent(row['tbl'] as String, () => []);
      final id = row['id'] as int;
      if (!ids.contains(id)) ids.add(id);
    }
    // Every file the changes go to: the database's own and those its
    // linked tables come from.
    final sources = {for (final name in byTable.keys) name: sourceOf(name)};
    final files = {for (final s in sources.values) s.path: s.jet};
    for (final path in files.keys) {
      if (_lockFileOf(path) != null) {
        throw SqlException(
          'Access has ${p.basename(path)} open; close it there to save '
          'changes here',
        );
      }
    }
    files.keys.forEach(_backUp);
    final placedNow = <(String, int, JetRowId)>[];
    // The rows each table had and has, for its relationships.
    final events =
        <
          ({
            JetDatabase jet,
            JetTable table,
            List<Object?>? before,
            List<Object?>? after,
          })
        >[];
    final removed = <(String, int)>[];
    // Values the file gave that the copy takes: AutoNumbers, histories.
    final filled = <(String, String, int, Object?)>[];
    try {
      for (final MapEntry(key: name, value: ids) in byTable.entries) {
        final source = sources[name]!;
        final jet = source.jet;
        final table = jet.table(source.name)!;
        if (jetTableWriteSupport(table) case final reason?) {
          throw SqlException(
            'Table $name cannot be changed here (${reason.name})',
          );
        }
        final places = _places[name.toLowerCase()] ??= {};
        final writer = JetTableWriter(jet.file, table);
        final complex = _Complex(jet, table, name);
        final calculated = _Calculated(db, table, name);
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
              // A complex column's number is an AutoNumber of its own
              // (_Complex).
              if (!c.autoNumber || c.type == .complex) continue;
              if (values[i] case final int given) {
                writer.noteAutoNumber(given);
              } else if (values[i] == null) {
                final Object number = c.type == .guid
                    ? JetTableWriter.newGuid()
                    : writer.nextAutoNumber();
                values[i] = number;
                filled.add((quoted, c.name, id, number));
              }
            }
            calculated.fill(values, null, id);
            complex.inserting(writer, values, quoted, id);
            placedNow.add((name, id, writer.insert(values)));
            events.add((jet: jet, table: table, before: null, after: values));
          } else if (current.isEmpty) {
            final old = table.storedRowAt(jet.file, place.page, place.row);
            events.add((
              jet: jet,
              table: table,
              before: old?.values,
              after: null,
            ));
            if (old != null) complex.deleting(old.values);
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
            calculated.fill(values, old.values, id);
            complex.updating(writer, old.values, values, quoted, id);
            writer.update(place, old, values);
            events.add((
              jet: jet,
              table: table,
              before: old.values,
              after: values,
            ));
          }
        }
        writer.finish();
        complex.changes.write();
        filled.addAll(complex.histories());
      }
      for (final jet in files.values) {
        checkRelationships(jet, [
          for (final e in events)
            if (identical(e.jet, jet))
              (table: e.table, before: e.before, after: e.after),
        ]);
      }
      // One file after another: a failure between two of them leaves the
      // first written, which their backups are for.
      for (final jet in files.values) {
        jet.file.commit();
      }
      written();
    } on JetValueException catch (e) {
      _discard(files.values);
      throw SqlException(e.message);
    } on JetFormatException catch (e) {
      _discard(files.values);
      throw SqlException(e.message);
    } on Object {
      _discard(files.values);
      rethrow;
    } finally {
      for (final s in sources.values) {
        s.jet.forget(s.name);
      }
    }
    for (final (name, id, place) in placedNow) {
      placed(name, id, place);
    }
    for (final (name, id) in removed) {
      _places[name.toLowerCase()]?.remove(id);
    }
    for (final (quoted, column, id, value) in filled) {
      db.execute(
        'UPDATE main.$quoted SET "${column.replaceAll('"', '""')}" = ? '
        'WHERE rowid = ?',
        [value, id],
      );
    }
    db.execute('DELETE FROM $_changes');
  }

  static void _discard(Iterable<JetDatabase> files) {
    for (final jet in files) {
      jet.file.discard();
    }
  }

  /// Copies the file at [path] beside itself before its first change.
  void _backUp(String path) {
    if (_backedUp.contains(path)) return;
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
    _backedUp.add(path);
  }

  /// Runs [change] on the file at [path], open as [jet], and writes it:
  /// a table created or dropped. As with rows, a file Access has open is
  /// not changed, and the first change backs the file up.
  void changeFile(String path, JetDatabase jet, void Function() change) {
    if (changedElsewhere()) {
      throw const SqlException(
        'The file was changed elsewhere since it was read: run the '
        'statement again',
      );
    }
    if (_lockFileOf(path) != null) {
      throw SqlException(
        'Access has ${p.basename(path)} open; close it there to change '
        'it here',
      );
    }
    _backUp(path);
    try {
      change();
      jet.file.commit();
    } on JetValueException catch (e) {
      _discard([jet]);
      throw SqlException(e.message);
    } on JetFormatException catch (e) {
      _discard([jet]);
      throw SqlException(e.message);
    } on Object {
      _discard([jet]);
      rethrow;
    }
    written();
  }

  /// Where the copy's row [rowid] of [table] is in the file; null for a
  /// row not written yet.
  JetRowId? placeOf(String table, int rowid) =>
      _places[table.toLowerCase()]?[rowid];

  /// Forgets every table's rows: the copy reads them all again.
  void forgetAll() => _places.clear();

  /// Forgets the rows of [table], which the copy reads again.
  void forgetTable(String table) => _places.remove(table.toLowerCase());
}

/// The reason, if any, that the rows of [table] in a file open for writing
/// cannot be written; [fileBlock] is the whole file's.
TableWriteBlock? accessTableWriteBlock(
  JetTable table,
  TableWriteBlock? fileBlock,
) => fileBlock ?? jetTableWriteSupport(table);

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

/// The entry of [directory] named [name], as the directory spells it: the
/// same name first, else one that differs only in case. Read from the
/// listing, not by asking for the path: a file system that ignores case
/// (macOS', Windows') would answer with [name]'s spelling.
String? _entryIgnoringCase(String directory, String name) {
  final dir = Directory(directory);
  if (!dir.existsSync()) return null;
  final entries = [for (final e in dir.listSync()) e.path];
  final lower = name.toLowerCase();
  return entries.where((e) => p.basename(e) == name).firstOrNull ??
      entries.where((e) => p.basename(e).toLowerCase() == lower).firstOrNull;
}

/// Refuses [changes] to tables of [jet] that break a relationship it
/// enforces, as its pages are now, the changes made: a row that refers to
/// no row of the table it references, or a row others still refer to that
/// is deleted or has its key changed. The copy has done the cascades by
/// then (`_makeCascades` in the worker): what still refers is a table this
/// file does not have.
void checkRelationships(
  JetDatabase jet,
  List<({JetTable table, List<Object?>? before, List<Object?>? after})> changes,
) {
  if (changes.isEmpty) return;
  final keys = <String, Set<String>>{};
  Set<String> keysOf(String table, List<String> columns) =>
      keys['$table/${columns.join(',')}'.toLowerCase()] ??= () {
        final t = jet.table(table);
        if (t == null) return <String>{};
        final at = [for (final c in columns) _columnIndex(t, c)];
        return {
          for (final row in t.storedRows(jet.file)) ?_key(row.values, at),
        };
      }();

  for (final r in readRelationships(jet)) {
    if (!r.enforced) continue;
    for (final change in changes) {
      final name = change.table.name.toLowerCase();
      if (name == r.table.toLowerCase() && change.after != null) {
        final at = [for (final c in r.columns) _columnIndex(change.table, c)];
        final key = _key(change.after!, at);
        if (key != null &&
            !keysOf(r.referencedTable, r.referencedColumns).contains(key)) {
          throw SqlException(
            'No row of ${r.referencedTable} has the '
            '${r.columns.join(', ')} of this row of ${r.table} '
            '(relationship ${r.name})',
          );
        }
      }
      if (name == r.referencedTable.toLowerCase() && change.before != null) {
        final at = [
          for (final c in r.referencedColumns) _columnIndex(change.table, c),
        ];
        final old = _key(change.before!, at);
        final now = change.after == null ? null : _key(change.after!, at);
        if (old == null || old == now) continue;
        if (keysOf(r.table, r.columns).contains(old)) {
          throw SqlException(
            r.cascades
                ? 'Rows of ${r.table} refer to this row of '
                      '${r.referencedTable}, and ${r.table} is not in this '
                      'file to be changed with it (relationship ${r.name})'
                : 'Rows of ${r.table} still refer to this row of '
                      '${r.referencedTable} (relationship ${r.name})',
          );
        }
      }
    }
  }
}

int _columnIndex(JetTable table, String column) => table.columns.indexWhere(
  (c) => c.name.toLowerCase() == column.toLowerCase(),
);

/// The key of [values] at columns [at], as Access compares keys: numbers by
/// value, text without regard to case; null when a column of it is Null.
String? _key(List<Object?> values, List<int> at) {
  final parts = <String>[];
  for (final i in at) {
    if (i < 0 || i >= values.length) return null;
    final value = values[i];
    if (value == null) return null;
    final number = switch (value) {
      num n => n,
      String s => num.tryParse(s.trim()),
      _ => null,
    };
    parts.add(switch (number) {
      final n? when n == n.truncateToDouble() => '${n.toInt()}',
      final n? => '$n',
      null => value is String ? value.toLowerCase() : '$value',
    });
  }
  return parts.join('\u0000');
}

/// A table's complex columns in one write: their cells show values the
/// writer does not change, the file keeps a number in their place
/// (docs/architecture/008-access.md#complex-columns).
class _Complex(final JetDatabase jet, final JetTable table, final String name) {
  late final changes = JetComplexChanges(jet);
  late final _columns = jetComplexColumns(jet, table);
  final _texts = <JetComplexColumn, Map<int, String>>{};

  /// Histories that got a version: the copy's cell shows it once written.
  final _grown = <(String, int, JetComplexColumn, int)>[];

  Iterable<(int, JetComplexColumn)> get _indexed sync* {
    for (final (i, c) in table.columns.indexed) {
      if (c.type != .complex) continue;
      final complex = _columns[c];
      if (complex == null) {
        throw SqlException(
          'Table $name cannot be changed here: the values of its column '
          '${c.name} are not found',
        );
      }
      yield (i, complex);
    }
  }

  /// A new row: its cells of complex columns must be empty, and the row
  /// gets a number for its values; an append-only Memo's text begins its
  /// history.
  void inserting(
    JetTableWriter writer,
    List<Object?> values,
    String quoted,
    int rowid,
  ) {
    int? number;
    for (final (i, complex) in _indexed) {
      final text = values[i];
      values[i] = number ??= writer.nextComplexNumber();
      if (text case final v? when '$v'.isNotEmpty) {
        _changeValues(complex, number, null, '$v', quoted, rowid);
      }
      _addVersion(complex, number, null, values, quoted, rowid);
    }
  }

  /// A changed row keeps its complex values; an append-only Memo whose
  /// text changed adds it to its history.
  void updating(
    JetTableWriter writer,
    List<Object?> old,
    List<Object?> values,
    String quoted,
    int rowid,
  ) {
    for (final (i, complex) in _indexed) {
      var number = old[i] as int?;
      final shown = number == null ? null : _textsOf(complex)[number];
      final text = '${values[i] ?? ''}';
      if (text != (shown ?? '')) {
        number ??= writer.nextComplexNumber();
        _changeValues(complex, number, shown, text, quoted, rowid);
      }
      values[i] = number;
      if (number != null) {
        _addVersion(complex, number, old, values, quoted, rowid);
      }
    }
  }

  void deleting(List<Object?> old) {
    for (final (i, complex) in _indexed) {
      if (old[i] case final int number) changes.removeAll(complex, number);
    }
  }

  /// The copy's new text of each history that grew and each set of
  /// multiple values that changed, as (table, column, rowid, text).
  Iterable<(String, String, int, Object?)> histories() sync* {
    for (final (quoted, rowid, complex, number) in _grown) {
      yield (quoted, complex.column.name, rowid, complex.texts(jet)[number]);
    }
  }

  /// The multiple values or attachments of [complex] numbered [number]
  /// become those of [text], the copy's cell: one per comma, as
  /// [JetComplexColumn.texts] shows them. Values that hold a comma
  /// themselves cannot be told apart there, so such a column is not
  /// changed; nor a history, which only the file adds to.
  void _changeValues(
    JetComplexColumn complex,
    int number,
    String? shown,
    String text,
    String quoted,
    int rowid,
  ) {
    if (complex.kind == .versionHistory) _refuse(complex);
    List<String> split(String? s) => [
      for (final v in (s ?? '').split(','))
        if (v.trim().isNotEmpty) v.trim(),
    ];
    final before = split(shown);
    if (before.length !=
        (shown ?? '').split(', ').where((v) => v.isNotEmpty).length) {
      _refuse(complex);
    }
    final after = <String>{...split(text)}.toList();
    final removed = [...before];
    final added = <String>[];
    for (final v in after) {
      if (!removed.remove(v)) added.add(v);
    }
    if (complex.kind == .attachment) {
      // A name that goes takes its attachment; a path to a file attaches
      // the file, under its own name.
      for (final path in added) {
        final file = File(path);
        if (!p.isAbsolute(path) || !file.existsSync()) {
          throw SqlException(
            '"$path" is not a file to attach to ${complex.column.name} of '
            '$name: give its full path',
          );
        }
        changes.attach(
          complex,
          number,
          p.basename(path),
          file.readAsBytesSync(),
        );
      }
      changes.changeValues(complex, number, removed: removed, added: const []);
    } else {
      changes.changeValues(complex, number, removed: removed, added: added);
    }
    _grown.add((quoted, rowid, complex, number));
  }

  void _addVersion(
    JetComplexColumn complex,
    int number,
    List<Object?>? old,
    List<Object?> values,
    String quoted,
    int rowid,
  ) {
    final memo = complex.historyOf?.toLowerCase();
    if (memo == null) return;
    final at = table.columns.indexWhere((c) => c.name.toLowerCase() == memo);
    if (at < 0) return;
    final text = values[at];
    if (text == null || (old != null && old[at] == text)) return;
    changes.addVersion(complex, number, '$text', _now());
    _grown.add((quoted, rowid, complex, number));
  }

  Map<int, String> _textsOf(JetComplexColumn complex) =>
      _texts[complex] ??= complex.texts(jet);

  Never _refuse(JetComplexColumn complex) =>
      throw SqlException(switch (complex.kind) {
        .multiValue =>
          'The values of multi-valued column ${complex.column.name} of $name '
              'are not changed here',
        .attachment =>
          'The attachments of column ${complex.column.name} of $name are not '
              'changed here',
        .versionHistory =>
          'The history of ${complex.historyOf ?? complex.column.name} of $name '
              'is kept by the file',
      });

  static String _now() {
    final t = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }
}

/// A table's calculated columns in one write: each is computed again when
/// a column it reads changed, by its expression in the copy, and put into
/// the copy too (docs/architecture/008-access.md#calculated-columns).
class _Calculated(final Database db, final JetTable table, final String name) {
  /// The calculated columns, each after those it reads, with the indexes
  /// of every column it reads, directly or through another.
  late final List<({int at, JetColumn column, Set<int> inputs})> _ordered = () {
    final columns = table.columns;
    final direct = <int, Set<int>>{
      for (final (i, c) in columns.indexed)
        if (c.calculated) i: _references(c.expression!),
    };
    final out = <({int at, JetColumn column, Set<int> inputs})>[];
    final done = <int>{};
    void visit(int i, Set<int> path) {
      if (done.contains(i)) return;
      if (!path.add(i)) {
        throw SqlException(
          'Calculated column ${columns[i].name} of $name reads itself',
        );
      }
      final inputs = <int>{};
      for (final j in direct[i]!) {
        inputs.add(j);
        if (direct.containsKey(j)) {
          visit(j, path);
          inputs.addAll(out.firstWhere((e) => e.at == j).inputs);
        }
      }
      done.add(i);
      out.add((at: i, column: columns[i], inputs: inputs));
    }

    for (final i in direct.keys) {
      visit(i, {});
    }
    return out;
  }();

  /// The columns [expression] names, by index: bracketed names and bare
  /// words outside its strings.
  Set<int> _references(String expression) {
    final code = expression.replaceAll(RegExp(r'"(?:[^"]|"")*"'), '""');
    final names = {
      for (final m in RegExp(r'\[([^\]]+)\]|([A-Za-z_]\w*)').allMatches(code))
        (m[1] ?? m[2]!).toLowerCase(),
    };
    return {
      for (final (i, c) in table.columns.indexed)
        if (names.contains(c.name.toLowerCase())) i,
    };
  }

  /// Puts the calculated values of the row [values] (the copy's row
  /// [rowid]; [old] what the file holds, null for a new row) into it.
  void fill(List<Object?> values, List<Object?>? old, int rowid) {
    for (final (:at, :column, :inputs) in _ordered) {
      if (old == null ? values[at] != null : !_same(values[at], old[at])) {
        throw SqlException(
          'Column ${column.name} of $name is calculated: Access computes '
          'its value',
        );
      }
      if (old != null && inputs.every((j) => _same(values[j], old[j]))) {
        values[at] = old[at];
        continue;
      }
      if (_decimalArithmetic(column)) {
        throw SqlException(
          'Column ${column.name} of $name is computed in decimal '
          'arithmetic, which is not done here: '
          '${[for (final j in inputs) table.columns[j].name].join(', ')} '
          'cannot be changed',
        );
      }
      final quoted = '"${name.replaceAll('"', '""')}"';
      final Object? result;
      try {
        final select = translateAccessSql(
          'SELECT (${column.expression}) FROM [$name]',
        );
        result = db
            .select('$select WHERE rowid = ?', [rowid])
            .firstOrNull
            ?.values
            .first;
      } on SqliteException catch (e) {
        throw SqlException(
          'Calculated column ${column.name} of $name: ${e.message}',
        );
      }
      final value = accessCalculatedValue(table, column, result);
      values[at] = value;
      db.execute(
        'UPDATE main.$quoted SET "${column.name.replaceAll('"', '""')}" = ? '
        'WHERE rowid = ?',
        [if (value is JetCopiedDecimal) value.text else value, rowid],
      );
    }
  }

  /// Whether Access computes [column] with a Decimal operand, whose exact
  /// digits the copy, holding Decimals as REAL, does not keep. A plain
  /// reference to a Decimal column is a copy of it, not arithmetic.
  bool _decimalArithmetic(JetColumn column) {
    if (_bareReference(table, column) != null) return false;
    return _references(column.expression!)
        .any((j) => table.columns[j].type == .numeric);
  }

  static int _halfEven(num n) {
    final floor = n.floor();
    final diff = n - floor;
    if (diff > 0.5) return floor + 1;
    if (diff < 0.5) return floor;
    return floor.isEven ? floor : floor + 1;
  }

  /// Whether a value of the copy and the file's are one: numbers by value,
  /// a Decimal's or Currency's text as the number it is.
  static bool _same(Object? a, Object? b) {
    if (a == null || b == null) return a == b;
    final x = a is num ? a.toDouble() : double.tryParse('$a');
    final y = b is num ? b.toDouble() : double.tryParse('$b');
    if (x != null && y != null) {
      return x == y || (x - y).abs() <= 1e-12 * max(x.abs(), y.abs());
    }
    return '$a' == '$b';
  }
}

/// The column [column]'s expression is no more than a reference to.
int? _bareReference(JetTable table, JetColumn column) {
  final m = RegExp(r'^\s*(?:\[([^\]]+)\]|([A-Za-z_]\w*))\s*$')
      .firstMatch(column.expression!);
  if (m == null) return null;
  final target = (m[1] ?? m[2]!).toLowerCase();
  final at = table.columns.indexWhere((c) => c.name.toLowerCase() == target);
  return at < 0 ? null : at;
}

/// [result], what the copy computed for calculated [column] of [table], as
/// Access converts it to the column's result type: Currency and whole
/// numbers rounded half to even, a double into a Decimal by its 15
/// significant digits (the encoder's), Yes/No as 1 or 0.
Object? accessCalculatedValue(
  JetTable table,
  JetColumn column,
  Object? result,
) {
  if (result == null) return null;
  final number = switch (result) {
    num n => n,
    String s => num.tryParse(s.trim()),
    _ => null,
  };
  Never notA(String what) => throw SqlException(
    'Calculated column ${column.name} of ${table.name}: "$result" is not '
    '$what',
  );
  switch (column.type) {
    case .money:
      return jetDecimalText(
        _Calculated._halfEven((number ?? notA('a number')) * 10000) / 10000,
        4,
      );
    case .numeric:
      if (_bareReference(table, column) case final at?
          when table.columns[at].type == .numeric) {
        return JetCopiedDecimal(
          jetDecimalText(number ?? notA('a number'), table.columns[at].scale),
        );
      }
      return number ?? notA('a number');
    case .byte || .integer || .long || .bigInt:
      return _Calculated._halfEven(number ?? notA('a number'));
    case .float || .double:
      return (number ?? notA('a number')).toDouble();
    case .boolean:
      return (number ?? (result == 'True' ? -1 : 0)) != 0 ? 1 : 0;
    case .text || .memo:
      return switch (result) {
        double d when d == d.truncateToDouble() && d.abs() < 1e15 =>
          '${d.toInt()}',
        _ => '$result',
      };
    default:
      return result;
  }
}
