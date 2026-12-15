import '../access/access_connection.dart';
import '../sql_dialect.dart';
import 'structure_dialect.dart';
import 'table_structure.dart';

/// Access tables' rows are written, their definitions are not
/// (docs/architecture/008-access.md#writing-rows): the structure editor shows
/// them and asks for no changes.
class const AccessStructure() extends StructureDialect {
  @override
  bool get altersTables => false;

  @override
  SqlDialect get sql => const AccessDialect();

  @override
  Set<StructureFeature> get features => const {};

  @override
  List<String> get dataTypes => const [
    'TEXT(255)',
    'LONGTEXT',
    'BYTE',
    'SHORT',
    'LONG',
    'BIGINT',
    'SINGLE',
    'DOUBLE',
    'CURRENCY',
    'DECIMAL(18, 0)',
    'DATETIME',
    'BIT',
    'GUID',
    'LONGBINARY',
  ];

  @override
  bool get transactionalDdl => false;

  @override
  List<String> alter(TableStructure from, TableStructure to) =>
      throw UnsupportedError('Access tables cannot be changed yet');
}
