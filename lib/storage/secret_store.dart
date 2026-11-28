import 'dart:async';
import 'dart:convert';

import 'package:dbus/dbus.dart';

/// Passwords and other secrets, kept outside the app database.
abstract interface class SecretStore {
  Future<String?> read(String key);

  /// Saves [value] under [key]; [label] is what keyring managers show.
  Future<void> write(String key, String value, {required String label});

  Future<void> delete(String key);
}

/// The user closed the keyring's unlock prompt without unlocking it.
class KeyringDismissed implements Exception {
  const KeyringDismissed();
}

/// Secrets in memory, for tests and for systems without a keyring.
class MemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value, {required String label}) async =>
      _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// The desktop keyring through the freedesktop Secret Service D-Bus API
/// (gnome-keyring, KWallet), spoken directly so no native library is
/// needed. Items are found by the attributes `application=wingbase` and
/// `key=<key>`; a locked keyring asks the user to unlock it.
class SecretServiceStore implements SecretStore {
  SecretServiceStore([DBusClient? client])
    : _client = client ?? DBusClient.session();

  static const _busName = 'org.freedesktop.secrets';
  static const _serviceInterface = 'org.freedesktop.Secret.Service';
  static const _promptInterface = 'org.freedesktop.Secret.Prompt';
  static final _root = DBusObjectPath('/');

  final DBusClient _client;
  late final _service = DBusRemoteObject(
    _client,
    name: _busName,
    path: DBusObjectPath('/org/freedesktop/secrets'),
  );
  Future<DBusObjectPath>? _session;

  /// A plain-text session: the secret crosses the local session bus only.
  Future<DBusObjectPath> _openSession() => _session ??= () async {
    final reply = await _service.callMethod(_serviceInterface, 'OpenSession', [
      const DBusString('plain'),
      const DBusVariant(DBusString('')),
    ], replySignature: DBusSignature('vo'));
    return reply.values[1].asObjectPath();
  }();

  DBusDict _attributes(String key) =>
      DBusDict(DBusSignature('s'), DBusSignature('s'), {
        const DBusString('application'): const DBusString('wingbase'),
        const DBusString('key'): DBusString(key),
      });

  Future<List<DBusObjectPath>> _find(String key) async {
    final reply = await _service.callMethod(_serviceInterface, 'SearchItems', [
      _attributes(key),
    ], replySignature: DBusSignature('aoao'));
    final unlocked = reply.values[0].asObjectPathArray().toList();
    final locked = reply.values[1].asObjectPathArray().toList();
    if (locked.isNotEmpty) await _unlock(locked);
    return [...unlocked, ...locked];
  }

  Future<void> _unlock(List<DBusObjectPath> objects) async {
    final reply = await _service.callMethod(_serviceInterface, 'Unlock', [
      DBusArray.objectPath(objects),
    ], replySignature: DBusSignature('aoo'));
    await _prompt(reply.values[1].asObjectPath());
  }

  /// Shows a keyring prompt (e.g. to unlock) and waits for the user.
  Future<void> _prompt(DBusObjectPath path) async {
    if (path == _root) return;
    final prompt = DBusRemoteObject(_client, name: _busName, path: path);
    final completed = DBusRemoteObjectSignalStream(
      object: prompt,
      interface: _promptInterface,
      name: 'Completed',
    ).first;
    await prompt.callMethod(_promptInterface, 'Prompt', [
      const DBusString(''),
    ], replySignature: DBusSignature(''));
    final signal = await completed;
    if (signal.values[0].asBoolean()) {
      throw const KeyringDismissed();
    }
  }

  @override
  Future<String?> read(String key) async {
    final items = await _find(key);
    if (items.isEmpty) return null;
    final session = await _openSession();
    final reply = await _service.callMethod(_serviceInterface, 'GetSecrets', [
      DBusArray.objectPath(items),
      session,
    ], replySignature: DBusSignature('a{o(oayays)}'));
    final secrets = reply.values[0].asDict();
    if (secrets.isEmpty) return null;
    final secret = secrets.values.first.asStruct();
    return utf8.decode(secret[2].asByteArray().toList());
  }

  @override
  Future<void> write(String key, String value, {required String label}) async {
    final session = await _openSession();
    final collection = DBusRemoteObject(
      _client,
      name: _busName,
      path: DBusObjectPath('/org/freedesktop/secrets/aliases/default'),
    );
    final reply = await collection.callMethod(
      'org.freedesktop.Secret.Collection',
      'CreateItem',
      [
        DBusDict.stringVariant({
          'org.freedesktop.Secret.Item.Label': DBusString(label),
          'org.freedesktop.Secret.Item.Attributes': _attributes(key),
        }),
        DBusStruct([
          session,
          DBusArray.byte(const []),
          DBusArray.byte(utf8.encode(value)),
          const DBusString('text/plain; charset=utf8'),
        ]),
        const DBusBoolean(true), // replace an item with the same attributes
      ],
      replySignature: DBusSignature('oo'),
    );
    await _prompt(reply.values[1].asObjectPath());
  }

  @override
  Future<void> delete(String key) async {
    for (final item in await _find(key)) {
      final reply = await DBusRemoteObject(_client, name: _busName, path: item)
          .callMethod(
            'org.freedesktop.Secret.Item',
            'Delete',
            const [],
            replySignature: DBusSignature('o'),
          );
      await _prompt(reply.values[0].asObjectPath());
    }
  }
}
