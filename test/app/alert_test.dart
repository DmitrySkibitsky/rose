import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/app/alert.dart';
import 'package:rosebase/app/app_theme.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

  BoxDecoration frameOf(WidgetTester tester) =>
      tester
              .widget<Container>(
                find.descendant(
                  of: find.byType(Alert),
                  matching: find.byType(Container),
                ),
              )
              .decoration!
          as BoxDecoration;

  testWidgets('each kind has its icon and its colour in a rounded frame', (
    tester,
  ) async {
    for (final kind in AlertKind.values) {
      await pump(tester, Alert(kind: kind, message: 'Something'));
      final color = kind.colorIn(
        StatusColors.from(tester.element(find.byType(Alert))),
      );
      final icon = tester.widget<Icon>(find.byIcon(kind.icon));
      expect(icon.color, color, reason: kind.name);
      final frame = frameOf(tester);
      expect(frame.borderRadius, BorderRadius.circular(Corners.card));
      expect(
        (frame.border! as Border).top.color.withValues(alpha: 1).toARGB32(),
        color.toARGB32(),
        reason: kind.name,
      );
      expect(frame.color!.a, 1, reason: 'the fill is opaque');
    }
  });

  testWidgets('the kinds are told apart by colour', (tester) async {
    await pump(tester, const SizedBox());
    final colors = StatusColors.from(tester.element(find.byType(SizedBox)));
    expect({
      for (final kind in AlertKind.values) kind.colorIn(colors),
    }, hasLength(AlertKind.values.length));
  });

  testWidgets('a title goes over a selectable message', (tester) async {
    await pump(
      tester,
      const Alert(
        kind: AlertKind.error,
        title: 'Error at line 1',
        message: "Unknown column 'x'",
        code: true,
      ),
    );
    expect(find.text('Error at line 1'), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      "Unknown column 'x'",
    );
    expect(
      tester.getRect(find.text('Error at line 1')).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(SelectableText)).top),
    );
  });

  testWidgets('a dense alert is one line with the message in a tooltip', (
    tester,
  ) async {
    await pump(
      tester,
      const SizedBox(
        width: 200,
        child: Alert(
          kind: AlertKind.error,
          message: 'a long message that does not fit the line at all',
          dense: true,
        ),
      ),
    );
    final text = tester.widget<Text>(
      find.descendant(of: find.byType(Alert), matching: find.byType(Text)),
    );
    expect(text.maxLines, 1);
    expect(
      tester.widget<Tooltip>(find.byType(Tooltip)).message,
      'a long message that does not fit the line at all',
    );
    expect(frameOf(tester).borderRadius, BorderRadius.circular(Corners.item));
  });

  testWidgets('showAlert puts an alert at the bottom of the window', (
    tester,
  ) async {
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAlert(
            ScaffoldMessenger.of(context),
            AlertKind.success,
            'Saved',
          ),
          child: const Text('go'),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    final alert = tester.widget<Alert>(find.byType(Alert));
    expect((alert.kind, alert.message), (AlertKind.success, 'Saved'));
    expect(
      find.ancestor(of: find.byType(Alert), matching: find.byType(SnackBar)),
      findsOneWidget,
    );
  });
}
