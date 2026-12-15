import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_forms.dart';
import 'package:rosebase/drivers/access/jet_macros.dart';
import 'package:rosebase/drivers/macro.dart';

const _sports = 'test/drivers/access/data/SportsAdmin';

/// The rows of a macro's SaveAsText output: each `Begin … End` block's
/// MacroName, Condition, Action, Comment and Arguments, in order.
List<Map<String, Object?>> _savedRows(String text) {
  final lines = const LineSplitter().convert(text.replaceFirst('\uFEFF', ''));
  final rows = <Map<String, Object?>>[];
  Map<String, Object?>? row;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line == 'Begin') {
      row = {'Argument': <String>[]};
    } else if (line == 'End') {
      rows.add(row!);
      row = null;
    } else if (row case final row? when line.indexOf('=') > 0) {
      final eq = line.indexOf('=');
      final key = line.substring(0, eq).trim();
      var value = line.substring(eq + 1).trim();
      // A long string goes on over the next lines.
      while (i + 1 < lines.length && lines[i + 1].trim().startsWith('"')) {
        value += lines[++i].trim();
      }
      final text = _text(value);
      if (key == 'Argument') {
        (row['Argument']! as List<String>).add(text);
      } else {
        row[key] = text;
      }
    }
  }
  return rows;
}

String _text(String value) => [
  for (final m in RegExp(r'"((?:[^"\\]|\\.)*)"').allMatches(value))
    m[1]!.replaceAllMapped(
      RegExp(r'\\(\d{3}|.)'),
      (e) => e[1]!.length == 3
          ? String.fromCharCode(int.parse(e[1]!, radix: 8))
          : e[1]!,
    ),
].join();

void main() {
  late JetDatabase db;
  late JetStorage storage;

  setUpAll(() {
    db = JetDatabase.open('$_sports/Sports.accdb');
    storage = JetStorage.read(db)!;
  });

  tearDownAll(() => db.close());

  test('every macro has the rows of its SaveAsText output', () {
    final dir = storage.data(const ['Scripts', 'DirData'])!;
    final numbers = parseDirData(dir);
    final differences = <String>[];
    var compared = 0;
    for (final file in Directory('$_sports/macros').listSync()) {
      final name = file.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.bas$'),
        '',
      );
      final number = numbers[name];
      if (number == null) {
        differences.add('$name: not in the file');
        continue;
      }
      final rows = parseMacroGrid(storage.data(['Scripts', number, 'Blob'])!)!;
      final saved = _savedRows(File(file.path).readAsStringSync());
      if (rows.length != saved.length) {
        differences.add('$name: ${rows.length} rows, ${saved.length} saved');
        continue;
      }
      for (final (i, row) in rows.indexed) {
        final s = saved[i];
        final arguments = row.action?.name == 'DoMenuItem'
            ? [for (final slot in doMenuItemTextSlots) row.arguments[slot]]
            : [...row.arguments];
        while (arguments.isNotEmpty && arguments.last == null) {
          arguments.removeLast();
        }
        final ours = {
          'MacroName': row.macroName,
          'Condition': row.condition,
          'Action': row.action?.textName,
          'Comment': row.comment,
          'Argument': [for (final a in arguments) a ?? ''],
        };
        for (final key in ours.keys) {
          final expected = s[key];
          if (key == 'Argument') {
            if ('${ours[key]}' != '$expected') {
              differences.add('$name row $i: $key ${ours[key]} not $expected');
            }
          } else if (ours[key] != expected) {
            differences.add('$name row $i: $key ${ours[key]} not $expected');
          }
          compared++;
        }
      }
    }
    expect(differences, isEmpty);
    expect(compared, greaterThan(200));
  });

  test("a macro's XML gives its statements", () {
    final help = readMacros(storage)['Open Help']!;
    expect(help.statements, [
      const MacroAction('RunCode', {
        'FunctionName': 'ShowHelp(Form.HelpContextId)',
      }),
    ]);
  });

  test('a macro of submacros runs each by its name', () {
    final menu = readMacros(storage)['Sports Menu_Carnival']!;
    expect(menu.body(), isEmpty);
    expect(menu.body('&Setup Carnival'), [
      const MacroAction('RunCode', {
        'FunctionName': 'OF("Setup Carnival","N")',
      }),
    ]);
  });

  test('XML conditions, comments and submacros', () {
    final statements = macroStatementsOfXml('''
<UserInterfaceMacro For="Go" Event="OnClick" xmlns="http://schemas.microsoft.com/office/accessservices/2009/11/application">
  <Statements>
    <Comment>Opens a form</Comment>
    <ConditionalBlock>
      <If><Condition>[Age]&gt;10</Condition><Statements>
        <Action Name="OpenForm"><Argument Name="FormName">Events</Argument></Action>
      </Statements></If>
      <Else><Statements><Action Name="Beep"/></Statements></Else>
    </ConditionalBlock>
  </Statements>
</UserInterfaceMacro>''')!;
    expect(statements.first, isA<MacroComment>());
    final branches = (statements[1] as MacroIf).branches;
    expect(branches.first.condition, '[Age]>10');
    expect(branches.first.body, [
      const MacroAction('OpenForm', {'FormName': 'Events'}),
    ]);
    expect(branches.last.condition, isNull);
    expect(
      embeddedMacroTarget('<UserInterfaceMacro For="Go" Event="OnClick"/>'),
      (control: 'Go', event: 'OnClick'),
    );
  });
}
