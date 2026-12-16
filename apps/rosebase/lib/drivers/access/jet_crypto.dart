// Pages of an ACCDB file encrypted with a password (MS-OFFCRYPTO), as
// Jackcess Encrypt reads them (docs/architecture/008-access.md#passwords).

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/cbc.dart';
import 'package:pointycastle/api.dart' show KeyParameter, ParametersWithIV;

import 'jet_file.dart';

/// The file needs a password: none was given, or the one given is not it.
final class const JetPasswordException({required final bool given})
    implements Exception {
  @override
  String toString() => given
      ? 'The password is not the database\'s'
      : 'The database is encrypted with a password';
}

/// Where page 0 holds the EncryptionInfo, its length first.
const _infoAt = 0x299;

/// Decrypts the pages of one file; page 0 is never encrypted.
sealed class JetPageCipher() {
  void decrypt(Uint8List page, int number);

  /// [page] as the file keeps it: [decrypt] undone.
  Uint8List encrypt(Uint8List page, int number);
}

/// The cipher of an ACE file whose page 0 is [header] and whose encoding
/// key (in the masked part of the header) is [encodingKey]; null when it
/// is not encrypted. Throws [JetPasswordException] for a wrong or missing
/// [password], [JetFormatException] for encryption it does not read.
JetPageCipher? jetOfficeCipher(
  Uint8List header,
  int encodingKey,
  String? password,
) {
  final data = ByteData.sublistView(header);
  final length = data.getUint16(_infoAt, .little);
  if (length == 0 || encodingKey == 0) return null;
  if (_infoAt + 2 + length > header.length) {
    throw const JetFormatException('The encryption information is damaged');
  }
  final info = Uint8List.sublistView(header, _infoAt + 2, _infoAt + 2 + length);
  final infoData = ByteData.sublistView(info);
  final major = infoData.getUint16(0, .little);
  final minor = infoData.getUint16(2, .little);
  if (password == null) throw const JetPasswordException(given: false);
  final secret = _utf16(
    password.length > 255 ? password.substring(0, 255) : password,
  );
  final key = Uint8List(4)
    ..buffer.asByteData().setUint32(0, encodingKey, .little);
  if (major == 4 && minor == 4) {
    return _Agile.read(Uint8List.sublistView(info, 8), secret, encodingKey);
  }
  if (major >= 2 && major <= 4 && minor == 2) {
    final flags = infoData.getUint32(4, .little);
    if (flags & 0x04 == 0) {
      throw const JetFormatException('This encryption is not read here');
    }
    return _cryptoApi(Uint8List.sublistView(info, 8), secret, key, flags);
  }
  throw JetFormatException('This encryption ($major.$minor) is not read here');
}

Uint8List _utf16(String text) {
  final out = Uint8List(text.length * 2);
  for (final (i, u) in text.codeUnits.indexed) {
    out[i * 2] = u & 0xFF;
    out[i * 2 + 1] = u >> 8;
  }
  return out;
}

Uint8List _concat(List<List<int>> parts) =>
    Uint8List.fromList([for (final p in parts) ...p]);

/// [bytes] cut or padded with [pad] to [length].
Uint8List _fit(List<int> bytes, int length, [int pad = 0]) {
  final out = Uint8List(length)..fillRange(0, length, pad);
  out.setAll(0, bytes.length > length ? bytes.sublist(0, length) : bytes);
  return out;
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

Uint8List _page(int encodingKey, int number) =>
    Uint8List(4)
      ..buffer.asByteData().setUint32(0, encodingKey ^ number, .little);

/// The algorithms of the hashes the EncryptionInfo names.
enum _Hash(final hashes.Hash hash) {
  sha1(hashes.sha1),
  sha256(hashes.sha256),
  sha384(hashes.sha384),
  sha512(hashes.sha512);

  Uint8List of(List<int> bytes) =>
      Uint8List.fromList(hash.convert(bytes).bytes);

  static _Hash named(String name) =>
      values.asNameMap()[name.toLowerCase()] ??
      (throw JetFormatException('The hash $name is not read here'));
}

Uint8List _aesCbc(Uint8List key, Uint8List iv, Uint8List data) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(false, ParametersWithIV(KeyParameter(key), _fit(iv, 16)));
  final out = Uint8List(data.length - data.length % 16);
  for (var at = 0; at < out.length; at += 16) {
    cipher.processBlock(data, at, out, at);
  }
  return out;
}

Uint8List _aesCbcEncrypt(Uint8List key, Uint8List iv, Uint8List data) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(true, ParametersWithIV(KeyParameter(key), _fit(iv, 16)));
  final out = Uint8List.fromList(data);
  for (var at = 0; at + 16 <= out.length; at += 16) {
    cipher.processBlock(data, at, out, at);
  }
  return out;
}

Uint8List _aesEcbEncrypt(Uint8List key, Uint8List data) {
  final cipher = AESEngine()..init(true, KeyParameter(key));
  final out = Uint8List.fromList(data);
  for (var at = 0; at + 16 <= out.length; at += 16) {
    cipher.processBlock(data, at, out, at);
  }
  return out;
}

Uint8List _aesEcb(Uint8List key, Uint8List data) {
  final cipher = AESEngine()..init(false, KeyParameter(key));
  final out = Uint8List(data.length - data.length % 16);
  for (var at = 0; at < out.length; at += 16) {
    cipher.processBlock(data, at, out, at);
  }
  return out;
}

/// Agile Encryption (MS-OFFCRYPTO 2.3.4.10): an XML description, a key
/// encrypted with one derived from the password, pages in AES-CBC.
final class _Agile(
  final Uint8List _key,
  final Uint8List _salt,
  final int _blockSize,
  final _Hash _hash,
  final int _encoding,
) extends JetPageCipher {
  static const _verifierInput = [
    0xFE,
    0xA7,
    0xD2,
    0x76,
    0x3B,
    0x4B,
    0x9E,
    0x79,
  ];
  static const _verifierValue = [
    0xD7,
    0xAA,
    0x0F,
    0x6D,
    0x30,
    0x61,
    0x34,
    0x4E,
  ];
  static const _keyValue = [0x14, 0x6E, 0x0B, 0xE7, 0xAB, 0xAC, 0xD0, 0xD6];

  static _Agile read(Uint8List xml, Uint8List password, int encoding) {
    final text = utf8.decode(xml, allowMalformed: true);
    Map<String, String> element(String name) {
      final m = RegExp('<(?:\\w+:)?$name\\b([^>]*)>').firstMatch(text);
      if (m == null) {
        throw JetFormatException('The encryption information has no $name');
      }
      return {
        for (final a in RegExp(r'(\w+)="([^"]*)"').allMatches(m[1]!))
          a[1]!: a[2]!,
      };
    }

    int number(Map<String, String> e, String name) =>
        int.tryParse(e[name] ?? '') ??
        (throw JetFormatException('The encryption information has no $name'));
    Uint8List bytes(Map<String, String> e, String name) =>
        base64.decode(e[name] ?? '');

    final keyData = element('keyData');
    final encrypted = element('encryptedKey');
    final hash = _Hash.named(encrypted['hashAlgorithm'] ?? '');
    final salt = bytes(encrypted, 'saltValue');
    final spin = number(encrypted, 'spinCount');
    final keyBytes = number(encrypted, 'keyBits') ~/ 8;

    var h = hash.of(_concat([salt, password]));
    final round = ByteData(4);
    for (var i = 0; i < spin; i++) {
      round.setUint32(0, i, .little);
      h = hash.of(_concat([round.buffer.asUint8List(), h]));
    }
    Uint8List derive(List<int> block) =>
        _fit(hash.of(_concat([h, block])), keyBytes, 0x36);
    final iv = _fit(salt, number(encrypted, 'blockSize'), 0x36);

    final verifier = _aesCbc(
      derive(_verifierInput),
      iv,
      bytes(encrypted, 'encryptedVerifierHashInput'),
    );
    final expected = _aesCbc(
      derive(_verifierValue),
      iv,
      bytes(encrypted, 'encryptedVerifierHashValue'),
    );
    final actual = hash.of(verifier);
    if (expected.length < actual.length ||
        !_same(actual, expected.sublist(0, actual.length))) {
      throw const JetPasswordException(given: true);
    }
    final key = _aesCbc(
      derive(_keyValue),
      iv,
      bytes(encrypted, 'encryptedKeyValue'),
    );
    return _Agile(
      key.sublist(0, number(keyData, 'keyBits') ~/ 8),
      bytes(keyData, 'saltValue'),
      number(keyData, 'blockSize'),
      _Hash.named(keyData['hashAlgorithm'] ?? ''),
      encoding,
    );
  }

  Uint8List _iv(int number) => _fit(
    _hash.of(_concat([_salt, _page(_encoding, number)])),
    _blockSize,
    0x36,
  );

  @override
  void decrypt(Uint8List page, int number) =>
      page.setAll(0, _aesCbc(_key, _iv(number), page));

  @override
  Uint8List encrypt(Uint8List page, int number) =>
      _aesCbcEncrypt(_key, _iv(number), page);
}

/// RC4 CryptoAPI (2.3.5.1) and, when the algorithm is AES, Access' own
/// "non-standard" AES; Standard AES (2.3.4.5) when the flags say AES.
JetPageCipher _cryptoApi(
  Uint8List data,
  Uint8List password,
  Uint8List encodingKey,
  int flags,
) {
  final d = ByteData.sublistView(data);
  final headerSize = d.getUint32(0, .little);
  if (4 + headerSize + 40 > data.length) {
    throw const JetFormatException('The encryption information is damaged');
  }
  final header = ByteData.sublistView(data, 4, 4 + headerSize);
  final algorithm = header.getUint32(8, .little);
  var keySize = header.getUint32(16, .little);
  final verifier = Uint8List.sublistView(data, 4 + headerSize);
  final v = ByteData.sublistView(verifier);
  final salt = Uint8List.sublistView(verifier, 4, 20);
  final encryptedVerifier = Uint8List.sublistView(verifier, 20, 36);
  final hashSize = v.getUint32(36, .little);
  final base = _Hash.sha1.of(_concat([salt, password]));
  final isAes = algorithm >= 0x660E && algorithm <= 0x6610;
  if (algorithm == 0x6801 && flags & 0x20 == 0) {
    if (keySize == 0) keySize = 40;
    final cipher = _Rc4CryptoApi(base, encodingKey, keySize);
    final check = Uint8List.fromList([
      ...encryptedVerifier,
      ...verifier.sublist(40, 40 + 20),
    ]);
    rc4(cipher._keyFor(Uint8List(4)), check);
    final actual = _Hash.sha1.of(check.sublist(0, 16));
    if (hashSize == 0 ||
        hashSize > 20 ||
        !_same(actual.sublist(0, hashSize), check.sublist(16, 16 + hashSize))) {
      throw const JetPasswordException(given: true);
    }
    return cipher;
  }
  if (!isAes) {
    throw const JetFormatException('This encryption is not read here');
  }
  if (keySize == 0) keySize = 128 + (algorithm - 0x660E) * 64;
  // Standard AES iterates the hash; Access' non-standard AES does not.
  var hash = base;
  if (flags & 0x20 != 0) {
    final round = ByteData(4);
    for (var i = 0; i < 50000; i++) {
      round.setUint32(0, i, .little);
      hash = _Hash.sha1.of(_concat([round.buffer.asUint8List(), hash]));
    }
  }
  final cipher = _AesEcb(hash, encodingKey, keySize ~/ 8);
  final key = cipher._keyFor(Uint8List(4));
  final plain = _aesEcb(key, encryptedVerifier);
  final expected = _aesEcb(key, verifier.sublist(40, 40 + 32));
  final actual = _Hash.sha1.of(plain);
  if (hashSize == 0 ||
      hashSize > 20 ||
      !_same(actual.sublist(0, hashSize), expected.sublist(0, hashSize))) {
    throw const JetPasswordException(given: true);
  }
  return cipher;
}

final class _Rc4CryptoApi(
  final Uint8List _base,
  final Uint8List _encodingKey,
  final int _keySize,
) extends JetPageCipher {
  /// The key of a block: a 40-bit one padded to 128 bits with zeros.
  Uint8List _keyFor(Uint8List block) {
    final hash = _Hash.sha1.of(_concat([_base, block]));
    final key = hash.sublist(0, _keySize ~/ 8);
    return _keySize == 40 ? _fit(key, 16) : key;
  }

  @override
  void decrypt(Uint8List page, int number) =>
      rc4(_keyFor(_block(_encodingKey, number)), page);

  @override
  Uint8List encrypt(Uint8List page, int number) {
    final out = Uint8List.fromList(page);
    rc4(_keyFor(_block(_encodingKey, number)), out);
    return out;
  }
}

final class _AesEcb(
  final Uint8List _hash,
  final Uint8List _encodingKey,
  final int _keyBytes,
) extends JetPageCipher {
  /// MS-OFFCRYPTO 2.3.4.7: the key from two hashes of the block's hash.
  Uint8List _keyFor(Uint8List block) {
    final h = _Hash.sha1.of(_concat([_hash, block]));
    List<int> x(int code) => [
      for (var i = 0; i < 64; i++) code ^ (i < h.length ? h[i] : 0),
    ];
    return _fit(
      _concat([_Hash.sha1.of(x(0x36)), _Hash.sha1.of(x(0x5C))]),
      _keyBytes,
    );
  }

  @override
  void decrypt(Uint8List page, int number) =>
      page.setAll(0, _aesEcb(_keyFor(_block(_encodingKey, number)), page));

  @override
  Uint8List encrypt(Uint8List page, int number) =>
      _aesEcbEncrypt(_keyFor(_block(_encodingKey, number)), page);
}

/// The encoding key with the page number laid over it.
Uint8List _block(Uint8List encodingKey, int number) {
  final page = Uint8List(4)..buffer.asByteData().setUint32(0, number, .little);
  return Uint8List.fromList([
    for (var i = 0; i < 4; i++) encodingKey[i] ^ page[i],
  ]);
}
