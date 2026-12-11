import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:path/path.dart' as p;
import 'package:rose_log/rose_log.dart';

import '../database_connection.dart';
import 'ssh_agent.dart';
import 'ssh_settings.dart';

export 'ssh_settings.dart';

/// What a worker needs to open a tunnel; sent to its isolate.
final class const SshTarget({
  required final SshSettings settings,

  /// The password or the key's passphrase, from the keyring.
  final String? secret,

  /// The host key trusted for the server, if any.
  final HostKey? knownKey,

  /// Where the SSH agent listens, for [SshAuth.agent]
  /// ([SshAgent.defaultPath]).
  final String? agentSocket,
});

/// Why an SSH server's host key was refused.
enum HostKeyProblem() {
  /// No key is trusted for the server yet: the user may trust this one.
  unknown,

  /// The server shows another key than the trusted one: someone may stand
  /// between the app and the server, or the server was reinstalled. Only
  /// forgetting the trusted key lets it through.
  changed,
}

/// The SSH server's host key is not the trusted one; nothing was sent to
/// the server.
final class HostKeyException(
  final HostKeyProblem problem, {
  required final String host,
  required final int port,
  required final HostKey offered,

  /// The trusted key, when [problem] is [HostKeyProblem.changed].
  final HostKey? known,
}) extends SqlException {
  this
    : super(switch (problem) {
        .unknown => 'the host key of $host:$port is not known: $offered',
        .changed =>
          'the host key of $host:$port has changed from $known to $offered',
      });
}

/// How long to wait for the SSH server at each step.
const _timeout = Duration(seconds: 15);

/// A port on the loopback interface forwarded through an SSH server: a
/// driver connects to [port] as it would to the database server. Each
/// connection to it opens a channel of its own, so a driver may open a
/// second one (to cancel a query).
///
/// Other users of the same computer could connect to the port too; they
/// reach only the database server, which still asks them to sign in, as
/// with `ssh -L`.
final class SshTunnel._(final SSHClient _client, final ServerSocket _listener) {
  /// Opens a session to the SSH server of [target] and forwards a loopback
  /// port to [host]:[port] as that server sees them. Throws a
  /// [HostKeyException] if the server's key is not the trusted one, a
  /// [SqlException] for anything else that fails.
  static Future<SshTunnel> open(
    SshTarget target, {
    required String host,
    required int port,
  }) async {
    final settings = target.settings;
    final SSHSocket socket;
    try {
      socket = await SSHSocket.connect(
        settings.host,
        settings.port,
        timeout: _timeout,
      );
    } on SocketException catch (e) {
      throw SqlException('cannot reach the SSH server: ${e.message}');
    }
    HostKey? offered;
    SshAgent? agent;
    SSHClient? client;
    try {
      final identities = switch (settings.auth) {
        .password => null,
        .key => _keyFile(settings.keyPath, target.secret),
        .agent => await (agent = await SshAgent.connect(
          target.agentSocket,
        )).identities(),
      };
      final secret = target.secret;
      client = SSHClient(
        socket,
        username: settings.user,
        handshakeTimeout: _timeout,
        authTimeout: _timeout,
        onVerifyHostKey: (type, fingerprint) {
          offered = HostKey(type, utf8.decode(fingerprint));
          return offered == target.knownKey;
        },
        identities: identities,
        onPasswordRequest: settings.auth == .password ? () => secret : null,
        // Servers that check passwords through PAM ask for them this way.
        onUserInfoRequest: settings.auth == .password
            ? (request) => [
                for (final prompt in request.prompts)
                  if (prompt.echo) '' else secret ?? '',
              ]
            : null,
      );
      await client.authenticated;
    } on Object catch (e) {
      if (client != null) unawaited(client.close());
      socket.destroy();
      final key = offered;
      if (key != null && key != target.knownKey) {
        throw HostKeyException(
          target.knownKey == null ? .unknown : .changed,
          host: settings.host,
          port: settings.port,
          offered: key,
          known: target.knownKey,
        );
      }
      throw _sshError(e);
    } finally {
      agent?.close();
    }
    final ServerSocket listener;
    try {
      listener = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    } on SocketException catch (e) {
      unawaited(client.close());
      throw SqlException('cannot open the tunnel: ${e.message}');
    }
    final tunnel = SshTunnel._(client, listener);
    listener.listen((local) => unawaited(tunnel._forward(local, host, port)));
    // A dropped SSH session ends the forwarded connections with it; new
    // ones are refused.
    unawaited(
      client.done.whenComplete(listener.close).catchError((Object _) {}),
    );
    return tunnel;
  }

  /// The forwarded port on 127.0.0.1.
  int get port => _listener.port;

  Future<void> _forward(Socket local, String host, int port) async {
    final SSHForwardChannel channel;
    try {
      channel = await _client.forwardLocal(host, port);
    } on Object catch (e, stack) {
      // The driver sees a closed connection; its text may name the host.
      Log.warning('SSH forwarding refused', error: e, stack: stack);
      local.destroy();
      return;
    }
    local.setOption(SocketOption.tcpNoDelay, true);
    unawaited(
      channel.stream
          .cast<List<int>>()
          .pipe(local)
          .catchError((Object _) => local.destroy()),
    );
    unawaited(
      local
          .cast<List<int>>()
          .pipe(channel.sink)
          .catchError((Object _) => channel.destroy()),
    );
  }

  Future<void> close() async {
    await _listener.close();
    await _client.close();
  }
}

/// The key pairs of the file at [path], decrypted with [passphrase].
List<SSHKeyPair> _keyFile(String? path, String? passphrase) {
  if (path == null || path.isEmpty) {
    throw const SqlException('no SSH key file is chosen');
  }
  final String text;
  try {
    text = File(expandHome(path)).readAsStringSync();
  } on FileSystemException catch (e) {
    throw SqlException('cannot read the SSH key ${e.path}: ${e.message}');
  }
  try {
    if (SSHKeyPair.isEncryptedPem(text) &&
        (passphrase == null || passphrase.isEmpty)) {
      throw const SqlException('the SSH key needs its passphrase');
    }
    return SSHKeyPair.fromPem(text, passphrase);
  } on SSHKeyDecryptError {
    throw const SqlException('the SSH key passphrase is wrong');
  } on SSHKeyDecodeError catch (e) {
    throw SqlException('the SSH key cannot be read: ${e.message}');
    // ignore: avoid_catching_errors, the library's answer to a key type it cannot use
  } on UnsupportedError catch (e) {
    throw SqlException('the SSH key cannot be read: ${e.message}');
  }
}

/// [path] with a leading `~/` replaced by the home folder; on Windows `~\`
/// as well.
String expandHome(String path, {String? home}) {
  final hasHome =
      path.startsWith('~/') || (Platform.isWindows && path.startsWith(r'~\'));
  if (path != '~' && !hasHome) return path;
  final variable = Platform.isWindows ? 'USERPROFILE' : 'HOME';
  final dir = home ?? Platform.environment[variable] ?? '';
  return path == '~' ? dir : p.join(dir, path.substring(2));
}

SqlException _sshError(Object e) => switch (e) {
  SqlException() => e,
  SSHAuthFailError() => const SqlException(
    'the SSH server refused to sign in: check the user and the password or key',
  ),
  SSHAuthAbortError(:final message) ||
  SSHDisconnectError(:final message) ||
  SSHHandshakeError(:final message) => SqlException('SSH: $message'),
  SSHSocketError(:final error) => SqlException(
    'the SSH connection broke: ${error is SocketException ? error.message : error}',
  ),
  TimeoutException() => const SqlException(
    'the SSH server did not answer in time',
  ),
  _ => SqlException('SSH: $e'),
};
