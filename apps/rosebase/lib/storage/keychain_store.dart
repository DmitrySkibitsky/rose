import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'secret_store.dart';

/// macOS refused to read or change a saved password.
final class const KeychainException(final int status) implements Exception {
  @override
  String toString() => 'macOS Keychain: error $status';
}

/// macOS' login keychain: generic passwords of the service `rosebase`, the
/// key as their account.
///
/// Each call runs in an isolate of its own: macOS may ask the user whether
/// the app may read the item, and the call waits for the answer.
final class const KeychainStore() implements SecretStore {
  @override
  Future<String?> read(String key) => Isolate.run(() => _read(key));

  @override
  Future<void> write(String key, String value, {required String label}) =>
      Isolate.run(() => _write(key, value, label));

  @override
  Future<void> delete(String key) => Isolate.run(() => _delete(key));
}

const _service = 'rosebase';

// Security/SecBase.h
const _success = 0;
const _userCanceled = -128;
const _authFailed = -25293;
const _itemNotFound = -25300;

/// Throws for a [status] that is neither success nor a missing item, which
/// the callers handle.
void _check(int status) {
  switch (status) {
    case _success || _itemNotFound:
      return;
    // The user closed macOS' question, or chose Deny.
    case _userCanceled || _authFailed:
      throw const KeyringDismissed();
    default:
      throw KeychainException(status);
  }
}

String? _read(String key) => _Keychain.use((keychain) {
  final found = keychain.arena<_Ref>();
  final query = keychain.item(key)
    ..set('kSecReturnData', keychain.constant('kCFBooleanTrue', core: true));
  final status = keychain.copyMatching(query.ref, found);
  _check(status);
  if (status == _itemNotFound) return null;
  final data = found.value;
  if (data == nullptr) return '';
  try {
    final length = keychain.dataLength(data);
    if (length == 0) return '';
    return utf8.decode(keychain.dataBytes(data).asTypedList(length));
  } finally {
    keychain.release(data);
  }
});

void _write(String key, String value, String label) =>
    _Keychain.use((keychain) {
      // An update to an empty value succeeds and keeps the old one.
      if (value.isEmpty) _check(keychain.delete(keychain.item(key).ref));
      void fill(_Dictionary item) => item
        ..set('kSecValueData', keychain.data(value))
        ..set('kSecAttrLabel', keychain.string(label));
      final changes = keychain.dictionary();
      fill(changes);
      final status = keychain.update(keychain.item(key).ref, changes.ref);
      _check(status);
      if (status == _itemNotFound) {
        final item = keychain.item(key);
        fill(item);
        _check(keychain.add(item.ref, nullptr));
      }
    });

void _delete(String key) => _Keychain.use(
  (keychain) => _check(keychain.delete(keychain.item(key).ref)),
);

/// A Core Foundation object.
typedef _Ref = Pointer<Void>;

/// The few calls of Core Foundation and the Security framework that a
/// keychain item takes. What [use]'s callback makes is released after it.
final class _Keychain._(final Arena arena) {
  static final _core = DynamicLibrary.open(
    '/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation',
  );
  static final _security = DynamicLibrary.open(
    '/System/Library/Frameworks/Security.framework/Security',
  );

  static T use<T>(T Function(_Keychain keychain) body) =>
      using((arena) => body(_Keychain._(arena)));

  final release = _core
      .lookupFunction<Void Function(_Ref), void Function(_Ref)>('CFRelease');
  final dataLength = _core
      .lookupFunction<Long Function(_Ref), int Function(_Ref)>(
        'CFDataGetLength',
      );
  final dataBytes = _core
      .lookupFunction<
        Pointer<Uint8> Function(_Ref),
        Pointer<Uint8> Function(_Ref)
      >('CFDataGetBytePtr');
  final _dataCreate = _core
      .lookupFunction<
        _Ref Function(_Ref, Pointer<Uint8>, Long),
        _Ref Function(_Ref, Pointer<Uint8>, int)
      >('CFDataCreate');
  final _stringCreate = _core
      .lookupFunction<
        _Ref Function(_Ref, Pointer<Uint8>, Long, Uint32, Uint8),
        _Ref Function(_Ref, Pointer<Uint8>, int, int, int)
      >('CFStringCreateWithBytes');
  final _dictionaryCreate = _core
      .lookupFunction<
        _Ref Function(_Ref, Long, _Ref, _Ref),
        _Ref Function(_Ref, int, _Ref, _Ref)
      >('CFDictionaryCreateMutable');
  final _dictionarySet = _core
      .lookupFunction<
        Void Function(_Ref, _Ref, _Ref),
        void Function(_Ref, _Ref, _Ref)
      >('CFDictionarySetValue');

  final copyMatching = _security
      .lookupFunction<
        Int32 Function(_Ref, Pointer<_Ref>),
        int Function(_Ref, Pointer<_Ref>)
      >('SecItemCopyMatching');
  final add = _security
      .lookupFunction<
        Int32 Function(_Ref, Pointer<_Ref>),
        int Function(_Ref, Pointer<_Ref>)
      >('SecItemAdd');
  final update = _security
      .lookupFunction<Int32 Function(_Ref, _Ref), int Function(_Ref, _Ref)>(
        'SecItemUpdate',
      );
  final delete = _security
      .lookupFunction<Int32 Function(_Ref), int Function(_Ref)>(
        'SecItemDelete',
      );

  /// The object a framework's constant [name] points to.
  _Ref constant(String name, {bool core = false}) =>
      (core ? _core : _security).lookup<_Ref>(name).value;

  _Ref _owned(_Ref object) {
    arena.using(object, release);
    return object;
  }

  _Ref string(String text) {
    const utf8Encoding = 0x08000100;
    final (bytes, length) = _bytes(text);
    return _owned(_stringCreate(nullptr, bytes, length, utf8Encoding, 0));
  }

  _Ref data(String text) {
    final (bytes, length) = _bytes(text);
    return _owned(_dataCreate(nullptr, bytes, length));
  }

  (Pointer<Uint8>, int) _bytes(String text) {
    final bytes = utf8.encode(text);
    final copy = arena<Uint8>(bytes.length + 1);
    copy.asTypedList(bytes.length).setAll(0, bytes);
    return (copy, bytes.length);
  }

  _Dictionary dictionary() => _Dictionary(
    this,
    _owned(
      _dictionaryCreate(
        nullptr,
        0,
        _core.lookup<Void>('kCFTypeDictionaryKeyCallBacks'),
        _core.lookup<Void>('kCFTypeDictionaryValueCallBacks'),
      ),
    ),
  );

  /// Names the item of [key].
  _Dictionary item(String key) => dictionary()
    ..set('kSecClass', constant('kSecClassGenericPassword'))
    ..set('kSecAttrService', string(_service))
    ..set('kSecAttrAccount', string(key));
}

final class const _Dictionary(final _Keychain _keychain, final _Ref ref) {
  /// Sets the attribute that the Security framework's constant [name] is.
  void set(String name, _Ref value) =>
      _keychain._dictionarySet(ref, _keychain.constant(name), value);
}
