import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'secret_store.dart';

/// Windows refused to read or change a saved password.
final class const CredentialManagerException(final int code)
    implements Exception {
  @override
  String toString() => 'Windows Credential Manager: error $code';
}

/// Windows' Credential Manager: generic credentials named `rosebase:<key>`,
/// encrypted for the signed-in user and kept on this computer.
final class CredentialManagerStore() implements SecretStore {
  static String _target(String key) => 'rosebase:$key';

  /// The longest comment a credential takes, its final zero included.
  static const _maxComment = 256;

  @override
  Future<String?> read(String key) async => using((arena) {
    final found = arena<Pointer<CREDENTIAL>>();
    final Win32Result(value: ok, :error) = CredRead(
      PCWSTR(_target(key).toNativeUtf16(allocator: arena)),
      CRED_TYPE_GENERIC,
      found,
    );
    if (!ok) {
      if (error == ERROR_NOT_FOUND) return null;
      throw CredentialManagerException(error);
    }
    try {
      final credential = found.value.ref;
      final size = credential.CredentialBlobSize;
      // Without a blob its pointer is null.
      if (size == 0) return '';
      return utf8.decode(credential.CredentialBlob.asTypedList(size));
    } finally {
      CredFree(found.value);
    }
  });

  @override
  Future<void> write(String key, String value, {required String label}) async =>
      using((arena) {
        final bytes = utf8.encode(value);
        final blob = arena<Uint8>(bytes.length + 1);
        blob.asTypedList(bytes.length).setAll(0, bytes);
        final comment = label.length < _maxComment
            ? label
            : label.substring(0, _maxComment - 1);
        final credential = arena<CREDENTIAL>();
        credential.ref
          ..Type = CRED_TYPE_GENERIC
          ..TargetName = PWSTR(_target(key).toNativeUtf16(allocator: arena))
          ..Comment = PWSTR(comment.toNativeUtf16(allocator: arena))
          ..CredentialBlobSize = bytes.length
          ..CredentialBlob = blob
          ..Persist = CRED_PERSIST_LOCAL_MACHINE;
        final Win32Result(value: ok, :error) = CredWrite(credential, 0);
        if (!ok) throw CredentialManagerException(error);
      });

  @override
  Future<void> delete(String key) async => using((arena) {
    final Win32Result(value: ok, :error) = CredDelete(
      PCWSTR(_target(key).toNativeUtf16(allocator: arena)),
      CRED_TYPE_GENERIC,
    );
    if (!ok && error != ERROR_NOT_FOUND) {
      throw CredentialManagerException(error);
    }
  });
}
