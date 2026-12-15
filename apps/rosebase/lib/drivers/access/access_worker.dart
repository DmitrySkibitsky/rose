import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../sqlite/sqlite_worker.dart';
import '../worker/worker_protocol.dart';
import 'access_functions.dart';
import 'access_sql.dart';
import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_queries.dart';
import 'jet_table.dart';

/// The schema of the copy that describes the file's tables: what the
/// connection's schema methods read (`docs/architecture/008-access.md`).
const accessCatalogSchema = 'jet';

/// Rows copied between two looks at the worker's messages, so that a cancel
/// reaches a long copy.
const _rowsPerStep = 2000;

/// Entry point of the isolate that owns one Access file and the in-memory
/// SQLite database its queries run in.
void accessWorkerMain((SendPort, String) message) {
  final (replies, path) = message;
  final JetDatabase jet;
  try {
    jet = JetDatabase.open(path);
  } on JetFormatException catch (e) {
    replies.send(OpenFailedReply(SqlException(e.message)));
    return;
  } on FileSystemException catch (e) {
    replies.send(OpenFailedReply(SqlException(e.message)));
    return;
  }
  final db = sqlite3.openInMemory();
  registerAccessFunctions(db);
  final copy = _Copy(jet, db);
  try {
    copy.writeCatalog();
  } on JetFormatException catch (e) {
    db.close();
    jet.close();
    replies.send(OpenFailedReply(SqlException(e.message)));
    return;
  }
  final commands = ReceivePort();
  replies.send(
    OpenedReply(commands.sendPort, handleAddress: db.handle.address),
  );
  final runner = SqliteRunner(
    db,
    replies,
    prepare: copy.readTablesOf,
    translate: translateAccessSql,
  );
  commands.listen((command) {
    switch (command as WorkerCommand) {
      case ExecuteCommand(:final id, :final sql, :final fetchLimit):
        // Not awaited: commands keep arriving while the query runs.
        unawaited(runner.execute(id, sql, fetchLimit));
      case FetchMoreCommand(:final id, :final limit):
        runner.fetchMore(id, limit);
      case CancelCommand(:final id):
        runner.cancel(id);
      case CloseCommand():
        runner.cancel(runner.current);
        db.close();
        jet.close();
        commands.close();
    }
  });
}

/// The file's tables and queries as SQLite sees them: a table is copied,
/// a query that selects becomes a view, when a statement first names it,
/// and stays for the connection's life.
class _Copy(final JetDatabase jet, final Database db) {
  /// Tables and views made, by lower-case name.
  final _ready = <String>{};

  /// Queries whose view is being made: one that names itself through
  /// others fails in SQLite instead of looping here.
  final _making = <String>{};

  late final _tables = [for (final t in jet.userTables) t.name];
  late final _queries = readQueries(jet);
  late final _views = {
    for (final q in _queries)
      if (q.type.selects) q.name.toLowerCase(): q,
  };

  void writeCatalog() {
    db.execute("ATTACH DATABASE ':memory:' AS $accessCatalogSchema");
    db.execute('''
      CREATE TABLE $accessCatalogSchema.tables (
        name TEXT NOT NULL COLLATE NOCASE);
      CREATE TABLE $accessCatalogSchema.columns (
        table_name TEXT NOT NULL COLLATE NOCASE, position INTEGER NOT NULL,
        name TEXT NOT NULL COLLATE NOCASE, type TEXT NOT NULL,
        required INTEGER NOT NULL, auto_number INTEGER NOT NULL);
      CREATE TABLE $accessCatalogSchema.indexes (
        table_name TEXT NOT NULL COLLATE NOCASE, name TEXT NOT NULL,
        position INTEGER NOT NULL, column_name TEXT NOT NULL,
        is_primary INTEGER NOT NULL, is_unique INTEGER NOT NULL);
      CREATE TABLE $accessCatalogSchema.queries (
        name TEXT NOT NULL COLLATE NOCASE, type TEXT NOT NULL,
        sql TEXT NOT NULL);
    ''');
    final table = db.prepare(
      'INSERT INTO $accessCatalogSchema.tables VALUES (?)',
    );
    final column = db.prepare(
      'INSERT INTO $accessCatalogSchema.columns VALUES (?, ?, ?, ?, ?, ?)',
    );
    final index = db.prepare(
      'INSERT INTO $accessCatalogSchema.indexes VALUES (?, ?, ?, ?, ?, ?)',
    );
    final query = db.prepare(
      'INSERT INTO $accessCatalogSchema.queries VALUES (?, ?, ?)',
    );
    db.execute('BEGIN');
    try {
      for (final name in _tables) {
        final definition = jet.table(name)!;
        table.execute([name]);
        for (final (i, c) in definition.columns.indexed) {
          column.execute([
            name,
            i,
            c.name,
            c.sqlType(jet.version),
            c.required ? 1 : 0,
            c.autoNumber ? 1 : 0,
          ]);
        }
        for (final x in definition.indexes) {
          for (final (i, c) in x.columns.indexed) {
            index.execute([
              name,
              x.name,
              i,
              c,
              x.primary ? 1 : 0,
              x.unique ? 1 : 0,
            ]);
          }
        }
      }
      for (final q in _queries) {
        query.execute([q.name, q.type.name, q.sql]);
      }
      db.execute('COMMIT');
    } on Object {
      db.execute('ROLLBACK');
      rethrow;
    } finally {
      table.close();
      column.close();
      index.close();
      query.close();
    }
    // The copy only reads: a write would change it and not the file.
    db.execute('PRAGMA query_only = ON');
  }

  /// Copies the tables [sql] names and makes the views of the queries it
  /// names, those not there yet.
  Future<void> readTablesOf(String sql, bool Function() cancelled) async {
    for (final name in _tables) {
      if (_ready.contains(name.toLowerCase()) || !_names(sql, name)) {
        continue;
      }
      try {
        await _copyTable(jet.table(name)!, cancelled);
      } on JetFormatException catch (e) {
        throw SqlException(e.message);
      }
      if (cancelled()) return;
    }
    for (final MapEntry(key: key, value: query) in _views.entries) {
      if (_ready.contains(key) ||
          _making.contains(key) ||
          !_names(sql, query.name)) {
        continue;
      }
      _making.add(key);
      try {
        await readTablesOf(query.sql, cancelled);
        if (cancelled()) return;
        _createView(query);
      } finally {
        _making.remove(key);
      }
    }
  }

  void _createView(JetQuery query) {
    final String select;
    try {
      select = translateAccessSql(query.sql);
    } on SqlException catch (e) {
      throw SqlException('Query ${query.name}: ${e.message}');
    }
    db.execute('PRAGMA query_only = OFF');
    try {
      db.execute('CREATE VIEW ${_quote(query.name)} AS $select');
      _ready.add(query.name.toLowerCase());
    } on SqliteException catch (e) {
      throw SqlException('Query ${query.name}: ${e.message}');
    } finally {
      db.execute('PRAGMA query_only = ON');
    }
  }

  Future<void> _copyTable(JetTable table, bool Function() cancelled) async {
    final columns = table.columns;
    final q = _quote;
    db.execute('PRAGMA query_only = OFF');
    try {
      db.execute('BEGIN');
      db.execute(
        'CREATE TABLE ${q(table.name)} '
        '(${[for (final c in columns) '${q(c.name)} ${_columnType(c)}'].join(', ')})',
      );
      final insert = db.prepare(
        'INSERT INTO ${q(table.name)} VALUES '
        '(${List.filled(columns.length, '?').join(', ')})',
      );
      try {
        var rows = 0;
        for (final row in table.rows(jet.file)) {
          insert.execute(row);
          if (++rows % _rowsPerStep == 0) {
            // Lets a cancel in.
            await Future<void>.delayed(Duration.zero);
            if (cancelled()) break;
          }
        }
      } finally {
        insert.close();
      }
      if (cancelled()) {
        db.execute('ROLLBACK');
        return;
      }
      db.execute('COMMIT');
      _ready.add(table.name.toLowerCase());
    } on Object {
      if (!db.autocommit) db.execute('ROLLBACK');
      rethrow;
    } finally {
      db.execute('PRAGMA query_only = ON');
    }
  }

  /// Text compares without regard to case, as in Access; SQLite's NOCASE
  /// folds only ASCII letters.
  String _columnType(JetColumn c) => switch (c.type) {
    .text || .memo => '${c.sqlType(jet.version)} COLLATE NOCASE',
    _ => c.sqlType(jet.version),
  };
}

String _quote(String name) => '"${name.replaceAll('"', '""')}"';

/// Whether [sql] may name table [name], outside its strings: SQLite, like
/// Access, matches names without regard to case. A false match only copies
/// a table early.
bool _names(String sql, String name) {
  final lower = sql
      .replaceAll(RegExp(r"'(?:[^']|'')*'|" r'"(?:[^"]|"")*"'), "''")
      .toLowerCase();
  final target = name.toLowerCase();
  for (
    var at = lower.indexOf(target);
    at >= 0;
    at = lower.indexOf(target, at + 1)
  ) {
    final before = at == 0 ? '' : lower[at - 1];
    final end = at + target.length;
    final after = end == lower.length ? '' : lower[end];
    if (!_isWordChar(before) && !_isWordChar(after)) return true;
  }
  return false;
}

bool _isWordChar(String c) =>
    c.isNotEmpty && RegExp(r'[\p{L}\p{N}_$]', unicode: true).hasMatch(c);
