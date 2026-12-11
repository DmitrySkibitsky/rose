import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/storage/credential_manager_store.dart';
import 'package:rosebase/storage/secret_store.dart';

void main() {
  test('the memory store keeps, replaces and deletes values', () async {
    final store = MemorySecretStore();
    await store.write('a', 'one', label: 'A');
    await store.write('a', 'two', label: 'A');
    expect(await store.read('a'), 'two');
    await store.delete('a');
    expect(await store.read('a'), isNull);
  });

  // Writes to the desktop keyring, so it only runs when asked to.
  test(
    'the system keyring keeps, replaces and deletes values',
    () async {
      final store = Platform.isWindows
          ? CredentialManagerStore()
          : SecretServiceStore();
      final key = 'test-${Random().nextInt(1 << 30)}';
      addTearDown(() => store.delete(key));
      expect(await store.read(key), isNull);
      await store.write(key, 'пароль 1', label: 'rosebase test');
      expect(await store.read(key), 'пароль 1');
      await store.write(key, 'пароль 2', label: 'rosebase test');
      expect(await store.read(key), 'пароль 2');
      // Longer than the keyring may take as a label.
      await store.write(key, '', label: 'label ' * 100);
      expect(await store.read(key), '');
      await store.delete(key);
      expect(await store.read(key), isNull);
      await store.delete(key);
    },
    skip: Platform.environment['ROSEBASE_KEYRING'] == '1'
        ? null
        : 'set ROSEBASE_KEYRING=1 to use the desktop keyring',
  );
}
