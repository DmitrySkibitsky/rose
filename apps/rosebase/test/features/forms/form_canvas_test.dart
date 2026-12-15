import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/drivers/form_design.dart';
import 'package:rosebase/features/forms/access_form_view.dart';

void main() {
  const design = FormDesign(
    name: 'People',
    width: 4500,
    sections: [
      FormSection(
        kind: .header,
        height: 600,
        controls: [
          FormControl(
            type: .label,
            name: 'Title',
            left: 150,
            top: 150,
            width: 3000,
            height: 300,
            caption: '&People',
          ),
        ],
      ),
      FormSection(
        kind: .detail,
        height: 900,
        controls: [
          FormControl(
            type: .textBox,
            name: 'Surname',
            left: 1500,
            top: 150,
            width: 2250,
            height: 300,
            controlSource: 'Surname',
          ),
          FormControl(
            type: .checkBox,
            name: 'Active',
            left: 1500,
            top: 600,
            width: 300,
            height: 240,
            controlSource: '[Active]',
          ),
          FormControl(
            type: .label,
            name: 'Hidden',
            caption: 'Not shown',
            visible: false,
          ),
        ],
      ),
    ],
  );

  Future<void> pump(WidgetTester tester, FormCanvas canvas) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: canvas)));
    await tester.pumpAndSettle();
  }

  testWidgets('places controls by their twips, 15 to a pixel', (tester) async {
    await pump(tester, const FormCanvas(design: design));
    final origin = tester.getTopLeft(find.byType(FormCanvas));
    // Its access key's & is not shown.
    final title = tester.getTopLeft(
      find.ancestor(
        of: find.text('People'),
        matching: find.byType(FormControlView),
      ),
    );
    expect(title - origin, const Offset(10, 10));
    expect(find.text('Not shown'), findsNothing);
  });

  testWidgets('shows the record in its bound controls', (tester) async {
    await pump(
      tester,
      const FormCanvas(
        design: design,
        values: {'surname': 'Smith', 'active': '1'},
      ),
    );
    expect(find.text('Smith'), findsOneWidget);
    expect(find.byIcon(Icons.check_box_outlined), findsOneWidget);
    final surname = tester.getTopLeft(
      find.ancestor(
        of: find.text('Smith'),
        matching: find.byType(FormControlView),
      ),
    );
    // Below the 40-pixel header.
    expect(
      surname - tester.getTopLeft(find.byType(FormCanvas)),
      const Offset(100, 50),
    );
  });

  testWidgets('a continuous form repeats its detail for each record', (
    tester,
  ) async {
    await pump(
      tester,
      FormCanvas(
        design: design,
        records: FormRecordList.of(const [
          {'surname': 'Smith'},
          {'surname': 'Jones'},
        ]),
      ),
    );
    expect(find.text('Smith'), findsOneWidget);
    expect(find.text('Jones'), findsOneWidget);
  });

  testWidgets('a continuous form builds only the records in view, and a '
      'click or an edit is for its own record', (tester) async {
    final edits = <(int, String, String?)>[];
    final selected = <int>[];
    await pump(
      tester,
      FormCanvas(
        design: design,
        records: FormRecordList(
          count: 1000,
          valuesAt: (r) => {'surname': 'Name $r', 'active': '0'},
          current: 1,
        ),
        canEdit: (field) => true,
        onRecordEdit: (r, field, value) => edits.add((r, field, value)),
        onSelect: selected.add,
      ),
    );
    expect(find.text('Name 0'), findsOneWidget);
    expect(find.text('Name 999'), findsNothing);
    expect(tester.widgetList(find.byType(TextField)).length, lessThan(20));
    // The selector marks the current record.
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_box_outline_blank).at(2));
    expect(edits, [(2, 'Active', '1')]);
    expect(selected, [2]);
  });

  testWidgets("a datasheet shows the detail's fields as columns titled by "
      'their labels, and edits a cell', (tester) async {
    final edits = <(int, String, String?)>[];
    const sheet = FormDesign(
      name: 'Sheet',
      view: .datasheet,
      sections: [
        FormSection(
          kind: .detail,
          height: 900,
          controls: [
            FormControl(
              type: .checkBox,
              name: 'Active',
              left: 1500,
              top: 600,
              controlSource: 'Active',
            ),
            FormControl(
              type: .textBox,
              name: 'Surname',
              left: 1500,
              top: 150,
              width: 2250,
              controlSource: 'Surname',
              children: [
                FormControl(type: .label, name: 'L', caption: '&Family name:'),
              ],
            ),
            FormControl(type: .label, name: 'Free', caption: 'Not a column'),
          ],
        ),
      ],
    );
    expect(
      [for (final c in datasheetColumns(sheet)) datasheetTitle(c)],
      ['Family name', 'Active'],
    );
    await pump(
      tester,
      FormCanvas(
        design: sheet,
        records: FormRecordList.of(const [
          {'surname': 'Smith', 'active': '1'},
          {'surname': 'Jones', 'active': '0'},
        ]),
        canEdit: (field) => true,
        onRecordEdit: (r, field, value) => edits.add((r, field, value)),
      ),
    );
    expect(find.text('Family name'), findsOneWidget);
    expect(find.text('Not a column'), findsNothing);
    await tester.enterText(find.byType(TextField).at(1), 'Brown');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(edits, [(1, 'Surname', 'Brown')]);
  });

  testWidgets('a field that can be changed takes typing and writes it on '
      'Enter; a check box switches on a click', (tester) async {
    final edits = <(String, String?)>[];
    await pump(
      tester,
      FormCanvas(
        design: design,
        values: const {'surname': 'Smith', 'active': '0'},
        canEdit: (field) => true,
        onEdit: (field, value) => edits.add((field, value)),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Jones');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.tap(find.byIcon(Icons.check_box_outline_blank));
    expect(edits, [('Surname', 'Jones'), ('Active', '1')]);
  });

  testWidgets('a field that cannot be changed takes no typing', (tester) async {
    await pump(
      tester,
      FormCanvas(
        design: design,
        values: const {'surname': 'Smith'},
        canEdit: (field) => false,
        onEdit: (field, value) => fail('not editable'),
      ),
    );
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a subform is built at its place with its record', (
    tester,
  ) async {
    const withSubform = FormDesign(
      name: 'Main',
      sections: [
        FormSection(
          kind: .detail,
          height: 3000,
          controls: [
            FormControl(
              type: .subform,
              name: 'Lines',
              left: 300,
              top: 600,
              width: 3000,
              height: 1500,
              sourceObject: 'Form.Lines',
            ),
          ],
        ),
      ],
    );
    await pump(
      tester,
      FormCanvas(
        design: withSubform,
        values: const {'id': '7'},
        controlBuilder: (control, section, values, onEdit) =>
            control.type == .subform
            ? Text('${control.sourceObject} of ${values['id']}')
            : null,
      ),
    );
    expect(
      tester.getTopLeft(find.text('Form.Lines of 7')) -
          tester.getTopLeft(find.byType(FormCanvas)),
      const Offset(20, 40),
    );
  });

  testWidgets('an image and a button show their pictures', (tester) async {
    // A 1 by 1 BMP: 14 bytes of file header, 40 of info, one padded row.
    final bmp = Uint8List(58);
    ByteData.sublistView(bmp)
      ..setUint8(0, 0x42)
      ..setUint8(1, 0x4D)
      ..setUint32(2, 58, .little)
      ..setUint32(10, 54, .little)
      ..setUint32(14, 40, .little)
      ..setInt32(18, 1, .little)
      ..setInt32(22, 1, .little)
      ..setUint16(26, 1, .little)
      ..setUint16(28, 24, .little);
    await pump(
      tester,
      FormCanvas(
        design: FormDesign(
          name: 'Pictures',
          sections: [
            FormSection(
              kind: .detail,
              height: 600,
              controls: [
                FormControl(
                  type: .image,
                  name: 'Logo',
                  width: 300,
                  height: 300,
                  picture: bmp,
                  sizeMode: 3,
                ),
                FormControl(
                  type: .commandButton,
                  name: 'Go',
                  caption: 'Go',
                  left: 600,
                  width: 300,
                  height: 300,
                  picture: bmp,
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(2));
    expect(images.first.fit, BoxFit.contain);
    // The picture takes the caption's place.
    expect(find.text('Go'), findsNothing);
  });

  testWidgets("a tab control shows its chosen page's controls", (tester) async {
    FormControl page(String name, String label) => FormControl(
      type: .page,
      name: name,
      caption: name,
      children: [
        FormControl(
          type: .label,
          name: '$name label',
          left: 300,
          top: 600,
          width: 1500,
          height: 300,
          caption: label,
        ),
      ],
    );
    final tabs = FormDesign(
      name: 'Tabs',
      sections: [
        FormSection(
          kind: .detail,
          height: 2000,
          controls: [
            FormControl(
              type: .tabControl,
              name: 'Pages',
              width: 4000,
              height: 1800,
              children: [page('One', 'first page'), page('Two', 'second page')],
            ),
          ],
        ),
      ],
    );
    await pump(tester, FormCanvas(design: tabs));
    expect(find.text('first page'), findsOneWidget);
    expect(find.text('second page'), findsNothing);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('first page'), findsNothing);
    expect(find.text('second page'), findsOneWidget);
  });

  test('Access colours: 0x00BBGGRR, and system colours', () {
    expect(accessColor(0x0000FF), const Color(0xFFFF0000));
    expect(accessColor(-2147483633), const Color(0xFFF0F0F0));
  });
}
