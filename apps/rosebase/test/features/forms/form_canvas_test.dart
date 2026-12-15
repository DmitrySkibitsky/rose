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
      const FormCanvas(
        design: design,
        records: [
          {'surname': 'Smith'},
          {'surname': 'Jones'},
        ],
      ),
    );
    expect(find.text('Smith'), findsOneWidget);
    expect(find.text('Jones'), findsOneWidget);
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
