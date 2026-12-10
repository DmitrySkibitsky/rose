/// How a data source signs in to its SSH server.
enum SshAuth(
  /// Needs a secret from the keyring: the password or the key's passphrase.
  final bool hasSecret,
) {
  password(true),

  /// A private key file, with or without a passphrase.
  key(true),

  /// The keys of the user's running SSH agent (`SSH_AUTH_SOCK`).
  agent(false),
}

/// A data source's SSH tunnel: the database server is reached from [host],
/// so its host name and port are as that server sees them. Saved with the
/// profile; the secret is in the keyring under
/// `ConnectionProfile.sshSecretKey`.
final class const SshSettings({
  required final String host,
  final int port = 22,
  required final String user,
  final SshAuth auth = .password,

  /// The private key file, for [SshAuth.key]; a leading `~/` stands for the
  /// home folder.
  final String? keyPath,
}) {
  @override
  bool operator ==(Object other) =>
      other is SshSettings &&
      other.host == host &&
      other.port == port &&
      other.user == user &&
      other.auth == auth &&
      other.keyPath == keyPath;

  @override
  int get hashCode => Object.hash(host, port, user, auth, keyPath);
}

/// An SSH server's host key, as `ssh-keygen -l` names it: its type
/// (`ssh-ed25519`) and its SHA-256 fingerprint (`SHA256:…`).
final class const HostKey(final String type, final String fingerprint) {
  @override
  bool operator ==(Object other) =>
      other is HostKey &&
      other.type == type &&
      other.fingerprint == fingerprint;

  @override
  int get hashCode => Object.hash(type, fingerprint);

  @override
  String toString() => '$type $fingerprint';
}
