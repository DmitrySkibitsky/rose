import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../drivers/ssh/ssh_tunnel.dart';
import 'profiles.dart';

/// An SSH server's key that no one trusted yet, waiting for the user: the
/// connections that met it wait for the answer.
final class HostKeyQuestion(final HostKeyException key) {
  final _answer = Completer<bool>();

  bool _asks(HostKeyException other) =>
      other.host == key.host &&
      other.port == key.port &&
      other.offered == key.offered;
}

/// The host keys waiting for the user's decision, oldest first; the
/// workspace asks about them one at a time
/// (`docs/architecture/002-drivers.md#ssh-tunnels`).
final hostKeyQuestionsProvider =
    NotifierProvider<HostKeyQuestions, List<HostKeyQuestion>>(
      HostKeyQuestions.new,
    );

class HostKeyQuestions() extends Notifier<List<HostKeyQuestion>> {
  @override
  List<HostKeyQuestion> build() => const [];

  /// Whether the user trusts the key of [key]. Connections that meet the
  /// same key meanwhile wait for the same answer.
  Future<bool> ask(HostKeyException key) {
    final asked = state.where((q) => q._asks(key)).firstOrNull;
    if (asked != null) return asked._answer.future;
    final question = HostKeyQuestion(key);
    state = [...state, question];
    return question._answer.future;
  }

  /// Answers [question]; a trusted key is saved for its server.
  void answer(HostKeyQuestion question, {required bool trust}) {
    if (question._answer.isCompleted) return;
    final key = question.key;
    if (trust) {
      ref
          .read(appDatabaseProvider)
          .trustHostKey(key.host, key.port, key.offered);
    }
    state = [
      for (final q in state)
        if (q != question) q,
    ];
    question._answer.complete(trust);
  }
}
