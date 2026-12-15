// Macros as Access stores them, read as jetdb reads them: a grid of rows
// in MSysAccessStorage, which since Access 2010 also holds the macro as
// XML in `_AXL:` comment rows (docs/architecture/008-access.md#macros).

import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import '../macro.dart';
import 'jet_forms.dart';
import 'jet_macro_actions.g.dart';

/// A row of a macro grid: the classic macro sheet.
final class const JetMacroRow({
  required final int row,
  required final int actionCode,
  final String? macroName,
  final String? condition,
  final String? comment,

  /// The ten argument slots, null where empty.
  required final List<String?> arguments,
}) {
  JetMacroAction? get action =>
      jetMacroActions.where((a) => a.code == actionCode).firstOrNull ??
      (actionCode == _doMenuItem.code ? _doMenuItem : null);
}

/// An Access 97 action that later versions no longer accept, kept in
/// macros converted from Access 97; its arguments have no known names.
const JetMacroAction _doMenuItem = (
  code: 8,
  name: 'DoMenuItem',
  textName: 'DoMenuItem',
  arguments: [],
);

/// The slots SaveAsText writes of DoMenuItem's seven, in its order.
const doMenuItemTextSlots = [6, 0, 1, 2, 3];

/// The rows of macro grid [bytes]; null when they are not one.
///
/// After 0x20 bytes, a 2-byte length and a UTF-16LE header string (`33`),
/// then rows to the end: action (u16), row (u16), 4 offsets (u16: not
/// used, comment, condition, macro name), 10 argument offsets, a 2-byte
/// length of the strings block, the block of NUL-terminated strings, and 2
/// zero bytes. Strings are UTF-16LE after a non-empty header, single bytes
/// after an empty one (macros converted from Access 97).
List<JetMacroRow>? parseMacroGrid(Uint8List bytes) {
  if (bytes.length < 0x24) return null;
  final data = ByteData.sublistView(bytes);
  final headerLength = data.getUint16(0x20, .little);
  var at = 0x22 + headerLength + 2;
  if (at > bytes.length) return null;
  final wide = headerLength > 0;
  final rows = <JetMacroRow>[];
  while (at < bytes.length) {
    if (at + 34 > bytes.length) return null;
    final action = data.getUint16(at, .little);
    final row = data.getUint16(at + 2, .little);
    final offsets = [
      for (var k = 0; k < 14; k++) data.getUint16(at + 4 + 2 * k, .little),
    ];
    final length = data.getUint16(at + 32, .little);
    final block = at + 34;
    if (block + length > bytes.length) return null;
    String? text(int offset) {
      if (offset == 0xFFFF || offset >= length) return null;
      final start = block + offset;
      final end = block + length;
      if (wide) {
        final units = <int>[];
        for (var i = start; i + 1 < end; i += 2) {
          final unit = bytes[i] | bytes[i + 1] << 8;
          if (unit == 0) break;
          units.add(unit);
        }
        return String.fromCharCodes(units);
      }
      var stop = start;
      while (stop < end && bytes[stop] != 0) {
        stop++;
      }
      return latin1.decode(Uint8List.sublistView(bytes, start, stop));
    }

    rows.add(
      JetMacroRow(
        row: row,
        actionCode: action,
        comment: text(offsets[1]),
        condition: text(offsets[2]),
        macroName: text(offsets[3]),
        arguments: [for (final o in offsets.sublist(4)) text(o)],
      ),
    );
    at = block + length + 2;
  }
  return rows;
}

/// The XML the `_AXL:` comment rows of [rows] hold; null for none.
String? axlXml(List<JetMacroRow> rows) {
  final parts = [
    for (final r in rows)
      if (r.comment case final c? when c.startsWith('_AXL:')) c.substring(5),
  ];
  return parts.isEmpty ? null : parts.join();
}

/// The macro of grid [rows]: from its XML when it has one, else from the
/// rows themselves.
Macro macroOfGrid(String name, List<JetMacroRow> rows) {
  if (axlXml(rows) case final xml?) {
    final statements = macroStatementsOfXml(xml);
    if (statements != null) return Macro(name, statements);
  }
  return Macro(name, _statementsOfRows(rows));
}

/// The statements of a `UserInterfaceMacro` document; null when [xml] is
/// not one.
List<MacroStatement>? macroStatementsOfXml(String xml) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(xml);
  } on XmlException {
    return null;
  }
  final root = document.rootElement;
  final statements = root.getElement('Statements');
  return statements == null ? const [] : _statementsOfXml(statements);
}

/// The `For` and `Event` of an embedded macro's XML: the control (null for
/// the form) and the event it handles.
({String? control, String event})? embeddedMacroTarget(String xml) {
  try {
    final root = XmlDocument.parse(xml).rootElement;
    final event = root.getAttribute('Event');
    if (event == null) return null;
    return (control: root.getAttribute('For'), event: event);
  } on XmlException {
    return null;
  }
}

List<MacroStatement> _statementsOfXml(XmlElement parent) => [
  for (final e in parent.childElements) ?_statementOfXml(e),
];

MacroStatement? _statementOfXml(XmlElement e) {
  switch (e.localName) {
    case 'Action':
      return MacroAction(e.getAttribute('Name') ?? '', {
        for (final a in e.findElements('Argument'))
          a.getAttribute('Name') ?? '': a.innerText,
      });
    case 'ConditionalBlock':
      return MacroIf([
        for (final branch in e.childElements)
          (
            condition: branch.localName == 'Else'
                ? null
                : branch.getElement('Condition')?.innerText ?? '',
            body: switch (branch.getElement('Statements')) {
              final s? => _statementsOfXml(s),
              null => const [],
            },
          ),
      ]);
    case 'Comment':
      return MacroComment(e.innerText);
    case 'SubMacro':
      return MacroSubmacro(e.getAttribute('Name') ?? '', switch (e.getElement(
        'Statements',
      )) {
        final s? => _statementsOfXml(s),
        null => const [],
      });
    case 'Group':
      // A group only gathers statements for the designer.
      final statements = e.getElement('Statements');
      return statements == null
          ? null
          : MacroIf([(condition: null, body: _statementsOfXml(statements))]);
    default:
      return MacroUnknown(e.localName);
  }
}

/// The statements of a grid without XML: a row's macro name starts a
/// submacro, its condition (`...` for the one above) guards its action.
List<MacroStatement> _statementsOfRows(List<JetMacroRow> rows) {
  final top = <MacroStatement>[];
  var current = top;
  String? condition;
  for (final r in rows) {
    if (r.macroName case final name? when name.isNotEmpty) {
      final body = <MacroStatement>[];
      top.add(MacroSubmacro(name, body));
      current = body;
    }
    final action = r.action;
    final MacroStatement? statement = switch (action) {
      final a? => MacroAction(a.name, {
        for (final (i, value) in r.arguments.indexed)
          if (value != null && i < a.arguments.length)
            a.arguments[i]: _argumentName(a.name, a.arguments[i], value),
      }),
      null when r.actionCode != 0 => MacroUnknown('#${r.actionCode}'),
      null => r.comment == null ? null : MacroComment(r.comment!),
    };
    if (statement == null) continue;
    final rowCondition = r.condition;
    if (rowCondition == null || rowCondition.isEmpty) {
      condition = null;
      current.add(statement);
    } else {
      if (rowCondition.trim() != '...') condition = rowCondition;
      current.add(
        MacroIf([
          (condition: condition, body: [statement]),
        ]),
      );
    }
  }
  return top;
}

/// A grid keeps a choice as its number; the XML, and the runner, by name.
String _argumentName(String action, String argument, String value) {
  final number = int.tryParse(value);
  if (number == null) return value;
  return jetMacroArgumentValues[(action, argument)]?[number] ?? value;
}

/// The named macros of [storage] by name, as `Scripts/DirData` maps them;
/// `~` names are Access' own.
Map<String, Macro> readMacros(JetStorage storage) {
  final dir = storage.data(const ['Scripts', 'DirData']);
  if (dir == null) return const {};
  return {
    for (final MapEntry(key: name, value: number) in parseDirData(dir).entries)
      if (!name.startsWith('~'))
        if (storage.data(['Scripts', number, 'Blob']) case final blob?)
          if (parseMacroGrid(blob) case final rows?)
            name: macroOfGrid(name, rows),
  };
}

/// The macros embedded in [design]'s events, by `control.event` (`.event`
/// for the form's own): each a bytes property holding a grid with XML.
Map<String, Macro> embeddedMacros(JetFormDesign design) {
  final out = <String, Macro>{};
  void scan(Map<String, Object?> properties) {
    for (final value in properties.values) {
      if (value is! Uint8List) continue;
      final rows = parseMacroGrid(value);
      if (rows == null) continue;
      final xml = axlXml(rows);
      if (xml == null) continue;
      final target = embeddedMacroTarget(xml);
      if (target == null) continue;
      final key = '${target.control ?? ''}.${target.event}'.toLowerCase();
      out[key] = macroOfGrid(key, rows);
    }
  }

  void walk(JetDesignNode node) {
    scan(node.properties);
    node.children.forEach(walk);
  }

  scan(design.properties);
  design.sections.forEach(walk);
  return out;
}
