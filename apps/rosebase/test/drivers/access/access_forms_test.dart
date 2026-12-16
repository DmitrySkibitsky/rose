import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/access/access_connection.dart';
import 'package:rosebase/drivers/access/access_writes.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/drivers/macro.dart';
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

    test('give their named macros', () async {
      final help = await connection.macro('Open Help');
      expect(help?.statements, [
        const MacroAction('RunCode', {
          'FunctionName': 'ShowHelp(Form.HelpContextId)',
        }),
      ]);
      expect(await connection.macro('No such macro'), isNull);
    });

    test("list the file's own modules and give any module's code", () async {
      final objects = await connection.listObjects();
      final modules = [
        for (final o in objects)
          if (o.kind == SchemaObjectKind.module) o.name,
      ];
      expect(modules, contains('basGDIPlus'));
      expect(
        modules.where((m) => m.startsWith('Form_')),
        isEmpty,
        reason: "a form's module goes with the form",
      );
      final about = await connection.module('Form_About');
      expect(about?.kind, VbaModuleKind.document);
      expect(
        vbaProcedure(about!.source, 'Button5_Click'),
        startsWith('Private Sub Button5_Click()'),
      );
      expect(await connection.module('No such module'), isNull);
    });

    test('are listed in the tree', () async {
      final forms = [
        for (final o in await connection.listObjects())
          if (o.kind == SchemaObjectKind.form) o.name,
      ];
      expect(forms, hasLength(74));
      expect(forms, containsAll(['About', 'Competitors', 'EventType']));
    });

    test('carry the pictures of images and buttons as image files', () async {
      List<FormControl> all(List<FormControl> controls) => [
        for (final c in controls) ...[c, ...all(c.children)],
      ];
      Future<List<FormControl>> pictured(String form) async => [
        for (final s in (await connection.formDesign(form)).sections)
          for (final c in all(s.controls))
            if (c.picture != null) c,
      ];
      (int, int) size(FormControl c) {
        final bmp = ByteData.sublistView(c.picture!);
        expect(String.fromCharCodes(c.picture!.take(2)), 'BM');
        return (bmp.getInt32(18, .little), bmp.getInt32(22, .little).abs());
      }

      // A GIF Access keeps as a metafile that draws its bitmap.
      final image = (await pictured('PleaseWait')).single;
      expect(image.type, FormControlType.image);
      expect(size(image), (250, 86));
      // A button's 16-colour bitmap.
      final button = (await pictured('Utilities')).first;
      expect(button.type, FormControlType.commandButton);
      expect(size(button), (16, 16));
      expect(button.picture!.length, 14 + 40 + 16 * 4 + 16 * 8);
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
    });

    test('a reference to a form that is not open reads Null', () async {
      final design = await connection.formDesign('Final_lev');
      final rows = await queryAll(connection, recordSourceQuery(design)!);
      expect(rows.rowCount, 0);
    });
  });

  test('EXECUTE runs a saved action query, an UPDATE of joined tables '
      'too', () async {
    final dir = Directory.systemTemp.createTempSync('rosebase_action_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory(p.join(dir.path, 'carnival')).createSync();
    final front = File(_sports).copySync(p.join(dir.path, 'Sports.accdb')).path;
    const data = 'carnival/Demo-Sec Athletics.accdb';
    File('test/drivers/access/data/SportsAdmin/$data')
        .copySync(p.join(dir.path, data));

    // What the query sets: heats of status 3 whose event has a type.
    const showing =
        'SELECT COUNT(*) FROM EventType INNER JOIN (Events INNER JOIN Heats '
        'ON Events.E_Code = Heats.E_Code) ON EventType.ET_Code = '
        'Events.ET_Code WHERE Heats.Status = ';
    Future<String> count(DatabaseConnection c, String sql) async =>
        (await queryAll(c, sql)).format(0, 0);

    final writer = await AccessConnection.open(front, readOnly: false);
    final before = (
      await count(writer, '${showing}3'),
      await count(writer, '${showing}2'),
    );
    await queryAll(writer, 'EXECUTE [Competitor Events Showing Event]');
    await writer.close();

    final reader = await AccessConnection.open(front, readOnly: true);
    addTearDown(reader.close);
    expect(before.$1, isNot('0'));
    expect(await count(reader, '${showing}3'), '0');
    expect(
      await count(reader, '${showing}2'),
      '${int.parse(before.$1) + int.parse(before.$2)}',
    );
    await expectLater(
      queryAll(reader, 'EXECUTE [No Such Query]'),
      throwsA(isA<SqlException>()),
    );
  });

  test('a change to a linked table is written into its own file', () async {
    final dir = Directory.systemTemp.createTempSync('rosebase_linked_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory(p.join(dir.path, 'carnival')).createSync();
    final front = File(_sports).copySync(p.join(dir.path, 'Sports.accdb')).path;
    const data = 'carnival/Demo-Sec Athletics.accdb';
    File('test/drivers/access/data/SportsAdmin/$data')
        .copySync(p.join(dir.path, data));

    final writer = await AccessConnection.open(front, readOnly: false);
    expect((await writer.describeTable('Competitors')).writeBlock, isNull);
    final before = await queryAll(
      writer,
      'SELECT PIN, Surname FROM Competitors ORDER BY PIN',
    );
    final pin = before.format(0, 0);
    await queryAll(
      writer,
      "UPDATE Competitors SET Surname = 'Changed' WHERE PIN = $pin",
    );
    await writer.close();

    final reader = await AccessConnection.open(front, readOnly: true);
    addTearDown(reader.close);
    final after = await queryAll(
      reader,
      'SELECT Surname FROM Competitors WHERE PIN = $pin',
    );
    expect(after.format(0, 0), 'Changed');
    final backups = [
      for (final f in Directory(p.join(dir.path, 'carnival')).listSync())
        p.basename(f.path),
    ].where((n) => n.contains('(backup '));
    expect(backups, hasLength(1));
  });

  test(
    'a change that breaks a relationship is refused, nothing written',
    () async {
      final dir = Directory.systemTemp.createTempSync('rosebase_rel_');
      addTearDown(() => dir.deleteSync(recursive: true));
      Directory(p.join(dir.path, 'carnival')).createSync();
      final front = File(_sports)
          .copySync(p.join(dir.path, 'Sports.accdb'))
          .path;
      const data = 'carnival/Demo-Sec Athletics.accdb';
      final back = File('test/drivers/access/data/SportsAdmin/$data')
          .copySync(p.join(dir.path, data));
      final original = back.readAsBytesSync();

      final writer = await AccessConnection.open(front, readOnly: false);
      addTearDown(writer.close);
      final entered = await queryAll(
        writer,
        'SELECT PIN, E_Code FROM CompEvents',
      );
      final pin = entered.format(0, 0);
      // A result of a competitor who is not there.
      await expectLater(
        queryAll(
          writer,
          'INSERT INTO CompEvents (PIN, E_Code, Heat, F_Lev) '
          'SELECT 999999, E_Code, Heat, F_Lev FROM CompEvents WHERE PIN = $pin',
        ),
        throwsA(
          isA<SqlException>().having(
            (e) => e.message,
            'message',
            contains('No row of Competitors'),
          ),
        ),
      );
      expect(back.readAsBytesSync(), original);
    },
  );

  test('a change cascades into the rows that refer to it, as Access '
      'does', () async {
    final dir = Directory.systemTemp.createTempSync('rosebase_cascade_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Directory(p.join(dir.path, 'carnival')).createSync();
    final front = File(_sports).copySync(p.join(dir.path, 'Sports.accdb')).path;
    const data = 'carnival/Demo-Sec Athletics.accdb';
    File('test/drivers/access/data/SportsAdmin/$data')
        .copySync(p.join(dir.path, data));

    final writer = await AccessConnection.open(front, readOnly: false);
    final entered = await queryAll(
      writer,
      'SELECT PIN, E_Code, F_Lev, Heat FROM CompEvents',
    );
    final pin = entered.format(0, 0);
    final (event, level, heat) = (
      entered.format(0, 1),
      entered.format(0, 2),
      entered.format(0, 3),
    );
    int count(TableData rows) => int.parse(rows.format(0, 0));
    final results = count(
      await queryAll(
        writer,
        "SELECT COUNT(*) FROM CompEvents WHERE E_Code = '$event' "
        "AND F_Lev = $level AND Heat = $heat",
      ),
    );
    expect(results, greaterThan(0));
    // Heats-CompEvents cascades updates: the heat's results follow it.
    await queryAll(
      writer,
      "UPDATE Heats SET Heat = 9999 WHERE E_Code = '$event' "
      'AND F_Lev = $level AND Heat = $heat',
    );
    // Competitors cascades deletes: the competitor's results go with them.
    await queryAll(writer, 'DELETE FROM Competitors WHERE PIN = $pin');
    await writer.close();

    final reader = await AccessConnection.open(front, readOnly: true);
    addTearDown(reader.close);
    expect(
      count(
        await queryAll(
          reader,
          "SELECT COUNT(*) FROM CompEvents WHERE E_Code = '$event' "
          'AND F_Lev = $level AND Heat = 9999',
        ),
      ),
      greaterThanOrEqualTo(results - 1),
    );
    expect(
      count(
        await queryAll(
          reader,
          "SELECT COUNT(*) FROM CompEvents WHERE E_Code = '$event' "
          'AND F_Lev = $level AND Heat = $heat',
        ),
      ),
      0,
    );
    expect(
      count(
        await queryAll(
          reader,
          'SELECT COUNT(*) FROM CompEvents WHERE PIN = $pin',
        ),
      ),
      0,
    );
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

  test('a reference to an open form puts in its control\'s value', () {
    expect(
      withFormReferences(
        "SELECT * FROM t WHERE a = [Forms]![Main]![Code] AND b = Forms!Main!Name "
        'AND c = [Forms]![Other]![X]',
        {
          'main': {'code': "O'Neil", 'name': null},
        },
      ),
      "SELECT * FROM t WHERE a = 'O''Neil' AND b = NULL "
      'AND c = [Forms]![Other]![X]',
    );
  });

  test('a subform reads the rows its child fields link', () {
    expect(
      subformQuery(
        const FormDesign(name: 'child', recordSource: 'Heats'),
        childFields: 'E_Code;[F_Lev]',
        masterValues: ['7', null],
        forms: const {},
      ),
      "SELECT * FROM (SELECT * FROM [Heats]) AS [subform] "
      "WHERE [E_Code] = '7' AND [F_Lev] IS NULL",
    );
  });

  test('a subform that refers to its parent reads in it', () async {
    final connection = await AccessConnection.open(_sports, readOnly: true);
    addTearDown(connection.close);
    final parent = await connection.formDesign('EventType');
    final child = await connection.formDesign('Final_lev');
    final parentRows = await queryAll(connection, recordSourceQuery(parent)!);
    final values = FormRecords(rows: parentRows, loading: false).values;
    final sql = withFormReferences(recordSourceQuery(child)!, {
      'eventtype': formControlValues(parent, values),
    });
    final rows = await queryAll(connection, sql);
    expect(rows.rowCount, 1);
  });

  test("a combo box shows the text of its value's row", () {
    const combo = FormControl(
      type: .comboBox,
      name: 'Graph',
      rowSourceType: 'Value List',
      rowSource: '"Overall Results";1;"Results - By ""Gender""";2',
      columnCount: 2,
      boundColumn: 2,
      columnWidths: '1440;0',
    );
    expect(valueListRows(combo), [
      (value: '1', label: 'Overall Results', detail: null),
      (value: '2', label: 'Results - By "Gender"', detail: null),
    ]);
  });

  test('an expression reads the record, a sum in a footer all records', () {
    const form = FormDesign(name: 'F', recordSource: 'Events');
    expect(
      expressionQuery(
        '[A] & " " & [B]',
        form: form,
        values: const {'a': 'x', 'b': null},
        overRecords: false,
        forms: const {},
      ),
      'SELECT ([A] & " " & [B]) AS [value] FROM '
      "(SELECT 'x' AS [a], NULL AS [b]) AS [record]",
    );
    expect(
      expressionQuery(
        'Sum([Points])',
        form: form,
        values: const {},
        overRecords: true,
        forms: const {},
      ),
      'SELECT (Sum([Points])) AS [value] FROM '
      '(SELECT * FROM [Events]) AS [records]',
    );
  });

  test('an expression runs as Access SQL', () async {
    final connection = await AccessConnection.open(_sports, readOnly: true);
    addTearDown(connection.close);
    final rows = await queryAll(
      connection,
      expressionQuery(
        'IIf([Sex] = "M", "Boys", "Girls") & " " & Format([Age], "00")',
        form: const FormDesign(name: 'F'),
        values: const {'sex': 'M', 'age': '7'},
        overRecords: false,
        forms: const {},
      ),
    );
    expect(rows.format(0, 0), 'Boys 07');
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
