import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../state/profiles.dart';
import '../../state/schema_providers.dart';
import '../../state/workspace.dart';
import '../settings/settings_dialog.dart';
import 'schema_picker.dart';
import 'server_source_dialog.dart';

/// The database tree: saved data sources, their tables and views, and
/// each table's columns and indexes, loaded as nodes are expanded.
class ExplorerPanel extends ConsumerStatefulWidget {
  const ExplorerPanel({super.key, required this.onOpenFile});

  /// Asks for a database file to add (Ctrl+O).
  final VoidCallback onOpenFile;

  @override
  ConsumerState<ExplorerPanel> createState() => _ExplorerPanelState();
}

class _ExplorerPanelState extends ConsumerState<ExplorerPanel> {
  final Set<String> _expanded = {};
  String? _selected;
  ({String key, Duration time})? _lastDown;

  void _toggle(String key) => setState(() {
    if (!_expanded.remove(key)) _expanded.add(key);
  });

  /// Selects [key]; a second click soon after counts as a double click.
  void _press(String key, PointerDownEvent event, VoidCallback onDouble) {
    if (event.buttons != kPrimaryButton) return;
    final last = _lastDown;
    if (last != null &&
        last.key == key &&
        event.timeStamp - last.time < kDoubleTapTimeout) {
      _lastDown = null;
      onDouble();
    } else {
      _lastDown = (key: key, time: event.timeStamp);
    }
    setState(() => _selected = key);
  }

  Future<void> _profileMenu(Offset at, ConnectionProfile profile) async {
    final choice = await _showMenu(at, [
      for (final action in _ProfileAction.values)
        if (action != _ProfileAction.edit || profile.driver.isServer) action,
    ]);
    if (!mounted) return;
    switch (choice) {
      case null:
        break;
      case _ProfileAction.edit:
        await showServerSourceDialog(
          context,
          driver: profile.driver,
          existing: profile,
        );
      case _ProfileAction.console:
        ref.read(workspaceProvider.notifier).openConsole(profile);
      case _ProfileAction.refresh:
        ref.invalidate(schemaConnectionProvider(profile.id));
      case _ProfileAction.rename:
        final name = await _askName(profile.name);
        if (name != null) {
          ref.read(profilesProvider.notifier).rename(profile.id, name);
        }
      case _ProfileAction.remove:
        ref.read(profilesProvider.notifier).remove(profile.id);
    }
  }

  Future<void> _objectMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject object,
  ) async {
    final choice = await _showMenu(at, _ObjectAction.values);
    if (!mounted) return;
    final workspace = ref.read(workspaceProvider.notifier);
    switch (choice) {
      case null:
        break;
      case _ObjectAction.data:
        workspace.openTable(profile, object.name, schema: object.schema);
      case _ObjectAction.console:
        workspace.openConsole(profile);
    }
  }

  Future<T?> _showMenu<T extends _MenuAction>(Offset at, List<T> items) {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    return showMenu<T>(
      context: context,
      position: RelativeRect.fromRect(
        at & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        for (final item in items)
          PopupMenuItem(value: item, height: 32, child: Text(item.label)),
      ],
    );
  }

  Future<String?> _askName(String current) {
    final controller = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename data source'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Rename'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(profilesProvider);
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (final profile in profiles) {
      _addProfile(rows, profile);
    }
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: SizedBox(
              height: 36,
              child: Row(
                children: [
                  Text('Database', style: theme.textTheme.titleSmall),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Settings (Ctrl+Alt+S)',
                    iconSize: 18,
                    onPressed: () => showSettingsDialog(context),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                  PopupMenuButton<DriverKind>(
                    tooltip: 'Add a data source',
                    iconSize: 18,
                    icon: const Icon(Icons.add),
                    onSelected: (driver) => driver.isServer
                        ? showServerSourceDialog(context, driver: driver)
                        : widget.onOpenFile(),
                    itemBuilder: (_) => [
                      for (final driver in DriverKind.values)
                        PopupMenuItem(
                          value: driver,
                          height: 32,
                          child: Text(
                            driver.isServer
                                ? '${driver.label}…'
                                : '${driver.label} file…  (Ctrl+O)',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: profiles.isEmpty
                ? Center(
                    child: TextButton(
                      onPressed: widget.onOpenFile,
                      child: const Text('Open a SQLite file…'),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: rows,
                  ),
          ),
        ],
      ),
    );
  }

  void _addProfile(List<Widget> rows, ConnectionProfile profile) {
    final key = 'p:${profile.id}';
    final expanded = _expanded.contains(key);
    // Schemas are read over the profile's schema connection, so only an
    // expanded profile knows them.
    final schemas = expanded ? ref.watch(schemasProvider(profile.id)) : null;
    final choices = switch (schemas) {
      AsyncData(:final value) => profile.schemaChoices(value),
      _ => null,
    };
    final visible = choices == null ? null : profile.visibleSchemas(choices);
    rows.add(
      _TreeRow(
        level: 0,
        expanded: expanded,
        icon: profile.driver.isServer
            ? Icons.dns_outlined
            : Icons.storage_outlined,
        label: profile.name,
        trailing: choices == null || choices.isEmpty
            ? null
            : _SchemaCount(
                profile: profile,
                shown: visible!.length,
                choices: choices,
              ),
        detail: profile.description,
        selected: _selected == key,
        onToggle: () => _toggle(key),
        onPointerDown: (e) => _press(
          key,
          e,
          () => ref.read(workspaceProvider.notifier).openConsole(profile),
        ),
        onSecondaryTap: (at) => _profileMenu(at, profile),
      ),
    );
    if (!expanded) return;

    switch (schemas) {
      case AsyncData() when choices!.isEmpty:
        _addObjects(rows, profile, null, 1);
      case AsyncData():
        for (final schema in visible!) {
          final schemaKey = '$key/s:$schema';
          final schemaExpanded = _expanded.contains(schemaKey);
          rows.add(
            _TreeRow(
              level: 1,
              expanded: schemaExpanded,
              icon: Icons.account_tree_outlined,
              label: schema,
              detail: schema == profile.defaultSchema ? 'default' : null,
              selected: _selected == schemaKey,
              onToggle: () => _toggle(schemaKey),
              onPointerDown: (e) =>
                  _press(schemaKey, e, () => _toggle(schemaKey)),
            ),
          );
          if (schemaExpanded) _addObjects(rows, profile, schema, 2);
        }
      case AsyncError(:final error):
        rows.add(_message(1, '$error', isError: true));
      default:
        rows.add(_message(1, 'Loading…'));
    }
  }

  void _addObjects(
    List<Widget> rows,
    ConnectionProfile profile,
    String? schema,
    int level,
  ) {
    final objects = ref.watch(
      schemaObjectsProvider((profileId: profile.id, schema: schema)),
    );
    switch (objects) {
      case AsyncData(:final value):
        for (final (kind, label) in const [
          (SchemaObjectKind.table, 'tables'),
          (SchemaObjectKind.view, 'views'),
          (SchemaObjectKind.routine, 'routines'),
        ]) {
          final group = [
            for (final o in value)
              if (o.kind == kind) o,
          ];
          if (group.isNotEmpty) {
            _addGroup(rows, profile, schema, label, group, level);
          }
        }
        if (value.isEmpty) rows.add(_message(level, 'No tables'));
      case AsyncError(:final error):
        rows.add(_message(level, '$error', isError: true));
      default:
        rows.add(_message(level, 'Loading…'));
    }
  }

  /// A folder of one kind of object; only kinds the schema has get one.
  void _addGroup(
    List<Widget> rows,
    ConnectionProfile profile,
    String? schema,
    String label,
    List<SchemaObject> objects,
    int level,
  ) {
    final key = 'g:${profile.id}/$schema/$label';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
        level: level,
        expanded: expanded,
        icon: Icons.folder_outlined,
        label: label,
        detail: '${objects.length}',
        selected: _selected == key,
        onToggle: () => _toggle(key),
        onPointerDown: (e) => _press(key, e, () => _toggle(key)),
      ),
    );
    if (!expanded) return;
    for (final object in objects) {
      if (object.kind == SchemaObjectKind.routine) {
        _addRoutine(rows, profile, object, level + 1);
      } else {
        _addObject(rows, profile, object, level + 1);
      }
    }
  }

  void _addRoutine(
    List<Widget> rows,
    ConnectionProfile profile,
    SchemaObject routine,
    int level,
  ) {
    final key =
        'r:${profile.id}/${routine.schema}/${routine.name}${routine.detail}';
    rows.add(
      _TreeRow(
        level: level,
        icon: Icons.functions,
        label: routine.name,
        detail: routine.detail,
        selected: _selected == key,
        onPointerDown: (e) => _press(key, e, () {}),
      ),
    );
  }

  void _addObject(
    List<Widget> rows,
    ConnectionProfile profile,
    SchemaObject object,
    int level,
  ) {
    final key = 't:${profile.id}/${object.schema}/${object.name}';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
        level: level,
        expanded: expanded,
        icon: object.kind == SchemaObjectKind.view
            ? Icons.visibility_outlined
            : Icons.table_chart_outlined,
        label: object.name,
        selected: _selected == key,
        onToggle: () => _toggle(key),
        onPointerDown: (e) => _press(
          key,
          e,
          () => ref
              .read(workspaceProvider.notifier)
              .openTable(profile, object.name, schema: object.schema),
        ),
        onSecondaryTap: (at) => _objectMenu(at, profile, object),
      ),
    );
    if (!expanded) return;

    final details = ref.watch(
      tableDetailsProvider((
        profileId: profile.id,
        schema: object.schema,
        table: object.name,
      )),
    );
    switch (details) {
      case AsyncData(:final value):
        for (final column in value.columns) {
          final columnKey = '$key/c:${column.name}';
          rows.add(
            _TreeRow(
              level: level + 1,
              icon: column.isPrimaryKey
                  ? Icons.key
                  : Icons.view_column_outlined,
              label: column.name,
              detail: [
                if (column.declaredType.isNotEmpty) column.declaredType,
                if (column.notNull) 'not null',
              ].join(' '),
              selected: _selected == columnKey,
              onPointerDown: (e) => _press(columnKey, e, () {}),
            ),
          );
        }
        if (value.indexes.isNotEmpty) {
          _addIndexes(rows, key, value.indexes, level + 1);
        }
      case AsyncError(:final error):
        rows.add(_message(level + 1, '$error', isError: true));
      default:
        rows.add(_message(level + 1, 'Loading…'));
    }
  }

  void _addIndexes(
    List<Widget> rows,
    String tableKey,
    List<IndexInfo> indexes,
    int level,
  ) {
    final key = '$tableKey/indexes';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
        level: level,
        expanded: expanded,
        icon: Icons.folder_outlined,
        label: 'indexes',
        detail: '${indexes.length}',
        selected: _selected == key,
        onToggle: () => _toggle(key),
        onPointerDown: (e) => _press(key, e, () => _toggle(key)),
      ),
    );
    if (!expanded) return;
    for (final index in indexes) {
      final indexKey = '$key/${index.name}';
      rows.add(
        _TreeRow(
          level: level + 1,
          icon: Icons.bolt_outlined,
          label: index.name,
          detail:
              '(${index.columns.join(', ')})${index.unique ? ' unique' : ''}',
          selected: _selected == indexKey,
          onPointerDown: (e) => _press(indexKey, e, () {}),
        ),
      );
    }
  }

  Widget _message(int level, String text, {bool isError = false}) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: 12.0 + level * 16 + 20, top: 4, bottom: 4),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: isError ? theme.colorScheme.error : null,
        ),
      ),
    );
  }
}

class _TreeRow extends StatelessWidget {
  const _TreeRow({
    required this.level,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPointerDown,
    this.expanded,
    this.detail,
    this.trailing,
    this.onToggle,
    this.onSecondaryTap,
  });

  final int level;

  /// Null for a leaf.
  final bool? expanded;
  final IconData icon;
  final String label;
  final String? detail;

  /// Shown right after the label.
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onToggle;
  final void Function(PointerDownEvent event) onPointerDown;
  final void Function(Offset globalPosition)? onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final expanded = this.expanded;
    return Listener(
      onPointerDown: onPointerDown,
      child: GestureDetector(
        onSecondaryTapDown: onSecondaryTap == null
            ? null
            : (d) => onSecondaryTap!(d.globalPosition),
        child: Container(
          height: 24,
          color: selected ? colors.primary.withValues(alpha: 0.16) : null,
          padding: EdgeInsets.only(left: 4.0 + level * 16),
          child: Row(
            children: [
              SizedBox(
                width: 20,
                child: expanded == null
                    ? null
                    : GestureDetector(
                        onTap: onToggle,
                        child: Icon(
                          expanded ? Icons.expand_more : Icons.chevron_right,
                          size: 16,
                        ),
                      ),
              ),
              Icon(icon, size: 15, color: colors.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              if (detail != null && detail!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.outline,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "shown of all" schemas next to a data source; a click opens the picker.
class _SchemaCount extends StatelessWidget {
  const _SchemaCount({
    required this.profile,
    required this.shown,
    required this.choices,
  });

  final ConnectionProfile profile;
  final int shown;
  final List<String> choices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: 'Choose the ${profile.driver.schemaNoun} to show',
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => showSchemaPicker(
          context,
          profileId: profile.id,
          choices: choices,
          noun: profile.driver.schemaNoun,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            '$shown of ${choices.length}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// An item of a context menu.
abstract interface class _MenuAction {
  String get label;
}

enum _ProfileAction implements _MenuAction {
  console('Open console'),
  refresh('Refresh'),
  edit('Edit…'),
  rename('Rename…'),
  remove('Remove');

  const _ProfileAction(this.label);

  @override
  final String label;
}

enum _ObjectAction implements _MenuAction {
  data('Open data'),
  console('Open console');

  const _ObjectAction(this.label);

  @override
  final String label;
}
