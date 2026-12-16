import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/jet_complex.dart';
import 'package:rosebase/drivers/access/jet_database.dart';

const _data = 'test/drivers/access/data';

void main() {
  test("an attachment's file is what was attached", () {
    final db = JetDatabase.open('$_data/complexDataV2010.accdb');
    addTearDown(db.close);
    final table = db.table('Table1')!;
    final attachments = jetComplexColumns(
      db,
      table,
    )[table.columns.firstWhere((c) => c.name == 'attach-data')]!;
    final data = attachments.values.columns.indexWhere(
      (c) => c.name == 'FileData',
    );
    // As Jackcess' ComplexColumnTest has them.
    expect(
      [
        for (final row in attachments.values.rows(db.file))
          ascii.decode(jetAttachmentFile(row[data]! as Uint8List)),
      ],
      [
        'this is some test data for attachment.',
        'this is some more test data for attachment.',
        'this is some more test data for attachment.',
      ],
    );
  });

  test('shared pictures are the images of MSysResources', () {
    final db = JetDatabase.open('$_data/SportsAdmin/Sports.accdb');
    addTearDown(db.close);
    // The file shares only its theme, a ZIP, which is no picture.
    expect(jetSharedImages(db), isEmpty);
    final resources = db.table('MSysResources')!;
    final data = jetComplexColumns(db, resources).values.single;
    final fileData = data.values.columns.indexWhere(
      (c) => c.name == 'FileData',
    );
    final theme = jetAttachmentFile(
      data.values.rows(db.file).single[fileData]! as Uint8List,
    );
    expect(ascii.decode(theme.sublist(0, 2)), 'PK');
  });

  test('an attachment is encoded as Access stores one', () {
    final db = JetDatabase.open('$_data/complexDataV2010.accdb');
    addTearDown(db.close);
    final table = db.table('Table1')!;
    final attachments = jetComplexColumns(
      db,
      table,
    )[table.columns.firstWhere((c) => c.name == 'attach-data')]!;
    int at(String name) =>
        attachments.values.columns.indexWhere((c) => c.name == name);
    for (final row in attachments.values.rows(db.file)) {
      final stored = row[at('FileData')]! as Uint8List;
      final file = jetAttachmentFile(stored);
      // What Access deflated, inflated again, is what is made here.
      expect(
        jetAttachmentContent(row[at('FileType')]! as String, file),
        ZLibCodec().decode(stored.sublist(8)),
      );
      for (final type in ['txt', 'png']) {
        expect(jetAttachmentFile(jetAttachmentData(type, file)), file);
      }
    }
  });
}
