import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_forms.dart';

const _sports = 'test/drivers/access/data/SportsAdmin';

/// A block of SaveAsText output: `Begin <kind>`, its `key =value` lines and
/// the blocks in it.
class _Block(final String kind) {
  final properties = <String, String>{};
  final children = <_Block>[];

  /// Two controls written into one block, which SaveAsText does for some
  /// attached labels: the block is not compared.
  var merged = false;

  String? get name => _text(properties['Name']);
}

_Block _parseSaveAsText(String text) {
  final lines = const LineSplitter().convert(text.replaceFirst('\uFEFF', ''));
  final root = _Block('');
  final stack = [root];
  for (var i = 0; i < lines.length;) {
    final line = lines[i++].trim();
    if (line == 'End') {
      stack.removeLast();
    } else if (line == 'Begin') {
      // The blocks of the one it is in.
      stack.add(stack.last);
    } else if (line.startsWith('Begin ')) {
      final block = _Block(line.substring(6));
      stack.last.children.add(block);
      stack.add(block);
    } else if (line.indexOf('=') case final eq when eq > 0) {
      final key = line.substring(0, eq).trim();
      var value = line.substring(eq + 1).trim();
      if (value == 'Begin') {
        // Bytes, which are not compared.
        while (lines[i++].trim() != 'End') {}
        continue;
      }
      // A long string goes on over the next lines.
      while (value.startsWith('"') &&
          i < lines.length &&
          lines[i].trim().startsWith('"')) {
        value += lines[i++].trim();
      }
      if (stack.last.properties.containsKey(key) && key == 'Name') {
        stack.last.merged = true;
      }
      stack.last.properties[key] = value;
    }
  }
  return root;
}

/// A SaveAsText value as text: quoted pieces joined, `\"` and `\015` read.
String? _text(String? value) {
  if (value == null || !value.startsWith('"')) return value;
  return [
    for (final m in RegExp(r'"((?:[^"\\]|\\.)*)"').allMatches(value))
      m[1]!.replaceAllMapped(
        RegExp(r'\\(\d{3}|.)'),
        (e) => e[1]!.length == 3
            ? String.fromCharCode(int.parse(e[1]!, radix: 8))
            : e[1]!,
      ),
  ].join();
}

void main() {
  late JetDatabase db;
  late JetStorage storage;

  setUpAll(() {
    db = JetDatabase.open('$_sports/Sports.accdb');
    storage = JetStorage.read(db)!;
  });

  tearDownAll(() => db.close());

  test('lists the forms Access exported', () {
    final exported = {
      for (final f in Directory('$_sports/forms').listSync())
        f.uri.pathSegments.last.replaceFirst(RegExp(r'\.bas$'), ''),
    };
    expect(jetFormStorages(storage).keys.toSet(), exported);
  });

  test('every form has the sections and controls of its SaveAsText output, '
      'with their places, sizes, sources, captions and colours', () {
    const compared = [
      'Left', 'Top', 'Width', 'Height', 'ControlSource', 'Caption', //
      'SourceObject', 'RowSource', 'FontSize', 'ForeColor', 'BackColor',
      'LinkChildFields', 'LinkMasterFields', 'OnClick', 'DefaultValue',
    ];
    final differences = <String>[];
    var values = 0;
    for (final file in Directory('$_sports/forms').listSync()) {
      final name = file.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.bas$'),
        '',
      );
      final form = _parseSaveAsText(File(file.path).readAsStringSync())
          .children
          .single;
      final design = readFormDesign(storage, name);
      for (final key in ['RecordSource', 'Caption', 'Filter', 'OrderBy']) {
        if (_text(form.properties[key]) != design.properties[key]) {
          differences.add('$name: $key');
        }
      }
      final ours = <String, List<JetDesignNode>>{};
      void collect(JetDesignNode n) {
        if (n.name case final name?) (ours[name] ??= []).add(n);
        n.children.forEach(collect);
      }

      design.sections.forEach(collect);
      final seen = <String, int>{};
      void compare(_Block block) {
        for (final b in block.children) {
          compare(b);
          final control = b.name;
          if (control == null || b.merged) continue;
          final i = seen[control] = (seen[control] ?? -1) + 1;
          final node = ours[control]?.elementAtOrNull(i);
          if (node == null) {
            differences.add('$name: no $control');
            continue;
          }
          if (node.type?.block != b.kind) {
            differences.add('$name: $control is ${node.type} not ${b.kind}');
          }
          for (final key in compared) {
            final expected = _text(b.properties[key]);
            final got = node.properties[key];
            if (expected == null && got == null) continue;
            if (expected != '$got') {
              differences.add('$name: $control $key $got not $expected');
            }
            values++;
          }
        }
      }

      compare(form);
    }
    expect(differences, isEmpty);
    expect(values, greaterThan(6000));
  });

  test('a form keeps its default controls apart from its sections', () {
    final design = readFormDesign(storage, 'About');
    expect(design.properties['Caption'], 'About Sports Administrator');
    expect(design.properties['Width'], 6973);
    expect(design.sections.first.type, JetControlType.detail);
    expect(design.sections.first.name, 'Detail0');
    expect([
      for (final d in design.defaults) d.type?.block,
    ], containsAll(['Rectangle', 'Line', 'CommandButton']));
  });

  test('DirData maps names to storages, a name past 255 bytes too', () {
    List<int> entry(String name, int number) {
      final units = name.codeUnits;
      final payload = [
        for (final u in units) ...[u & 0xFF, u >> 8],
        number & 0xFF, number >> 8, 0, 0, //
      ];
      // The length byte keeps the length modulo 256.
      return [0x04, payload.length & 0xFF, ...payload];
    }

    final long = 'x' * 200;
    final data = [
      0,
      0,
      0,
      0,
      ...entry('Form1', 3),
      ...entry(long, 12),
      0,
      0,
      0,
      0,
    ];
    expect(parseDirData(Uint8List.fromList(data)), {'Form1': '3', long: '12'});
  });
}
