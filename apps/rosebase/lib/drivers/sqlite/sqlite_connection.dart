import 'dart:ffi';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../structure/table_structure.dart';
import '../worker/worker_connection.dart';
import 'sqlite_ddl_parser.dart';
import 'sqlite_worker.dart';

/// A SQLite database file, opened in a background isolate.
///
/// Cancelling calls `sqlite3_interrupt`, which is thread-safe, on the
/// connection from this isolate: the worker may be stuck in a single long
/// step and unable to read messages.
class SqliteConnection._(
  super._worker,
  @override final String name,
  final Database _interruptible,
) extends WorkerConnection {
  this {
    attach();
  }

  /// Opens the file at [path], which must exist.
  static Future<SqliteConnection> open(
    String path, {
    bool readOnly = false,
  }) async {
    final worker = await WorkerConnection.spawn(sqliteWorkerMain, (
      path,
      readOnly,
    ), debugName: 'sqlite ${p.basename(path)}');
    return SqliteConnection._(
      worker,
      p.basename(path),
      // Borrowed: this wrapper must never close the worker's connection.
      sqlite3.fromPointer(
        Pointer<Void>.fromAddress(worker.opened.handleAddress),
        borrowed: true,
      ),
    );
  }

  @override
  void interruptRunning() {
    if (!isClosed) _interruptible.interrupt();
  }

  @override
  SqlDialect get dialect => const SqliteDialect();

  @override
  Future<List<String>> listSchemas() async => const [];

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) async {
    final rows = await queryAll(
      this,
      "SELECT name, type FROM sqlite_master WHERE type IN ('table', 'view') "
      r"AND name NOT LIKE 'sqlite\_%' ESCAPE '\' ORDER BY name",
    );
    return [
      for (var r = 0; r < rows.rowCount; r++)
        SchemaObject(
          rows.format(r, 0),
          rows.format(r, 1) == 'view' ? .view : .table,
        ),
    ];
  }

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async {
    final table = dialect.quoteLiteral(name);
    final columns = await queryAll(
      this,
      'SELECT name, type, "notnull", dflt_value, pk '
      'FROM pragma_table_info($table) ORDER BY cid',
    );
    final indexes = await queryAll(
      this,
      'SELECT il.name, il."unique", ii.name, il.origin FROM pragma_index_list($table) il '
      'JOIN pragma_index_info(il.name) ii ORDER BY il.name, ii.seqno',
    );
    final byIndex =
        <String, ({bool unique, bool automatic, List<String> columns})>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      final index = byIndex.putIfAbsent(
        indexes.format(r, 0),
        () => (
          unique: indexes.format(r, 1) == '1',
          // Not from a CREATE INDEX.
          automatic: indexes.format(r, 3) != 'c',
          columns: <String>[],
        ),
      );
      // An expression index has no column name.
      index.columns.add(
        indexes.isNull(r, 2) ? '<expression>' : indexes.format(r, 2),
      );
    }
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.isNull(r, 1) ? '' : columns.format(r, 1),
            notNull: columns.format(r, 2) == '1',
            defaultValue: columns.isNull(r, 3) ? null : columns.format(r, 3),
            primaryKeyPosition: int.parse(columns.format(r, 4)),
          ),
      ],
      indexes: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          IndexInfo(
            name: key,
            unique: value.unique,
            columns: value.columns,
            automatic: value.automatic,
          ),
      ],
    );
  }

  @override
  Future<String> tableDdl(String name, {String? schema}) async {
    final rows = await queryAll(
      this,
      'SELECT sql FROM sqlite_master '
      'WHERE tbl_name = ${dialect.quoteLiteral(name)} AND sql IS NOT NULL '
      "ORDER BY type NOT IN ('table', 'view'), type, name",
    );
    if (rows.rowCount == 0) throw SqlException('No table named $name');
    return [for (var r = 0; r < rows.rowCount; r++) '${rows.format(r, 0)};']
        .join('\n\n');
  }

  @override
  Future<List<IncomingReference>> referencesTo(
    String name, {
    String? schema,
  }) async {
    final target = dialect.quoteLiteral(name);
    // A key that names no columns points at the primary key.
    final rows = await queryAll(
      this,
      'SELECT m.name, f.id, f."from", '
      'coalesce(f."to", (SELECT p.name FROM pragma_table_info($target) p '
      'WHERE p.pk = f.seq + 1)), f.on_update, f.on_delete '
      'FROM sqlite_master m JOIN pragma_foreign_key_list(m.name) f '
      "WHERE m.type = 'table' AND f.\"table\" = $target COLLATE NOCASE "
      'ORDER BY m.name, f.id, f.seq',
    );
    final keys = <(String, String), IncomingReference>{};
    for (var r = 0; r < rows.rowCount; r++) {
      final table = rows.format(r, 0);
      final reference = keys[(table, rows.format(r, 1))] ??= IncomingReference(
        table: table,
        key: ForeignKeyDef(
          name: '',
          targetTable: name,
          onUpdate: ReferenceAction.parse(rows.format(r, 4)),
          onDelete: ReferenceAction.parse(rows.format(r, 5)),
        ),
      );
      keys[(table, rows.format(r, 1))] = IncomingReference(
        table: table,
        key: reference.key.copyWith(
          columns: [...reference.key.columns, rows.format(r, 2)],
          targetColumns: [
            ...reference.key.targetColumns,
            if (!rows.isNull(r, 3)) rows.format(r, 3),
          ],
        ),
      );
    }
    return [...keys.values];
  }

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) async {
    final rows = await queryAll(
      this,
      'SELECT type, sql FROM sqlite_master '
      'WHERE tbl_name = ${dialect.quoteLiteral(name)} AND sql IS NOT NULL '
      "ORDER BY type <> 'table', type, name",
    );
    if (rows.rowCount == 0 || rows.format(0, 0) != 'table') {
      throw SqlException('No table named $name');
    }
    final table = parseCreateTable(rows.format(0, 1));
    return TableStructure(
      name: name,
      options: table.options,
      columns: table.columns,
      keys: table.keys,
      foreignKeys: table.foreignKeys,
      checks: table.checks,
      indexes: [
        for (var r = 1; r < rows.rowCount; r++)
          if (rows.format(r, 0) == 'index')
            ?parseCreateIndex(rows.format(r, 1)),
      ],
      triggers: [
        for (var r = 1; r < rows.rowCount; r++)
          if (rows.format(r, 0) == 'trigger')
            ?parseCreateTrigger(rows.format(r, 1)),
      ],
    );
  }
}
