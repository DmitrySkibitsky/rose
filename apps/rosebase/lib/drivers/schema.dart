/// Database objects as the schema tree shows them.
enum SchemaObjectKind() {
  table,
  view,
  routine,

  /// A form stored in the database file (Access), which opens as a form.
  form,

  /// A module of the file's VBA code (Access), which opens as its source.
  module,

  /// A report stored in the database file (Access), which opens as its
  /// pages.
  report,
}

/// Tables and views that are listed with the others but have statements of
/// their own.
enum SchemaObjectVariant() {
  plain,

  /// A view that stores its rows.
  materialized,

  /// A table whose rows are on another server.
  foreign,
}

class const SchemaObject(
  final String name,
  final SchemaObjectKind kind, {

  /// The schema it belongs to, for databases that have schemas.
  final String? schema,

  /// What tells same-named routines apart in the tree: their arguments, or
  /// whether it is a procedure or a function.
  final String? detail,
  final SchemaObjectVariant variant = .plain,
}) {
  @override
  bool operator ==(Object other) =>
      other is SchemaObject &&
      other.name == name &&
      other.kind == kind &&
      other.schema == schema &&
      other.detail == detail &&
      other.variant == variant;

  @override
  int get hashCode => Object.hash(name, kind, schema, detail, variant);

  @override
  String toString() =>
      '${kind.name} ${schema == null ? name : '$schema.$name'}'
      '${detail == null ? '' : ' $detail'}';
}

class const ColumnInfo({
  required final String name,

  /// The type as written in the table definition; empty if none.
  required final String declaredType,
  required final bool notNull,

  /// 1-based position in the primary key, 0 if not part of it.
  required final int primaryKeyPosition,

  /// The default as an SQL expression, if any.
  final String? defaultValue,

  /// Holds files attached to each row (an Access attachment column): its
  /// cell lists their names, and a full path added to it attaches a file.
  final bool attachments = false,
}) {
  bool get isPrimaryKey => primaryKeyPosition > 0;
}

class const IndexInfo({
  required final String name,
  required final bool unique,
  required final List<String> columns,

  /// Made by the database for a key, under a name of its own: it cannot be
  /// renamed or dropped by that name.
  final bool automatic = false,
}) {}

class const TableDetails({
  required final String name,
  required final List<ColumnInfo> columns,
  required final List<IndexInfo> indexes,

  /// Why its rows cannot be changed although the source can be; null when
  /// they can.
  final TableWriteBlock? writeBlock,
}) {}

/// Why the rows of a table cannot be written, when the data source can be:
/// what the Access writer does not do (docs/architecture/008-access.md#safety).
enum TableWriteBlock() {
  /// A calculated column, whose value Access computes.
  calculatedColumns,

  /// A column of a type whose bytes are not known (type 0x11).
  columnType,

  /// An Access 97 file, which the writer does not write.
  oldFormat,

  /// Access has the file open: its lock file is beside it.
  openInAccess,

  /// A table linked from another file, which is read, not written.
  linkedTable,
}
