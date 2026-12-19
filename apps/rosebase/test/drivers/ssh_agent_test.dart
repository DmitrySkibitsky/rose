// A Unix socket on Windows now and then hangs the whole test process in a
// system call that no timeout ends. Windows reaches its agent over a named
// pipe, tested in ssh_agent_windows_test.dart.
@TestOn('!windows')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/ssh/ssh_agent.dart';

Uint8List _uint32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

Uint8List _string(List<int> bytes) =>
    (BytesBuilder()
          ..add(_uint32(bytes.length))
          ..add(bytes))
        .toBytes();

Uint8List _key(String type) =>
    (BytesBuilder()
          ..add(_string(utf8.encode(type)))
          ..add(_string([1, 2, 3])))
        .toBytes();

/// An agent with an RSA and an Ed25519 key that signs only with the RSA
/// one, and remembers the flags it was asked to sign with.
final class _FakeAgent(final ServerSocket _server) {
  final rsa = _key('ssh-rsa');
  final ed25519 = _key('ssh-ed25519');
  final flags = <int>[];

  void start() => _server.listen((socket) {
    final buffer = BytesBuilder();
    socket.listen((data) {
      buffer.add(data);
      final bytes = buffer.toBytes();
      final length = ByteData.sublistView(bytes).getUint32(0);
      if (bytes.length < 4 + length) return;
      buffer.clear();
      socket.add(_string(_reply(bytes.sublist(4, 4 + length))));
    });
  });

  Uint8List _reply(Uint8List request) {
    final data = ByteData.sublistView(request);
    switch (request[0]) {
      case 11:
        return (BytesBuilder()
              ..addByte(12)
              ..add(_uint32(2))
              ..add(_string(rsa))
              ..add(_string(utf8.encode('work')))
              ..add(_string(ed25519))
              ..add(_string(utf8.encode('home'))))
            .toBytes();
      case 13:
        final keyLength = data.getUint32(1);
        final key = request.sublist(5, 5 + keyLength);
        final dataLength = data.getUint32(5 + keyLength);
        flags.add(data.getUint32(9 + keyLength + dataLength));
        if (!listEquals(key, rsa)) return Uint8List.fromList([5]);
        return (BytesBuilder()
              ..addByte(14)
              ..add(_string(_string(utf8.encode('rsa-sha2-256')))))
            .toBytes();
      default:
        return Uint8List.fromList([5]);
    }
  }
}

void main() {
  late Directory dir;
  late _FakeAgent fake;
  late SshAgent agent;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rosebase_agent');
    final path = p.join(dir.path, 'agent.sock');
    fake = _FakeAgent(
      await ServerSocket.bind(InternetAddress(path, type: .unix), 0),
    )..start();
    agent = await SshAgent.connect(path);
  });

  tearDown(() async {
    agent.close();
    await fake._server.close();
    await dir.delete(recursive: true);
  });

  test('lists the keys, and signs with RSA keys through SHA-256', () async {
    final [rsa, ed25519] = await agent.identities();
    expect((rsa.type, rsa.comment), ('rsa-sha2-256', 'work'));
    expect((ed25519.type, ed25519.comment), ('ssh-ed25519', 'home'));
    expect(rsa.toPublicKey().encode(), fake.rsa);
    expect(rsa.shouldProbe, isTrue);

    await rsa.sign(Uint8List.fromList([9]));
    expect(fake.flags, [2]);
  });

  test('a signature the agent refuses is an error', () async {
    final [_, ed25519] = await agent.identities();
    await expectLater(
      Future.value(ed25519.sign(Uint8List.fromList([9]))),
      throwsA(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('refused to sign'),
        ),
      ),
    );
    expect(fake.flags, [0]);
  });

  test('no agent is named', () async {
    await expectLater(
      SshAgent.connect(null),
      throwsA(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('SSH_AUTH_SOCK is not set'),
        ),
      ),
    );
  });
}
