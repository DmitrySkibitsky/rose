// Form designs as Access stores them, in MSysAccessStorage: each form a
// tree of sections and controls with numbered properties, read as jetdb
// reads them (docs/architecture/008-access.md#forms).

import 'dart:typed_data';

import 'jet_database.dart';
import 'jet_file.dart';

/// The value of a Yes/No property set to the value that is not its
/// default: SaveAsText writes it as `NotDefault`.
final class const JetNotDefault() {
  @override
  String toString() => 'NotDefault';
}

/// What a node of a design is: Access' `acControlType`, and its name in
/// the blocks of SaveAsText.
enum JetControlType(final int code, final String block) {
  label(100, 'Label'),
  rectangle(101, 'Rectangle'),
  line(102, 'Line'),
  image(103, 'Image'),
  commandButton(104, 'CommandButton'),
  optionButton(105, 'OptionButton'),
  checkBox(106, 'CheckBox'),
  optionGroup(107, 'OptionGroup'),
  boundObjectFrame(108, 'BoundObjectFrame'),
  textBox(109, 'TextBox'),
  listBox(110, 'ListBox'),
  comboBox(111, 'ComboBox'),
  subform(112, 'Subform'),
  chart(113, 'Chart'),
  unboundObjectFrame(114, 'UnboundObjectFrame'),
  pageBreak(118, 'PageBreak'),
  customControl(119, 'CustomControl'),
  toggleButton(122, 'ToggleButton'),
  tabControl(123, 'Tab'),
  page(124, 'Page'),
  attachment(126, 'Attachment'),
  emptyCell(127, 'EmptyCell'),
  webBrowser(128, 'WebBrowserControl'),
  navigationControl(129, 'NavigationControl'),
  navigationButton(130, 'NavigationButton'),
  detail(152, 'Section'),
  formHeader(153, 'FormHeader'),
  formFooter(154, 'FormFooter'),
  pageHeader(155, 'PageHeader'),
  pageFooter(156, 'PageFooter'),
  groupHeader(157, 'BreakHeader'),
  groupFooter(158, 'BreakFooter'),

  /// A level of a report's grouping and sorting.
  breakLevel(159, 'BreakLevel');

  bool get isSection => code >= 152 && code <= 158;

  static JetControlType? fromCode(int code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }
}

/// A section or control of a design, or a default control: its type, its
/// properties by name (`0x01CA` for one without a known name) and the
/// nodes in it (a section's controls, a tab control's pages).
final class const JetDesignNode(
  /// Null for a type the reader does not know; [code] has it.
  final JetControlType? type,
  final int code,
  final Map<String, Object?> properties,
  final List<JetDesignNode> children,
) {
  String? get name => properties['Name'] as String?;
}

/// A form's design: its own properties, the default properties of each
/// type of control, and its sections with their controls.
final class const JetFormDesign(
  final String name,
  final Map<String, Object?> properties,
  final List<JetDesignNode> defaults,
  final List<JetDesignNode> sections,
);

/// A form whose design is in a format the reader does not read yet: the
/// Access 2000 format, or Access 97's MSysAccessObjects.
final class const JetUnreadableForm(final String name) implements Exception {
  @override
  String toString() => 'The design of form $name is in an older format';
}

/// The storage tree of Access objects, as MSysAccessStorage keeps it: a
/// folder or stream per row.
final class JetStorage._(
  final Map<int, ({int parent, String name, Uint8List? data})> _entries,
) {
  static JetStorage? read(JetDatabase db) {
    final table = db.table('MSysAccessStorage');
    if (table == null) return null;
    int column(String name) => table.columns.indexWhere((c) => c.name == name);
    final (id, parent, name, data) = (
      column('Id'),
      column('ParentId'),
      column('Name'),
      column('Lv'),
    );
    return JetStorage._({
      for (final row in table.rows(db.file))
        if (row[id] case final int key)
          key: (
            parent: row[parent] as int? ?? 0,
            // As in OLE compound files, some names start with a control
            // character: \x03DirData.
            name: (row[name] as String? ?? '').replaceFirst(
              RegExp(r'^[\x00-\x1F]+'),
              '',
            ),
            data: row[data] as Uint8List?,
          ),
    });
  }

  /// The entry at [path] from the root, such as `Forms/3/Blob`. A folder
  /// name can repeat: the path is followed through every one.
  int? find(List<String> path) {
    var at = [
      for (final e in _entries.entries)
        if (e.value.name == 'MSysAccessStorage_ROOT') e.key,
    ];
    for (final part in path) {
      at = [
        for (final e in _entries.entries)
          if (at.contains(e.value.parent) &&
              !at.contains(e.key) &&
              e.value.name == part)
            e.key,
      ];
    }
    return at.firstOrNull;
  }

  Uint8List? data(List<String> path) => switch (find(path)) {
    final id? => _entries[id]!.data,
    null => null,
  };
}

/// The names of the forms of [storage], with the storage each is in, in
/// the order Access lists them.
Map<String, String> jetFormStorages(JetStorage storage) =>
    _storages(storage, 'Forms');

/// The names of the reports of [storage], with the storage each is in;
/// a report's design is kept as a form's is.
Map<String, String> jetReportStorages(JetStorage storage) =>
    _storages(storage, 'Reports');

Map<String, String> _storages(JetStorage storage, String folder) {
  final dir = storage.data([folder, 'DirData']);
  return dir == null ? const {} : parseDirData(dir);
}

/// Names and storage numbers of a DirData stream: after 4 bytes, entries of
/// 0x04, a length byte, the name in UTF-16LE, the number (u16) and 0x0000.
Map<String, String> parseDirData(Uint8List data) {
  final out = <String, String>{};
  var at = 4;
  while (at + 1 < data.length && data[at] == 0x04) {
    final declared = data[at + 1];
    final start = at + 2;
    if (declared < 4 || start + declared > data.length) break;
    var end = start + declared;
    // A name over 255 bytes overflows the length byte: its end is the
    // next aligned NUL.
    if (!(data[end - 2] == 0 && data[end - 1] == 0)) {
      var scan = end;
      while (scan + 1 < data.length && (data[scan] | data[scan + 1]) != 0) {
        scan += 2;
      }
      if (scan + 1 >= data.length) break;
      end = scan + 2;
    }
    final nameBytes = Uint8List.sublistView(data, start, end - 4);
    if (nameBytes.isNotEmpty) {
      final number = data[end - 4] | data[end - 3] << 8;
      out[_utf16(nameBytes)] = '$number';
    }
    at = end;
  }
  return out;
}

/// The design of form [name] of [storage].
JetFormDesign readFormDesign(JetStorage storage, String name) {
  final number = jetFormStorages(storage)[name];
  final blob = number == null ? null : storage.data(['Forms', number, 'Blob']);
  if (blob == null) throw JetFormatException('Form $name has no design');
  return parseFormBlob(name, blob);
}

/// The design of report [name] of [storage].
JetFormDesign readReportDesign(JetStorage storage, String name) {
  final number = jetReportStorages(storage)[name];
  final blob = number == null
      ? null
      : storage.data(['Reports', number, 'Blob']);
  if (blob == null) throw JetFormatException('Report $name has no design');
  return parseFormBlob(name, blob);
}

/// A design from the bytes of its Blob: an 8-byte header and 6 more, the
/// form's group of properties, then its nodes.
JetFormDesign parseFormBlob(String name, Uint8List blob) {
  if (blob.isEmpty || blob[0] < 0x14) throw JetUnreadableForm(name);
  final reader = _BlobReader(blob);
  final (properties, end) = reader.group(14);
  final nodes = end == null ? null : reader.nodes(end, 0);
  if (nodes == null || reader.at != blob.length) {
    throw JetFormatException('The design of form $name is damaged');
  }
  return JetFormDesign(
    name,
    properties,
    [
      for (final n in nodes)
        if (!(n.type?.isSection ?? false)) n,
    ],
    [
      for (final n in nodes)
        if (n.type?.isSection ?? false) n,
    ],
  );
}

class _BlobReader(final Uint8List data) {
  late final _view = ByteData.sublistView(data);
  var at = 0;

  /// The entries from [start] through the one whose trailer (253 to 255)
  /// ends the group, and that trailer; null when the group does not end.
  (Map<String, Object?>, int?) group(int start) {
    final properties = <String, Object?>{};
    at = start;
    while (at + 14 <= data.length) {
      final id = _view.getUint16(at, .little);
      final type = _view.getUint32(at + 2, .little);
      final length = _view.getUint32(at + 10, .little);
      final valueStart = at + 14;
      final valueEnd = valueStart + length;
      if (valueEnd + 4 > data.length) return (properties, null);
      final value = _value(
        type,
        Uint8List.sublistView(data, valueStart, valueEnd),
      );
      properties[_nameOf(id, value)] = value;
      final trailer = _view.getUint32(valueEnd, .little);
      at = valueEnd + 4;
      if (trailer >= 253 && trailer <= 255) return (properties, trailer);
    }
    return (properties, null);
  }

  /// The nodes after a group that ended with [end]: none for 253, one for
  /// 254, a count (u16) of them for 255.
  List<JetDesignNode>? nodes(int end, int depth) {
    if (depth > 64) return null;
    var count = end == 253 ? 0 : 1;
    if (end == 255) {
      if (at + 2 > data.length) return null;
      count = _view.getUint16(at, .little);
      at += 2;
    }
    final out = <JetDesignNode>[];
    for (var i = 0; i < count; i++) {
      if (at + 6 > data.length) return null;
      final code = _view.getUint16(at, .little);
      final (properties, groupEnd) = group(at + 6);
      if (groupEnd == null) return null;
      final children = nodes(groupEnd, depth + 1);
      if (children == null) return null;
      out.add(
        JetDesignNode(
          JetControlType.fromCode(code),
          code,
          properties,
          children,
        ),
      );
    }
    return out;
  }

  /// A value by its type: Yes/No, integers, a colour, a Single, a Double, a
  /// GUID, text; bytes for anything else.
  static Object? _value(int type, Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    int? integer() => switch (bytes.length) {
      1 => bytes[0],
      2 => data.getInt16(0, .little),
      4 => data.getInt32(0, .little),
      _ => null,
    };
    return switch (type) {
      0x01 => switch (bytes.length) {
        0 => const JetNotDefault(),
        1 => bytes[0] != 0,
        _ => integer() ?? bytes,
      },
      0x02 || 0x03 || 0x04 => integer() ?? bytes,
      0x06 when bytes.length == 4 => data.getFloat32(0, .little),
      0x08 when bytes.length == 8 => data.getFloat64(0, .little),
      0x0A || 0x0C => _utf16(bytes),
      _ => bytes,
    };
  }

  /// The SaveAsText name of property [id] holding [value]: an ID names
  /// different properties for values of different kinds.
  static String _nameOf(int id, Object? value) {
    final names = switch (value) {
      String() => _textNames,
      Uint8List() => _bytesNames,
      _ => _numberNames,
    };
    return names[id] ??
        '0x${id.toRadixString(16).toUpperCase().padLeft(4, '0')}';
  }
}

String _utf16(Uint8List bytes) {
  final units = Uint16List(bytes.length ~/ 2);
  for (var i = 0; i < units.length; i++) {
    units[i] = bytes[i * 2] | bytes[i * 2 + 1] << 8;
  }
  var length = units.length;
  while (length > 0 && units[length - 1] == 0) {
    length--;
  }
  return String.fromCharCodes(units, 0, length);
}

// Names of the properties by ID, from jetdb's form-design notes (MIT), tied
// to SaveAsText output of Sports.accdb and of files made in Access.

const _textNames = {
  0x0007: 'Picture',
  0x0011: 'Caption',
  0x0012: 'ColumnWidths',
  0x0014: 'Name',
  0x0016: 'EventProcPrefix',
  0x0017: 'DefaultValue',
  0x001B: 'ControlSource',
  0x0022: 'FontName',
  0x0026: 'Format',
  0x0031: 'LinkChildFields',
  0x0032: 'LinkMasterFields',
  0x003D: 'ValidationText',
  0x0048: 'InputMask',
  0x004C: 'OLEClass',
  0x004D: 'OnOpen',
  0x004E: 'OnClose',
  0x004F: 'OnDelete',
  0x0050: 'OnFormat',
  0x0052: 'OnPrint',
  0x0053: 'OnPage',
  0x0054: 'OnRetreat',
  0x0055: 'BeforeUpdate',
  0x0056: 'AfterUpdate',
  0x0057: 'OnCurrent',
  0x005B: 'RowSource',
  0x005D: 'RowSourceType',
  0x0068: 'OnKeyDown',
  0x0069: 'OnKeyUp',
  0x006A: 'OnKeyPress',
  0x006B: 'OnMouseDown',
  0x006C: 'OnMouseUp',
  0x006D: 'OnMouseMove',
  0x006E: 'OnTimer',
  0x0070: 'OnActivate',
  0x0071: 'OnDeactivate',
  0x0072: 'OnChange',
  0x0073: 'OnGotFocus',
  0x0074: 'OnLostFocus',
  0x0075: 'OnResize',
  0x0076: 'OnUpdated',
  0x0077: 'OnError',
  0x0078: 'OnNotInList',
  0x0079: 'OnNoData',
  0x007A: 'BeforeInsert',
  0x007B: 'AfterInsert',
  0x007C: 'BeforeDelConfirm',
  0x007D: 'AfterDelConfirm',
  0x007E: 'OnClick',
  0x007F: 'OnLoad',
  0x0080: 'OnUnload',
  0x0084: 'SourceObject',
  0x0087: 'StatusBarText',
  0x0091: 'ValidationRule',
  0x009C: 'RecordSource',
  0x00A0: 'DatasheetFontName',
  0x00DA: 'HelpFile',
  0x00DE: 'OnEnter',
  0x00DF: 'OnExit',
  0x00E0: 'OnDblClick',
  0x00F0: 'MenuBar',
  0x00F5: 'Filter',
  0x010A: 'Tag',
  0x0112: 'Class',
  0x0130: 'ShortcutMenuBar',
  0x013D: 'ControlTipText',
  0x014B: 'OrderBy',
  0x014D: 'OnFilter',
  0x014E: 'OnApplyFilter',
  0x0157: 'HyperlinkAddress',
  0x015A: 'ColumnInfo',
  0x015B: 'HyperlinkSubAddress',
  0x0161: 'Toolbar',
  0x0167: 'FuriganaControl',
  0x0168: 'PostalAddress',
  0x0177: 'OnDirty',
  0x0194: 'OnUndo',
  0x01A9: 'OnConnect',
  0x01AA: 'OnDisconnect',
  0x01AB: 'OnPivotTableChange',
  0x01AC: 'OnQuery',
  0x01AD: 'BeforeQuery',
  0x01AE: 'OnSelectionChange',
  0x01AF: 'OnCmdBeforeExecute',
  0x01B0: 'OnCmdChecked',
  0x01B1: 'OnCmdEnabled',
  0x01B2: 'OnCmdExecute',
  0x01B3: 'OnDataSetChange',
  0x01B4: 'BeforeScreenTip',
  0x01B5: 'AfterFinalRender',
  0x01B6: 'AfterRender',
  0x01B7: 'AfterLayout',
  0x01B8: 'BeforeRender',
  0x01B9: 'OnMouseWheel',
  0x01BA: 'OnViewChange',
  0x01BB: 'OnDataChange',
};

const _numberNames = {
  // Of a report's BreakLevel, tied to the groups of SportsAdmin's reports:
  // descending on its totals, and headers and footers its sections match.
  0x00AE: 'SortOrder',
  0x00AF: 'GroupHeader',
  0x00B0: 'GroupFooter',
  0x0002: 'AccessKey',
  0x0004: 'SpecialEffect',
  0x0006: 'AutoResize',
  0x0008: 'BorderColor',
  0x0009: 'BorderStyle',
  0x000A: 'BorderWidth',
  0x000B: 'BorderLineStyle',
  0x000C: 'Bottom',
  0x000D: 'BoundColumn',
  0x000E: 'CanGrow',
  0x000F: 'RepeatSection',
  0x0010: 'CanShrink',
  0x0013: 'RecordSelectors',
  0x0019: 'Enabled',
  0x001C: 'BackColor',
  0x001D: 'BackStyle',
  0x001E: 'AllowFilters',
  0x0021: 'FontItalic',
  0x0023: 'FontSize',
  0x0024: 'FontUnderline',
  0x0025: 'FontWeight',
  0x0029: 'GridX',
  0x002A: 'GridY',
  0x002C: 'Height',
  0x002D: 'AllowUpdating',
  0x002E: 'Transparent',
  0x0036: 'Left',
  0x0037: 'LineSlant',
  0x0038: 'Locked',
  0x003A: 'OptionValue',
  0x003E: 'Modal',
  0x0043: 'LimitToList',
  0x0044: 'AutoExpand',
  0x0045: 'HideDuplicates',
  0x0046: 'ColumnCount',
  0x0047: 'DecimalPlaces',
  0x004B: 'KeepTogether',
  0x0059: 'SizeMode',
  0x005A: 'PopUp',
  0x005C: 'RowSourceTypeInt',
  0x005E: 'MaxButton',
  0x005F: 'MinButton',
  0x0061: 'ControlBox',
  0x0065: 'AutoActivate',
  0x006F: 'TimerInterval',
  0x0081: 'Right',
  0x0082: 'RunningSum',
  0x0083: 'ColumnHeads',
  0x0088: 'TextAlign',
  0x008D: 'Top',
  0x008F: 'LayoutForPrint',
  0x0090: 'FastLaserPrinting',
  0x0092: 'ViewsAllowed',
  0x0093: 'DefaultView',
  0x0094: 'Visible',
  0x0095: 'DisplayWhen',
  0x0096: 'Width',
  0x0097: 'ForceNewPage',
  0x0098: 'ScrollBars',
  0x009A: 'ListWidth',
  0x009D: 'BreakLevel',
  0x009E: 'ItemSuffix',
  0x009F: 'OverlapFlags',
  0x00A1: 'DatasheetFontHeight',
  0x00A2: 'DatasheetFontWeight',
  0x00A5: 'ColumnOrder',
  0x00A6: 'ColumnWidth',
  0x00A7: 'ColumnHidden',
  0x00A8: 'RowHeight',
  0x00C2: 'TabularCharSet',
  0x00CC: 'ForeColor',
  0x00DB: 'HelpContextId',
  0x00DC: 'Default',
  0x00DD: 'Cancel',
  0x00F3: 'TextFontFamily',
  0x00F4: 'TabularFamily',
  0x0105: 'TabIndex',
  0x0106: 'TabStop',
  0x0116: 'AutoCenter',
  0x0117: 'NavigationButtons',
  0x011A: 'DateGrouping',
  0x0126: 'TripleState',
  0x012F: 'CloseButton',
  0x0132: 'DatasheetForeColor',
  0x0135: 'PictureAlignment',
  0x0139: 'PictureTiling',
  0x013A: 'DividingLines',
  0x013E: 'DatasheetGridlinesBehavior',
  0x013F: 'DatasheetGridlinesColor',
  0x0146: 'AllowAdditions',
  0x0149: 'OldBorderStyle',
  0x0150: 'OrderByOn',
  0x0154: 'AllowAutoCorrect',
  0x0155: 'PictureType',
  0x015C: 'MultiRow',
  0x015E: 'TabFixedHeight',
  0x015F: 'TabFixedWidth',
  0x0163: 'Vertical',
  0x0165: 'IMEHold',
  0x016C: 'RecSrcDt',
  0x0170: 'KeyboardLanguage',
  0x0175: 'AllowDesignChanges',
  0x017B: 'IMESentenceMode',
  0x0180: 'LeftMargin',
  0x0181: 'TopMargin',
  0x0182: 'LineSpacing',
  0x0183: 'SubdatasheetHeight',
  0x0184: 'RightMargin',
  0x0185: 'BottomMargin',
  0x018C: 'IsHyperlink',
  0x01A6: 'AllowDatasheetView',
  0x01BE: 'AsianLineBreak',
  0x01C2: 'GroupTable',
  0x01C4: 'FilterOnLoad',
};

const _bytesNames = {
  0x0063: 'ObjectPalette',
  0x0064: 'PaintPalette',
  0x00AB: 'OleData',
  0x00BC: 'PictureData',
  0x00BD: 'PrtMip',
  0x00BE: 'PrtDevMode',
  0x00BF: 'PrtDevNames',
  0x0178: 'GUID',
  0x0179: 'NameMap',
};
