import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/pinned_tables.dart';
import '../../state/profiles.dart';
import '../../state/query_tab.dart';
import '../../state/requests.dart';
import '../../state/schema_providers.dart';
import '../../state/session.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import '../structure/structure_view.dart';
import 'object_change_dialog.dart';
import 'schema_picker.dart';
import 'server_source_dialog.dart';
import 'source_color.dart';

/// The database tree: saved data sources, their tables and views, and
/// each table's columns and indexes, loaded as nodes are expanded.
class const ExplorerPanel({
  super.key,

  /// Asks for a database file to add (Ctrl+O).
  required final VoidCallback onOpenFile,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ExplorerPanel> createState() => _ExplorerPanelState();
}

class _ExplorerPanelState() extends ConsumerState<ExplorerPanel> {
  final Set<String> _expanded = {};
  String? _selected;

  /// The other nodes selected with Ctrl+click, all of [_selected]'s sort.
  Set<String> _alsoSelected = const {};

  /// What the nodes of the last build that can be selected together stand
  /// for, in their order.
  final _selectable = <String, _Selectable>{};

  final _tree = GlobalKey<TreeViewState>();
  final _scroll = GlidingScrollController();
  final _treeFocus = FocusNode(debugLabel: 'tree');

  /// The button that adds the first data source, in place of the tree.
  final _openFileFocus = FocusNode(debugLabel: 'open database file');

  /// Every row of the last build, in order: [TreeNode]s and messages.
  List<TreeLine> _rows = const [];

  /// The open nodes, the selection and the scroll are those of the last
  /// session (`docs/architecture/003-state.md#session`).
  late final TreeSessionStore _session = ref.read(treeSessionProvider);

  /// The scroll of the last session, until it is reached: the rows above
  /// it load one level at a time. Null once reached, and as soon as the
  /// user moves through the tree.
  TreeSession? _pendingScroll;

  @override
  void initState() {
    super.initState();
    final saved = _session.load();
    final roots = {
      for (final profile in ref.read(profilesProvider)) _profileKey(profile),
    };
    // Nodes of data sources removed since are forgotten.
    _expanded.addAll(
      saved.expanded.where((key) => roots.contains(key.split('/').first)),
    );
    _selected = saved.selected;
    if (saved.pixels > 0) _pendingScroll = saved;
    _scroll.addListener(_saveSession);
  }

  @override
  void dispose() {
    // The write reads the scroll position, which goes now.
    _session.flush();
    _scroll.dispose();
    _treeFocus.dispose();
    _openFileFocus.dispose();
    super.dispose();
  }

  /// A command gives the tree the keyboard, showing it first.
  void _enter() {
    final profiles = ref.read(profilesProvider);
    if (profiles.isEmpty) {
      _openFileFocus.requestFocus();
      return;
    }
    // The selection shows that the tree has the keyboard.
    if (!_rows.any((r) => r is TreeNode && r.nodeKey == _selected)) {
      setState(() {
        _selected = _profileKey(profiles.first);
        _alsoSelected = const {};
      });
    }
    _treeFocus.requestFocus();
  }

  void _saveSession() => _session.schedule(_currentSession);

  TreeSession _currentSession() {
    final pending = _pendingScroll;
    final pixels = _scroll.hasClients ? _scroll.position.pixels : 0.0;
    final top = pending == null ? _tree.currentState?.topNode() : null;
    return TreeSession(
      expanded: {..._expanded},
      selected: _selected,
      topKey: pending != null ? pending.topKey : top?.key,
      topOffset: pending?.topOffset ?? top?.offset ?? 0,
      pixels: pending?.pixels ?? pixels,
    );
  }

  /// Scrolls to [_pendingScroll] as far as the loaded rows allow; it is
  /// reached when nothing above its row is loading any more and the list
  /// is long enough, or when nothing loads and its row is gone.
  void _restoreScroll() {
    final pending = _pendingScroll;
    final tree = _tree.currentState;
    if (pending == null || !mounted || tree == null || !_scroll.hasClients) {
      return;
    }
    final anchorTop = pending.topKey == null
        ? null
        : tree.topOf(pending.topKey!);
    final anchor = anchorTop == null
        ? -1
        : _rows.indexWhere((r) => r is TreeNode && r.nodeKey == pending.topKey);
    bool loading(Iterable<TreeLine> rows) =>
        rows.any((r) => r is TreeMessage && r.isLoading);
    final target = anchorTop == null
        ? pending.pixels
        : anchorTop + pending.topOffset;
    final position = _scroll.position;
    _scroll.jumpTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
    final reached = anchor < 0
        ? !loading(_rows)
        : !loading(_rows.take(anchor)) &&
              (target <= position.maxScrollExtent || !loading(_rows));
    if (reached) _pendingScroll = null;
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
  /// What was selected inside is out of sight, so a menu must not act on it.
  void _collapse(String key) {
    _expanded.removeWhere((k) => k == key || k.startsWith('$key/'));
    _alsoSelected = {
      for (final k in _alsoSelected)
        if (!k.startsWith('$key/')) k,
    };
  }

  /// Adds the node [key] to the selection, or takes it out. One that no
  /// menu could act on together with the others starts a new selection.
  void _toggleSelected(String key) => setState(() {
    final item = _selectable[key];
    final selected = _selectable[_selected];
    if (item == null || selected == null || !item.goesWith(selected)) {
      _selected = key;
      _alsoSelected = const {};
    } else if (_alsoSelected.contains(key)) {
      _alsoSelected = {..._alsoSelected}..remove(key);
    } else if (key != _selected) {
      _alsoSelected = {..._alsoSelected, _selected!};
      _selected = key;
    } else if (_alsoSelected.isNotEmpty) {
      _selected = _alsoSelected.last;
      _alsoSelected = {..._alsoSelected}..remove(_selected);
    }
  });

  /// Opens the menu for the node [key], or for all the selected ones when
  /// it is among several.
  Future<void> _menu(Offset at, String key) {
    final keys = {?_selected, ..._alsoSelected};
    final items = [
      for (final MapEntry(key: k, value: item) in _selectable.entries)
        if (keys.contains(key) ? keys.contains(k) : k == key) item,
    ];
    return switch (items) {
      [_SelectableSource(:final profile)] => _profileMenu(at, profile),
      [_SelectableObject(:final profile, :final object)] => _objectMenu(
        at,
        profile,
        object,
      ),
      [_SelectableSource(), ...] => _profilesMenu(at, [
        for (final item in items.whereType<_SelectableSource>()) item.profile,
      ]),
      [_SelectableSchema(:final profile), ...] => _schemasMenu(at, profile, [
        for (final item in items.whereType<_SelectableSchema>()) item.schema,
      ]),
      [_SelectableObject(:final profile), ...] => _objectsMenu(at, profile, [
        for (final item in items.whereType<_SelectableObject>()) item.object,
      ]),
      [] => Future.value(),
    };
  }

  Future<void> _profileMenu(Offset at, ConnectionProfile profile) async {
    final choice = await _showMenu<_ProfileMenuAction>(at, [
      for (final action in _ProfileAction.values) ...[
        if (action.shownFor(profile)) _choice(action),
        if (action == _ProfileAction.rename) _colourSubmenu([profile]),
      ],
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
        _goTo((w) => w.openConsole(profile));
      case _ProfileAction.rename:
        final name = await _askName(profile.name);
        if (name != null) {
          ref.read(profilesProvider.notifier).rename(profile.id, name);
        }
      case _ProfileAction() || _ColourAction():
        await _changeProfiles([profile], choice);
    }
  }

  /// The menu of several data sources.
  Future<void> _profilesMenu(
    Offset at,
    List<ConnectionProfile> profiles,
  ) async {
    final choice = await _showMenu<_ProfileMenuAction>(at, [
      _choice(_ProfileAction.refresh),
      _colourSubmenu(profiles),
      for (final action in const [
        _ProfileAction.makeReadOnly,
        _ProfileAction.allowChanges,
      ])
        if (profiles.any(action.shownFor)) _choice(action),
      _choice(_ProfileAction.remove),
    ]);
    if (mounted && choice != null) await _changeProfiles(profiles, choice);
  }

  /// Does [action], one that takes any number of data sources.
  Future<void> _changeProfiles(
    List<ConnectionProfile> profiles,
    _ProfileMenuAction action,
  ) async {
    final saved = ref.read(profilesProvider.notifier);
    switch (action) {
      case _ProfileAction.refresh:
        for (final profile in profiles) {
          ref.invalidate(schemaConnectionProvider(profile.id));
        }
      case _ProfileAction.makeReadOnly || _ProfileAction.allowChanges:
        for (final profile in profiles.where(
          (action as _ProfileAction).shownFor,
        )) {
          saved.setReadOnly(
            profile.id,
            readOnly: action == _ProfileAction.makeReadOnly,
          );
          // The tree reads again in the new mode.
          ref.invalidate(schemaConnectionProvider(profile.id));
        }
      case _ProfileAction.remove:
        await _removeProfiles(profiles);
      case _ColourAction(:final color):
        for (final profile in profiles) {
          saved.setColor(profile.id, color);
        }
      case _ProfileAction.console ||
          _ProfileAction.edit ||
          _ProfileAction.rename:
        throw ArgumentError.value(action, 'action', 'is for one data source');
    }
  }

  /// The colours to mark [profiles] with, each shown as a sample; the
  /// one they all have ticked.
  Choice<_ProfileMenuAction> _colourSubmenu(List<ConnectionProfile> profiles) {
    final l = context.l10n;
    return Choice.submenu(
      l.actionColour,
      leading: _menuIcon(Icons.palette_outlined),
      alsoMatches: englishStrings.actionColour,
      children: [
        for (final color in [null, ...SourceColor.values])
          Choice(
            _ColourAction(color),
            _ColourAction(color).label(l),
            alsoMatches: _ColourAction(color).label(englishStrings),
            leading: Icon(
              profiles.every((p) => p.color == color)
                  ? Icons.check_circle
                  : _ColourAction(color).icon,
              size: 16,
              color: color == null
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : sourceColor(context, color),
            ),
          ),
      ],
    );
  }

  Future<void> _removeProfiles(List<ConnectionProfile> profiles) {
    final l = context.l10n;
    final (title, warning) = switch (profiles) {
      [final profile] => (
        l.removeSourceTitle(profile.name),
        l.removeSourceWarning,
      ),
      _ => (l.removeSourcesTitle(profiles.length), l.removeSourcesWarning),
    };
    return showDialog<void>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: title,
        warning: warning,
        content: profiles.length == 1
            ? null
            : Text(profiles.map((p) => p.name).join('\n')),
        confirmLabel: l.actionRemove,
        onConfirm: () {
          for (final profile in profiles) {
            ref.read(profilesProvider.notifier).remove(profile.id);
            ref.read(pinnedTablesProvider.notifier).forget(profile.id);
          }
          Navigator.of(context).pop();
        },
      ),
    );
  }

  /// The menu of one or several schemas of [profile].
  Future<void> _schemasMenu(
    Offset at,
    ConnectionProfile profile,
    List<String> schemas,
  ) async {
    final choice = await _showMenu(at, [
      _choice(_SchemaAction.refresh),
      _choice(_SchemaAction.copyName),
      _choice(
        _SchemaAction.drop,
        startsGroup: true,
        locked: _readOnly(profile),
      ),
    ]);
    if (!mounted) return;
    switch (choice) {
      case null:
        break;
      case _SchemaAction.refresh:
        for (final schema in schemas) {
          _refresh.schema(profile.id, schema);
        }
      case _SchemaAction.copyName:
        await _copy(schemas.join('\n'));
      case _SchemaAction.drop:
        await showObjectChangeDialog(
          context,
          profile: profile,
          targets: [for (final schema in schemas) SchemaTarget(schema)],
          change: .drop,
        );
    }
  }

  /// The menu of a folder of [schema]'s objects.
  Future<void> _folderMenu(
    Offset at,
    ConnectionProfile profile,
    String? schema,
  ) async {
    final choice = await _showMenu(at, [_choice(_SchemaAction.refresh)]);
    if (!mounted || choice == null) return;
    _refresh.schema(profile.id, schema);
  }

  SchemaRefresh get _refresh => ref.read(schemaRefreshProvider.notifier);

  Future<void> _copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  Future<void> _copyDdl(
    ConnectionProfile profile,
    List<SchemaObject> objects,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final reader = await ref.read(schemaReaderProvider(profile.id).future);
      await _copy(
        [
          for (final object in objects)
            await reader.tableDdl(object.name, schema: object.schema),
        ].join('\n\n'),
      );
    } on Exception catch (e) {
      if (messenger.mounted) showAlert(messenger, .error, '$e');
    }
  }

  Future<void> _objectMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject object,
  ) async {
    final isTable = object.kind == .table;
    final locked = _readOnly(profile);
    final choice = await _showMenu<_ObjectMenuAction>(at, [
      if (isTable) _newSubmenu(locked: locked),
      _choice(_ObjectAction.data),
      if (isTable) ...[
        _choice(_ObjectAction.modify),
        _choice(_ObjectAction.rename, locked: locked),
      ],
      _choice(_ObjectAction.console),
      _choice(
        _isPinned(profile, object) ? _ObjectAction.unpin : _ObjectAction.pin,
      ),
      _copySubmenu(_CopyAction.values, startsGroup: true),
      _choice(_ObjectAction.refresh),
      if (isTable)
        _choice(_ObjectAction.truncate, startsGroup: true, locked: locked),
      _choice(_ObjectAction.drop, startsGroup: !isTable, locked: locked),
    ]);
    if (!mounted) return;
    void request(StructureRequest request) => _goTo(
      (w) => w.requestStructure(
        profile,
        object.name,
        request,
        schema: object.schema,
      ),
    );
    Future<void> change(ObjectChange change) => showObjectChangeDialog(
      context,
      profile: profile,
      targets: [ObjectTarget(object)],
      change: change,
    );
    switch (choice) {
      case null:
        break;
      case _ObjectAction.data:
        _goTo((w) => w.openTable(profile, object.name, schema: object.schema));
      case _ObjectAction.modify:
        _goTo(
          (w) => w.openStructure(profile, object.name, schema: object.schema),
        );
      case _ObjectAction.rename:
        request(const RenameStructureItem(null));
      case _ObjectAction.console:
        _goTo((w) => w.openConsole(profile, schema: object.schema));
      case _ObjectAction.pin || _ObjectAction.unpin:
        ref
            .read(pinnedTablesProvider.notifier)
            .toggle(profile.id, object.schema, object.name);
      case _ObjectAction.refresh:
        _refresh.table(profile.id, object);
      case _ObjectAction.truncate:
        await change(.truncate);
      case _ObjectAction.drop:
        await change(.drop);
      case _NewItemAction(:final kind):
        request(AddStructureItem(kind));
      case _CopyAction.name:
        await _copy(object.name);
      case _CopyAction.qualifiedName:
        await _copy(_qualifiedName(profile, object));
      case _CopyAction.ddl:
        await _copyDdl(profile, [object]);
    }
  }

  /// The menu of several tables and views of [profile].
  Future<void> _objectsMenu(
    Offset at,
    ConnectionProfile profile,
    List<SchemaObject> objects,
  ) async {
    final locked = _readOnly(profile);
    final onlyTables = objects.every((o) => o.kind == .table);
    final choice = await _showMenu<_ObjectMenuAction>(at, [
      _choice(_ObjectAction.data),
      _copySubmenu(_CopyAction.values, startsGroup: true),
      _choice(_ObjectAction.refresh),
      if (onlyTables)
        _choice(_ObjectAction.truncate, startsGroup: true, locked: locked),
      _choice(_ObjectAction.drop, startsGroup: !onlyTables, locked: locked),
    ]);
    if (!mounted) return;
    Future<void> change(ObjectChange change) => showObjectChangeDialog(
      context,
      profile: profile,
      targets: [for (final object in objects) ObjectTarget(object)],
      change: change,
    );
    switch (choice) {
      case null:
        break;
      case _ObjectAction.data:
        _goTo((w) {
          for (final object in objects) {
            w.openTable(profile, object.name, schema: object.schema);
          }
        });
      case _ObjectAction.refresh:
        for (final object in objects) {
          _refresh.table(profile.id, object);
        }
      case _ObjectAction.truncate:
        await change(.truncate);
      case _ObjectAction.drop:
        await change(.drop);
      case _CopyAction.name:
        await _copy(objects.map((o) => o.name).join('\n'));
      case _CopyAction.qualifiedName:
        await _copy(objects.map((o) => _qualifiedName(profile, o)).join('\n'));
      case _CopyAction.ddl:
        await _copyDdl(profile, objects);
      case _ObjectAction.modify ||
          _ObjectAction.rename ||
          _ObjectAction.console ||
          _ObjectAction.pin ||
          _ObjectAction.unpin ||
          _NewItemAction():
        throw ArgumentError.value(choice, 'choice', 'is for one table');
    }
  }

  /// The name of [object] as SQL takes it, quoted.
  static String _qualifiedName(
    ConnectionProfile profile,
    SchemaObject object,
  ) => profile.driver.structure.sql.qualifiedName(
    object.name,
    schema: object.schema,
  );

  Future<void> _columnMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject table,
    String column,
  ) => _itemMenu(
    at,
    profile,
    table,
    (kind: .column, name: column),
    [
      _newSubmenu(locked: _structureLocked(profile)),
      _choice(_ItemAction.modifyColumn),
      _choice(_ItemAction.rename, locked: _structureLocked(profile)),
      _copySubmenu(const [_CopyAction.name, _CopyAction.qualifiedName]),
      _choice(
        _ItemAction.drop,
        startsGroup: true,
        locked: _structureLocked(profile),
      ),
    ],
  );

  Future<void> _indexMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject table,
    IndexInfo index,
  ) => _itemMenu(
    at,
    profile,
    table,
    (kind: .tableIndex, name: index.name),
    [
      _choice(_ItemAction.modifyIndex),
      if (!index.automatic)
        _choice(_ItemAction.rename, locked: _readOnly(profile)),
      _choice(_ItemAction.copyName),
      if (!index.automatic)
        _choice(
          _ItemAction.drop,
          startsGroup: true,
          locked: _readOnly(profile),
        ),
    ],
  );

  /// The menu of [target], a column or an index of [table]. What changes it
  /// does so in the table's structure tab.
  Future<void> _itemMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject table,
    StructureTarget target,
    List<Choice<_ItemMenuAction>> choices,
  ) async {
    final choice = await _showMenu(at, choices);
    if (!mounted) return;
    void request(StructureRequest request) => _goTo(
      (w) => w.requestStructure(
        profile,
        table.name,
        request,
        schema: table.schema,
      ),
    );
    switch (choice) {
      case null:
        break;
      case _ItemAction.modifyColumn || _ItemAction.modifyIndex:
        _goTo(
          (w) => w.openStructure(
            profile,
            table.name,
            schema: table.schema,
            target: target,
          ),
        );
      case _ItemAction.rename:
        request(RenameStructureItem(target));
      case _ItemAction.drop:
        request(DropStructureItem(target));
      case _NewItemAction(:final kind):
        request(AddStructureItem(kind, column: target.name));
      case _ItemAction.copyName || _CopyAction.name:
        await _copy(target.name);
      case _CopyAction.qualifiedName:
        final column = profile.driver.structure.sql.quoteIdentifier(
          target.name,
        );
        await _copy('${_qualifiedName(profile, table)}.$column');
      case _CopyAction.ddl:
        await _copyDdl(profile, [table]);
    }
  }

  /// Shows the tab that [open] opens.
  void _goTo(void Function(WorkspaceNotifier workspace) open) =>
      open(ref.read(workspaceProvider.notifier));

  /// A menu at [at], a pointer position on the screen.
  Future<T?> _showMenu<T extends _MenuAction>(
    Offset at,
    List<Choice<T>> choices,
  ) async {
    final choice = await showChoiceMenu<T>(
      context,
      position: at,
      choices: choices,
    );
    return choice?.value;
  }

  /// An item of a menu; [locked] when it would change a read-only data
  /// source, which it then says.
  Choice<T> _choice<T extends _MenuAction>(
    T action, {
    bool startsGroup = false,
    bool locked = false,
  }) => Choice(
    action,
    action.label(context.l10n),
    leading: _menuIcon(action.icon),
    alsoMatches: action.label(englishStrings),
    startsGroup: startsGroup,
    enabled: !locked,
    detail: locked ? context.l10n.readOnlyDetail : null,
  );

  Choice<_NewItemAction> _newSubmenu({required bool locked}) => Choice.submenu(
    context.l10n.actionNew,
    leading: _menuIcon(Icons.add),
    alsoMatches: englishStrings.actionNew,
    children: [
      for (final kind in StructureKind.values)
        _choice(_NewItemAction(kind), locked: locked),
    ],
  );

  bool _readOnly(ConnectionProfile profile) =>
      ref.read(profileReadOnlyProvider(profile.id));

  bool _structureLocked(ConnectionProfile profile) =>
      ref.read(profileStructureLockedProvider(profile.id));

  Choice<_CopyAction> _copySubmenu(
    List<_CopyAction> actions, {
    bool startsGroup = false,
  }) => Choice.submenu(
    context.l10n.copy,
    leading: _menuIcon(Icons.copy_outlined),
    alsoMatches: englishStrings.copy,
    startsGroup: startsGroup,
    children: [for (final action in actions) _choice(action)],
  );

  Widget _menuIcon(IconData icon) => Icon(
    icon,
    size: 16,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  Future<String?> _askName(String current) {
    final controller = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.renameDataSourceTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: context.l10n.hintRequired),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(context.l10n.rename),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  /// Opens the menu of the data source the tab column asked for.
  void _openRequestedMenu() {
    final request = ref.read(sourceMenuRequestProvider.notifier).take();
    if (request == null) return;
    final profile = ref
        .read(profilesProvider)
        .where((p) => p.id == request.profileId)
        .firstOrNull;
    if (profile != null) {
      unawaited(_profileMenu(Offset(request.x, request.y), profile));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sourceMenuRequestProvider, (_, request) {
      if (request != null) _openRequestedMenu();
    });
    final profiles = ref.watch(profilesProvider);
    final theme = Theme.of(context);
    final rows = _rows = <TreeLine>[];
    _selectable.clear();
    _activeCount = 0;
    _connectedByTabs = {
      for (final tab in ref.watch(workspaceProvider.select((w) => w.tabs)))
        if (tab
            case ConsoleTab(profile: ConnectionProfile(:final id)) ||
                TableTab(profile: ConnectionProfile(:final id))
            when ref.watch(queryTabProvider(tab.id).select((q) => q.connected)))
          id,
    };
    for (final profile in profiles) {
      _addProfile(rows, profile);
    }
    _saveSession();
    if (_pendingScroll != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreScroll());
    }
    final add = MenuButton<DriverKind>(
      tooltip: context.l10n.addDataSourceTooltip,
      icon: const Icon(Icons.add),
      onSelected: (driver) => driver.isServer
          ? showServerSourceDialog(context, driver: driver)
          : widget.onOpenFile(),
      choices: () => [
        // Servers first, then files.
        for (final driver in [
          ...DriverKind.values.where((d) => d.isServer),
          ...DriverKind.values.where((d) => !d.isServer),
        ])
          Choice(
            driver,
            driver.isServer
                ? context.l10n.addServerSource(driver.label)
                : context.l10n.addFileSource(driver.label),
            detail: driver.isServer
                ? null
                : ref.read(keymapProvider).primary(DbCommand.openFile)?.label,
          ),
      ],
    );
    return FocusBlock(
      kind: WorkspaceBlock.explorer,
      onEnter: _enter,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainerLow,
        child: profiles.isEmpty
            ? Column(
                crossAxisAlignment: .stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Panel.inset + 6,
                      Panel.inset,
                      Panel.inset,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SectionTitle(context.l10n.explorerTitle),
                        ),
                        add,
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: TextButton(
                        focusNode: _openFileFocus,
                        onPressed: widget.onOpenFile,
                        child: Text(context.l10n.openSqliteFile),
                      ),
                    ),
                  ),
                ],
              )
            : TreeView(
                key: _tree,
                rows: rows,
                selected: _selected,
                alsoSelected: _alsoSelected,
                onSelected: (key) => setState(() {
                  _selected = key;
                  _alsoSelected = const {};
                }),
                onToggleSelected: _toggleSelected,
                searchHint: context.l10n.treeSearchHint,
                searchActions: [add],
                header: _SourcesTitle(
                  count: profiles.length,
                  active: _activeCount,
                ),
                background: theme.colorScheme.surfaceContainerLow,
                controller: _scroll,
                focusNode: _treeFocus,
                onUserMove: () => _pendingScroll = null,
                onMoveRoot: (key, index) {
                  final profile = profiles
                      .where((p) => _profileKey(p) == key)
                      .firstOrNull;
                  if (profile == null) return;
                  ref.read(profilesProvider.notifier).move(profile.id, index);
                },
              ),
      ),
    );
  }

  static String _profileKey(ConnectionProfile profile) =>
      'p:${_segment(profile.id)}';

  /// Data sources connected in the last build, for the tree's title.
  int _activeCount = 0;

  /// The data sources a tab of which is connected, as of the last build.
  Set<ProfileId> _connectedByTabs = const {};

  /// Whether a connection of [profile] is open: the tree's, for the
  /// schemas it read, or one of its tabs'.
  bool _isActive(
    ConnectionProfile profile,
    AsyncValue<List<String>>? schemas,
  ) => schemas is AsyncData || _connectedByTabs.contains(profile.id);

  void _addProfile(List<TreeLine> rows, ConnectionProfile profile) {
    final key = _profileKey(profile);
    final expanded = _expanded.contains(key);
    // Schemas are read over the profile's schema connection, so only an
    // expanded profile knows them.
    final schemas = expanded ? ref.watch(schemasProvider(profile.id)) : null;
    final choices = switch (schemas) {
      AsyncData(:final value) => profile.schemaChoices(value),
      _ => null,
    };
    final visible = choices == null ? null : profile.visibleSchemas(choices);
    final count = choices == null || choices.isEmpty
        ? null
        : _SchemaCount(
            profile: profile,
            shown: visible!.length,
            choices: choices,
          );
    final l = context.l10n;
    final tags = [
      if (profile.readOnly)
        TagLabel(l.readOnlyTag, tooltip: l.readOnlySourceTooltip),
      if (profile.ssh != null) TagLabel(l.sshTag, tooltip: l.sshTagTooltip),
    ];
    final active = _isActive(profile, schemas);
    if (active) _activeCount++;
    final shades = Shades.of(context);
    final color = profile.color;
    _selectable[key] = _SelectableSource(profile);
    rows.add(
      TreeNode(
        level: 0,
        expanded: expanded,
        mark: color == null ? null : sourceColor(context, color),
        label: profile.name,
        trailing: tags.isEmpty
            ? null
            : Row(mainAxisSize: .min, spacing: 4, children: tags),
        end: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            ?count,
            Tooltip(
              message: active ? l.sourceConnected : l.sourceNotConnected,
              child: StatusDot(
                active ? StatusColors.from(context).success : shades.muted,
              ),
            ),
          ],
        ),
        detail: profile.description,
        codeDetail: true,
        nodeKey: key,
        onToggle: () => _toggle(key),
        onOpen: () => _goTo((w) => w.openConsole(profile)),
        onSecondaryTap: (at) => _menu(at, key),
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
          _selectable[schemaKey] = _SelectableSchema(profile, schema);
          rows.add(
            TreeNode(
              level: 1,
              expanded: schemaExpanded,
              icon: Icons.account_tree_outlined,
              label: schema,
              codeLabel: true,
              detail: schema == profile.defaultSchema
                  ? context.l10n.defaultSchemaTag
                  : null,
              nodeKey: schemaKey,
              onToggle: () => _toggle(schemaKey),
              onSecondaryTap: (at) => _menu(at, schemaKey),
            ),
          );
          if (schemaExpanded) {
            _addObjects(rows, schemaKey, profile, schema, 2);
          }
        }
      case AsyncError(:final error):
        rows.add(_message(1, '$error', isError: true));
      default:
        rows.add(_loadingMessage(1));
    }
  }

  void _addObjects(
    List<TreeLine> rows,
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
        final l = context.l10n;
        // One watch for the whole schema: a watch per object costs a
        // subscription per table on every build.
        final pinned = {
          ...?ref.watch(pinnedTablesProvider.select((p) => p[profile.id])),
        };
        // Pinned tables first, each also in its folder.
        for (final object in value) {
          if ((object.kind == .table || object.kind == .view) &&
              pinned.contains(PinnedTables.entry(object.schema, object.name))) {
            _addObject(
              rows,
              '$parent/pinned',
              profile,
              object,
              level,
              pinned: true,
            );
          }
        }
        // The group's key stays English: open nodes are saved by key.
        for (final (kind, id, label) in [
          (SchemaObjectKind.table, 'tables', l.treeTables),
          (SchemaObjectKind.view, 'views', l.treeViews),
          (SchemaObjectKind.routine, 'routines', l.treeRoutines),
          (SchemaObjectKind.form, 'forms', l.treeForms),
          (SchemaObjectKind.report, 'reports', l.treeReports),
          (SchemaObjectKind.module, 'modules', l.treeModules),
        ]) {
          final group = [
            for (final o in value)
              if (o.kind == kind) o,
          ];
          if (group.isNotEmpty) {
            _addGroup(rows, parent, profile, id, label, group, level);
          }
        }
        if (value.isEmpty) rows.add(_message(level, l.treeNoTables));
      case AsyncError(:final error):
        rows.add(_message(level, '$error', isError: true));
      default:
        rows.add(_loadingMessage(level));
    }
  }

  /// A folder of one kind of object; only kinds the schema has get one.
  void _addGroup(
    List<TreeLine> rows,
    String parent,
    ConnectionProfile profile,
    String id,
    String label,
    List<SchemaObject> objects,
    int level,
  ) {
    final key = '$parent/g:$id';
    final expanded = _expanded.contains(key);
    rows.add(
      TreeNode(
        level: level,
        expanded: expanded,
        icon: Icons.folder_outlined,
        label: label,
        detail: '${objects.length}',
        nodeKey: key,
        onToggle: () => _toggle(key),
        onSecondaryTap: (at) => _folderMenu(at, profile, objects.first.schema),
      ),
    );
    if (!expanded) return;
    final prefixes = ref.watch(dbSettingsProvider.select((s) => s.groupTables))
        ? tablePrefixes(objects)
        : const <SchemaObject, String>{};
    final shownPrefixes = <String>{};
    for (final object in objects) {
      switch (object.kind) {
        case .routine:
          _addRoutine(rows, key, profile, object, level + 1);
        case .form:
          rows.add(
            TreeNode(
              level: level + 1,
              icon: Icons.dynamic_form_outlined,
              label: object.name,
              codeLabel: true,
              nodeKey: '$key/f:${_segment(object.name)}',
              onOpen: () => _goTo((w) => w.openForm(profile, object.name)),
            ),
          );
        case .report:
          rows.add(
            TreeNode(
              level: level + 1,
              icon: Icons.summarize_outlined,
              label: object.name,
              codeLabel: true,
              nodeKey: '$key/p:${_segment(object.name)}',
              onOpen: () => _goTo((w) => w.openReport(profile, object.name)),
            ),
          );
        case .module:
          rows.add(
            TreeNode(
              level: level + 1,
              icon: Icons.code,
              label: object.name,
              codeLabel: true,
              nodeKey: '$key/m:${_segment(object.name)}',
              onOpen: () => _goTo((w) => w.openModule(profile, object.name)),
            ),
          );
        case .table || .view:
          if (prefixes[object] case final prefix?) {
            if (!shownPrefixes.add(prefix)) continue;
            _addPrefix(rows, key, profile, prefix, [
              for (final o in objects)
                if (prefixes[o] == prefix) o,
            ], level + 1);
          } else {
            _addObject(rows, key, profile, object, level + 1);
          }
      }
    }
  }

  /// A node of the tables (or views) of a large folder whose names start
  /// with [prefix], in the place of the first of them.
  void _addPrefix(
    List<TreeLine> rows,
    String parent,
    ConnectionProfile profile,
    String prefix,
    List<SchemaObject> objects,
    int level,
  ) {
    final key = '$parent/x:${_segment(prefix)}';
    final expanded = _expanded.contains(key);
    rows.add(
      TreeNode(
        level: level,
        expanded: expanded,
        icon: Icons.folder_copy_outlined,
        label: '$prefix…',
        codeLabel: true,
        detail: '${objects.length}',
        nodeKey: key,
        onToggle: () => _toggle(key),
      ),
    );
    if (!expanded) return;
    for (final object in objects) {
      _addObject(rows, key, profile, object, level + 1);
    }
  }

  void _addRoutine(
    List<TreeLine> rows,
    String parent,
    ConnectionProfile profile,
    SchemaObject routine,
    int level,
  ) {
    final key = '$parent/r:${_segment('${routine.name} ${routine.detail}')}';
    rows.add(
      TreeNode(
        level: level,
        icon: Icons.functions,
        label: routine.name,
        codeLabel: true,
        detail: routine.detail,
        nodeKey: key,
        onOpen: () => _openRoutine(profile, routine),
      ),
    );
  }

  /// Opens a console with the statement [routine] runs, where the database
  /// gives one (an Access file's action query): run there, it changes
  /// rows only when the user runs it.
  Future<void> _openRoutine(
    ConnectionProfile profile,
    SchemaObject routine,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final reader = await ref.read(schemaReaderProvider(profile.id).future);
      final sql = await reader.routineSource(routine.name);
      if (sql == null || !mounted) return;
      _goTo((w) => w.openConsole(profile, schema: routine.schema, sql: sql));
    } on Exception catch (e) {
      if (messenger.mounted) showAlert(messenger, .error, '$e');
    }
  }

  bool _isPinned(ConnectionProfile profile, SchemaObject object) =>
      ref
          .read(pinnedTablesProvider.select((p) => p[profile.id]))
          ?.contains(PinnedTables.entry(object.schema, object.name)) ??
      false;

  /// A table or a view; [pinned], one of those shown over the folders.
  void _addObject(
    List<TreeLine> rows,
    String parent,
    ConnectionProfile profile,
    SchemaObject object,
    int level, {
    bool pinned = false,
  }) {
    final key = '$parent/t:${_segment(object.name)}';
    final expanded = _expanded.contains(key);
    _selectable[key] = _SelectableObject(profile, object);
    rows.add(
      TreeNode(
        level: level,
        expanded: expanded,
        icon: pinned
            ? Icons.star
            : object.kind == .view
            ? Icons.visibility_outlined
            : Icons.table_chart_outlined,
        iconColor: pinned ? Shades.of(context).warning : null,
        label: object.name,
        codeLabel: true,
        nodeKey: key,
        onToggle: () => _toggle(key),
        onOpen: () => _goTo(
          (w) => w.openTable(profile, object.name, schema: object.schema),
        ),
        onSecondaryTap: (at) => _menu(at, key),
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
            TreeNode(
              level: level + 1,
              icon: column.isPrimaryKey
                  ? Icons.key
                  : Icons.view_column_outlined,
              label: column.name,
              codeLabel: true,
              detail: [
                if (column.declaredType.isNotEmpty) column.declaredType,
                if (column.notNull) context.l10n.treeNotNull,
              ].join(' '),
              nodeKey: columnKey,
              onSecondaryTap: object.kind == .table
                  ? (at) => _columnMenu(at, profile, object, column.name)
                  : null,
            ),
          );
        }
        if (value.indexes.isNotEmpty) {
          _addIndexes(
            rows,
            key,
            value.indexes,
            level + 1,
            onMenu: object.kind == .table
                ? (at, index) => _indexMenu(at, profile, object, index)
                : null,
          );
        }
      case AsyncError(:final error):
        rows.add(_message(level + 1, '$error', isError: true));
      default:
        rows.add(_loadingMessage(level + 1));
    }
  }

  void _addIndexes(
    List<TreeLine> rows,
    String tableKey,
    List<IndexInfo> indexes,
    int level, {
    void Function(Offset at, IndexInfo index)? onMenu,
  }) {
    final key = '$tableKey/indexes';
    final expanded = _expanded.contains(key);
    rows.add(
      TreeNode(
        level: level,
        expanded: expanded,
        icon: Icons.folder_outlined,
        label: context.l10n.treeIndexes,
        detail: '${indexes.length}',
        nodeKey: key,
        onToggle: () => _toggle(key),
      ),
    );
    if (!expanded) return;
    for (final index in indexes) {
      final indexKey = '$key/i:${_segment(index.name)}';
      rows.add(
        TreeNode(
          level: level + 1,
          icon: Icons.bolt_outlined,
          label: index.name,
          codeLabel: true,
          detail:
              '(${index.columns.join(', ')})'
              '${index.unique ? ' ${context.l10n.treeUniqueIndex}' : ''}',
          nodeKey: indexKey,
          onSecondaryTap: onMenu == null ? null : (at) => onMenu(at, index),
        ),
      );
    }
  }

  TreeLine _message(int level, String text, {bool isError = false}) =>
      TreeMessage(text, level: level, isError: isError);

  TreeLine _loadingMessage(int level) =>
      TreeMessage(context.l10n.loading, level: level, isLoading: true);
}

/// What a node that can be selected with others stands for.
sealed class const _Selectable(final ConnectionProfile profile) {
  /// Whether one menu can act on this and [other]: data sources together,
  /// and the schemas, or the tables and views, of one data source.
  bool goesWith(_Selectable other) => switch (this) {
    _SelectableSource() => other is _SelectableSource,
    _SelectableSchema() =>
      other is _SelectableSchema && other.profile.id == profile.id,
    _SelectableObject() =>
      other is _SelectableObject && other.profile.id == profile.id,
  };
}

final class const _SelectableSource(super.profile) extends _Selectable;

final class const _SelectableSchema(super.profile, final String schema)
    extends _Selectable;

final class const _SelectableObject(super.profile, final SchemaObject object)
    extends _Selectable;

/// The title over the data sources: how many there are, and how many are
/// connected.
class const _SourcesTitle({required final int count, required final int active})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final small = TextStyle(fontSize: font.text(10.5), color: shades.muted);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Panel.inset + 6,
        Panel.inset + 4,
        Panel.inset + 6,
        2,
      ),
      // The title takes the room it needs and is cut only when there is
      // none left: beside a Spacer it would get half the free width.
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: .min,
              children: [
                Flexible(child: SectionTitle(context.l10n.explorerTitle)),
                const SizedBox(width: 6),
                Text('$count', style: small.copyWith(fontWeight: .w600)),
              ],
            ),
          ),
          if (active > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                context.l10n.sourcesActive(active),
                style: small.copyWith(fontWeight: .w500),
              ),
            ),
        ],
      ),
    );
  }
}

/// The prefix each table or view of a large folder is grouped under in the
/// tree: the longest start of its name, up to an underscore, that at least
/// [minGroup] of them share and not all of them do, a name being a start of
/// itself (`members` is grouped with the `members_…` tables). A folder of fewer than
/// [minFolder] objects, and an object with no such prefix, are not grouped.
@visibleForTesting
Map<SchemaObject, String> tablePrefixes(
  List<SchemaObject> objects, {
  int minFolder = 30,
  int minGroup = 3,
}) {
  if (objects.length < minFolder) return const {};
  // The whole name counts as a start too: `members` goes with the
  // `members_…` tables, not into a larger group of a shorter start.
  List<String> startsOf(String name) => [
    for (
      var i = name.indexOf('_');
      i > 0 && i < name.length - 1;
      i = name.indexOf('_', i + 1)
    )
      name.substring(0, i + 1),
    if (!name.endsWith('_')) '${name}_',
  ];
  final counts = <String, int>{};
  for (final object in objects) {
    for (final start in startsOf(object.name)) {
      counts[start] = (counts[start] ?? 0) + 1;
    }
  }
  String? prefixOf(SchemaObject object) =>
      startsOf(object.name).reversed
          .where((s) => counts[s]! >= minGroup && counts[s]! < objects.length)
          .firstOrNull;
  return {for (final object in objects) object: ?prefixOf(object)};
}

/// "shown of all" schemas next to a data source; a click opens the picker.
class const _SchemaCount({
  required final ConnectionProfile profile,
  required final int shown,
  required final List<String> choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Tooltip(
      message: switch (profile.driver.schemaNoun) {
        .schemas => l.chooseSchemasTooltip,
        .databases => l.chooseDatabasesTooltip,
      },
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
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
            l.shownOfAll(shown, choices.length),
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// An item of a context menu.
abstract interface class _MenuAction() {
  String label(AppLocalizations l);

  IconData get icon;
}

/// An item of a data source's menu.
sealed class _ProfileMenuAction() implements _MenuAction {}

/// Marks the data source with [color], or with none.
final class const _ColourAction(final SourceColor? color)
    implements _ProfileMenuAction {
  @override
  String label(AppLocalizations l) => switch (color) {
    final color? => sourceColorLabel(l, color),
    null => l.colourNone,
  };

  @override
  IconData get icon => color == null ? Icons.block : Icons.circle;
}

enum _ProfileAction() implements _ProfileMenuAction {
  console,
  refresh,
  edit,
  rename,
  makeReadOnly,
  allowChanges,
  remove;

  @override
  String label(AppLocalizations l) => switch (this) {
    console => l.actionOpenConsole,
    refresh => l.actionRefresh,
    edit => l.actionEdit,
    rename => l.actionRename,
    makeReadOnly => l.actionMakeReadOnly,
    allowChanges => l.actionAllowChanges,
    remove => l.actionRemove,
  };

  @override
  IconData get icon => switch (this) {
    console => Icons.terminal,
    refresh => Icons.refresh,
    edit => Icons.tune,
    rename => Icons.drive_file_rename_outline,
    makeReadOnly => Icons.lock_outline,
    allowChanges => Icons.lock_open_outlined,
    remove => Icons.delete_outline,
  };

  /// Whether the menu of [profile] lists it.
  bool shownFor(ConnectionProfile profile) => switch (this) {
    edit => profile.driver.isServer,
    makeReadOnly => !profile.readOnly,
    allowChanges => profile.readOnly,
    console || refresh || rename || remove => true,
  };
}

/// An item of a table's or a view's menu.
sealed class _ObjectMenuAction() implements _MenuAction {}

/// An item of a column's or an index's menu.
sealed class _ItemMenuAction() implements _MenuAction {}

/// Adds an item of [kind] in the table's structure tab.
final class const _NewItemAction(final StructureKind kind)
    implements _ObjectMenuAction, _ItemMenuAction {
  @override
  String label(AppLocalizations l) => structureKindLabel(l, kind);

  @override
  IconData get icon => structureKindIcon(kind);
}

/// What of an item goes to the clipboard.
enum _CopyAction() implements _ObjectMenuAction, _ItemMenuAction {
  name,
  qualifiedName,
  ddl;

  @override
  String label(AppLocalizations l) => switch (this) {
    name => l.fieldName,
    qualifiedName => l.copyQualifiedName,
    ddl => 'DDL',
  };

  @override
  IconData get icon => switch (this) {
    name => Icons.label_outline,
    qualifiedName => Icons.account_tree_outlined,
    ddl => Icons.code,
  };
}

enum _SchemaAction() implements _MenuAction {
  refresh,
  copyName,
  drop;

  @override
  String label(AppLocalizations l) => switch (this) {
    refresh => l.actionRefresh,
    copyName => l.actionCopyName,
    drop => l.actionDrop,
  };

  @override
  IconData get icon => switch (this) {
    refresh => Icons.refresh,
    copyName => Icons.copy_outlined,
    drop => Icons.delete_outline,
  };
}

enum _ObjectAction() implements _ObjectMenuAction {
  data,
  modify,
  rename,
  console,
  pin,
  unpin,
  refresh,
  truncate,
  drop;

  @override
  String label(AppLocalizations l) => switch (this) {
    data => l.actionOpenData,
    modify => l.actionModifyTable,
    rename => l.actionRename,
    console => l.actionOpenConsole,
    pin => l.actionPinTable,
    unpin => l.actionUnpinTable,
    refresh => l.actionRefresh,
    truncate => l.actionTruncate,
    drop => l.actionDrop,
  };

  /// Those that open a tab, as the tab shows.
  @override
  IconData get icon => switch (this) {
    data => Icons.table_chart_outlined,
    modify => Icons.edit_note,
    rename => Icons.drive_file_rename_outline,
    console => Icons.terminal,
    pin => Icons.star_outline,
    unpin => Icons.star,
    refresh => Icons.refresh,
    truncate => Icons.cleaning_services_outlined,
    drop => Icons.delete_outline,
  };
}

enum _ItemAction() implements _ItemMenuAction {
  modifyColumn,
  modifyIndex,
  rename,
  copyName,
  drop;

  @override
  String label(AppLocalizations l) => switch (this) {
    modifyColumn => l.actionModifyColumn,
    modifyIndex => l.actionModifyIndex,
    rename => l.actionRename,
    copyName => l.actionCopyName,
    drop => l.actionDrop,
  };

  @override
  IconData get icon => switch (this) {
    // As the structure tab shows.
    modifyColumn || modifyIndex => Icons.edit_note,
    rename => Icons.drive_file_rename_outline,
    copyName => Icons.copy_outlined,
    drop => Icons.delete_outline,
  };
}

/// A name as one part of a node key: a slash in it would make the node
/// look like a child of another.
String _segment(String name) => Uri.encodeComponent(name);
