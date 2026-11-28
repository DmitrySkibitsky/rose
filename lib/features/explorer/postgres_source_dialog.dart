import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/database_connection.dart';
import '../../drivers/query_all.dart';
import '../../state/connection_providers.dart';
import '../../state/profiles.dart';
import '../../state/schema_providers.dart';

/// Adds a PostgreSQL data source, or edits [existing].
Future<void> showPostgresSourceDialog(
  BuildContext context, {
  ConnectionProfile? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => PostgresSourceDialog(existing: existing),
);

class PostgresSourceDialog extends ConsumerStatefulWidget {
  const PostgresSourceDialog({super.key, this.existing});

  final ConnectionProfile? existing;

  @override
  ConsumerState<PostgresSourceDialog> createState() =>
      _PostgresSourceDialogState();
}

class _PostgresSourceDialogState extends ConsumerState<PostgresSourceDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _host = TextEditingController(
    text: widget.existing?.host ?? 'localhost',
  );
  late final _port = TextEditingController(
    text: '${widget.existing?.port ?? 5432}',
  );
  late final _database = TextEditingController(
    text: widget.existing?.database ?? 'postgres',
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
    final missing = [
      if (host.isEmpty) 'host',
      if (port == null) 'port',
      if (database.isEmpty) 'database',
      if (user.isEmpty) 'user',
    ];
    if (missing.isNotEmpty) {
      setState(() => _status = (false, 'Fill in: ${missing.join(', ')}'));
      return null;
    }
    final name = _name.text.trim();
    final schema = _schema.text.trim();
    return ConnectionProfile(
      id: widget.existing?.id ?? 'pg:${DateTime.now().microsecondsSinceEpoch}',
      name: name.isEmpty ? '$user@$host/$database' : name,
      driver: DriverKind.postgres,
      host: host,
      port: port,
      database: database,
      user: user,
      sslMode: _sslMode,
      searchPath: schema.isEmpty ? null : schema,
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
      final version = await queryAll(connection, 'SHOW server_version');
      _status = (true, 'Connected · PostgreSQL ${version.format(0, 0)}');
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
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = (false, 'Could not save the password in the keyring: $e');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _status;
    return AlertDialog(
      title: Text(
        _editing ? 'Edit PostgreSQL source' : 'New PostgreSQL source',
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(_name, 'Name', hint: 'user@host/database'),
            Row(
              children: [
                Expanded(flex: 3, child: _field(_host, 'Host')),
                const SizedBox(width: 12),
                Expanded(child: _field(_port, 'Port')),
              ],
            ),
            _field(_database, 'Database'),
            Row(
              children: [
                Expanded(child: _field(_user, 'User')),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    _password,
                    'Password',
                    obscure: true,
                    hint: _editing ? 'unchanged' : null,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _field(_schema, 'Default schema', hint: 'public'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<SslMode>(
                    initialValue: _sslMode,
                    decoration: const InputDecoration(labelText: 'TLS'),
                    items: [
                      for (final mode in SslMode.values)
                        DropdownMenuItem(value: mode, child: Text(mode.label)),
                    ],
                    onChanged: (m) => setState(() => _sslMode = m!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'The password is kept in the desktop keyring.',
              style: theme.textTheme.bodySmall,
            ),
            if (status != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                status.$2,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: status.$1
                      ? Colors.green.shade600
                      : theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : _test,
          child: const Text('Test connection'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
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
