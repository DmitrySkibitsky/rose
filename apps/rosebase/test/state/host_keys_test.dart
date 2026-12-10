import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/ssh/ssh_tunnel.dart';
import 'package:rosebase/state/host_keys.dart';
import 'package:rosebase/state/profiles.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.inMemory();
    container = ProviderContainer(overrides: appOverrides(db));
  });

  tearDown(() {
    container.dispose();
    db.close();
  });

  HostKeyQuestions questions() =>
      container.read(hostKeyQuestionsProvider.notifier);

  HostKeyException unknown(String host, String fingerprint) => HostKeyException(
    .unknown,
    host: host,
    port: 22,
    offered: HostKey('ssh-ed25519', fingerprint),
  );

  test('connections that meet the same key wait for one answer', () async {
    final first = questions().ask(unknown('bastion', 'SHA256:a'));
    final again = questions().ask(unknown('bastion', 'SHA256:a'));
    final other = questions().ask(unknown('other', 'SHA256:b'));
    final asked = container.read(hostKeyQuestionsProvider);
    expect(asked.map((q) => q.key.host), ['bastion', 'other']);

    questions().answer(asked.first, trust: true);
    expect(await first, isTrue);
    expect(await again, isTrue);
    expect(db.hostKey('bastion', 22), const HostKey('ssh-ed25519', 'SHA256:a'));
    expect(container.read(hostKeyQuestionsProvider).single.key.host, 'other');

    questions().answer(asked.last, trust: false);
    expect(await other, isFalse);
    expect(db.hostKey('other', 22), isNull);
    expect(container.read(hostKeyQuestionsProvider), isEmpty);
  });

  test('a question is answered once', () async {
    final answer = questions().ask(unknown('bastion', 'SHA256:a'));
    final question = container.read(hostKeyQuestionsProvider).single;
    questions()
      ..answer(question, trust: false)
      ..answer(question, trust: true);
    expect(await answer, isFalse);
    expect(db.hostKey('bastion', 22), isNull);
  });
}
