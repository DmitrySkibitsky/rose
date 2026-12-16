import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../form_design.dart';
import '../schema.dart';
import '../sqlite/sqlite_worker.dart';
import '../worker/worker_protocol.dart';
import 'access_ddl.dart';
import 'access_domain.dart';
import 'access_forms.dart';
import 'access_functions.dart';
import 'access_sql.dart';
import 'access_writes.dart';
import 'jet_complex.dart';
import 'jet_crypto.dart';
import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_forms.dart';
import 'jet_macros.dart';
import 'jet_vba.dart';
import 'jet_queries.dart';
import 'jet_relationships.dart';
import 'jet_table.dart';
import 'jet_table_creator.dart';
import 'jet_table_writer.dart';

/// The schema of the copy that describes the file's tables: what the
/// connection's schema methods read (`docs/architecture/008-access.md`).
const accessCatalogSchema = 'jet';

/// Rows copied between two looks at the worker's messages, so that a cancel
/// reaches a long copy.
const _rowsPerStep = 2000;

/// Entry point of the isolate that owns one Access file and the in-memory
/// SQLite database its queries run in; the file is written unless the data
/// source is read-only or the file cannot be.
void accessWorkerMain((SendPort, (String, bool, String?)) message) {
  final (replies, (path, readOnly, password)) = message;
  final JetDatabase jet;
  try {
    jet = JetDatabase.open(path, writable: !readOnly, password: password);
  } on JetPasswordException catch (e) {
    replies.send(OpenFailedReply(PasswordRequired(wrong: e.given)));
    return;
  } on JetFormatException catch (e) {
    replies.send(OpenFailedReply(SqlException(e.message)));
    return;
  } on FileSystemException catch (e) {
    replies.send(OpenFailedReply(SqlException(e.message)));
    return;
  }
  final db = sqlite3.openInMemory();
  registerAccessFunctions(db);
  registerDomainFunctions(db);
  final fileBlock = readOnly ? null : accessFileWriteBlock(path, jet);
  final copy = _Copy(
    jet,
    db,
    path: readOnly || fileBlock != null ? null : path,
    fileBlock: fileBlock,
  );
  db.createFunction(
    functionName: 'acc_attachments',
    argumentCount: const AllowedArgumentCount(3),
    function: (args) => switch (args) {
      [final String table, final int rowid, final String column] =>
        copy.attachmentsOf(table, rowid, column),
      _ => null,
    },
  );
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
    translate: copy.translate,
    guardWrite: copy.guard,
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
        copy.close();
        jet.close();
        commands.close();
    }
  });
}

/// The file's tables and queries as SQLite sees them: a table is copied,
/// a query that selects becomes a view, when a statement first names it,
/// and stays for the connection's life.
class _Copy(
  final JetDatabase jet,
  final Database db, {

  /// The file's path when its rows are written; null for a read-only copy.
  final String? path,

  /// Why the whole file cannot be written, which every table then tells.
  final TableWriteBlock? fileBlock,
}) {
  late final writes = switch (path) {
    _? => AccessWrites(
      db,
      sourceOf: (name) {
        final source = _source(name);
        return (jet: source.jet, path: source.jet.file.path, name: source.name);
      },
      reload: _reload,
      changedElsewhere: _changedElsewhere,
      written: _noteFile,
    ),
    null => null,
  };

  /// The files as this connection last read or wrote them, its own and
  /// those of its linked tables: when one differs, another connection or
  /// program wrote it, and the copy is stale.
  late var _stamp = _stampOf();

  String _stampOf() => [
    for (final file in [jet.file.path, ..._linkedFiles.keys])
      () {
        try {
          final stat = File(file).statSync();
          return '$file:${stat.modified.microsecondsSinceEpoch}:${stat.size}';
        } on FileSystemException {
          return '$file:-';
        }
      }(),
  ].join('|');

  bool _changedElsewhere() => _stampOf() != _stamp;

  void _noteFile() => _stamp = _stampOf();

  /// Drops every copied table and view and forgets the pages read, so that
  /// the next statements read the file as it is now.
  void _refresh() {
    for (final row in db.select(
      "SELECT type, name FROM main.sqlite_master WHERE type IN ('view', 'table') "
      "ORDER BY type = 'table'",
    )) {
      db.execute(
        'DROP ${row['type'] == 'view' ? 'VIEW' : 'TABLE'} IF EXISTS '
        'main.${_quote(row['name'] as String)}',
      );
    }
    _ready.clear();
    _forgetCascades(null);
    writes?.forgetAll();
    jet.forgetAll();
    for (final linked in _linkedFiles.values) {
      linked.forgetAll();
    }
    // Tables, queries and relationships may have come or gone.
    _tablesRead = null;
    _linksRead = null;
    _queriesRead = null;
    _viewsRead = null;
    _cascadesRead = null;
    _rewriteCatalog();
    _noteFile();
  }

  /// Tables and views made, by lower-case name.
  final _ready = <String>{};

  /// Queries whose view is being made: one that names itself through
  /// others fails in SQLite instead of looping here.
  final _making = <String>{};

  // What the file's catalog holds, read again by _refresh.
  List<String> get _tables => _tablesRead ??= [
    for (final t in jet.userTables) t.name,
    for (final t in jet.linkedTables) t.name,
  ];
  List<String>? _tablesRead;

  Map<String, JetObject> get _links => _linksRead ??= {
    for (final t in jet.linkedTables) t.name.toLowerCase(): t,
  };
  Map<String, JetObject>? _linksRead;

  /// The files linked tables come from, by path: open for writing when
  /// this file is.
  final _linkedFiles = <String, JetDatabase>{};

  /// Table [name]: the file's own, or the one a link names in another
  /// file, with its name there and why its rows cannot be written. Throws
  /// a [SqlException] for a link whose file is not found.
  ({JetTable table, JetDatabase jet, String name, TableWriteBlock? block})
  _source(String name) {
    final link = _links[name.toLowerCase()];
    if (link == null) {
      final table = jet.table(name)!;
      return (
        table: table,
        jet: jet,
        name: name,
        block: path == null && fileBlock == null
            ? null
            : accessTableWriteBlock(table, fileBlock),
      );
    }
    final found = resolveLinkedFile(jet.file.path, link.linkedFile!);
    if (found == null) {
      throw SqlException(
        'Table $name is linked from ${link.linkedFile}, '
        'which is not found beside this file',
      );
    }
    final linked = _linkedFiles[found] ??= JetDatabase.open(
      found,
      writable: path != null,
    );
    final foreign = link.foreignName ?? name;
    final table = linked.table(foreign);
    if (table == null) {
      throw SqlException('Table $name is not in $found any longer');
    }
    return (
      table: table,
      jet: linked,
      name: foreign,
      block: path == null
          ? null
          : accessTableWriteBlock(table, accessFileWriteBlock(found, linked)),
    );
  }

  void close() {
    for (final linked in _linkedFiles.values) {
      linked.close();
    }
  }

  List<JetQuery> get _queries => _queriesRead ??= readQueries(jet);
  List<JetQuery>? _queriesRead;

  Map<String, JetQuery> get _views => _viewsRead ??= {
    for (final q in _queries)
      if (q.type.selects) q.name.toLowerCase(): q,
  };
  Map<String, JetQuery>? _viewsRead;

  /// The file's VBA, or none when its project cannot be read: the code is
  /// only shown, and the rest of the file opens without it.
  List<VbaModule> _vbaModules(JetStorage storage) {
    try {
      return readVbaModules(storage);
    } on FormatException {
      return const [];
    }
  }

  void writeCatalog() {
    db.execute("ATTACH DATABASE ':memory:' AS $accessCatalogSchema");
    db.execute('''
      CREATE TABLE $accessCatalogSchema.tables (
        name TEXT NOT NULL COLLATE NOCASE, write_block TEXT);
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
      CREATE TABLE $accessCatalogSchema.forms (
        name TEXT NOT NULL COLLATE NOCASE, design TEXT, error TEXT);
      CREATE TABLE $accessCatalogSchema.reports (
        name TEXT NOT NULL COLLATE NOCASE, design TEXT, error TEXT);
      CREATE TABLE $accessCatalogSchema.macros (
        name TEXT NOT NULL COLLATE NOCASE, definition TEXT NOT NULL);
      CREATE TABLE $accessCatalogSchema.modules (
        name TEXT NOT NULL COLLATE NOCASE, position INTEGER NOT NULL,
        kind TEXT NOT NULL, source TEXT NOT NULL);
    ''');
    _fillCatalog();
    if (writes case final writes?) {
      writes.start();
      _protectCatalog();
    } else {
      // The copy only reads: a write would change it and not the file.
      db.execute('PRAGMA query_only = ON');
    }
  }

  static const _catalogTables = [
    'tables',
    'columns',
    'indexes',
    'queries',
    'forms',
    'reports',
    'macros',
    'modules',
  ];

  /// The catalog describes the file: it changes only with it.
  void _protectCatalog() {
    for (final name in _catalogTables) {
      for (final event in const ['INSERT', 'UPDATE', 'DELETE']) {
        db.execute(
          'CREATE TRIGGER $accessCatalogSchema.no_${event.toLowerCase()}_$name '
          'BEFORE $event ON $name '
          "BEGIN SELECT RAISE(ABORT, 'The catalog cannot be changed'); END",
        );
      }
    }
  }

  /// The files attached in [column] to the copy's row [rowid] of [table],
  /// as JSON: a list of `{name, data}`, the data in base64; null for a
  /// row the file does not have yet. The copy's rows of a table are its
  /// stored rows in order, unless this connection wrote it.
  String? attachmentsOf(String table, int rowid, String column) {
    final source = _source(table);
    final file = source.jet.file;
    final at = source.table.columns.indexWhere(
      (c) => c.name.toLowerCase() == column.toLowerCase(),
    );
    final complex = jetComplexColumns(
      source.jet,
      source.table,
    )[at < 0 ? null : source.table.columns[at]];
    if (complex == null) return null;
    final JetStoredRow? row;
    if (writes?.placeOf(table, rowid) case final place?) {
      row = source.table.storedRowAt(file, place.page, place.row);
    } else if (writes == null) {
      row = source.table.storedRows(file).skip(rowid - 1).firstOrNull;
    } else {
      row = null;
    }
    final number = row?.values[at];
    if (number is! int) return null;
    int value(String name) =>
        complex.values.columns.indexWhere((c) => c.name.toLowerCase() == name);
    final (fileName, fileData) = (value('filename'), value('filedata'));
    return jsonEncode([
      for (final r in complex.values.rows(file))
        if (r[complex.foreignKey] == number)
          if (r[fileData] case final Uint8List data)
            {
              'name': r[fileName],
              'data': base64.encode(jetAttachmentFile(data)),
            },
    ]);
  }

  /// The pictures the forms share, read when a form first asks.
  late final _sharedImages = jetSharedImages(jet);

  /// A picture a form does not embed: one it shares with the others, or a
  /// linked file found as a linked table's file is.
  Uint8List? _picture(int type, String name) {
    if (type == 2) return _sharedImages[name.toLowerCase()];
    final path = resolveLinkedFile(jet.file.path, name);
    if (path == null) return null;
    try {
      return File(path).readAsBytesSync();
    } on FileSystemException {
      return null;
    }
  }

  /// Writes the catalog again, from the file as it is now.
  void _rewriteCatalog() {
    final readOnly = writes == null;
    if (readOnly) db.execute('PRAGMA query_only = OFF');
    try {
      for (final name in _catalogTables) {
        if (!readOnly) {
          for (final event in const ['insert', 'update', 'delete']) {
            db.execute(
              'DROP TRIGGER IF EXISTS $accessCatalogSchema.no_${event}_$name',
            );
          }
        }
        db.execute('DELETE FROM $accessCatalogSchema.$name');
      }
      _fillCatalog();
      if (!readOnly) _protectCatalog();
    } finally {
      if (readOnly) db.execute('PRAGMA query_only = ON');
    }
  }

  void _fillCatalog() {
    final table = db.prepare(
      'INSERT INTO $accessCatalogSchema.tables VALUES (?, ?)',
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
    final form = db.prepare(
      'INSERT INTO $accessCatalogSchema.forms VALUES (?, ?, ?)',
    );
    final report = db.prepare(
      'INSERT INTO $accessCatalogSchema.reports VALUES (?, ?, ?)',
    );
    final macro = db.prepare(
      'INSERT INTO $accessCatalogSchema.macros VALUES (?, ?)',
    );
    final module = db.prepare(
      'INSERT INTO $accessCatalogSchema.modules VALUES (?, ?, ?, ?)',
    );
    db.execute('BEGIN');
    try {
      for (final name in _tables) {
        final JetTable definition;
        final TableWriteBlock? block;
        try {
          (table: definition, jet: _, name: _, :block) = _source(name);
        } on Exception {
          // A link whose file is not found: listed, and reading it says
          // why it cannot be.
          table.execute([name, TableWriteBlock.linkedTable.name]);
          continue;
        }
        table.execute([name, block?.name]);
        final complex = jetComplexColumns(jet, definition);
        for (final (i, c) in definition.columns.indexed) {
          column.execute([
            name,
            i,
            c.name,
            // An attachment column is of its own type, as Access shows it.
            if (complex[c]?.kind == .attachment)
              'ATTACHMENT'
            else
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
      if (JetStorage.read(jet) case final storage?) {
        for (final (i, m) in _vbaModules(storage).indexed) {
          module.execute([m.name, i, m.kind.name, m.source]);
        }
        for (final MapEntry(:key, :value) in readMacros(storage).entries) {
          macro.execute([key, jsonEncode(value.toJson())]);
        }
        for (final name in jetFormStorages(storage).keys) {
          try {
            final design = formDesignOf(
              readFormDesign(storage, name),
              pictures: _picture,
            );
            form.execute([name, jsonEncode(design.toJson()), null]);
          } on JetUnreadableForm catch (e) {
            form.execute([name, null, '$e']);
          } on JetFormatException catch (e) {
            form.execute([name, null, e.message]);
          }
        }
        for (final name in jetReportStorages(storage).keys) {
          try {
            final design = reportDesignOf(
              readReportDesign(storage, name),
              pictures: _picture,
            );
            report.execute([name, jsonEncode(design.toJson()), null]);
          } on JetUnreadableForm catch (e) {
            report.execute([name, null, '$e']);
          } on JetFormatException catch (e) {
            report.execute([name, null, e.message]);
          }
        }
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
      form.close();
      report.close();
      macro.close();
      module.close();
    }
  }

  /// The change to the file's tables the statement being run makes:
  /// [translate] reads it and gives SQLite [_ddlStatement], which changes
  /// nothing, in its place; [guard] writes it.
  AccessDdl? _ddl;

  /// Prepared, never run: a statement without rows, so that the runner
  /// hands it to [guard].
  static const _ddlStatement = 'ANALYZE temp';

  void _changeTables(AccessDdl ddl) {
    final writes = this.writes;
    if (writes == null) {
      throw const SqlException(
        'The file is open read-only: its tables are not changed',
      );
    }
    if (!db.autocommit) {
      throw const SqlException(
        'Tables are created and dropped outside a transaction here',
      );
    }
    if (fileBlock case final block?) {
      throw SqlException('The file is not changed here (${block.name})');
    }
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
    writes.changeFile(jet.file.path, jet, () {
      switch (ddl) {
        case CreateTable(:final name, :final columns, :final indexes):
          jetCreateTable(jet, name, columns, indexes, now: stamp);
        case MakeTable(:final name, :final columns, :final rows):
          final table = jetCreateTable(
            jet,
            name,
            columns,
            const [],
            now: stamp,
          );
          final writer = JetTableWriter(jet.file, table);
          for (final row in rows) {
            writer.insert(row);
          }
          writer.finish();
        case AddColumn(:final table, :final column):
          if (_links.containsKey(table.toLowerCase())) {
            throw SqlException(
              'Table $table is linked from another file: change it there',
            );
          }
          jetAddColumn(jet, table, column);
        case CreateIndex(:final table, :final index):
          if (_links.containsKey(table.toLowerCase())) {
            throw SqlException(
              'Table $table is linked from another file: change it there',
            );
          }
          jetCreateIndex(jet, table, index);
        case DropTable(:final name):
          if (_links.containsKey(name.toLowerCase())) {
            throw SqlException(
              'Table $name is linked from another file: delete the link in '
              'Access',
            );
          }
          jetDropTable(jet, name);
      }
    });
    // The new catalog, and no copy of a table that is gone.
    _refresh();
  }

  /// Runs a statement that returns no rows: through the writes when the
  /// file is written. A rollback can take tables and views copied in its
  /// transaction with it: those are read again when next named.
  void guard(String statement, void Function() run) {
    if (_ddl case final ddl? when statement == _ddlStatement) {
      _ddl = null;
      _changeTables(ddl);
      return;
    }
    switch (writes) {
      case final writes?:
        writes.guard(statement, run);
      case null:
        run();
    }
    if (RegExp(r'^\s*ROLLBACK\b', caseSensitive: false).hasMatch(statement)) {
      final present = {
        for (final row in db.select(
          "SELECT name FROM main.sqlite_master WHERE type IN ('table', 'view')",
        ))
          (row['name'] as String).toLowerCase(),
      };
      for (final name in _ready.toList()) {
        if (present.contains(name)) continue;
        _ready.remove(name);
        _forgetCascades(name);
        writes?.forgetTable(name);
      }
    }
  }

  /// Drops the copy of [table], which the next statement naming it reads
  /// again from the file.
  void _reload(String table) {
    db.execute('DROP TABLE IF EXISTS main.${_quote(table)}');
    _ready.remove(table.toLowerCase());
    _forgetCascades(table);
    writes?.forgetTable(table);
  }

  /// Copies the tables [sql] names and makes the views of the queries it
  /// names, those not there yet.
  Future<void> readTablesOf(String sql, bool Function() cancelled) async {
    // Another connection or program wrote the file: read it again, unless
    // a transaction holds the copy.
    if (db.autocommit && _changedElsewhere()) _refresh();
    final wanted = _withCascades({
      for (final name in _tables)
        if (_names(sql, name) || _namesInString(sql, name)) name.toLowerCase(),
    });
    for (final name in _tables) {
      if (_ready.contains(name.toLowerCase()) ||
          !wanted.contains(name.toLowerCase())) {
        continue;
      }
      try {
        final source = _source(name);
        await _copyTable(
          source.table,
          source.jet,
          name,
          writable: source.block == null,
          cancelled,
        );
      } on JetFormatException catch (e) {
        throw SqlException(e.message);
      }
      if (cancelled()) return;
    }
    _makeCascades();
    // A saved action query EXECUTE runs reads the tables its own SQL names.
    final executed = {
      for (final m in RegExp(
        r'(?:^|;)\s*EXEC(?:UTE)?\s+(?:\[([^\]]+)\]|([^\s;]+))',
        caseSensitive: false,
      ).allMatches(sql))
        (m[1] ?? m[2]!).toLowerCase(),
    };
    for (final query in _queries) {
      final key = query.name.toLowerCase();
      if (query.type.selects ||
          _making.contains(key) ||
          !executed.contains(key)) {
        continue;
      }
      _making.add(key);
      try {
        await readTablesOf(query.sql, cancelled);
      } finally {
        _making.remove(key);
      }
      if (cancelled()) return;
    }
    for (final MapEntry(key: key, value: query) in _views.entries) {
      final named = _names(sql, query.name);
      if (_ready.contains(key) ||
          _making.contains(key) ||
          !(named || _namesInString(sql, query.name))) {
        continue;
      }
      _making.add(key);
      try {
        await readTablesOf(query.sql, cancelled);
        if (cancelled()) return;
        _createView(query);
      } on SqlException {
        // A query only a string names may be text, not a domain: what it
        // cannot be made is told when a statement does name it.
        if (named) rethrow;
      } finally {
        _making.remove(key);
      }
    }
  }

  void _createView(JetQuery query) {
    final String select;
    try {
      select = translate(query.sql);
    } on SqlException catch (e) {
      throw SqlException('Query ${query.name}: ${e.message}');
    }
    final readOnly = writes == null;
    if (readOnly) db.execute('PRAGMA query_only = OFF');
    try {
      db.execute('CREATE VIEW ${_quote(query.name)} AS $select');
      _ready.add(query.name.toLowerCase());
    } on SqliteException catch (e) {
      throw SqlException('Query ${query.name}: ${e.message}');
    } finally {
      if (readOnly) db.execute('PRAGMA query_only = ON');
    }
  }

  /// [statement] in SQLite's SQL. A crosstab query has a column for each
  /// of its pivot's values, which the copy gives unless it lists them: it
  /// is translated once the tables it reads are in the copy.
  ///
  /// `EXECUTE name` runs saved query `name`, as Access SQL does.
  String translate(String statement) {
    _ddl = null;
    var sql = statement;
    if (_executed(statement) case final query?) {
      switch (query.type) {
        case .passThrough:
          throw SqlException(
            'Query ${query.name} is passed through to another server',
          );
        case .select ||
            .crossTab ||
            .union ||
            .append ||
            .update ||
            .delete ||
            .dataDefinition ||
            .makeTable:
          sql = query.sql;
      }
    }
    if (makeTableOf(sql) case (:final table, :final select)?) {
      // The rows first, in the copy: the table is made of what they hold.
      final ResultSet rows;
      try {
        rows = db.select(
          translateAccessSql(expandCrosstabs(select, _crosstab)),
        );
      } on SqliteException catch (e) {
        throw SqlException(e.message);
      }
      final values = [for (final r in rows.rows) r];
      _ddl = MakeTable(
        table,
        makeTableColumns(rows.columnNames, values),
        values,
      );
      return _ddlStatement;
    }
    if (parseAccessDdl(sql) case final ddl?) {
      _ddl = ddl;
      return _ddlStatement;
    }
    return translateAccessSql(expandCrosstabs(sql, _crosstab));
  }

  /// The saved query `EXECUTE name` (or `EXEC`) in [sql] runs; null when
  /// [sql] is not one. Throws when there is no such query.
  JetQuery? _executed(String sql) {
    final m = RegExp(
      r'^\s*EXEC(?:UTE)?\s+(?:\[([^\]]+)\]|(\S+?))\s*;?\s*$',
      caseSensitive: false,
    ).firstMatch(sql);
    if (m == null) return null;
    final name = (m[1] ?? m[2]!).toLowerCase();
    for (final q in _queries) {
      if (q.name.toLowerCase() == name) return q;
    }
    throw SqlException('No query named ${m[1] ?? m[2]}');
  }

  /// The Access SQL of [crosstab], a column for each value of its pivot.
  String _crosstab(AccessCrosstab crosstab) {
    final values = switch (crosstab.listed) {
      final listed? => [
        for (final literal in listed)
          (
            literal: literal,
            name: literal.replaceAll(RegExp('^["\'#]|["\'#]\$'), ''),
          ),
      ],
      null => () {
        try {
          return [
            for (final row in db.select(
              translateAccessSql(crosstab.valuesQuery),
            ))
              crosstabValue(row.values.first),
          ];
        } on SqliteException catch (e) {
          throw SqlException(e.message);
        }
      }(),
    };
    return crosstab.query(
      [for (final v in values) v.literal],
      [for (final v in values) v.name],
    );
  }

  /// The relationships that change other tables' rows with a row's, in
  /// the copy's names: those of each file whose tables this one has,
  /// its own or linked (docs/architecture/008-access.md#relationships).
  List<_Cascade> get _cascades => _cascadesRead ??= _readCascades();
  List<_Cascade>? _cascadesRead;

  List<_Cascade> _readCascades() {
    final out = <_Cascade>[];
    // Each file's tables by their name there, and the copy's name for each.
    final files = <JetDatabase, Map<String, String>>{};
    for (final name in _tables) {
      try {
        final source = _source(name);
        (files[source.jet] ??= {})[source.name.toLowerCase()] = name;
      } on SqlException {
        // A link whose file is not found has no relationships here.
      }
    }
    for (final MapEntry(key: file, value: names) in files.entries) {
      for (final r in readRelationships(file)) {
        if (!r.enforced || !r.cascades) continue;
        final parent = names[r.referencedTable.toLowerCase()];
        final child = names[r.table.toLowerCase()];
        if (parent == null || child == null) continue;
        out.add((
          relationship: r,
          parent: parent,
          child: child,
          trigger: 'access_cascade_${out.length}',
        ));
      }
    }
    return out;
  }

  /// The cascades whose triggers are in the copy, by trigger name.
  final _madeCascades = <String>{};

  /// [tables] (lower case) and the tables their rows cascade into, so that
  /// a statement on a parent has its children in the copy to change.
  Set<String> _withCascades(Set<String> tables) {
    // A copy that only reads changes nothing to cascade.
    if (writes == null) return tables;
    final out = {...tables};
    var grew = true;
    while (grew) {
      grew = false;
      for (final c in _cascades) {
        if (out.contains(c.parent.toLowerCase()) &&
            out.add(c.child.toLowerCase())) {
          grew = true;
        }
      }
    }
    return out;
  }

  /// Triggers that change a child's rows with its parent's, as Access
  /// does, for each cascade whose tables are both in the copy. A child the
  /// writer cannot change refuses the change instead.
  void _makeCascades() {
    final writes = this.writes;
    if (writes == null) return;
    for (final c in _cascades) {
      if (_madeCascades.contains(c.trigger) ||
          !_ready.contains(c.parent.toLowerCase()) ||
          !_ready.contains(c.child.toLowerCase())) {
        continue;
      }
      final r = c.relationship;
      final parent = _quote(c.parent);
      final child = _quote(c.child);
      final match = [
        for (final (i, column) in r.columns.indexed)
          '${_quote(column)} = OLD.${_quote(r.referencedColumns[i])}',
      ].join(' AND ');
      final blocked = _source(c.child).block != null;
      String body(String change) => blocked
          ? "SELECT RAISE(ABORT, 'Rows of ${c.child.replaceAll("'", "''")} "
                "would change with this row, and they cannot be written "
                "here');"
          : '$change;';
      if (r.flags & 0x1000 != 0 || r.flags & 0x2000 != 0) {
        final change = r.flags & 0x1000 != 0
            ? 'DELETE FROM main.$child WHERE $match'
            : 'UPDATE main.$child SET '
                  '${[for (final column in r.columns) '${_quote(column)} = NULL'].join(', ')} '
                  'WHERE $match';
        db.execute(
          'CREATE TEMP TRIGGER "${c.trigger}_d" AFTER DELETE ON main.$parent '
          'WHEN EXISTS (SELECT 1 FROM main.$child WHERE $match) '
          'BEGIN ${body(change)} END',
        );
      }
      if (r.flags & 0x100 != 0) {
        final changed = [
          for (final column in r.referencedColumns)
            'OLD.${_quote(column)} IS NOT NEW.${_quote(column)}',
        ].join(' OR ');
        final set = [
          for (final (i, column) in r.columns.indexed)
            '${_quote(column)} = NEW.${_quote(r.referencedColumns[i])}',
        ].join(', ');
        db.execute(
          'CREATE TEMP TRIGGER "${c.trigger}_u" AFTER UPDATE '
          'ON main.$parent WHEN ($changed) AND '
          'EXISTS (SELECT 1 FROM main.$child WHERE $match) '
          'BEGIN ${body('UPDATE main.$child SET $set WHERE $match')} END',
        );
      }
      _madeCascades.add(c.trigger);
    }
  }

  /// Drops the cascades of [table], or of every table for null: their
  /// triggers name tables the copy no longer has.
  void _forgetCascades(String? table) {
    for (final c in _cascades) {
      if (!_madeCascades.contains(c.trigger)) continue;
      if (table != null &&
          c.parent.toLowerCase() != table.toLowerCase() &&
          c.child.toLowerCase() != table.toLowerCase()) {
        continue;
      }
      db.execute('DROP TRIGGER IF EXISTS temp."${c.trigger}_d"');
      db.execute('DROP TRIGGER IF EXISTS temp."${c.trigger}_u"');
      _madeCascades.remove(c.trigger);
    }
  }

  /// Copies [table] of [jet] as [name]; the changes to a [writable] one
  /// are tracked to be written.
  Future<void> _copyTable(
    JetTable table,
    JetDatabase jet,
    String name,
    bool Function() cancelled, {
    required bool writable,
  }) async {
    final file = jet.file;
    final columns = table.columns;
    // A complex column's cells show its values, not their number.
    final complexColumns = jetComplexColumns(jet, table);
    final complex = [
      for (final (i, c) in columns.indexed)
        if (complexColumns[c] case final complex?) (i, complex.texts(jet)),
    ];
    final q = _quote;
    final readOnly = writes == null;
    if (readOnly) db.execute('PRAGMA query_only = OFF');
    // A savepoint, not BEGIN: the statement may run in the user's
    // transaction.
    db.execute('SAVEPOINT access_copy');
    try {
      String create({required bool defaults}) =>
          'CREATE TABLE ${q(name)} (${[for (final c in columns) '${q(c.name)} ${_columnType(c)}'
                '${defaults ? _defaultOf(c) : ''}'].join(', ')})';
      try {
        db.execute(create(defaults: true));
      } on SqliteException {
        // A default SQLite does not take as one: rows get none here.
        db.execute(create(defaults: false));
      }
      final insert = db.prepare(
        'INSERT INTO ${q(name)} (rowid, '
        '${[for (final c in columns) q(c.name)].join(', ')}) VALUES '
        '(${List.filled(columns.length + 1, '?').join(', ')})',
      );
      try {
        var rowid = 0;
        for (final row in table.storedRows(file)) {
          final values = [...row.values];
          for (final (i, texts) in complex) {
            values[i] = texts[values[i]];
          }
          insert.execute([++rowid, ...values]);
          writes?.placed(name, rowid, (page: row.page, row: row.row));
          if (rowid % _rowsPerStep == 0) {
            // Lets a cancel in.
            await Future<void>.delayed(Duration.zero);
            if (cancelled()) break;
          }
        }
      } finally {
        insert.close();
      }
      if (cancelled()) {
        db.execute('ROLLBACK TO access_copy');
        db.execute('RELEASE access_copy');
        writes?.forgetTable(name);
        return;
      }
      if (writes case final writes? when writable) {
        writes.track(name, q(name));
      }
      db.execute('RELEASE access_copy');
      _ready.add(name.toLowerCase());
    } on Object {
      db.execute('ROLLBACK TO access_copy');
      db.execute('RELEASE access_copy');
      writes?.forgetTable(name);
      rethrow;
    } finally {
      if (readOnly) db.execute('PRAGMA query_only = ON');
    }
  }

  /// A column's default as SQLite's DEFAULT: the `DefaultValue` Access
  /// gives a row that names no value for it, as the copy then does.
  String _defaultOf(JetColumn c) {
    final value = c.defaultValue;
    if (value == null) return '';
    try {
      final select = translateAccessSql('SELECT $value');
      return ' DEFAULT (${select.substring('SELECT '.length)})';
    } on SqlException {
      return '';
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

/// Whether [sql] may name table or query [name] as a whole string, the
/// domain of `DLookup("…", "Name")`.
bool _namesInString(String sql, String name) {
  final target = name.toLowerCase();
  for (final m in RegExp(
    r"'((?:[^']|'')*)'|"
    r'"((?:[^"]|"")*)"',
  ).allMatches(sql)) {
    final text = (m[1] ?? m[2])!.trim().toLowerCase();
    if (text == target || text == '[$target]') return true;
  }
  return false;
}

/// Whether [sql] may name table [name], outside its strings: SQLite, like
/// Access, matches names without regard to case. A false match only copies
/// a table early.
bool _names(String sql, String name) {
  final target = name.toLowerCase();
  final lower = sql
      .replaceAll(
        RegExp(
          r"'(?:[^']|'')*'|"
          r'"(?:[^"]|"")*"',
        ),
        "''",
      )
      .toLowerCase();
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

/// A relationship that changes the rows of its child table with its
/// parent's, both in the copy's names, and the triggers that do it there.
typedef _Cascade = ({
  JetRelationship relationship,
  String parent,
  String child,
  String trigger,
});
