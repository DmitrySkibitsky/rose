import 'dart:convert';
import 'dart:ffi';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../database_connection.dart';
import '../form_design.dart';
import '../macro.dart';
import '../query_all.dart';
import '../schema.dart';
import '../sql_dialect.dart';
import '../structure/table_structure.dart';
import '../worker/worker_connection.dart';
import 'access_worker.dart';
import 'jet_queries.dart';

/// A Microsoft Access file, read in a background isolate into an in-memory
/// SQLite database that its queries run in
/// (`docs/architecture/008-access.md`). Cancelling interrupts SQLite as the
/// SQLite driver does.
class AccessConnection._(
  super._worker,
  @override final String name,
  final Database _interruptible,
) extends WorkerConnection implements FormSource {
  this {
    attach();
  }

  /// Opens the file at [path]; its rows are written back unless
  /// [readOnly] (`docs/architecture/008-access.md#writing-rows`).
  static Future<AccessConnection> open(
    String path, {
    required bool readOnly,

    /// An encrypted file's; a [PasswordRequired] says one is needed.
    String? password,
  }) async {
    final worker = await WorkerConnection.spawn(accessWorkerMain, (
      path,
      readOnly,
      password,
    ), debugName: 'access ${p.basename(path)}');
    return AccessConnection._(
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
  SqlDialect get dialect => const AccessDialect();

  @override
  Future<List<String>> listSchemas() async => const [];

  @override
  Future<List<SchemaObject>> listObjects({String? schema}) async {
    final tables = await queryAll(
      this,
      'SELECT name FROM $accessCatalogSchema.tables ORDER BY name',
    );
    final queries = await queryAll(
      this,
      'SELECT name, type FROM $accessCatalogSchema.queries ORDER BY name',
    );
    final types = JetQueryType.values.asNameMap();
    final forms = await queryAll(
      this,
      'SELECT name FROM $accessCatalogSchema.forms ORDER BY name',
    );
    final reports = await queryAll(
      this,
      'SELECT name FROM $accessCatalogSchema.reports ORDER BY name',
    );
    final modules = await queryAll(
      this,
      'SELECT name FROM $accessCatalogSchema.modules ORDER BY name',
    );
    return [
      for (var r = 0; r < tables.rowCount; r++)
        SchemaObject(tables.format(r, 0), .table),
      for (var r = 0; r < queries.rowCount; r++)
        if (types[queries.format(r, 1)] case final type? when type.selects)
          SchemaObject(queries.format(r, 0), .view),
      // An action query is what a server calls a procedure.
      for (var r = 0; r < queries.rowCount; r++)
        if (types[queries.format(r, 1)] case final type? when !type.selects)
          SchemaObject(queries.format(r, 0), .routine, detail: type.statement),
      for (var r = 0; r < forms.rowCount; r++)
        SchemaObject(forms.format(r, 0), .form),
      for (var r = 0; r < reports.rowCount; r++)
        SchemaObject(reports.format(r, 0), .report),
      for (var r = 0; r < modules.rowCount; r++)
        if (modules.format(r, 0) case final name
            when !VbaModule.isOwnedByObject(name))
          SchemaObject(name, .module),
    ];
  }

  @override
  Future<Macro?> macro(String name) async {
    final rows = await queryAll(
      this,
      'SELECT definition FROM $accessCatalogSchema.macros '
      'WHERE name = ${dialect.quoteLiteral(name)}',
    );
    if (rows.rowCount == 0) return null;
    return Macro.fromJson(
      jsonDecode(rows.format(0, 0)) as Map<String, Object?>,
    );
  }

  @override
  Future<VbaModule?> module(String name) async {
    final rows = await queryAll(
      this,
      'SELECT name, kind, source FROM $accessCatalogSchema.modules '
      'WHERE name = ${dialect.quoteLiteral(name)}',
    );
    if (rows.rowCount == 0) return null;
    return VbaModule(
      name: rows.format(0, 0),
      kind: VbaModuleKind.values.byName(rows.format(0, 1)),
      source: rows.format(0, 2),
    );
  }

  @override
  Future<FormDesign> formDesign(String name) => _design('forms', name);

  @override
  Future<FormDesign> reportDesign(String name) => _design('reports', name);

  Future<FormDesign> _design(String table, String name) async {
    final rows = await queryAll(
      this,
      'SELECT design, error FROM $accessCatalogSchema.$table '
      'WHERE name = ${dialect.quoteLiteral(name)}',
    );
    if (rows.rowCount == 0) {
      throw SqlException(
        table == 'forms' ? 'No form named $name' : 'No report named $name',
      );
    }
    if (!rows.isNull(0, 1)) throw SqlException(rows.format(0, 1));
    return FormDesign.fromJson(
      jsonDecode(rows.format(0, 0)) as Map<String, Object?>,
    );
  }

  @override
  Future<String?> actionQuery(String name) async {
    final rows = await queryAll(
      this,
      'SELECT sql, type FROM $accessCatalogSchema.queries '
      'WHERE name = ${dialect.quoteLiteral(name)}',
    );
    if (rows.rowCount == 0) return null;
    final type = JetQueryType.values.asNameMap()[rows.format(0, 1)];
    return type == null || type.selects ? null : rows.format(0, 0);
  }

  /// The Access SQL of saved query [name]; null if there is none.
  Future<String?> _querySql(String name) async {
    final rows = await queryAll(
      this,
      'SELECT sql FROM $accessCatalogSchema.queries '
      'WHERE name = ${dialect.quoteLiteral(name)}',
    );
    return rows.rowCount == 0 ? null : rows.format(0, 0);
  }

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async {
    if (await _querySql(name) != null) return _describeQuery(name);
    final table = dialect.quoteLiteral(name);
    final columns = await queryAll(
      this,
      'SELECT c.name, c.type, c.required, '
      '(SELECT i.position + 1 FROM $accessCatalogSchema.indexes i '
      'WHERE i.table_name = c.table_name AND i.column_name = c.name '
      'AND i.is_primary) '
      'FROM $accessCatalogSchema.columns c '
      'WHERE c.table_name = $table ORDER BY c.position',
    );
    if (columns.rowCount == 0) throw SqlException('No table named $name');
    final block = await queryAll(
      this,
      'SELECT write_block FROM $accessCatalogSchema.tables WHERE name = $table',
    );
    final indexes = await queryAll(
      this,
      'SELECT name, is_unique, column_name, is_primary '
      'FROM $accessCatalogSchema.indexes '
      'WHERE table_name = $table ORDER BY name, position',
    );
    final byIndex =
        <String, ({bool unique, bool primary, List<String> columns})>{};
    for (var r = 0; r < indexes.rowCount; r++) {
      byIndex
          .putIfAbsent(
            indexes.format(r, 0),
            () => (
              unique: indexes.format(r, 1) == '1',
              primary: indexes.format(r, 3) == '1',
              columns: <String>[],
            ),
          )
          .columns
          .add(indexes.format(r, 2));
    }
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.format(r, 1),
            notNull: columns.format(r, 2) == '1',
            attachments: columns.format(r, 1) == 'ATTACHMENT',
            primaryKeyPosition: columns.isNull(r, 3)
                ? 0
                : int.parse(columns.format(r, 3)),
          ),
      ],
      indexes: [
        for (final MapEntry(:key, :value) in byIndex.entries)
          IndexInfo(
            name: key,
            unique: value.unique,
            columns: value.columns,
            automatic: value.primary,
          ),
      ],
      writeBlock: block.rowCount == 0 || block.isNull(0, 0)
          ? null
          : TableWriteBlock.values.asNameMap()[block.format(0, 0)],
    );
  }

  /// A saved query's columns, from its view in the copy, which naming it
  /// makes.
  Future<TableDetails> _describeQuery(String name) async {
    // Names the query, which makes its view.
    await queryAll(
      this,
      'SELECT * FROM ${dialect.quoteIdentifier(name)} WHERE 1 = 0',
    );
    final columns = await queryAll(
      this,
      'SELECT name, type FROM pragma_table_info(${dialect.quoteLiteral(name)})',
    );
    return TableDetails(
      name: name,
      columns: [
        for (var r = 0; r < columns.rowCount; r++)
          ColumnInfo(
            name: columns.format(r, 0),
            declaredType: columns.format(r, 1),
            notNull: false,
            primaryKeyPosition: 0,
          ),
      ],
      indexes: const [],
    );
  }

  /// A table's definition in Access SQL's DDL, a saved query's SQL.
  @override
  Future<String> tableDdl(String name, {String? schema}) async =>
      await _querySql(name) ?? _ddl(await tableStructure(name));

  /// The reader does not read the file's relationships.
  @override
  Future<List<IncomingReference>> referencesTo(
    String name, {
    String? schema,
  }) async => const [];

  @override
  Future<TableStructure> tableStructure(String name, {String? schema}) async {
    final details = await describeTable(name);
    final primary = details.indexes.where((i) => i.automatic).firstOrNull;
    return TableStructure(
      name: details.name,
      columns: [
        for (final c in details.columns)
          ColumnDef(name: c.name, type: c.declaredType, notNull: c.notNull),
      ],
      keys: [
        if (primary != null)
          KeyDef(name: primary.name, columns: primary.columns, primary: true),
      ],
      indexes: [
        for (final index in details.indexes)
          if (!index.automatic)
            IndexDef(
              name: index.name,
              columns: index.columns,
              unique: index.unique,
            ),
      ],
    );
  }

  /// The table in Access SQL's data definition language.
  String _ddl(TableStructure table) {
    final q = dialect.quoteIdentifier;
    final lines = [
      for (final c in table.columns)
        '  ${q(c.name)} ${c.type}${c.notNull ? ' NOT NULL' : ''}',
      for (final k in table.keys)
        '  CONSTRAINT ${q(k.name)} PRIMARY KEY '
            '(${k.columns.map(q).join(', ')})',
    ];
    return [
      'CREATE TABLE ${q(table.name)} (\n${lines.join(',\n')}\n);',
      for (final i in table.indexes)
        'CREATE ${i.unique ? 'UNIQUE ' : ''}INDEX ${q(i.name)} '
            'ON ${q(table.name)} (${i.columns.map(q).join(', ')});',
    ].join('\n\n');
  }
}

/// Access SQL quotes names in brackets; a name in Access cannot hold a
/// bracket. What the app writes in it is translated as the console's text
/// is (`access_sql.dart`).
class const AccessDialect() extends SqliteDialect {
  @override
  String quoteIdentifier(String name) => '[$name]';
}
