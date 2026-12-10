import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/file_dialogs.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
import '../../drivers/ssh/ssh_settings.dart';
import '../../l10n/l10n.dart';
import '../../state/connection_providers.dart';
import '../../state/profiles.dart';
import '../../state/schema_providers.dart';
import '../../storage/secret_store.dart';

/// Adds a data source on a database server of kind [driver], or edits
/// [existing].
Future<void> showServerSourceDialog(
  BuildContext context, {
  required DriverKind driver,
  ConnectionProfile? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => ServerSourceDialog(driver: driver, existing: existing),
);

class const ServerSourceDialog({
  super.key,
  required final DriverKind driver,
  final ConnectionProfile? existing,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ServerSourceDialog> createState() => _ServerSourceDialogState();
}

class _ServerSourceDialogState() extends ConsumerState<ServerSourceDialog> {
  DriverKind get _driver => widget.driver;

  late final _name = TextEditingController(text: widget.existing?.name);
  late final _host = TextEditingController(
    text: widget.existing?.host ?? 'localhost',
  );
  late final _port = TextEditingController(
    text: '${widget.existing?.port ?? _driver.defaultPort}',
  );
  late final _database = TextEditingController(
    text: widget.existing?.database ?? _driver.defaultDatabase,
  );
  late final _user = TextEditingController(text: widget.existing?.user);
  final _password = TextEditingController();
  late final _schema = TextEditingController(text: widget.existing?.searchPath);
  late SslMode _sslMode = widget.existing?.sslMode ?? .disable;

  late bool _readOnly = widget.existing?.readOnly ?? false;
  late bool _sshOn = widget.existing?.ssh != null;
  late final _sshHost = TextEditingController(text: widget.existing?.ssh?.host);
  late final _sshPort = TextEditingController(
    text: '${widget.existing?.ssh?.port ?? 22}',
  );
  late final _sshUser = TextEditingController(text: widget.existing?.ssh?.user);
  late SshAuth _sshAuth = widget.existing?.ssh?.auth ?? .password;
  late final _keyPath = TextEditingController(
    text: widget.existing?.ssh?.keyPath,
  );
  final _sshSecret = TextEditingController();

  bool _busy = false;

  /// The outcome of the last test or save: (succeeded, message).
  (bool, String)? _status;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    for (final c in [
      _name,
      _host,
      _port,
      _database,
      _user,
      _password,
      _schema,
      _sshHost,
      _sshPort,
      _sshUser,
      _keyPath,
      _sshSecret,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The profile from the fields, or null with a message if one is missing.
  ConnectionProfile? _profile() {
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    final database = _database.text.trim();
    final user = _user.text.trim();
    final sshHost = _sshHost.text.trim();
    final sshPort = int.tryParse(_sshPort.text.trim());
    final sshUser = _sshUser.text.trim();
    final keyPath = _keyPath.text.trim();
    final l = context.l10n;
    final missing = [
      if (host.isEmpty) l.fieldHost,
      if (port == null) l.fieldPort,
      // A MariaDB session needs no default database.
      if (database.isEmpty && _driver.requiresDatabase) l.fieldDatabase,
      if (user.isEmpty) l.fieldUser,
      if (_sshOn) ...[
        if (sshHost.isEmpty) l.fieldSshHost,
        if (sshPort == null) l.fieldSshPort,
        if (sshUser.isEmpty) l.fieldSshUser,
        if (_sshAuth == .key && keyPath.isEmpty) l.fieldKeyFile,
      ],
    ];
    if (missing.isNotEmpty) {
      setState(() => _status = (false, l.fillIn(missing.join(', '))));
      return null;
    }
    if (_sshOn && _sslMode == .verifyFull && !_driver.checksTlsHostThroughSsh) {
      setState(() => _status = (false, l.sshVerifyFullUnsupported));
      return null;
    }
    final name = _name.text.trim();
    final schema = _schema.text.trim();
    return ConnectionProfile(
      id:
          widget.existing?.id ??
          ProfileId(
            '${_driver.idPrefix}:${DateTime.now().microsecondsSinceEpoch}',
          ),
      name: name.isEmpty
          ? '$user@$host${database.isEmpty ? '' : '/$database'}'
          : name,
      driver: widget.driver,
      host: host,
      port: port,
      database: database.isEmpty ? null : database,
      user: user,
      sslMode: _sslMode,
      searchPath: schema.isEmpty || !_driver.hasSearchPath ? null : schema,
      ssh: _sshOn
          ? SshSettings(
              host: sshHost,
              port: sshPort!,
              user: sshUser,
              auth: _sshAuth,
              keyPath: _sshAuth == .key ? keyPath : null,
            )
          : null,
      readOnly: _readOnly,
      color: widget.existing?.color,
      shownSchemas: widget.existing?.shownSchemas,
      lastUsed: widget.existing?.lastUsed,
    );
  }

  /// The typed password; when editing, an empty field keeps the saved one.
  String? get _passwordToUse =>
      _password.text.isEmpty && _editing ? null : _password.text;

  /// The typed SSH secret; an empty field keeps the saved one of a data
  /// source that had one.
  String? get _sshSecretToUse =>
      _sshSecret.text.isEmpty && _hadSshSecret ? null : _sshSecret.text;

  bool get _hadSshSecret => widget.existing?.ssh?.auth.hasSecret ?? false;

  Future<void> _test() async {
    final profile = _profile();
    if (profile == null) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    DatabaseConnection? connection;
    try {
      connection = await ref.read(connectionOpenerProvider)(
        profile,
        password: _passwordToUse,
        sshSecret: _sshSecretToUse,
      );
      final version = await queryAll(connection, _driver.versionQuery!);
      if (!mounted) return;
      _status = (
        true,
        context.l10n.connectedTo(_driver.label, version.format(0, 0)),
      );
    } on SqlException catch (e) {
      _status = (false, e.message);
    } finally {
      await connection?.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final profile = _profile();
    if (profile == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(profilesProvider.notifier)
          .save(profile, password: _passwordToUse, sshSecret: _sshSecretToUse);
      // A new host or user needs a new schema connection.
      ref.invalidate(schemaConnectionProvider(profile.id));
      if (mounted) Navigator.of(context).pop();
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          final l = context.l10n;
          final reason = e is KeyringDismissed ? l.keyringDismissed : '$e';
          _status = (false, l.keyringSaveFailed(reason));
        });
      }
    }
  }

  Future<void> _chooseKey() async {
    final path = await ref.read(keyFileChooserProvider)();
    if (path != null && mounted) setState(() => _keyPath.text = path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _status;
    final l = context.l10n;
    return AlertDialog(
      title: Text(
        _editing
            ? l.editSourceTitle(_driver.label)
            : l.newSourceTitle(_driver.label),
      ),
      content: SizedBox(
        width: 480,
        child: GlidingScroll(
          builder: (context, scroll) => SingleChildScrollView(
            controller: scroll,
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                _field(_name, l.fieldName, hint: 'user@host/database'),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _field(_host, l.fieldHost, hint: l.hintRequired),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(_port, l.fieldPort, hint: l.hintRequired),
                    ),
                  ],
                ),
                _field(
                  _database,
                  l.fieldDatabase,
                  hint: _driver.requiresDatabase
                      ? l.hintRequired
                      : l.noDatabaseHint,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(_user, l.fieldUser, hint: l.hintRequired),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _password,
                        l.fieldPassword,
                        obscure: true,
                        hint: _editing
                            ? l.passwordUnchangedHint
                            : l.hintNoPassword,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (_driver.hasSearchPath) ...[
                      Expanded(
                        child: _field(
                          _schema,
                          l.fieldDefaultSchema,
                          hint: 'public',
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SelectField<SslMode>(
                          label: l.fieldTls,
                          value: _sslMode,
                          choices: [
                            for (final mode in SslMode.values)
                              Choice(mode, mode.label),
                          ],
                          onChanged: (m) => setState(() => _sslMode = m),
                        ),
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: .leading,
                  value: _readOnly,
                  onChanged: (on) => setState(() => _readOnly = on ?? false),
                  title: Text(l.readOnlySource),
                  subtitle: Text(l.readOnlySourceHint),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: .leading,
                  value: _sshOn,
                  onChanged: (on) => setState(() => _sshOn = on ?? false),
                  title: Text(l.sshTunnel),
                  subtitle: Text(l.sshTunnelHint),
                ),
                if (_sshOn) _sshFields(l),
                const SizedBox(height: 12),
                Text(
                  _sshOn && _sshAuth.hasSecret
                      ? l.secretsInKeyring
                      : l.passwordInKeyring,
                  style: theme.textTheme.bodySmall,
                ),
                if (status != null) ...[
                  const SizedBox(height: 12),
                  Alert(
                    kind: status.$1 ? .success : .error,
                    message: status.$2,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : _test,
          child: Text(l.testConnection),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _busy ? null : _save, child: Text(l.save)),
      ],
    );
  }

  Widget _sshFields(AppLocalizations l) => Column(
    crossAxisAlignment: .stretch,
    children: [
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: _field(_sshHost, l.fieldSshHost, hint: l.hintRequired),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _field(_sshPort, l.fieldSshPort, hint: l.hintRequired),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: _field(_sshUser, l.fieldSshUser, hint: l.hintRequired),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SelectField<SshAuth>(
                label: l.fieldSshAuth,
                value: _sshAuth,
                choices: [
                  for (final auth in SshAuth.values)
                    Choice(auth, _authLabel(l, auth)),
                ],
                onChanged: (a) => setState(() => _sshAuth = a),
              ),
            ),
          ),
        ],
      ),
      if (_sshAuth == .key)
        Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: _field(
                _keyPath,
                l.fieldKeyFile,
                hint: '~/.ssh/id_ed25519',
              ),
            ),
            IconButton(
              tooltip: l.chooseKeyFile,
              onPressed: _chooseKey,
              icon: const Icon(Icons.folder_open_outlined),
            ),
          ],
        ),
      switch (_sshAuth) {
        .password => _field(
          _sshSecret,
          l.fieldSshPassword,
          obscure: true,
          hint: _hadSshSecret ? l.passwordUnchangedHint : l.hintNoPassword,
        ),
        .key => _field(
          _sshSecret,
          l.fieldPassphrase,
          obscure: true,
          hint: _hadSshSecret ? l.passwordUnchangedHint : l.hintNoPassphrase,
        ),
        .agent => Text(
          l.sshAgentNote,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      },
      _TrustedHostKey(host: _sshHost, port: _sshPort),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    required String hint,
    bool obscure = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(labelText: label, hintText: hint),
    ),
  );
}

String _authLabel(AppLocalizations l, SshAuth auth) => switch (auth) {
  .password => l.sshAuthPassword,
  .key => l.sshAuthKey,
  .agent => l.sshAuthAgent,
};

/// The host key trusted for the SSH server in the fields, if any, and a way
/// to forget it: the only way past a changed key.
class const _TrustedHostKey({
  required final TextEditingController host,
  required final TextEditingController port,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TrustedHostKey> createState() => _TrustedHostKeyState();
}

class _TrustedHostKeyState() extends ConsumerState<_TrustedHostKey> {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.host, widget.port]),
    builder: (context, _) {
      final host = widget.host.text.trim();
      final port = int.tryParse(widget.port.text.trim());
      if (host.isEmpty || port == null) return const SizedBox.shrink();
      final db = ref.read(appDatabaseProvider);
      final key = db.hostKey(host, port);
      if (key == null) return const SizedBox.shrink();
      final l = context.l10n;
      final theme = Theme.of(context);
      return Row(
        children: [
          Expanded(
            child: SelectableText(
              l.trustedHostKey('$key'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => db.forgetHostKey(host, port)),
            child: Text(l.forgetHostKey),
          ),
        ],
      );
    },
  );
}
