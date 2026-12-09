import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/alert.dart';
import 'package:rose_ui/choice_menu.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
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

class ServerSourceDialog extends ConsumerStatefulWidget {
  const ServerSourceDialog({super.key, required this.driver, this.existing});

  final DriverKind driver;
  final ConnectionProfile? existing;

  @override
  ConsumerState<ServerSourceDialog> createState() => _ServerSourceDialogState();
}

class _ServerSourceDialogState extends ConsumerState<ServerSourceDialog> {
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
  late SslMode _sslMode = widget.existing?.sslMode ?? SslMode.disable;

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
    final l = context.l10n;
    final missing = [
      if (host.isEmpty) l.fieldHost,
      if (port == null) l.fieldPort,
      // A MariaDB session needs no default database.
      if (database.isEmpty && _driver.requiresDatabase) l.fieldDatabase,
      if (user.isEmpty) l.fieldUser,
    ];
    if (missing.isNotEmpty) {
      setState(() => _status = (false, l.fillIn(missing.join(', '))));
      return null;
    }
    final name = _name.text.trim();
    final schema = _schema.text.trim();
    return ConnectionProfile(
      id:
          widget.existing?.id ??
          '${_driver.idPrefix}:'
              '${DateTime.now().microsecondsSinceEpoch}',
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
      shownSchemas: widget.existing?.shownSchemas,
      lastUsed: widget.existing?.lastUsed,
    );
  }

  /// The typed password; when editing, an empty field keeps the saved one.
  String? get _passwordToUse =>
      _password.text.isEmpty && _editing ? null : _password.text;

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
      );
      final version = await queryAll(connection, _driver.versionQuery!);
      if (!mounted) return;
      _status = (
        true,
        context.l10n.connectedTo(_driver.label, version.format(0, 0)),
      );
    } on SqlError catch (e) {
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
          .save(profile, password: _passwordToUse);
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    hint: _editing ? l.passwordUnchangedHint : l.hintNoPassword,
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
            const SizedBox(height: 12),
            Text(l.passwordInKeyring, style: theme.textTheme.bodySmall),
            if (status != null) ...[
              const SizedBox(height: 12),
              Alert(
                kind: status.$1 ? AlertKind.success : AlertKind.error,
                message: status.$2,
              ),
            ],
          ],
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
