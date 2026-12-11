import 'dart:io';

import 'credential_manager_store.dart';
import 'keychain_store.dart';
import 'secret_store.dart';

/// The platform's own place for passwords.
SecretStore systemSecretStore() {
  if (Platform.isWindows) return CredentialManagerStore();
  if (Platform.isMacOS) return const KeychainStore();
  return SecretServiceStore();
}
