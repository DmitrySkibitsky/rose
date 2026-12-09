/// Database objects as the schema tree shows them.
enum SchemaObjectKind() {
  table,
  view,
  routine,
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
  final SchemaObjectVariant variant = SchemaObjectVariant.plain,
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
}) {}
