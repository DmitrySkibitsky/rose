import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/confirm_dialog.dart';

void main() {
  late int confirmed;
  late int stopped;

  Future<void> open(
    WidgetTester tester, {
    bool running = false,
    String? error,
  }) async {
    confirmed = stopped = 0;
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    showDialog<void>(
      context: tester.element(find.byType(Scaffold)),
      builder: (_) => ConfirmDialog(
        title: 'Delete it?',
        warning: 'It is gone for good.',
        confirmLabel: 'Delete',
        onConfirm: () => confirmed++,
        running: running,
        onStop: () => stopped++,
        error: error,
        content: const Text('rm it'),
      ),
    );
    // The progress indicator of a running one never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('Enter cancels; only the button confirms', (tester) async {
    await open(tester);
    expect(find.text('rm it'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.byType(ConfirmDialog), findsNothing);
    expect(confirmed, 0);

    await open(tester);
    await tester.tap(find.text('Delete'));
    expect(confirmed, 1);
  });

  testWidgets('while it runs it stays open, and Cancel stops the work', (
    tester,
  ) async {
    await open(tester, running: true);
    await press(tester, LogicalKeyboardKey.escape);
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ConfirmDialog), findsOneWidget);
    await tester.tap(find.text('Delete'));
    expect(confirmed, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(stopped, 1);
    expect(find.byType(ConfirmDialog), findsOneWidget);
  });

  testWidgets('a failure is shown in place', (tester) async {
    await open(tester, error: 'locked');
    expect(tester.widgetList<Alert>(find.byType(Alert)).map((a) => a.kind), [
      AlertKind.warning,
      AlertKind.error,
    ]);
    expect(find.text('locked'), findsOneWidget);
  });
}
