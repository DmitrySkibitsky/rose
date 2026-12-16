import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/query_all.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/state/password_questions.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';
import 'package:rosebase/storage/secret_store.dart';

/// An encrypted file of Jackcess Encrypt, whose password is `1234`.
const _file = 'test/drivers/access/data/encrypted/db2013-enc.accdb';

void main() {
  late AppDatabase db;
  late MemorySecretStore secrets;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.inMemory();
    secrets = MemorySecretStore();
    container = ProviderContainer(
      overrides: [
        ...appOverrides(db),
        secretStoreProvider.overrideWithValue(secrets),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    db.close();
  });

  String copy() {
    final dir = Directory.systemTemp.createTempSync('rosebase_password_');
    addTearDown(() => dir.deleteSync(recursive: true));
    return File(_file).copySync('${dir.path}/db.accdb').path;
  }

  /// Answers each question as [answers] give them, in turn; whether each
  /// said the password given was wrong.
  List<bool> answerWith(List<PasswordAnswer?> answers) {
    final wrong = <bool>[];
    container.listen(passwordQuestionsProvider, (_, questions) {
      if (questions.isEmpty) return;
      final q = questions.first;
      wrong.add(q.wrong);
      container
          .read(passwordQuestionsProvider.notifier)
          .answer(q, answers.removeAt(0));
    });
    addTearDown(() => expect(answers, isEmpty));
    return wrong;
  }

  test('an encrypted file asks for its password until it opens, and the '
      'keyring keeps it when asked to', () async {
    final profile = container.read(profilesProvider.notifier).addFile(copy());
    final wrong = answerWith([
      (password: 'nope', remember: false),
      (password: '1234', remember: true),
    ]);
    final connection = await container.read(connectionOpenerProvider)(profile);
    addTearDown(connection.close);
    final rows = await queryAll(connection, 'SELECT COUNT(*) FROM Customers');
    expect(rows.format(0, 0), '7');
    expect(await secrets.read(profile.passwordKey), '1234');
    expect(wrong, [false, true]);

    // The kept password opens it without a question.
    final again = await container.read(connectionOpenerProvider)(profile);
    await again.close();
  });

  test('a cancelled question leaves the file closed', () async {
    final profile = container.read(profilesProvider.notifier).addFile(copy());
    answerWith([null]);
    await expectLater(
      container.read(connectionOpenerProvider)(profile),
      throwsA(isA<PasswordRequired>()),
    );
  });
}
