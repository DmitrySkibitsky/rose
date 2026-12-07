/// Database objects as the schema tree shows them.
enum SchemaObjectKind { table, view, routine }

/// Tables and views that are listed with the others but have statements of
/// their own.
enum SchemaObjectVariant {
  plain,

  /// A view that stores its rows.
  materialized,

  /// A table whose rows are on another server.
  foreign,
}

class SchemaObject {
  const SchemaObject(
    this.name,
    this.kind, {
    this.schema,
    this.detail,
    this.variant = SchemaObjectVariant.plain,
  });

  final String name;
  final SchemaObjectKind kind;

  /// The schema it belongs to, for databases that have schemas.
  final String? schema;

  /// What tells same-named routines apart in the tree: their arguments, or
  /// whether it is a procedure or a function.
  final String? detail;
  final SchemaObjectVariant variant;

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

class ColumnInfo {
  const ColumnInfo({
    required this.name,
    required this.declaredType,
    required this.notNull,
    required this.primaryKeyPosition,
    this.defaultValue,
  });

  final String name;

  /// The type as written in the table definition; empty if none.
  final String declaredType;
  final bool notNull;

  /// 1-based position in the primary key, 0 if not part of it.
  final int primaryKeyPosition;

  /// The default as an SQL expression, if any.
  final String? defaultValue;

  bool get isPrimaryKey => primaryKeyPosition > 0;
}

class IndexInfo {
  const IndexInfo({
    required this.name,
    required this.unique,
    required this.columns,
    this.automatic = false,
  });

  final String name;
  final bool unique;
  final List<String> columns;

  /// Made by the database for a key, under a name of its own: it cannot be
  /// renamed or dropped by that name.
  final bool automatic;
}

class TableDetails {
  const TableDetails({
    required this.name,
    required this.columns,
    required this.indexes,
  });

  final String name;
  final List<ColumnInfo> columns;
  final List<IndexInfo> indexes;
}
