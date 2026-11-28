import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/fuzzy_match.dart';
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

  /// The tree takes the keyboard when clicked: arrows move through it.
  final _focus = FocusNode(debugLabel: 'database tree');
  final _scroll = ScrollController();

  /// The rows of the last build, in order: [_TreeRow]s and messages.
  List<Widget> _rows = const [];

  /// A node expanded from the keyboard, whose first child is selected as
  /// soon as it is loaded.
  String? _descendInto;

  /// What the user typed into the tree: shown rows whose names match it
  /// loosely ([fuzzyMatch]) are highlighted, and up and down go from one
  /// to the next. Empty when not searching.
  String _query = '';

  static const _rowHeight = 24.0;
  static const _listPadding = 4.0;

  @override
  void dispose() {
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toggle(String key) => setState(() {
    if (_expanded.contains(key)) {
      _collapse(key);
    } else {
      _expanded.add(key);
    }
  });

  /// Closes [key] and everything open inside it, so that opening it again
  /// shows only its children. A node's key starts with its parent's.
  void _collapse(String key) =>
      _expanded.removeWhere((k) => k == key || k.startsWith('$key/'));

  /// Selects [row]; a second click soon after counts as a double click.
  void _press(_TreeRow row, PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    final last = _lastDown;
    if (last != null &&
        last.key == row.nodeKey &&
        event.timeStamp - last.time < kDoubleTapTimeout) {
      _lastDown = null;
      _open(row);
    } else {
      _lastDown = (key: row.nodeKey, time: event.timeStamp);
    }
    setState(() => _selected = row.nodeKey);
  }

  /// Double click or Enter: the row's action, or else opening or closing it.
  void _open(_TreeRow row) {
    if (row.onOpen != null) {
      row.onOpen!();
    } else if (row.expanded != null) {
      _toggle(row.nodeKey);
    }
  }

  int get _selectedIndex =>
      _rows.indexWhere((r) => r is _TreeRow && r.nodeKey == _selected);

  /// The first node from [from] in [step] direction, or null.
  int? _nodeFrom(int from, int step) {
    for (var i = from; i >= 0 && i < _rows.length; i += step) {
      if (_rows[i] is _TreeRow) return i;
    }
    return null;
  }

  bool _matches(int index) {
    final row = _rows[index];
    return row is _TreeRow && fuzzyMatch(_query, row.label) != null;
  }

  /// The first match from [from] in [step] direction, or null.
  int? _matchFrom(int from, int step) {
    for (var i = from; i >= 0 && i < _rows.length; i += step) {
      if (_matches(i)) return i;
    }
    return null;
  }

  /// Sets the query and selects the nearest match from the selection on,
  /// or before it when none follows.
  void _search(String query) {
    setState(() => _query = query);
    if (query.isEmpty) return;
    final from = _selectedIndex < 0 ? 0 : _selectedIndex;
    _select(_matchFrom(from, 1) ?? _matchFrom(from, -1));
  }

  void _select(int? index) {
    if (index == null) return;
    setState(() => _selected = (_rows[index] as _TreeRow).nodeKey);
    _reveal(index);
  }

  /// Scrolls the list just enough to show row [index].
  void _reveal(int index) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final top = _listPadding + index * _rowHeight;
    final bottom = top + _rowHeight;
    if (top < position.pixels) {
      _scroll.jumpTo(top - _listPadding);
    } else if (bottom > position.pixels + position.viewportDimension) {
      _scroll.jumpTo(
        (bottom + _listPadding - position.viewportDimension).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    }
  }

  /// Up and down move through the rows; left closes a node and goes to its
  /// parent; right opens a node and goes into it, or on a leaf goes on to
  /// the next row; Enter does what a double click does.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    // With a modifier they are the window's commands (Alt+arrows switch
    // tabs).
    if (event is! KeyDownEvent && event is! KeyRepeatEvent ||
        keyboard.isAltPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    final index = _selectedIndex;
    final row = index < 0 ? null : _rows[index] as _TreeRow;
    final character = event.character;
    final searching = _query.isNotEmpty;
    if (character != null &&
        character.isNotEmpty &&
        character.codeUnitAt(0) >= 0x20 &&
        character.codeUnitAt(0) != 0x7F) {
      _search(_query + character);
      return KeyEventResult.handled;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.backspace when searching:
        _search(_query.substring(0, _query.length - 1));
      case LogicalKeyboardKey.escape when searching:
        setState(() => _query = '');
      case LogicalKeyboardKey.arrowDown when searching:
        _select(_matchFrom(index + 1, 1));
      case LogicalKeyboardKey.arrowUp when searching:
        _select(index < 0 ? null : _matchFrom(index - 1, -1));
      case LogicalKeyboardKey.arrowDown:
        _select(row == null ? _nodeFrom(0, 1) : _nodeFrom(index + 1, 1));
      case LogicalKeyboardKey.arrowUp:
        _select(row == null ? _nodeFrom(0, 1) : _nodeFrom(index - 1, -1));
      case LogicalKeyboardKey.arrowLeft when row != null:
        if (row.expanded ?? false) _collapse(row.nodeKey);
        var parent = index - 1;
        while (parent >= 0 &&
            (_rows[parent] is! _TreeRow ||
                (_rows[parent] as _TreeRow).level >= row.level)) {
          parent--;
        }
        if (parent >= 0) {
          _select(parent);
        } else {
          setState(() {});
        }
      case LogicalKeyboardKey.arrowRight when row != null:
        switch (row.expanded) {
          case null:
            _select(_nodeFrom(index + 1, 1));
          case false:
            setState(() {
              _expanded.add(row.nodeKey);
              _descendInto = row.nodeKey;
            });
          case true:
            final next = _nodeFrom(index + 1, 1);
            if (next != null && (_rows[next] as _TreeRow).level > row.level) {
              _select(next);
            }
        }
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when row != null:
        _open(row);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// Selects the first child of [_descendInto] once it has one; gives up
  /// when the node turns out empty.
  void _descendWhenLoaded() {
    final key = _descendInto;
    if (key == null) return;
    final index = _rows.indexWhere((r) => r is _TreeRow && r.nodeKey == key);
    if (index < 0 || index + 1 >= _rows.length) {
      _descendInto = null;
      return;
    }
    final next = _rows[index + 1];
    if (next is! _TreeRow) return; // still loading
    _descendInto = null;
    if (next.level > (_rows[index] as _TreeRow).level) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _select(index + 1);
      });
    }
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
    _rows = rows;
    _descendWhenLoaded();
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
                : Focus(
                    focusNode: _focus,
                    onKeyEvent: _onKey,
                    // A search lasts while the tree has the keyboard.
                    onFocusChange: (focused) => setState(() {
                      if (!focused) _query = '';
                    }),
                    child: Listener(
                      // A click anywhere in the tree takes the keyboard. On
                      // release: on press the editor still drops its focus,
                      // which would undo the request.
                      onPointerUp: (_) => _focus.requestFocus(),
                      child: _TreeScope(
                        selected: _selected,
                        focused: _focus.hasFocus,
                        query: _query,
                        onPress: _press,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_query.isNotEmpty)
                              _SearchBar(
                                query: _query,
                                matches: [
                                  for (var i = 0; i < rows.length; i++)
                                    if (_matches(i)) i,
                                ].length,
                              ),
                            Expanded(
                              child: ListView(
                                controller: _scroll,
                                itemExtent: _rowHeight,
                                padding: const EdgeInsets.symmetric(
                                  vertical: _listPadding,
                                ),
                                children: rows,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _addProfile(List<Widget> rows, ConnectionProfile profile) {
    final key = 'p:${_segment(profile.id)}';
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
        nodeKey: key,
        onToggle: () => _toggle(key),
        onOpen: () => ref.read(workspaceProvider.notifier).openConsole(profile),
        onSecondaryTap: (at) => _profileMenu(at, profile),
      ),
    );
    if (!expanded) return;

    switch (schemas) {
      case AsyncData() when choices!.isEmpty:
        _addObjects(rows, key, profile, null, 1);
      case AsyncData():
        for (final schema in visible!) {
          final schemaKey = '$key/s:${_segment(schema)}';
          final schemaExpanded = _expanded.contains(schemaKey);
          rows.add(
            _TreeRow(
              level: 1,
              expanded: schemaExpanded,
              icon: Icons.account_tree_outlined,
              label: schema,
              detail: schema == profile.defaultSchema ? 'default' : null,
              nodeKey: schemaKey,
              onToggle: () => _toggle(schemaKey),
            ),
          );
          if (schemaExpanded) {
            _addObjects(rows, schemaKey, profile, schema, 2);
          }
        }
      case AsyncError(:final error):
        rows.add(_message(1, '$error', isError: true));
      default:
        rows.add(_message(1, 'Loading…'));
    }
  }

  void _addObjects(
    List<Widget> rows,
    String parent,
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
            _addGroup(rows, parent, profile, label, group, level);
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
    String parent,
    ConnectionProfile profile,
    String label,
    List<SchemaObject> objects,
    int level,
  ) {
    final key = '$parent/g:$label';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
        level: level,
        expanded: expanded,
        icon: Icons.folder_outlined,
        label: label,
        detail: '${objects.length}',
        nodeKey: key,
        onToggle: () => _toggle(key),
      ),
    );
    if (!expanded) return;
    for (final object in objects) {
      if (object.kind == SchemaObjectKind.routine) {
        _addRoutine(rows, key, object, level + 1);
      } else {
        _addObject(rows, key, profile, object, level + 1);
      }
    }
  }

  void _addRoutine(
    List<Widget> rows,
    String parent,
    SchemaObject routine,
    int level,
  ) {
    final key = '$parent/r:${_segment('${routine.name} ${routine.detail}')}';
    rows.add(
      _TreeRow(
        level: level,
        icon: Icons.functions,
        label: routine.name,
        detail: routine.detail,
        nodeKey: key,
      ),
    );
  }

  void _addObject(
    List<Widget> rows,
    String parent,
    ConnectionProfile profile,
    SchemaObject object,
    int level,
  ) {
    final key = '$parent/t:${_segment(object.name)}';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
        level: level,
        expanded: expanded,
        icon: object.kind == SchemaObjectKind.view
            ? Icons.visibility_outlined
            : Icons.table_chart_outlined,
        label: object.name,
        nodeKey: key,
        onToggle: () => _toggle(key),
        onOpen: () => ref
            .read(workspaceProvider.notifier)
            .openTable(profile, object.name, schema: object.schema),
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
          final columnKey = '$key/c:${_segment(column.name)}';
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
              nodeKey: columnKey,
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
        nodeKey: key,
        onToggle: () => _toggle(key),
      ),
    );
    if (!expanded) return;
    for (final index in indexes) {
      final indexKey = '$key/i:${_segment(index.name)}';
      rows.add(
        _TreeRow(
          level: level + 1,
          icon: Icons.bolt_outlined,
          label: index.name,
          detail:
              '(${index.columns.join(', ')})${index.unique ? ' unique' : ''}',
          nodeKey: indexKey,
        ),
      );
    }
  }

  /// A line that is not a node: loading, empty or an error. One row high,
  /// like the nodes; an error too long for it shows whole in a tooltip.
  Widget _message(int level, String text, {bool isError = false}) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: 12.0 + level * 16 + 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Tooltip(
          message: isError ? text : '',
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: isError ? theme.colorScheme.error : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// The tree's selection and focus, and its handler of clicks on rows.
class _TreeScope extends InheritedWidget {
  const _TreeScope({
    required this.selected,
    required this.focused,
    required this.query,
    required this.onPress,
    required super.child,
  });

  final String? selected;
  final bool focused;

  /// The search typed into the tree; matching letters are highlighted.
  final String query;
  final void Function(_TreeRow row, PointerDownEvent event) onPress;

  static _TreeScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TreeScope>()!;

  @override
  bool updateShouldNotify(_TreeScope old) =>
      old.selected != selected || old.focused != focused || old.query != query;
}

class _TreeRow extends StatelessWidget {
  const _TreeRow({
    required this.nodeKey,
    required this.level,
    required this.icon,
    required this.label,
    this.onOpen,
    this.expanded,
    this.detail,
    this.trailing,
    this.onToggle,
    this.onSecondaryTap,
  });

  /// Identifies the node across rebuilds, for the selection.
  final String nodeKey;
  final int level;

  /// Null for a leaf.
  final bool? expanded;
  final IconData icon;
  final String label;
  final String? detail;

  /// Shown right after the label.
  final Widget? trailing;
  final VoidCallback? onToggle;

  /// What a double click or Enter does; without it they open or close the
  /// node.
  final VoidCallback? onOpen;
  final void Function(Offset globalPosition)? onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final expanded = this.expanded;
    final scope = _TreeScope.of(context);
    final selected = scope.selected == nodeKey;
    return Listener(
      onPointerDown: (e) => scope.onPress(this, e),
      child: GestureDetector(
        onSecondaryTapDown: onSecondaryTap == null
            ? null
            : (d) => onSecondaryTap!(d.globalPosition),
        child: Container(
          height: 24,
          // Dimmer while another part of the window has the keyboard.
          color: !selected
              ? null
              : scope.focused
              ? colors.primary.withValues(alpha: 0.16)
              : colors.onSurface.withValues(alpha: 0.08),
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
                child: Text.rich(
                  _highlighted(
                    label,
                    scope.query.isEmpty ? null : fuzzyMatch(scope.query, label),
                    colors,
                  ),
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

/// [text] with the letters at [positions] marked, as a search shows them.
TextSpan _highlighted(String text, List<int>? positions, ColorScheme colors) {
  if (positions == null || positions.isEmpty) return TextSpan(text: text);
  final marked = TextStyle(
    backgroundColor: colors.tertiaryContainer,
    color: colors.onTertiaryContainer,
  );
  final at = positions.toSet();
  final spans = <TextSpan>[];
  var start = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || at.contains(i) != at.contains(start)) {
      spans.add(
        TextSpan(
          text: text.substring(start, i),
          style: at.contains(start) ? marked : null,
        ),
      );
      start = i;
    }
  }
  return TextSpan(children: spans);
}

/// The search typed into the tree, over its rows.
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.query, required this.matches});

  final String query;
  final int matches;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: colors.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              query,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Text(
            matches == 0
                ? 'No matches'
                : matches == 1
                ? '1 match'
                : '$matches matches',
            style: theme.textTheme.bodySmall?.copyWith(
              color: matches == 0 ? colors.error : colors.outline,
            ),
          ),
        ],
      ),
    );
  }
}

/// A name as one part of a node key: a slash in it would make the node
/// look like a child of another.
String _segment(String name) => Uri.encodeComponent(name);
