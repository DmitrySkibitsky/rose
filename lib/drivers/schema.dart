/// Database objects as the schema tree shows them.
enum SchemaObjectKind { table, view }

class SchemaObject {
  const SchemaObject(this.name, this.kind, {this.schema});

  final String name;
  final SchemaObjectKind kind;

  /// The schema it belongs to, for databases that have schemas.
  final String? schema;

  @override
  bool operator ==(Object other) =>
      other is SchemaObject &&
      other.name == name &&
      other.kind == kind &&
      other.schema == schema;

  @override
  int get hashCode => Object.hash(name, kind, schema);

  @override
  String toString() =>
      '${kind.name} ${schema == null ? name : '$schema.$name'}';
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
  });

  final String name;
  final bool unique;
  final List<String> columns;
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
