import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import '../database_connection.dart';

// Message numbers of the agent protocol (draft-miller-ssh-agent).
const _requestIdentities = 11;
const _identitiesAnswer = 12;
const _signRequest = 13;
const _signResponse = 14;

/// Asks for an RSA signature with SHA-256 rather than SHA-1 (RFC 8332).
const _rsaSha2_256 = 2;

/// A connection to the user's SSH agent, which signs with keys this app
/// never sees. Requests go one at a time, as the protocol requires.
final class SshAgent._(final Socket _socket) {
  final _buffer = BytesBuilder();
  final _replies = <Completer<Uint8List>>[];
  Future<void> _last = Future.value();

  /// Connects to the agent listening at [path], `SSH_AUTH_SOCK`.
  static Future<SshAgent> connect(String? path) async {
    if (path == null || path.isEmpty) {
      throw const SqlException(
        'no SSH agent is running: SSH_AUTH_SOCK is not set',
      );
    }
    final Socket socket;
    try {
      socket = await Socket.connect(
        InternetAddress(path, type: .unix),
        0,
        timeout: const Duration(seconds: 5),
      );
    } on SocketException catch (e) {
      throw SqlException('cannot reach the SSH agent: ${e.message}');
    }
    return SshAgent._(socket).._listen();
  }

  void _listen() {
    _socket.listen(
      (data) {
        _buffer.add(data);
        _deliver();
      },
      onError: (Object _) => _failAll(),
      onDone: _failAll,
    );
  }

  void _deliver() {
    while (_buffer.length >= 4) {
      final bytes = _buffer.toBytes();
      final length = ByteData.sublistView(bytes).getUint32(0);
      if (bytes.length < 4 + length) return;
      _buffer
        ..clear()
        ..add(bytes.sublist(4 + length));
      if (_replies.isNotEmpty) {
        _replies.removeAt(0).complete(bytes.sublist(4, 4 + length));
      }
    }
  }

  void _failAll() {
    for (final reply in _replies) {
      reply.completeError(
        const SqlException('the SSH agent closed the connection'),
      );
    }
    _replies.clear();
  }

  Future<Uint8List> _request(Uint8List message) {
    final result = _last.then((_) {
      final reply = Completer<Uint8List>();
      _replies.add(reply);
      _socket.add(_string(message));
      return reply.future;
    });
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// The agent's keys, as identities that ask it to sign. An RSA key
  /// signs with SHA-256.
  Future<List<SSHIdentity>> identities() async {
    final reply = _Reader(
      await _request(Uint8List.fromList([_requestIdentities])),
    );
    if (reply.byte() != _identitiesAnswer) {
      throw const SqlException('the SSH agent refused to list its keys');
    }
    final count = reply.uint32();
    return [
      for (var i = 0; i < count; i++) _identity(reply.string(), reply.text()),
    ];
  }

  SSHIdentity _identity(Uint8List blob, String comment) {
    final keyType = _Reader(blob).text();
    final rsa = keyType == 'ssh-rsa';
    return SSHIdentity.custom(
      type: rsa ? 'rsa-sha2-256' : keyType,
      publicKey: SSHRawHostKey(blob),
      comment: comment,
      // Only the keys the server accepts are signed with: an agent may
      // ask the user to confirm each signature.
      shouldProbe: true,
      signer: (data) => _sign(blob, data, rsa ? _rsaSha2_256 : 0),
    );
  }

  Future<SSHSignature> _sign(Uint8List key, Uint8List data, int flags) async {
    final message = BytesBuilder()
      ..addByte(_signRequest)
      ..add(_string(key))
      ..add(_string(data))
      ..add(_uint32(flags));
    final reply = _Reader(await _request(message.toBytes()));
    return switch (reply.byte()) {
      _signResponse => SSHRawSignature(reply.string()),
      _ => throw const SqlException(
        'the SSH agent refused to sign with the key',
      ),
    };
  }

  void close() => _socket.destroy();
}

Uint8List _uint32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

/// An SSH `string`: its length, then its bytes.
Uint8List _string(Uint8List bytes) =>
    (BytesBuilder()
          ..add(_uint32(bytes.length))
          ..add(bytes))
        .toBytes();

/// Reads the agent's replies; a truncated one is a protocol error.
class _Reader(final Uint8List _bytes) {
  var _at = 0;

  void _need(int count) {
    if (_at + count > _bytes.length) {
      throw const SqlException('the SSH agent sent a malformed reply');
    }
  }

  int byte() {
    _need(1);
    return _bytes[_at++];
  }

  int uint32() {
    _need(4);
    final value = ByteData.sublistView(_bytes, _at, _at + 4).getUint32(0);
    _at += 4;
    return value;
  }

  Uint8List string() {
    final length = uint32();
    _need(length);
    final value = _bytes.sublist(_at, _at + length);
    _at += length;
    return value;
  }

  String text() => utf8.decode(string(), allowMalformed: true);
}
