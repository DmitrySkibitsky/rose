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
  /// An index over text sorted in an order other than General.
  sortOrder,

  /// An index over a type whose keys are not known (OLE, binary over 255
  /// bytes and such).
  indexType,

  /// A Decimal in a descending index of an ACCDB file, whose encoding
  /// sources disagree on.
  descendingDecimal,

  /// A key over 510 bytes, which Access shortens with a checksum whose
  /// exact form is not known.
  longKey,

  /// Text whose key would depend on how Access weighs letters such as ß
  /// and Æ before accented or unprintable characters.
  textWeights,

  /// A calculated column, whose value Access computes.
  calculatedColumns,

  /// Attachments, multi-valued or version-history columns, whose values
  /// live in hidden tables.
  complexColumns,

  /// An Access 97 file, which the writer does not write.
  oldFormat,

  /// A file encrypted with a database key or a password.
  encrypted,

  /// Access has the file open: its lock file is beside it.
  openInAccess,

  /// A table linked from another file, which is read, not written.
  linkedTable,
}
