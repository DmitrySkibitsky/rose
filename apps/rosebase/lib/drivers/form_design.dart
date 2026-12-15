// A form as a data source stores it, in terms any driver can give: its
// sections and controls with their places and sources
// (docs/architecture/008-access.md#forms). Lengths are in twips, 1/1440 of
// an inch; colours are Access' (0x00BBGGRR, negative for a system colour).

import 'dart:convert';
import 'dart:typed_data';

import 'macro.dart';

/// A data source whose files hold forms and macros.
abstract interface class FormSource() {
  /// The design of form [name].
  Future<FormDesign> formDesign(String name);

  /// Named macro [name]; null when there is none.
  Future<Macro?> macro(String name);

  /// The VBA module [name], such as `Form_Competitors`; null when there is
  /// none.
  Future<VbaModule?> module(String name);
}

/// What a module is in the VBA editor.
enum VbaModuleKind() {
  /// A standard module, of procedures shared by the whole file.
  standard,

  /// The module of a form or a report, or a class module.
  document,
}

/// A module of a file's VBA project: its name, such as `Form_Competitors`,
/// and its source as the VBA editor shows it, without the `Attribute` lines
/// it hides. VBA is shown, never run.
final class const VbaModule({
  required final String name,
  required final VbaModuleKind kind,
  required final String source,
}) {
  /// The module of form [form].
  static String ofForm(String form) => 'Form_$form';

  /// Whether module [name] is a form's or a report's own, which the form
  /// shows rather than the list of modules, as in Access' navigation pane.
  static bool isOwnedByObject(String name) =>
      name.startsWith('Form_') || name.startsWith('Report_');
}

/// What a control is.
enum FormControlType() {
  label,
  textBox,
  checkBox,
  optionButton,
  toggleButton,
  optionGroup,
  comboBox,
  listBox,
  commandButton,
  rectangle,
  line,
  image,
  subform,
  tabControl,
  page,

  /// Anything else (charts, OLE frames, ActiveX controls): shown as a frame
  /// with its name.
  other,
}

/// How a form shows its records.
enum FormRecordView() {
  /// One record at a time.
  single,

  /// The detail section once per record, one under another.
  continuous,

  /// Records as rows of a grid.
  datasheet,
}

/// What a section is: the form's header and footer around the detail.
enum FormSectionKind() {
  header,
  detail,
  footer,
}

final class const FormDesign({
  required final String name,
  final String caption = '',

  /// A table, a query or a SELECT, in Access SQL; empty for an unbound
  /// form.
  final String recordSource = '',
  final String filter = '',
  final String orderBy = '',
  final FormRecordView view = .single,

  /// Twips.
  final int width = 0,
  final bool navigationButtons = true,
  final bool recordSelectors = true,
  final bool allowEdits = true,
  final bool allowAdditions = true,
  final bool allowDeletions = true,
  final List<FormSection> sections = const [],

  /// Event properties of the form, such as `OnOpen`, by name.
  final Map<String, String> events = const {},

  /// The macros embedded in events, by `control.event` in lower case
  /// (`.onopen` for the form's own).
  final Map<String, Macro> macros = const {},
}) {
  static FormDesign fromJson(Map<String, Object?> json) => FormDesign(
    name: json['name']! as String,
    caption: json['caption'] as String? ?? '',
    recordSource: json['recordSource'] as String? ?? '',
    filter: json['filter'] as String? ?? '',
    orderBy: json['orderBy'] as String? ?? '',
    view: FormRecordView.values.asNameMap()[json['view']] ?? .single,
    width: json['width'] as int? ?? 0,
    navigationButtons: json['navigationButtons'] as bool? ?? true,
    recordSelectors: json['recordSelectors'] as bool? ?? true,
    allowEdits: json['allowEdits'] as bool? ?? true,
    allowAdditions: json['allowAdditions'] as bool? ?? true,
    allowDeletions: json['allowDeletions'] as bool? ?? true,
    sections: [
      for (final s in json['sections'] as List<Object?>? ?? const [])
        FormSection.fromJson(s! as Map<String, Object?>),
    ],
    events: _strings(json['events']),
    macros: {
      for (final MapEntry(:key, :value)
          in (json['macros'] as Map<String, Object?>? ?? const {}).entries)
        key: Macro.fromJson(value! as Map<String, Object?>),
    },
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'caption': caption,
    'recordSource': recordSource,
    'filter': filter,
    'orderBy': orderBy,
    'view': view.name,
    'width': width,
    'navigationButtons': navigationButtons,
    'recordSelectors': recordSelectors,
    'allowEdits': allowEdits,
    'allowAdditions': allowAdditions,
    'allowDeletions': allowDeletions,
    'sections': [for (final s in sections) s.toJson()],
    'events': events,
    'macros': {
      for (final MapEntry(:key, :value) in macros.entries) key: value.toJson(),
    },
  };

  FormSection? section(FormSectionKind kind) =>
      sections.where((s) => s.kind == kind).firstOrNull;
}

final class const FormSection({
  required final FormSectionKind kind,
  final String name = '',

  /// Twips.
  final int height = 0,
  final int backColor = 0xFFFFFF,
  final bool visible = true,
  final List<FormControl> controls = const [],
}) {
  static FormSection fromJson(Map<String, Object?> json) => FormSection(
    kind: FormSectionKind.values.byName(json['kind']! as String),
    name: json['name'] as String? ?? '',
    height: json['height'] as int? ?? 0,
    backColor: json['backColor'] as int? ?? 0xFFFFFF,
    visible: json['visible'] as bool? ?? true,
    controls: [
      for (final c in json['controls'] as List<Object?>? ?? const [])
        FormControl.fromJson(c! as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'name': name,
    'height': height,
    'backColor': backColor,
    'visible': visible,
    'controls': [for (final c in controls) c.toJson()],
  };
}

final class const FormControl({
  required final FormControlType type,
  required final String name,

  /// Twips, from the section's top left corner.
  final int left = 0,
  final int top = 0,
  final int width = 0,
  final int height = 0,
  final String caption = '',

  /// A field of the record source, or an expression after `=`; empty for an
  /// unbound control.
  final String controlSource = '',
  final String defaultValue = '',
  final String format = '',
  final bool visible = true,
  final bool enabled = true,
  final bool locked = false,
  final String fontName = '',

  /// Points.
  final int fontSize = 8,
  final int fontWeight = 400,
  final bool fontItalic = false,
  final bool fontUnderline = false,
  final int foreColor = 0,
  final int backColor = 0xFFFFFF,

  /// Transparent (0) or normal (1).
  final int backStyle = 1,
  final int borderColor = 0,

  /// Transparent (0), or a line of some kind.
  final int borderStyle = 1,

  /// General (0), left, centre, right, distribute.
  final int textAlign = 0,

  /// `Table/Query`, `Value List` or `Field List`, and its rows: a table, a
  /// query, a SELECT or the values.
  final String rowSourceType = '',
  final String rowSource = '',
  final int columnCount = 1,
  final int boundColumn = 1,

  /// Twips of each column, `;` between them; a hidden column is 0.
  final String columnWidths = '',
  final bool limitToList = false,

  /// A subform's form, as `Form.Name` or `Name`.
  final String sourceObject = '',
  final String linkChildFields = '',
  final String linkMasterFields = '',

  /// The value an option button stands for in its group.
  final int optionValue = 0,

  /// A line from top right to bottom left.
  final bool lineSlant = false,

  /// The picture of an image or a button, as an image file (BMP, PNG,
  /// JPEG, GIF); null for none.
  final Uint8List? picture,

  /// How a picture fills its control: clip (0), stretch (1) or zoom (3).
  final int sizeMode = 0,

  /// Where a picture sits: top left (0), top right, centre (2), bottom
  /// left, bottom right.
  final int pictureAlignment = 2,
  final List<FormControl> children = const [],
  final Map<String, String> events = const {},
}) {
  static FormControl fromJson(Map<String, Object?> json) => FormControl(
    type:
        FormControlType.values.asNameMap()[json['type'] as String? ?? ''] ??
        .other,
    name: json['name'] as String? ?? '',
    left: json['left'] as int? ?? 0,
    top: json['top'] as int? ?? 0,
    width: json['width'] as int? ?? 0,
    height: json['height'] as int? ?? 0,
    caption: json['caption'] as String? ?? '',
    controlSource: json['controlSource'] as String? ?? '',
    defaultValue: json['defaultValue'] as String? ?? '',
    format: json['format'] as String? ?? '',
    visible: json['visible'] as bool? ?? true,
    enabled: json['enabled'] as bool? ?? true,
    locked: json['locked'] as bool? ?? false,
    fontName: json['fontName'] as String? ?? '',
    fontSize: json['fontSize'] as int? ?? 8,
    fontWeight: json['fontWeight'] as int? ?? 400,
    fontItalic: json['fontItalic'] as bool? ?? false,
    fontUnderline: json['fontUnderline'] as bool? ?? false,
    foreColor: json['foreColor'] as int? ?? 0,
    backColor: json['backColor'] as int? ?? 0xFFFFFF,
    backStyle: json['backStyle'] as int? ?? 1,
    borderColor: json['borderColor'] as int? ?? 0,
    borderStyle: json['borderStyle'] as int? ?? 1,
    textAlign: json['textAlign'] as int? ?? 0,
    rowSourceType: json['rowSourceType'] as String? ?? '',
    rowSource: json['rowSource'] as String? ?? '',
    columnCount: json['columnCount'] as int? ?? 1,
    boundColumn: json['boundColumn'] as int? ?? 1,
    columnWidths: json['columnWidths'] as String? ?? '',
    limitToList: json['limitToList'] as bool? ?? false,
    sourceObject: json['sourceObject'] as String? ?? '',
    linkChildFields: json['linkChildFields'] as String? ?? '',
    linkMasterFields: json['linkMasterFields'] as String? ?? '',
    optionValue: json['optionValue'] as int? ?? 0,
    lineSlant: json['lineSlant'] as bool? ?? false,
    picture: switch (json['picture']) {
      final String data => base64Decode(data),
      _ => null,
    },
    sizeMode: json['sizeMode'] as int? ?? 0,
    pictureAlignment: json['pictureAlignment'] as int? ?? 2,
    children: [
      for (final c in json['children'] as List<Object?>? ?? const [])
        FormControl.fromJson(c! as Map<String, Object?>),
    ],
    events: _strings(json['events']),
  );

  Map<String, Object?> toJson() => {
    'type': type.name,
    'name': name,
    'left': left,
    'top': top,
    'width': width,
    'height': height,
    'caption': caption,
    'controlSource': controlSource,
    'defaultValue': defaultValue,
    'format': format,
    'visible': visible,
    'enabled': enabled,
    'locked': locked,
    'fontName': fontName,
    'fontSize': fontSize,
    'fontWeight': fontWeight,
    'fontItalic': fontItalic,
    'fontUnderline': fontUnderline,
    'foreColor': foreColor,
    'backColor': backColor,
    'backStyle': backStyle,
    'borderColor': borderColor,
    'borderStyle': borderStyle,
    'textAlign': textAlign,
    'rowSourceType': rowSourceType,
    'rowSource': rowSource,
    'columnCount': columnCount,
    'boundColumn': boundColumn,
    'columnWidths': columnWidths,
    'limitToList': limitToList,
    'sourceObject': sourceObject,
    'linkChildFields': linkChildFields,
    'linkMasterFields': linkMasterFields,
    'optionValue': optionValue,
    'lineSlant': lineSlant,
    'picture': switch (picture) {
      final bytes? => base64Encode(bytes),
      null => null,
    },
    'sizeMode': sizeMode,
    'pictureAlignment': pictureAlignment,
    'children': [for (final c in children) c.toJson()],
    'events': events,
  };

  /// A field of the record source this control shows and edits; null for
  /// an unbound control or one that shows an expression.
  String? get field => controlSource.isEmpty || controlSource.startsWith('=')
      ? null
      : _unbracketed(controlSource);
}

String _unbracketed(String name) => name.startsWith('[') && name.endsWith(']')
    ? name.substring(1, name.length - 1)
    : name;

Map<String, String> _strings(Object? json) => {
  for (final MapEntry(:key, :value)
      in (json as Map<String, Object?>? ?? const {}).entries)
    key: value! as String,
};

/// Where procedure [name] is in [lines] of VBA: from its `Sub`, `Function`
/// or `Property` line, comments just above it included, to its `End` line,
/// both included; null when there is no such procedure.
({int from, int to})? vbaProcedureLines(List<String> lines, String name) {
  final start = RegExp(
    r'^\s*(?:(?:Public|Private|Friend|Static)\s+)*'
    r'(?:Sub|Function|Property\s+(?:Get|Let|Set))\s+'
    '${RegExp.escape(name)}'
    r'\b',
    caseSensitive: false,
  );
  final end = RegExp(
    r'^\s*End\s+(?:Sub|Function|Property)\b',
    caseSensitive: false,
  );
  final at = lines.indexWhere(start.hasMatch);
  if (at < 0) return null;
  var from = at;
  while (from > 0 && lines[from - 1].trimLeft().startsWith("'")) {
    from--;
  }
  final to = lines.indexWhere(end.hasMatch, at);
  return (from: from, to: to < 0 ? lines.length - 1 : to);
}

/// The code of procedure [name] in VBA [source], as [vbaProcedureLines]
/// finds it.
String? vbaProcedure(String source, String name) {
  final lines = source.split('\n');
  return switch (vbaProcedureLines(lines, name)) {
    (:final from, :final to) => lines.sublist(from, to + 1).join('\n'),
    null => null,
  };
}
