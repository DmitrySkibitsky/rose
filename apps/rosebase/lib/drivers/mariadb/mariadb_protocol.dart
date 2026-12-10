// The client side of the MariaDB (MySQL) wire protocol: packets, the
// handshake with authentication and TLS, and the packets of a text query.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../connection_profile.dart';
import '../database_connection.dart';
import '../ssh/ssh_tunnel.dart';

/// Where to connect; sent to the worker isolate.
class const MariaDbTarget({
  required final String host,
  required final int port,
  required final String user,
  required final String? password,

  /// The default database; none if null.
  final String? database,
  final SslMode sslMode = .disable,

  /// The SSH server [host] is reached through; null for a direct
  /// connection.
  final SshTarget? ssh,

  /// The name the server's certificate is checked against, when it is not
  /// [host].
  final String? tlsHost,

  /// The session is read-only.
  final bool readOnly = false,
}) {
  /// This server, reached at a tunnel's loopback [port].
  MariaDbTarget through(int port) => MariaDbTarget(
    host: '127.0.0.1',
    port: port,
    user: user,
    password: password,
    database: database,
    sslMode: sslMode,
    tlsHost: host,
    readOnly: readOnly,
  );
}

// Capability flags.
const _longPassword = 0x1;

/// UPDATE reports the rows it matched, not only the rows it changed: an
/// edit that writes a value equal to the stored one still counts as one
/// row (see the one-row check in `TableEditorNotifier.submit`).
const _foundRows = 0x2;
const _longFlag = 0x4;
const _connectWithDb = 0x8;
const _protocol41 = 0x200;
const _ssl = 0x800;
const _transactions = 0x2000;
const _secureConnection = 0x8000;

/// CALL returns its result sets followed by an OK packet.
const _multiResults = 0x20000;
const _pluginAuth = 0x80000;
const _pluginAuthLenencData = 0x200000;

const _clientCapabilities =
    _longPassword |
    _foundRows |
    _longFlag |
    _protocol41 |
    _transactions |
    _secureConnection |
    _multiResults |
    _pluginAuth |
    _pluginAuthLenencData;

/// utf8mb4_general_ci: the handshake takes a collation id below 256.
const _utf8mb4 = 45;
const _maxPacket = 0xFFFFFF;

/// Server status flag: another result of the same statement follows.
const moreResultsExist = 0x8;

const _comQuit = 0x01;
const _comQuery = 0x03;

/// An ERR packet (first byte 0xFF) as an error.
SqlException serverError(Uint8List packet) {
  final p = Payload(packet)..skip(1);
  final code = p.u16();
  // `#` and a five-letter SQLSTATE come before the message.
  if (!p.atEnd && packet[p.position] == 0x23) p.skip(6);
  return SqlException(utf8.decode(p.rest(), allowMalformed: true), code: code);
}

/// Reads a packet's fields from [packet], in order.
class Payload(final Uint8List packet) {
  int position = 0;

  bool get atEnd => position >= packet.length;

  void skip(int n) => position += n;

  int u8() => packet[position++];

  int u16() {
    final v = packet[position] | packet[position + 1] << 8;
    position += 2;
    return v;
  }

  int u24() {
    final v =
        packet[position] |
        packet[position + 1] << 8 |
        packet[position + 2] << 16;
    position += 3;
    return v;
  }

  int u32() {
    final v = u16() | u16() << 16;
    return v;
  }

  int u64() => u32() | u32() << 32;

  /// A length-encoded integer.
  int lenenc() {
    final first = u8();
    return switch (first) {
      < 0xFB => first,
      0xFC => u16(),
      0xFD => u24(),
      0xFE => u64(),
      _ => throw FormatException('bad length-encoded integer $first'),
    };
  }

  Uint8List bytes(int n) {
    final view = Uint8List.sublistView(packet, position, position + n);
    position += n;
    return view;
  }

  Uint8List rest() => bytes(packet.length - position);

  String lenencString() => utf8.decode(bytes(lenenc()), allowMalformed: true);

  /// A string ending with a zero byte, or at the end of the packet.
  String nulString() {
    var end = packet.indexOf(0, position);
    if (end < 0) end = packet.length;
    final s = utf8.decode(packet.sublist(position, end), allowMalformed: true);
    position = end + 1;
    return s;
  }
}

/// Packets from a socket, buffered.
///
/// Reading stops while more than [_highWater] bytes wait unread: a result
/// whose reader paused (at the fetch limit) leaves rows in the socket and
/// the server's send buffer instead of in memory.
class PacketReader() {
  static const _highWater = 4 << 20;
  static const _lowWater = 1 << 20;

  StreamSubscription<Uint8List>? _subscription;
  Uint8List _buffer = Uint8List(64 * 1024);
  int _start = 0;
  int _end = 0;
  bool _paused = false;
  Completer<void>? _waiter;
  Object? _error;
  bool _done = false;
  final _ended = Completer<void>();

  /// Completes when the server closes the connection or it breaks.
  Future<void> get ended => _ended.future;

  /// Sequence number of the last packet read; a reply in the same exchange
  /// takes the next one.
  int sequence = 0;

  void listen(Stream<Uint8List> stream) {
    _paused = false;
    _subscription = stream.listen(
      _onData,
      onError: (Object e) {
        _error = e;
        _wake();
        if (!_ended.isCompleted) _ended.complete();
      },
      onDone: () {
        _done = true;
        _wake();
        if (!_ended.isCompleted) _ended.complete();
      },
    );
  }

  /// Stops listening, e.g. before the socket is handed to TLS.
  void detach() {
    _subscription?.pause();
    _subscription = null;
  }

  int get _available => _end - _start;

  void _onData(Uint8List data) {
    if (_end + data.length > _buffer.length) {
      final needed = _available + data.length;
      if (needed > _buffer.length) {
        var capacity = _buffer.length * 2;
        while (capacity < needed) {
          capacity *= 2;
        }
        _buffer = Uint8List(capacity)..setRange(0, _available, _buffer, _start);
      } else {
        _buffer.setRange(0, _available, _buffer, _start);
      }
      _end = _available;
      _start = 0;
    }
    _buffer.setRange(_end, _end + data.length, data);
    _end += data.length;
    if (_available > _highWater && !_paused) {
      _paused = true;
      _subscription?.pause();
    }
    _wake();
  }

  void _wake() {
    final waiter = _waiter;
    _waiter = null;
    waiter?.complete();
  }

  void _resume() {
    if (!_paused) return;
    _paused = false;
    _subscription?.resume();
  }

  /// The next packet if all of it is buffered, else null. The returned
  /// bytes may be a view of the buffer: use them before the next await.
  Uint8List? tryRead() {
    if (_available < 4) return null;
    final b = _buffer;
    final length = b[_start] | b[_start + 1] << 8 | b[_start + 2] << 16;
    Uint8List? packet;
    if (length < _maxPacket) {
      if (_available < 4 + length) return null;
      sequence = b[_start + 3];
      packet = Uint8List.sublistView(b, _start + 4, _start + 4 + length);
      _start += 4 + length;
    } else {
      packet = _readLong();
      if (packet == null) return null;
    }
    if (_paused && _available < _lowWater) _resume();
    return packet;
  }

  /// A payload of 16 MiB or more, sent as several packets.
  Uint8List? _readLong() {
    final parts = <(int, int)>[];
    var at = _start;
    while (true) {
      if (_end - at < 4) return null;
      final length = _buffer[at] | _buffer[at + 1] << 8 | _buffer[at + 2] << 16;
      if (_end - at < 4 + length) return null;
      parts.add((at + 4, length));
      sequence = _buffer[at + 3];
      at += 4 + length;
      if (length < _maxPacket) break;
    }
    final out = BytesBuilder(copy: false);
    for (final (from, length) in parts) {
      out.add(Uint8List.fromList(_buffer.sublist(from, from + length)));
    }
    _start = at;
    return out.takeBytes();
  }

  Future<Uint8List> read() async {
    while (true) {
      final packet = tryRead();
      if (packet != null) return packet;
      final error = _error;
      if (error != null) throw _connectionLost(error);
      if (_done) throw _connectionLost('the server closed the connection');
      // A packet larger than the high water mark needs more than that.
      _resume();
      await (_waiter = Completer<void>()).future;
    }
  }
}

ConnectionLost _connectionLost(Object cause) => ConnectionLost(
  'connection lost: ${cause is SocketException ? cause.message : cause}',
);

void _writePacket(IOSink sink, List<int> payload, int sequence) {
  var offset = 0;
  var seq = sequence;
  while (true) {
    final part = math.min(payload.length - offset, _maxPacket);
    sink.add(
      Uint8List(4 + part)
        ..setAll(0, [part & 0xFF, part >> 8 & 0xFF, part >> 16, seq & 0xFF])
        ..setRange(4, 4 + part, payload, offset),
    );
    offset += part;
    seq++;
    // A part of the maximum size is followed by another, possibly empty.
    if (part < _maxPacket) break;
  }
}

/// The server's first packet.
final class const _Greeting({
  required final String serverVersion,
  required final int connectionId,
  required final int capabilities,
  required final Uint8List scramble,
  required final String authPlugin,
}) {
  factory parse(Uint8List packet) {
    final p = Payload(packet);
    final protocol = p.u8();
    if (protocol != 10) {
      throw SqlException('unsupported protocol version $protocol');
    }
    final serverVersion = p.nulString();
    final connectionId = p.u32();
    final scramble = BytesBuilder()..add(p.bytes(8));
    p.skip(1);
    var caps = p.u16();
    p.skip(1); // collation
    p.skip(2); // status
    caps |= p.u16() << 16;
    final authLength = p.u8();
    p.skip(10);
    if (caps & _secureConnection != 0) {
      final rest = math.max(13, authLength - 8);
      final part = p.bytes(rest);
      // The second part ends with a zero byte.
      scramble.add(part.last == 0 ? part.sublist(0, part.length - 1) : part);
    }
    return _Greeting(
      serverVersion: serverVersion,
      connectionId: connectionId,
      capabilities: caps,
      scramble: scramble.takeBytes(),
      authPlugin: caps & _pluginAuth != 0 && !p.atEnd
          ? p.nulString()
          : 'mysql_native_password',
    );
  }
}

List<int> _xor(List<int> a, List<int> b) => [
  for (var i = 0; i < a.length; i++) a[i] ^ b[i],
];

/// SHA1(password) XOR SHA1(scramble + SHA1(SHA1(password))).
Uint8List nativePasswordToken(String password, List<int> scramble) {
  if (password.isEmpty) return Uint8List(0);
  final once = sha1.convert(utf8.encode(password)).bytes;
  final twice = sha1.convert(once).bytes;
  final salted = sha1.convert([...scramble, ...twice]).bytes;
  return Uint8List.fromList(_xor(once, salted));
}

/// SHA256(password) XOR SHA256(SHA256(SHA256(password)) + scramble).
Uint8List cachingSha2Token(String password, List<int> scramble) {
  if (password.isEmpty) return Uint8List(0);
  final once = sha256.convert(utf8.encode(password)).bytes;
  final twice = sha256.convert(once).bytes;
  final salted = sha256.convert([...twice, ...scramble]).bytes;
  return Uint8List.fromList(_xor(once, salted));
}

/// An open, authenticated connection to a MariaDB server.
class MariaDbSession._(
  final Socket _socket,
  final PacketReader reader,

  /// The server's thread id, the one `KILL QUERY` takes.
  final int connectionId,
  final String version,
) {
  static Future<MariaDbSession> connect(MariaDbTarget target) async {
    final Socket plain;
    try {
      plain = await Socket.connect(
        target.host,
        target.port,
        timeout: const Duration(seconds: 15),
      );
    } on SocketException catch (e) {
      throw SqlException('cannot reach the server: ${e.message}');
    }
    plain.setOption(SocketOption.tcpNoDelay, true);
    Socket socket = plain;
    try {
      final reader = PacketReader()..listen(plain);
      final first = await reader.read().timeout(const Duration(seconds: 15));
      if (first.isNotEmpty && first[0] == 0xFF) throw serverError(first);
      final greeting = _Greeting.parse(first);

      final database = target.database;
      var caps = _clientCapabilities & (greeting.capabilities | _foundRows);
      if (database != null && database.isNotEmpty) caps |= _connectWithDb;
      final tls = target.sslMode != .disable;
      if (tls) {
        if (greeting.capabilities & _ssl == 0) {
          throw const SqlException('the server does not support TLS');
        }
        caps |= _ssl;
        _writePacket(plain, _sslRequest(caps), reader.sequence + 1);
        await plain.flush();
        reader.detach();
        socket = await SecureSocket.secure(
          plain,
          host: target.tlsHost ?? target.host,
          onBadCertificate: target.sslMode == .require ? (_) => true : null,
        );
        reader
          ..sequence += 1
          ..listen(socket);
      }

      final password = target.password ?? '';
      var plugin = greeting.authPlugin;
      var scramble = greeting.scramble;
      final response = BytesBuilder()
        ..add(_u32(caps))
        ..add(_u32(_maxPacket))
        ..addByte(_utf8mb4)
        ..add(Uint8List(23))
        ..add(utf8.encode(target.user))
        ..addByte(0);
      final token = _authToken(plugin, password, scramble, tls: tls);
      response
        ..add(_lenenc(token.length))
        ..add(token);
      if (caps & _connectWithDb != 0) {
        response
          ..add(utf8.encode(database!))
          ..addByte(0);
      }
      response
        ..add(utf8.encode(plugin))
        ..addByte(0);
      _writePacket(socket, response.takeBytes(), reader.sequence + 1);

      while (true) {
        final packet = await reader.read().timeout(const Duration(seconds: 15));
        switch (packet[0]) {
          case 0x00:
            return MariaDbSession._(
              socket,
              reader,
              greeting.connectionId,
              greeting.serverVersion,
            );
          case 0xFF:
            throw serverError(packet);
          case 0xFE:
            // Switch to another authentication method.
            final p = Payload(packet)..skip(1);
            plugin = p.nulString();
            final data = p.rest();
            scramble = data.isNotEmpty && data.last == 0
                ? data.sublist(0, data.length - 1)
                : data;
            _writePacket(
              socket,
              _authToken(plugin, password, scramble, tls: tls),
              reader.sequence + 1,
            );
          case 0x01 when plugin == 'caching_sha2_password':
            // 3: the server knew the password hash; an OK follows.
            // 4: it wants the password itself.
            if (packet.length > 1 && packet[1] == 4) {
              if (!tls) {
                throw const SqlException(
                  'caching_sha2_password needs the password sent in full: '
                  'turn on TLS for this source',
                );
              }
              _writePacket(socket, [
                ...utf8.encode(password),
                0,
              ], reader.sequence + 1);
            }
          default:
            throw SqlException('unexpected packet during login: ${packet[0]}');
        }
      }
    } on Object catch (e, stack) {
      socket.destroy();
      final error = switch (e) {
        SqlException() => e,
        TimeoutException() => const SqlException(
          'the server did not answer in time',
        ),
        HandshakeException() => SqlException('TLS failed: ${e.message}'),
        SocketException() => SqlException('connection lost: ${e.message}'),
        // A server that answers what it should not.
        FormatException() || RangeError() => SqlException('$e'),
        _ => null,
      };
      if (error == null) rethrow;
      Error.throwWithStackTrace(error, stack);
    }
  }

  static Uint8List _sslRequest(int caps) =>
      (BytesBuilder()
            ..add(_u32(caps))
            ..add(_u32(_maxPacket))
            ..addByte(_utf8mb4)
            ..add(Uint8List(23)))
          .takeBytes();

  static List<int> _authToken(
    String plugin,
    String password,
    List<int> scramble, {
    required bool tls,
  }) => switch (plugin) {
    'mysql_native_password' => nativePasswordToken(password, scramble),
    'caching_sha2_password' => cachingSha2Token(password, scramble),
    'mysql_clear_password' when tls => [...utf8.encode(password), 0],
    'mysql_clear_password' => throw const SqlException(
      'the server asks for the password in clear text: turn on TLS for '
      'this source',
    ),
    _ => throw SqlException('unsupported authentication method $plugin'),
  };

  /// Sends a text query; read its results from [reader].
  void query(String sql) =>
      _writePacket(_socket, [_comQuery, ...utf8.encode(sql)], 0);

  /// Runs a statement that returns no rows and reads its OK packet.
  Future<void> run(String sql) async {
    query(sql);
    final packet = await reader.read();
    if (packet[0] == 0xFF) throw serverError(packet);
  }

  Future<void> close() async {
    try {
      _writePacket(_socket, const [_comQuit], 0);
      await _socket.flush().timeout(const Duration(seconds: 1));
    } on Object {
      // Closing anyway.
    }
    _socket.destroy();
  }
}

List<int> _u32(int v) => [v & 0xFF, v >> 8 & 0xFF, v >> 16 & 0xFF, v >> 24];

List<int> _lenenc(int v) => v < 0xFB
    ? [v]
    : v < 0x10000
    ? [0xFC, v & 0xFF, v >> 8]
    : [0xFD, v & 0xFF, v >> 8 & 0xFF, v >> 16];

/// A column of a result, from its definition packet.
final class const MariaDbColumn({
  required final String name,
  required final int charset,
  required final int type,
  required final int flags,
}) {
  factory parse(Uint8List packet) {
    final p = Payload(packet);
    p.lenencString(); // catalog
    p.lenencString(); // schema
    p.lenencString(); // table alias
    p.lenencString(); // table
    final name = p.lenencString();
    p.lenencString(); // original name
    p.lenenc(); // length of the fixed fields
    final charset = p.u16();
    p.u32(); // display length
    final type = p.u8();
    final flags = p.u16();
    return MariaDbColumn(
      name: name,
      charset: charset,
      type: type,
      flags: flags,
    );
  }
}

/// OK packets start with 0; so does an EOF (0xFE) shorter than 9 bytes.
bool isOk(Uint8List packet) => packet.isNotEmpty && packet[0] == 0x00;

bool isEof(Uint8List packet) =>
    packet.isNotEmpty && packet[0] == 0xFE && packet.length < 9;

bool isError(Uint8List packet) => packet.isNotEmpty && packet[0] == 0xFF;

/// Affected rows and status flags of an OK packet.
({int affectedRows, int status}) parseOk(Uint8List packet) {
  final p = Payload(packet)..skip(1);
  final affected = p.lenenc();
  p.lenenc(); // last insert id
  return (affectedRows: affected, status: p.u16());
}

/// Status flags of an EOF packet.
int eofStatus(Uint8List packet) =>
    packet.length >= 5 ? packet[3] | packet[4] << 8 : 0;
