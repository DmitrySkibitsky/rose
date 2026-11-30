import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/core/table_export.dart';

class _Table implements TableData {
  _Table(this.columns, this.cells);

  @override
  final List<ColumnSpec> columns;
  final List<List<String?>> cells;

  @override
  int get rowCount => cells.length;

  @override
  bool isNull(int row, int column) => cells[row][column] == null;

  @override
  String format(int row, int column) => cells[row][column]!;
}

void main() {
  final data = _Table(
    const [
      ColumnSpec(name: 'id', kind: ColumnKind.integer),
      ColumnSpec(name: 'name', kind: ColumnKind.text),
      ColumnSpec(name: 'vip', kind: ColumnKind.boolean),
    ],
    [
      ['1', 'Ann, "the first"', 'true'],
      ['2', '', null],
      ['3', 'two\nlines', 'false'],
    ],
  );

  Future<String> export(ExportFormat format) async {
    final out = StringBuffer();
    await exportTable(
      data,
      format,
      out,
      insert: (
        table: '"people"',
        quoteIdentifier: (n) => '"$n"',
        quoteLiteral: (v) => "'${v.replaceAll("'", "''")}'",
      ),
    );
    return out.toString();
  }

  test('CSV quotes what needs it and tells NULL from empty', () async {
    expect(
      await export(ExportFormat.csv),
      'id,name,vip\n'
      '1,"Ann, ""the first""",true\n'
      '2,"",\n'
      '3,"two\nlines",false\n',
    );
  });

  test('TSV separates with tabs', () async {
    expect((await export(ExportFormat.tsv)).split('\n').first, 'id\tname\tvip');
  });

  test('JSON keeps numbers, booleans and NULL typed', () async {
    expect(
      await export(ExportFormat.json),
      '[\n'
      '  {"id": 1, "name": "Ann, \\"the first\\"", "vip": true},\n'
      '  {"id": 2, "name": "", "vip": null},\n'
      '  {"id": 3, "name": "two\\nlines", "vip": false}\n'
      ']\n',
    );
  });

  test('SQL INSERT statements quote text and leave numbers', () async {
    expect((await export(ExportFormat.sqlInserts)).split('\n').take(2), [
      'INSERT INTO "people" ("id", "name", "vip") '
          'VALUES (1, \'Ann, "the first"\', \'true\');',
      'INSERT INTO "people" ("id", "name", "vip") VALUES (2, \'\', NULL);',
    ]);
  });

  group('reading CSV', () {
    test('reads back what export writes', () async {
      final parsed = parseDelimited(await export(ExportFormat.csv));
      expect(parsed.header, ['id', 'name', 'vip']);
      expect(parsed.rows, data.cells);
    });

    test('TSV, CRLF line ends, a BOM and blank lines', () {
      final parsed = parseDelimited(
        '﻿a\tb\r\n1\t\r\n\r\n2\t"x\ty"',
        separator: '\t',
      );
      expect(parsed.header, ['a', 'b']);
      expect(parsed.rows, [
        ['1', null],
        ['2', 'x\ty'],
      ]);
    });

    test('a stray quote is an error', () {
      expect(() => parseDelimited('a\nb"c'), throwsFormatException);
      expect(() => parseDelimited('a\n"b'), throwsFormatException);
    });
  });
}
