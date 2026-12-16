import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/features/explorer/password_dialog.dart';
import 'package:rosebase/state/password_questions.dart';

import '../../support/workspace.dart';

void main() {
  setUpWorkspace();
  final profile = ConnectionProfile.file('/data/secret.accdb');

  testDesktop('the password a file needs is asked for and given', (
    tester,
  ) async {
    final container = await pumpApp(tester, database: null);
    PasswordAnswer? given;
    var answered = false;
    unawaited(
      container
          .read(passwordQuestionsProvider.notifier)
          .ask(profile, wrong: true)
          .then((a) => (given, answered) = (a, true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Password of secret.accdb'), findsOneWidget);
    expect(find.text('This password does not open the file.'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(PasswordDialog),
        matching: find.byType(TextField),
      ),
      'Test123',
    );
    await tester.tap(find.text('Remember in the desktop keyring'));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(answered, isTrue);
    expect(given, (password: 'Test123', remember: true));
    expect(find.byType(PasswordDialog), findsNothing);
  });

  testDesktop('Escape gives no password', (tester) async {
    final container = await pumpApp(tester, database: null);
    var answered = false;
    PasswordAnswer? given = (password: '', remember: false);
    unawaited(
      container
          .read(passwordQuestionsProvider.notifier)
          .ask(profile, wrong: false)
          .then((a) => (given, answered) = (a, true)),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(answered, isTrue);
    expect(given, isNull);
  });
}
