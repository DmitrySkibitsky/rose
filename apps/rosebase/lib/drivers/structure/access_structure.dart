import '../access/access_connection.dart';
import '../sql_dialect.dart';
import 'structure_dialect.dart';
import 'table_structure.dart';

/// Access tables are read, not changed, until the driver writes the file
/// (docs/architecture/008-access.md#read-only-until-stage-3): its data
/// sources are read-only, so the structure editor never asks for changes.
class const AccessStructure() extends StructureDialect {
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
