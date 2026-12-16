// Access' form designs as the app's FormDesign: each property from the
// control, else from the form's default control of its type, else Access'
// own default (docs/architecture/008-access.md#forms).

import 'dart:typed_data';

import '../form_design.dart';
import 'jet_forms.dart';
import 'jet_macros.dart';
import 'jet_pictures.dart';

/// The image a picture that is not embedded shows: [type] 1 for a linked
/// file, whose path is [name], 2 for one the file's forms share by [name];
/// null when there is none.
typedef JetPictureSource = Uint8List? Function(int type, String name);

/// [design] in terms the app draws; [pictures] gives the pictures it does
/// not embed.
FormDesign formDesignOf(JetFormDesign design, {JetPictureSource? pictures}) {
  final p = design.properties;
  final defaults = <JetControlType, Map<String, Object?>>{
    for (final d in design.defaults) ?d.type: d.properties,
  };
  return FormDesign(
    name: design.name,
    caption: _string(p['Caption']),
    recordSource: _string(p['RecordSource']),
    filter: _string(p['Filter']),
    orderBy: _string(p['OrderBy']),
    view: switch (_int(p['DefaultView'], 0)) {
      1 => .continuous,
      2 => .datasheet,
      _ => .single,
    },
    width: _int(p['Width'], 0),
    navigationButtons: _bool(p['NavigationButtons'], true),
    recordSelectors: _bool(p['RecordSelectors'], true),
    allowEdits: _bool(p['AllowUpdating'], true),
    allowAdditions: _bool(p['AllowAdditions'], true),
    allowDeletions: _bool(p['0x0147'], true),
    sections: [
      for (final s in design.sections)
        if (_sectionKind(s.type) case final kind?)
          FormSection(
            kind: kind,
            name: s.name ?? '',
            height: _int(s.properties['Height'], 0),
            backColor: _int(s.properties['BackColor'], 0xFFFFFF),
            visible: _bool(s.properties['Visible'], true),
            level: _int(s.properties['BreakLevel'], 0),
            forceNewPage: _int(s.properties['ForceNewPage'], 0),
            repeatSection: _bool(s.properties['RepeatSection'], false),
            canGrow: _bool(s.properties['CanGrow'], false),
            controls: [
              for (final c in s.children) ?_control(c, defaults, pictures),
            ],
          ),
    ],
    events: _events(p),
    macros: embeddedMacros(design),
  );
}

FormSectionKind? _sectionKind(JetControlType? type) => switch (type) {
  .formHeader => .header,
  .detail => .detail,
  .formFooter => .footer,
  .pageHeader => .pageHeader,
  .pageFooter => .pageFooter,
  .groupHeader => .groupHeader,
  .groupFooter => .groupFooter,
  _ => null,
};

/// Report [design] in terms the app draws: a form's, with its groups and
/// its page (docs/architecture/008-access.md#reports).
FormDesign reportDesignOf(JetFormDesign design, {JetPictureSource? pictures}) {
  final form = formDesignOf(design, pictures: pictures);
  final p = design.properties;
  return FormDesign(
    name: form.name,
    caption: form.caption,
    recordSource: form.recordSource,
    filter: form.filter,
    orderBy: form.orderBy,
    width: form.width,
    sections: form.sections,
    events: form.events,
    macros: form.macros,
    groups: [
      for (final g in design.defaults)
        if (g.type == .breakLevel)
          ReportGroup(
            field: _string(g.properties['ControlSource']),
            descending: _bool(g.properties['SortOrder'], false),
            header: _bool(g.properties['GroupHeader'], false),
            footer: _bool(g.properties['GroupFooter'], false),
            keepTogether: _int(g.properties['KeepTogether'], 0),
          ),
    ],
    page: reportPageOf(
      p['PrtMip'] as Uint8List?,
      p['PrtDevMode'] as Uint8List?,
      width: form.width,
    ),
  );
}

/// The page a report is printed on: margins and columns from PrtMip, the
/// paper and its orientation from the DEVMODE in PrtDevMode; Letter with
/// inch margins where they are missing.
ReportPage reportPageOf(Uint8List? mip, Uint8List? devMode, {int width = 0}) {
  var (paperWidth, paperHeight) = (12240, 15840);
  if (devMode != null && devMode.length >= 52) {
    final view = ByteData.sublistView(devMode);
    final orientation = view.getInt16(44, .little);
    final size = view.getInt16(46, .little);
    // Tenths of a millimetre.
    final length = view.getInt16(48, .little);
    final across = view.getInt16(50, .little);
    int twips(int tenths) => (tenths * 1440 / 254).round();
    (paperWidth, paperHeight) = length > 0 && across > 0
        ? (twips(across), twips(length))
        : switch (size) {
            5 => (12240, 20160), // Legal
            8 => (twips(2970), twips(4200)), // A3
            9 => (twips(2100), twips(2970)), // A4
            11 => (twips(1480), twips(2100)), // A5
            _ => (12240, 15840), // Letter
          };
    if (orientation == 2) (paperWidth, paperHeight) = (paperHeight, paperWidth);
  }
  if (mip == null || mip.length < 48) {
    return ReportPage(width: paperWidth, height: paperHeight);
  }
  final m = ByteData.sublistView(mip);
  int at(int i) => m.getInt32(i * 4, .little);
  final defaultSize = at(7) != 0;
  return ReportPage(
    width: paperWidth,
    height: paperHeight,
    left: at(0),
    top: at(1),
    right: at(2),
    bottom: at(3),
    columns: at(8).clamp(1, 100),
    columnWidth: defaultSize ? width : at(5),
    columnSpacing: at(9),
    downThenAcross: at(11) == 1954,
  );
}

FormControl? _control(
  JetDesignNode node,
  Map<JetControlType, Map<String, Object?>> defaults,
  JetPictureSource? pictures,
) {
  final type = node.type;
  final own = node.properties;
  final fallback = defaults[type] ?? const {};
  Object? get(String key) => own.containsKey(key) ? own[key] : fallback[key];
  final FormControlType kind = switch (type) {
    .label => .label,
    .textBox => .textBox,
    .checkBox => .checkBox,
    .optionButton => .optionButton,
    .toggleButton => .toggleButton,
    .optionGroup => .optionGroup,
    .comboBox => .comboBox,
    .listBox => .listBox,
    .commandButton => .commandButton,
    .rectangle => .rectangle,
    .line => .line,
    .image => .image,
    .subform => .subform,
    .tabControl => .tabControl,
    .page => .page,
    _ => .other,
  };
  // Labels and lines have no back colour or border of their own by
  // default; boxes do.
  final transparentByDefault = kind == .label || kind == .line;
  return FormControl(
    type: kind,
    name: node.name ?? '',
    left: _int(get('Left'), 0),
    top: _int(get('Top'), 0),
    width: _int(get('Width'), 0),
    height: _int(get('Height'), 0),
    caption: _string(get('Caption')),
    controlSource: _string(get('ControlSource')),
    defaultValue: _string(get('DefaultValue')),
    format: _string(get('Format')),
    visible: _bool(get('Visible'), true),
    enabled: _bool(get('Enabled'), true),
    locked: _bool(get('Locked'), false),
    fontName: _string(get('FontName')),
    fontSize: _int(get('FontSize'), 8),
    fontWeight: _int(get('FontWeight'), 400),
    fontItalic: _bool(get('FontItalic'), false),
    fontUnderline: _bool(get('FontUnderline'), false),
    foreColor: _int(get('ForeColor'), 0),
    backColor: _int(get('BackColor'), 0xFFFFFF),
    backStyle: _int(get('BackStyle'), transparentByDefault ? 0 : 1),
    borderColor: _int(get('BorderColor'), 0),
    borderStyle: _int(
      get('BorderStyle') ?? get('BorderLineStyle'),
      transparentByDefault && kind != .line ? 0 : 1,
    ),
    textAlign: _int(get('TextAlign'), 0),
    rowSourceType: _string(get('RowSourceType')),
    rowSource: _string(get('RowSource')),
    columnCount: _int(get('ColumnCount'), 1),
    boundColumn: _int(get('BoundColumn'), 1),
    columnWidths: _string(get('ColumnWidths')),
    limitToList: _bool(get('LimitToList'), false),
    sourceObject: _string(get('SourceObject')),
    linkChildFields: _string(get('LinkChildFields')),
    linkMasterFields: _string(get('LinkMasterFields')),
    optionValue: _int(get('OptionValue'), 0),
    lineSlant: _bool(get('LineSlant'), false),
    picture: _picture(get, pictures),
    sizeMode: _int(get('SizeMode'), 0),
    pictureAlignment: _int(get('PictureAlignment'), 2),
    runningSum: _int(get('RunningSum'), 0),
    hideDuplicates: _bool(get('HideDuplicates'), false),
    canGrow: _bool(get('CanGrow'), false),
    children: [for (final c in node.children) ?_control(c, defaults, pictures)],
    events: _events(own),
  );
}

/// A control's image: one it links (PictureType 1) or shares with the
/// file's other forms (2) from [pictures], else the one it embeds.
Uint8List? _picture(Object? Function(String) get, JetPictureSource? pictures) {
  final embedded = switch (get('PictureData')) {
    final Uint8List data => pictureFile(data),
    _ => null,
  };
  final type = _int(get('PictureType'), 0);
  final name = _string(get('Picture'));
  if ((type != 1 && type != 2) || name.isEmpty || name == '(none)') {
    return embedded;
  }
  return pictures?.call(type, name) ?? embedded;
}

String _string(Object? value) => value is String ? value : '';

int _int(Object? value, int fallback) => switch (value) {
  int n => n,
  double d => d.round(),
  bool b => b ? -1 : 0,
  _ => fallback,
};

/// A Yes/No property: `NotDefault` turns its default round.
bool _bool(Object? value, bool fallback) => switch (value) {
  bool b => b,
  JetNotDefault() => !fallback,
  int n => n != 0,
  _ => fallback,
};

/// The event properties: macros, expressions or `[Event Procedure]`.
Map<String, String> _events(Map<String, Object?> properties) => {
  for (final MapEntry(:key, :value) in properties.entries)
    if (value is String &&
        value.isNotEmpty &&
        (key.startsWith('On') ||
            key.startsWith('Before') ||
            key.startsWith('After')))
      key: value,
};
