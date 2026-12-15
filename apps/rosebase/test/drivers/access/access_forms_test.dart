import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/drivers/access/access_connection.dart';
import 'package:rosebase/drivers/access/access_writes.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/state/form_records.dart';

const _sports = 'test/drivers/access/data/SportsAdmin/Sports.accdb';

void main() {
  group('the forms of an Access file', () {
    late AccessConnection connection;

    setUpAll(() async {
      connection = await AccessConnection.open(_sports, readOnly: true);
    });

    tearDownAll(() => connection.close());

    test('are listed in the tree', () async {
      final forms = [
        for (final o in await connection.listObjects())
          if (o.kind == SchemaObjectKind.form) o.name,
      ];
      expect(forms, hasLength(74));
      expect(forms, containsAll(['About', 'Competitors', 'EventType']));
    });

    test('open with their sections, controls and record source', () async {
      final design = await connection.formDesign('Competitors');
      expect(design.recordSource, isNotEmpty);
      final detail = design.section(.detail)!;
      expect(detail.controls, isNotEmpty);
      final surname = [
        for (final c in detail.controls)
          if (c.field?.toLowerCase() == 'surname') c,
      ].single;
      expect(surname.type, FormControlType.textBox);
      expect(surname.width, greaterThan(0));
      expect(FormDesign.fromJson(design.toJson()).toJson(), design.toJson());
    });

    test('read their records, from tables linked from another file', () async {
      final design = await connection.formDesign('Competitors');
      final rows = await queryAll(connection, recordSourceQuery(design)!);
      expect(rows.rowCount, greaterThan(0));
      expect(
        (await connection.describeTable('Competitors')).writeBlock,
        TableWriteBlock.linkedTable,
      );
    });

    test('a reference to another form says what it lacks', () async {
      final design = await connection.formDesign('Final_lev');
      await expectLater(
        queryAll(connection, recordSourceQuery(design)!),
        throwsA(isA<SqlException>()),
      );
    });
  });

  test('a link is found by the last parts of its path', () {
    final dir = Directory.systemTemp.createTempSync('rosebase_link_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final front = p.join(dir.path, 'app.accdb');
    File(front).writeAsStringSync('');
    Directory(p.join(dir.path, 'Data')).createSync();
    final back = p.join(dir.path, 'Data', 'Back End.accdb');
    File(back).writeAsStringSync('');
    expect(
      resolveLinkedFile(front, r'C:\Users\someone\DATA\back end.ACCDB'),
      back,
    );
    expect(resolveLinkedFile(front, r'C:\Elsewhere\missing.accdb'), isNull);
  });

  test('a record source is a table, a query or a SELECT', () {
    expect(recordSourceQuery(const FormDesign(name: 'f')), isNull);
    expect(
      recordSourceQuery(const FormDesign(name: 'f', recordSource: 'Events')),
      'SELECT * FROM [Events]',
    );
    expect(
      recordSourceQuery(
        const FormDesign(name: 'f', recordSource: 'SELECT a FROM t;'),
      ),
      'SELECT a FROM t',
    );
  });
}
