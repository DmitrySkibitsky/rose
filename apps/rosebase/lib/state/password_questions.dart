import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/connection_profile.dart';

/// What the user answered: the password, and whether the keyring keeps it.
typedef PasswordAnswer = ({String password, bool remember});

/// A data source that needs a password, waiting for the user: the
/// connections that opened it wait for the answer. [wrong] when the one
/// given did not open it.
final class PasswordQuestion(
  final ConnectionProfile profile, {
  required final bool wrong,
}) {
  final _answer = Completer<PasswordAnswer?>();
}

/// The passwords waiting for the user, oldest first; the workspace asks
/// for them one at a time.
final passwordQuestionsProvider =
    NotifierProvider<PasswordQuestions, List<PasswordQuestion>>(
      PasswordQuestions.new,
    );

class PasswordQuestions() extends Notifier<List<PasswordQuestion>> {
  @override
  List<PasswordQuestion> build() => const [];

  /// The password of [profile] the user gives; null when they cancel.
  /// Connections to the same data source meanwhile wait for the same
  /// answer.
  Future<PasswordAnswer?> ask(
    ConnectionProfile profile, {
    required bool wrong,
  }) {
    final asked = state.where((q) => q.profile.id == profile.id).firstOrNull;
    if (asked != null) return asked._answer.future;
    final question = PasswordQuestion(profile, wrong: wrong);
    state = [...state, question];
    return question._answer.future;
  }

  void answer(PasswordQuestion question, PasswordAnswer? answer) {
    if (question._answer.isCompleted) return;
    state = [
      for (final q in state)
        if (q != question) q,
    ];
    question._answer.complete(answer);
  }
}
