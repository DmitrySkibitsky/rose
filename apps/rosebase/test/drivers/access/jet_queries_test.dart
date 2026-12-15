import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_queries.dart';

const _data = 'test/drivers/access/data';

/// The SQL Jackcess' QueryTest expects of these files, which hold the same
/// queries.
const _expected = {
  'AppendQuery': (
    JetQueryType.append,
    'INSERT INTO Table3 (col2, col2, col3)\n'
        'SELECT [Table1].[col2], [Table2].[col2], [Table2].[col3]\n'
        'FROM Table3, Table1 INNER JOIN Table2 ON [Table1].[col1]=[Table2].[col1];',
  ),
  'CrosstabQuery': (
    JetQueryType.crossTab,
    'TRANSFORM Count([Table2].[col2]) AS CountOfcol2\n'
        'SELECT Table2_1.col1, [Table2].[col3], Avg(Table2_1.col2) AS AvgOfcol2\n'
        'FROM (Table1 INNER JOIN Table2 ON [Table1].[col1]=[Table2].[col1]) '
        'INNER JOIN Table2 AS Table2_1 ON [Table2].[col1]=Table2_1.col3\n'
        'WHERE ((([Table1].[col1])>"10") And ((Table2_1.col1) Is Not Null) '
        'And ((Avg(Table2_1.col2))>"10"))\n'
        'GROUP BY Table2_1.col1, [Table2].[col3]\n'
        'ORDER BY [Table2].[col3]\n'
        'PIVOT [Table1].[col1];',
  ),
  'DataDefinitionQuery': (
    JetQueryType.dataDefinition,
    'CREATE TABLE Table5 (col1 CHAR, col2 CHAR);',
  ),
  'DeleteQuery': (
    JetQueryType.delete,
    'DELETE Table1.col1, Table1.col2, Table1.col3\n'
        'FROM Table1\n'
        'WHERE (((Table1.col1)>"blah"));',
  ),
  'MakeTableQuery': (
    JetQueryType.makeTable,
    'SELECT Max(Table2.col1) AS MaxOfcol1, Table2.col2, Table3.col2 INTO Table4\n'
        'FROM (Table2 INNER JOIN Table1 ON Table2.col1 = Table1.col2) '
        'RIGHT JOIN Table3 ON Table1.col2 = Table3.col3\n'
        'GROUP BY Table2.col2, Table3.col2\n'
        'HAVING (((Max(Table2.col1))="buzz") AND ((Table2.col2)<>"blah"));',
  ),
  'PassthroughQuery': (
    JetQueryType.passThrough,
    'ALTER TABLE Table4 DROP COLUMN col5;',
  ),
  'SelectQuery': (
    JetQueryType.select,
    'SELECT DISTINCT Table1.*, Table2.col1, Table2.col2, Table3.col3\n'
        'FROM (Table1 LEFT JOIN Table3 ON Table1.col1 = Table3.col1) '
        'INNER JOIN Table2 ON (Table3.col1 = Table2.col2) '
        'AND (Table3.col1 = Table2.col1)\n'
        'WHERE (((Table2.col2)="foo" Or (Table2.col2) In ("buzz","bazz")))\n'
        'ORDER BY Table2.col1;',
  ),
  'UnionQuery': (
    JetQueryType.union,
    'Select Table1.col1, Table1.col2\n'
        'where Table1.col1 = "foo"\n'
        'UNION\n'
        'Select Table2.col1, Table2.col2\n'
        'UNION ALL Select Table3.col1, Table3.col2\n'
        'where Table3.col3 > "blah";',
  ),
  'UpdateQuery': (
    JetQueryType.update,
    'PARAMETERS User Name Text;\n'
        'UPDATE Table1\n'
        'SET Table1.col1 = "foo", Table1.col2 = [Table2].[col3], '
        '[Table2].[col1] = [User Name]\n'
        'WHERE ((([Table2].[col1]) Is Not Null));',
  ),
};

void main() {
  for (final file in ['queryV1997.mdb', 'queryV2010.accdb']) {
    test('$file: every saved query is rebuilt as Access writes it', () {
      final db = JetDatabase.open('$_data/$file');
      addTearDown(db.close);
      expect({
        for (final q in readQueries(db)) q.name: (q.type, q.sql),
      }, _expected);
    });
  }

  test('a file without saved queries has none', () {
    final db = JetDatabase.open('$_data/common1V2010.accdb');
    addTearDown(db.close);
    expect(readQueries(db), isEmpty);
  });
}
