import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_database.dart';
import 'package:rosebase/drivers/access/jet_forms.dart';
import 'package:rosebase/drivers/access/jet_vba.dart';
import 'package:rosebase/drivers/form_design.dart';

const _data = 'test/drivers/access/data/SportsAdmin';

/// The code of each form as Access' SaveAsText wrote it after
/// `CodeBehindForm`, without the `Attribute` lines.
Map<String, String> _exported() => {
  for (final f in Directory('$_data/forms').listSync().whereType<File>())
    if (f.readAsStringSync().replaceAll('\r\n', '\n') case final text
        when text.contains('\nCodeBehindForm\n'))
      f.uri.pathSegments.last.replaceFirst(RegExp(r'\.bas$'), ''): text
          .substring(text.indexOf('\nCodeBehindForm\n') + 16)
          .split('\n')
          .skipWhile((l) => l.startsWith('Attribute '))
          .join('\n'),
};

void main() {
  test('decompresses a raw chunk and copy tokens that overlap', () {
    // [MS-OVBA] 3.2.2: "#aaabcdefaaaaghijaaaaaklaaamnopqaaaaaaaaaaaarstuvwxyzaaa"
    final compressed = Uint8List.fromList([
      0x01, 0x2F, 0xB0, 0x00, 0x23, 0x61, 0x61, 0x61, 0x62, 0x63, 0x64, //
      0x65, 0x82, 0x66, 0x00, 0x70, 0x61, 0x67, 0x68, 0x69, 0x6A, 0x01,
      0x38, 0x08, 0x61, 0x6B, 0x6C, 0x00, 0x30, 0x6D, 0x6E, 0x6F, 0x70,
      0x06, 0x71, 0x02, 0x70, 0x04, 0x10, 0x72, 0x73, 0x74, 0x75, 0x76,
      0x10, 0x77, 0x78, 0x79, 0x7A, 0x00, 0x3C,
    ]);
    expect(
      String.fromCharCodes(decompressVba(compressed)),
      '#aaabcdefaaaaghijaaaaaklaaamnopqaaaaaaaaaaaarstuvwxyzaaa',
    );
  });

  test("every form's code is read as Access exported it", () {
    final db = JetDatabase.open('$_data/Sports.accdb');
    addTearDown(db.close);
    final modules = {
      for (final m in readVbaModules(JetStorage.read(db)!)) m.name: m,
    };
    expect(modules, hasLength(130));
    expect(modules['basGDIPlus']?.kind, VbaModuleKind.standard);
    final exported = _exported();
    expect(exported, hasLength(greaterThan(60)));
    for (final MapEntry(key: form, value: code) in exported.entries) {
      final module = modules['Form_$form'];
      expect(module?.kind, VbaModuleKind.document, reason: form);
      expect(module!.source.trimRight(), code.trimRight(), reason: form);
    }
  });

  test('a procedure is found with the comments above it', () {
    const source = '''
Option Explicit

' Closes the form.
Private Sub Close_Click()
    DoCmd.Close
End Sub

Function Other()
End Function''';
    expect(
      vbaProcedure(source, 'close_click'),
      "' Closes the form.\nPrivate Sub Close_Click()\n    DoCmd.Close\nEnd Sub",
    );
    expect(vbaProcedure(source, 'Close'), isNull);
  });
}
