import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/alert.dart';
import '../../app/app_theme.dart';
import '../../app/branding.dart';
import '../../app/choice_menu.dart';
import '../../app/controls.dart';
import '../../app/pane_toggle.dart';
import '../../app/panel.dart';
import '../../core/fuzzy_match.dart';
import '../../drivers/connection_profile.dart';
import '../../drivers/schema.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/profiles.dart';
import '../../state/schema_providers.dart';
import '../../state/settings.dart';
import '../../state/session.dart';
import '../../state/workspace.dart';
import '../search/speed_search.dart';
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
  List<_TreeLine> _rows = const [];
  _TreeLayout _layout = _TreeLayout(const [], 0);

  /// A node expanded from the keyboard, whose first child is selected as
  /// soon as it is loaded.
  String? _descendInto;

  /// What the user typed into the tree: only the loaded rows whose names
  /// match it loosely ([fuzzyMatch]) are shown, with the nodes they are
  /// in; their letters are marked, and up and down go from one match to
  /// the next. Empty when not searching.
  String _query = '';

  /// The field over the tree, which shows [_query] and edits it.
  final _searchText = TextEditingController();
  late final _searchFocus = FocusNode(
    debugLabel: 'tree search',
    onKeyEvent: _onSearchKey,
  );

  double get _rowHeight => UiFont.of(context).scale(24);

  /// How many rows may stick over the top of a list [viewport] logical
  /// pixels high: at most a third of it.
  int _stickyLimit(double viewport) =>
      math.min(5, math.max(1, viewport ~/ (3 * _rowHeight)));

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
    _focus.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _saveSession() => _session.schedule(_currentSession);

  TreeSession _currentSession() {
    final pending = _pendingScroll;
    final pixels = _scroll.hasClients ? _scroll.position.pixels : 0.0;
    var top = -1;
    if (pending == null) {
      final tops = _layout.tops;
      for (var i = 0; i < tops.length && tops[i] <= pixels; i++) {
        if (_rows[i] is _TreeRow) top = i;
      }
    }
    return TreeSession(
      expanded: {..._expanded},
      selected: _selected,
      topKey: pending != null
          ? pending.topKey
          : top < 0
          ? null
          : (_rows[top] as _TreeRow).nodeKey,
      topOffset:
          pending?.topOffset ?? (top < 0 ? 0 : pixels - _layout.tops[top]),
      pixels: pending?.pixels ?? pixels,
    );
  }

  /// Scrolls to [_pendingScroll] as far as the loaded rows allow; it is
  /// reached when nothing above its row is loading any more and the list
  /// is long enough, or when nothing loads and its row is gone.
  void _restoreScroll() {
    final pending = _pendingScroll;
    if (pending == null || !mounted || !_scroll.hasClients) return;
    final anchor = pending.topKey == null
        ? -1
        : _rows.indexWhere((r) => r is _TreeRow && r.nodeKey == pending.topKey);
    bool loading(Iterable<_TreeLine> rows) =>
        rows.any((r) => r is _TreeMessage && r.isLoading);
    final target = anchor < 0
        ? pending.pixels
        : _layout.tops[anchor] + pending.topOffset;
    _scrollTo(target);
    final reached = anchor < 0
        ? !loading(_rows)
        : !loading(_rows.take(anchor)) &&
              (target <= _scroll.position.maxScrollExtent || !loading(_rows));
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
  void _collapse(String key) =>
      _expanded.removeWhere((k) => k == key || k.startsWith('$key/'));

  /// Selects [row]; a second primary click soon after counts as a double
  /// click. A secondary click selects the row its context menu is for.
  void _press(_TreeRow row, PointerDownEvent event) {
    switch (event.buttons) {
      case kPrimaryButton:
        final last = _lastDown;
        if (last != null &&
            last.key == row.nodeKey &&
            event.timeStamp - last.time < kDoubleTapTimeout) {
          _lastDown = null;
          _open(row);
        } else {
          _lastDown = (key: row.nodeKey, time: event.timeStamp);
        }
      case kSecondaryButton:
        _lastDown = null;
      default:
        return;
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

  bool _matches(int index) => _isMatch(_rows[index]);

  bool _isMatch(_TreeLine row) =>
      row is _TreeRow && fuzzyMatch(_query, row.label) != null;

  /// The rows of [all] that match the search, each with the nodes it is in,
  /// so that a column found shows under its table and data source.
  List<_TreeLine> _found(List<_TreeLine> all) {
    final shown = <int>{};
    // The rows the current one is in, nearest last.
    final path = <int>[];
    for (final (i, row) in all.indexed) {
      while (path.isNotEmpty && all[path.last].level >= row.level) {
        path.removeLast();
      }
      if (_isMatch(row)) shown.addAll([...path, i]);
      if (row is _TreeRow) path.add(i);
    }
    return [
      for (final (i, row) in all.indexed)
        if (shown.contains(i)) row,
    ];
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
    if (_searchText.text != query) {
      _searchText.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    if (query.isEmpty) return;
    final from = _selectedIndex < 0 ? 0 : _selectedIndex;
    _select(_matchFrom(from, 1) ?? _matchFrom(from, -1));
  }

  void _select(int? index) {
    if (index == null) return;
    setState(() => _selected = (_rows[index] as _TreeRow).nodeKey);
    _reveal(index);
  }

  /// Scrolls the list just enough to show row [index] below the rows that
  /// stick over the top of the list: its ancestors.
  void _reveal(int index) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final level = _rows[index].level;
    final top = level == 0
        ? _layout.tops[index]
        : _layout.contentTop(index) -
              math.min(level, _stickyLimit(position.viewportDimension)) *
                  _rowHeight;
    final bottom = _layout.tops[index] + _layout.extents[index];
    if (top < position.pixels) {
      _scrollTo(top);
    } else if (bottom > position.pixels + position.viewportDimension) {
      _scrollTo(bottom - position.viewportDimension);
    }
  }

  void _scrollTo(double offset) {
    final position = _scroll.position;
    _scroll.jumpTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// Up and down move through the rows; left closes a node and goes to its
  /// parent; right opens a node and goes into it, or on a leaf goes on to
  /// the next row; Enter does what a double click does.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // The search field edits the query itself, and its keys bubble up here.
    if (_searchFocus.hasPrimaryFocus || !isListKey(event)) {
      return KeyEventResult.ignored;
    }
    _pendingScroll = null;
    final query = editSpeedSearch(_query, event);
    if (query != null) {
      _search(query);
      return KeyEventResult.handled;
    }
    return _move(event.logicalKey);
  }

  /// In the search field, Up, Down and Enter work as in the tree and
  /// Escape clears the search; the other keys edit the text.
  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (!isListKey(event)) return KeyEventResult.ignored;
    _pendingScroll = null;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape when _query.isNotEmpty:
        _search('');
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter:
        return _move(event.logicalKey);
      default:
        return KeyEventResult.ignored;
    }
  }

  KeyEventResult _move(LogicalKeyboardKey key) {
    final index = _selectedIndex;
    final row = index < 0 ? null : _rows[index] as _TreeRow;
    final searching = _query.isNotEmpty;
    switch (key) {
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
    // A search hides the rows that do not match: the next row shown need
    // not be the node's child.
    if (_query.isNotEmpty) {
      _descendInto = null;
      return;
    }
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
    final choice = await _showMenu(at, [
      for (final action in _ObjectAction.values)
        if (action != _ObjectAction.modify ||
            object.kind == SchemaObjectKind.table)
          action,
    ]);
    if (!mounted) return;
    final workspace = ref.read(workspaceProvider.notifier);
    switch (choice) {
      case null:
        break;
      case _ObjectAction.data:
        workspace.openTable(profile, object.name, schema: object.schema);
      case _ObjectAction.modify:
        workspace.openStructure(profile, object.name, schema: object.schema);
      case _ObjectAction.console:
        workspace.openConsole(profile);
    }
  }

  /// The menu of a table's column or index: opens the table's structure
  /// at it.
  Future<void> _itemMenu(
    Offset at,
    ConnectionProfile profile,
    SchemaObject table,
    StructureTarget target,
  ) async {
    final action = switch (target.kind) {
      StructureKind.tableIndex => _ItemAction.modifyIndex,
      _ => _ItemAction.modifyColumn,
    };
    final choice = await _showMenu(at, [action]);
    if (!mounted || choice == null) return;
    ref
        .read(workspaceProvider.notifier)
        .openStructure(
          profile,
          table.name,
          schema: table.schema,
          target: target,
        );
  }

  /// A menu at [at], a pointer position on the screen.
  Future<T?> _showMenu<T extends _MenuAction>(Offset at, List<T> items) async {
    final choice = await showChoiceMenu<T>(
      context,
      position: at,
      choices: [
        for (final item in items)
          Choice(
            item,
            item.label(context.l10n),
            alsoMatches: item.label(englishStrings),
          ),
      ],
    );
    return choice?.value;
  }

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

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(profilesProvider);
    final theme = Theme.of(context);
    final all = <_TreeLine>[];
    for (final profile in profiles) {
      _addProfile(all, profile);
    }
    final rows = _rows = _query.isEmpty ? all : _found(all);
    final layout = _layout = _TreeLayout(rows, _rowHeight);
    _descendWhenLoaded();
    _saveSession();
    if (_pendingScroll != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreScroll());
    }
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Panel(
        header: Row(
          children: [
            Image.asset(
              appIconAsset,
              height: UiFont.of(context).scale(28),
              // The asset is much larger than the band: mipmaps keep it
              // smooth.
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                appName,
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            MenuButton<DriverKind>(
              tooltip: context.l10n.addDataSourceTooltip,
              icon: const Icon(Icons.add),
              onSelected: (driver) => driver.isServer
                  ? showServerSourceDialog(context, driver: driver)
                  : widget.onOpenFile(),
              choices: () => [
                for (final driver in DriverKind.values)
                  Choice(
                    driver,
                    driver.isServer
                        ? context.l10n.addServerSource(driver.label)
                        : context.l10n.addFileSource(driver.label),
                    detail: driver.isServer
                        ? null
                        : ref
                              .read(keymapProvider)
                              .primary(Command.openFile)
                              ?.label,
                  ),
              ],
            ),
            const PaneToggle.explorer(),
          ],
        ),
        body: profiles.isEmpty
            ? Center(
                child: TextButton(
                  onPressed: widget.onOpenFile,
                  child: Text(context.l10n.openSqliteFile),
                ),
              )
            : Focus(
                focusNode: _focus,
                onKeyEvent: _onKey,
                // A search lasts while the tree (or its field) has the
                // keyboard.
                onFocusChange: (focused) {
                  // The selection shows whether the tree has the keyboard.
                  setState(() {});
                  if (!focused && _query.isNotEmpty) _search('');
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      // The first card adds its own gap under it.
                      padding: const EdgeInsets.fromLTRB(
                        Panel.inset,
                        Panel.inset,
                        Panel.inset,
                        0,
                      ),
                      child: SizedBox(
                        height: Panel.fieldHeight(context),
                        // Rows stuck under the field join it, with no
                        // corners between.
                        child: ListenableBuilder(
                          listenable: _scroll,
                          builder: (context, _) => SearchField(
                            squareBottom: _hasStuckRows,
                            controller: _searchText,
                            focusNode: _searchFocus,
                            hint: context.l10n.treeSearchHint,
                            noMatches:
                                _query.isNotEmpty &&
                                !rows.indexed.any((r) => _matches(r.$1)),
                            onChanged: _search,
                          ),
                        ),
                      ),
                    ),
                    // A press on the tree does not take the keyboard from
                    // the search field, which would end the search; the
                    // tree takes it on release.
                    Expanded(
                      child: TextFieldTapRegion(
                        child: Listener(
                          // A click anywhere in the tree takes the keyboard.
                          // On release: on press the editor still drops its
                          // focus, which would undo the request.
                          onPointerUp: (_) => _focus.requestFocus(),
                          // The user takes over the scroll.
                          onPointerDown: (_) => _pendingScroll = null,
                          onPointerSignal: (_) => _pendingScroll = null,
                          child: _TreeScope(
                            selected: _selected,
                            focused: _focus.hasFocus,
                            query: _query,
                            onPress: _press,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: LayoutBuilder(
                                    // The scrollbar over the stuck rows, not
                                    // under them with the list.
                                    builder: (context, constraints) =>
                                        Scrollbar(
                                          controller: _scroll,
                                          child: ScrollConfiguration(
                                            behavior: ScrollConfiguration.of(
                                              context,
                                            ).copyWith(scrollbars: false),
                                            child: Stack(
                                              children: [
                                                ListView(
                                                  controller: _scroll,
                                                  itemExtentBuilder: (i, _) =>
                                                      i < layout.extents.length
                                                      ? layout.extents[i]
                                                      : null,
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: _cardGap,
                                                      ),
                                                  children: [
                                                    for (
                                                      var i = 0;
                                                      i < rows.length;
                                                      i++
                                                    )
                                                      _CardSlice(
                                                        gap: layout.gapAbove(i),
                                                        first:
                                                            rows[i].level == 0,
                                                        last: layout.isCardLast(
                                                          i,
                                                        ),
                                                        child: rows[i],
                                                      ),
                                                  ],
                                                ),
                                                Positioned.fill(
                                                  child: ListenableBuilder(
                                                    listenable: _scroll,
                                                    builder: (context, _) =>
                                                        _stickyRows(
                                                          layout,
                                                          _stickyLimit(
                                                            constraints
                                                                .maxHeight,
                                                          ),
                                                        ),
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
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  bool get _hasStuckRows =>
      _scroll.hasClients &&
      _layout.sticky(_scroll.position.pixels, 1).isNotEmpty;

  /// Copies of the open nodes whose rows have scrolled away above the
  /// rows shown under them: the data source on top, then the nodes inside
  /// it, so that the user sees where the list is.
  Widget _stickyRows(_TreeLayout layout, int limit) {
    if (!_scroll.hasClients) return const SizedBox.shrink();
    final stuck = layout.sticky(_scroll.position.pixels, limit);
    final panel = Theme.of(context).colorScheme.surfaceContainerLow;
    // The stuck rows lie over the list, outside its scrollable: the wheel
    // over them scrolls the list as it would anywhere else.
    return Listener(
      onPointerSignal: _wheel,
      child: Stack(
        children: [
          // Deeper rows first: one pushed up by the end of its node slides
          // under its parent's.
          for (final (depth, row) in stuck.indexed.toList().reversed)
            Positioned(
              top: row.top,
              left: 0,
              right: 0,
              height: _rowHeight,
              child: Listener(
                // Brings the node itself to where its copy is. On release:
                // the press may still become a tap on the copy's arrow.
                onPointerUp: (_) => _scrollTo(
                  layout.contentTop(row.index) - depth * _rowHeight,
                ),
                child: ColoredBox(
                  color: panel,
                  child: _CardSlice(
                    divider: depth == stuck.length - 1,
                    child: _rows[row.index],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_scroll.hasClients) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      _pendingScroll = null;
      final position = _scroll.position;
      _scroll.jumpTo(
        (position.pixels + (event as PointerScrollEvent).scrollDelta.dy).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  static String _profileKey(ConnectionProfile profile) =>
      'p:${_segment(profile.id)}';

  void _addProfile(List<_TreeLine> rows, ConnectionProfile profile) {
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
              detail: schema == profile.defaultSchema
                  ? context.l10n.defaultSchemaTag
                  : null,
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
        rows.add(_loadingMessage(1));
    }
  }

  void _addObjects(
    List<_TreeLine> rows,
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
        // The group's key stays English: open nodes are saved by key.
        for (final (kind, id, label) in [
          (SchemaObjectKind.table, 'tables', l.treeTables),
          (SchemaObjectKind.view, 'views', l.treeViews),
          (SchemaObjectKind.routine, 'routines', l.treeRoutines),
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
    List<_TreeLine> rows,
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
    List<_TreeLine> rows,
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
    List<_TreeLine> rows,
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
                if (column.notNull) context.l10n.treeNotNull,
              ].join(' '),
              nodeKey: columnKey,
              onSecondaryTap: object.kind == SchemaObjectKind.table
                  ? (at) => _itemMenu(at, profile, object, (
                      kind: StructureKind.column,
                      name: column.name,
                    ))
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
            onMenu: object.kind == SchemaObjectKind.table
                ? (at, index) => _itemMenu(at, profile, object, (
                    kind: StructureKind.tableIndex,
                    name: index.name,
                  ))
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
    List<_TreeLine> rows,
    String tableKey,
    List<IndexInfo> indexes,
    int level, {
    void Function(Offset at, IndexInfo index)? onMenu,
  }) {
    final key = '$tableKey/indexes';
    final expanded = _expanded.contains(key);
    rows.add(
      _TreeRow(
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
        _TreeRow(
          level: level + 1,
          icon: Icons.bolt_outlined,
          label: index.name,
          detail:
              '(${index.columns.join(', ')})'
              '${index.unique ? ' ${context.l10n.treeUniqueIndex}' : ''}',
          nodeKey: indexKey,
          onSecondaryTap: onMenu == null ? null : (at) => onMenu(at, index),
        ),
      );
    }
  }

  _TreeLine _message(int level, String text, {bool isError = false}) =>
      _TreeMessage(text, level: level, isError: isError);

  _TreeLine _loadingMessage(int level) =>
      _TreeMessage(context.l10n.loading, level: level, isLoading: true);
}

/// A line that is not a node: loading, empty or an error. One row high,
/// like the nodes; an error is a dense [Alert].
class _TreeMessage extends _TreeLine {
  const _TreeMessage(
    this.text, {
    required super.level,
    this.isError = false,
    this.isLoading = false,
  });

  final String text;
  final bool isError;

  /// Rows will take its place.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: level * 16.0 + 28),
      child: Align(
        alignment: Alignment.centerLeft,
        child: isError
            ? Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Alert(kind: AlertKind.error, message: text, dense: true),
              )
            : Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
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

/// A line of the tree, [level] steps deep: a node or a message.
abstract class _TreeLine extends StatelessWidget {
  const _TreeLine({required this.level});

  final int level;
}

class _TreeRow extends _TreeLine {
  const _TreeRow({
    required this.nodeKey,
    required super.level,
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
    // Opaque: the whole line takes a click, not only its icon and text.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => scope.onPress(this, e),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: onSecondaryTap == null
            ? null
            : (d) => onSecondaryTap!(d.globalPosition),
        child: Container(
          height: UiFont.of(context).scale(24),
          // Dimmer while another part of the window has the keyboard.
          decoration: !selected
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(Corners.item),
                  color: scope.focused
                      ? colors.chosenItem
                      : colors.onSurface.withValues(alpha: 0.08),
                ),
          padding: EdgeInsets.only(left: level * 16.0),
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
                  highlightMatches(
                    label,
                    scope.query.isEmpty ? null : fuzzyMatch(scope.query, label),
                    colors,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: level == 0
                      ? theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        )
                      : theme.textTheme.bodyMedium,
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

/// Space above each data source's card, and below the last, in logical
/// pixels.
const _cardGap = Panel.inset;

/// From the panel's sides to a card, in logical pixels.
const _cardMargin = Panel.inset;

/// From a card's edges to its rows, in logical pixels.
const _cardPadding = 3.0;

/// Where the tree's rows sit in the list and how they nest. A data source
/// and the rows inside it make one card, [_cardGap] apart from the next.
class _TreeLayout {
  _TreeLayout(List<_TreeLine> rows, this.rowHeight)
    : levels = [for (final row in rows) row.level] {
    final open = <int>[];
    var y = 0.0;
    for (var i = 0; i < levels.length; i++) {
      while (open.isNotEmpty && levels[open.last] >= levels[i]) {
        open.removeLast();
      }
      parents.add(open.isEmpty ? -1 : open.last);
      lastDescendants.add(i);
      for (final ancestor in open) {
        lastDescendants[ancestor] = i;
      }
      open.add(i);
      tops.add(y);
      extents.add(
        contentTop(i) - y + rowHeight + (isCardLast(i) ? _cardPadding : 0),
      );
      y += extents[i];
    }
  }

  final double rowHeight;
  final List<int> levels;

  /// Each row's parent, or -1 for a data source.
  final List<int> parents = [];

  /// The last row inside each row, or the row itself when nothing is.
  final List<int> lastDescendants = [];

  /// Where each row's slot starts in the list, the gap above its card
  /// included, and how high it is, in logical pixels.
  final List<double> tops = [];
  final List<double> extents = [];

  double gapAbove(int i) => levels[i] == 0 ? _cardGap : 0;

  bool isCardLast(int i) => i == levels.length - 1 || levels[i + 1] == 0;

  /// Where row [i] itself starts, below the gap and the card's padding.
  double contentTop(int i) =>
      tops[i] + (levels[i] == 0 ? _cardGap + _cardPadding : 0);

  /// The row whose slot holds [y], or -1 when there are no rows.
  int rowAt(double y) {
    var low = 0;
    var high = tops.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (tops[middle] <= y) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return high;
  }

  /// The open nodes that stick over the top of a list scrolled by [offset],
  /// at most [limit], outermost first, with their tops in the viewport.
  /// A node sticks while its row is above the rows stuck over its
  /// children, and is pushed up as the last row inside it scrolls away.
  List<({int index, double top})> sticky(double offset, int limit) {
    final stuck = <({int index, double top})>[];
    while (stuck.length < limit) {
      final depth = stuck.length;
      final y = offset + depth * rowHeight;
      var node = rowAt(y);
      while (node >= 0 && levels[node] > depth) {
        node = parents[node];
      }
      if (node < 0 ||
          levels[node] != depth ||
          contentTop(node) >= y ||
          lastDescendants[node] == node) {
        break;
      }
      final end = contentTop(lastDescendants[node]) + rowHeight - offset;
      final top = math.min(depth * rowHeight, end - rowHeight);
      stuck.add((index: node, top: top));
      if (top < depth * rowHeight) break;
    }
    return stuck;
  }
}

/// A row's slice of its data source's card: the top edge on the source's
/// row, the bottom edge on the card's last row and the sides on every row.
class _CardSlice extends StatelessWidget {
  const _CardSlice({
    required this.child,
    this.gap = 0,
    this.first = false,
    this.last = false,
    this.divider = false,
  });

  final Widget child;

  /// Space above the card, in logical pixels.
  final double gap;
  final bool first;
  final bool last;

  /// A line under the row: the lowest of the rows stuck over the list.
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(_cardMargin, gap, _cardMargin, 0),
      child: CustomPaint(
        painter: _CardPainter(
          first: first,
          last: last,
          divider: divider,
          fill: colors.surfaceContainer,
          border: colors.outlineVariant,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _cardPadding,
            first ? _cardPadding : 0,
            _cardPadding,
            last ? _cardPadding : 0,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CardPainter extends CustomPainter {
  _CardPainter({
    required this.first,
    required this.last,
    required this.divider,
    required this.fill,
    required this.border,
  });

  final bool first;
  final bool last;
  final bool divider;
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    // The whole card's outline, cut to this slice. Without anti-aliasing
    // the slices of one card meet without a seam.
    const radius = Corners.card;
    final card = RRect.fromLTRBR(
      0.5,
      first ? 0.5 : -radius - 1,
      size.width - 0.5,
      last ? size.height - 0.5 : size.height + radius + 1,
      const Radius.circular(radius),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = border;
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..drawRRect(card, Paint()..color = fill)
      ..drawRRect(card, line);
    if (divider) {
      canvas.drawLine(
        Offset(0, size.height - 0.5),
        Offset(size.width, size.height - 0.5),
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CardPainter old) =>
      old.first != first ||
      old.last != last ||
      old.divider != divider ||
      old.fill != fill ||
      old.border != border;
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
    final l = context.l10n;
    return Tooltip(
      message: switch (profile.driver.schemaNoun) {
        SchemaNoun.schemas => l.chooseSchemasTooltip,
        SchemaNoun.databases => l.chooseDatabasesTooltip,
      },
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
            l.shownOfAll(shown, choices.length),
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
  String label(AppLocalizations l);
}

enum _ProfileAction implements _MenuAction {
  console,
  refresh,
  edit,
  rename,
  remove;

  @override
  String label(AppLocalizations l) => switch (this) {
    console => l.actionOpenConsole,
    refresh => l.actionRefresh,
    edit => l.actionEdit,
    rename => l.actionRename,
    remove => l.actionRemove,
  };
}

enum _ObjectAction implements _MenuAction {
  data,
  modify,
  console;

  @override
  String label(AppLocalizations l) => switch (this) {
    data => l.actionOpenData,
    modify => l.actionModifyTable,
    console => l.actionOpenConsole,
  };
}

enum _ItemAction implements _MenuAction {
  modifyColumn,
  modifyIndex;

  @override
  String label(AppLocalizations l) => switch (this) {
    modifyColumn => l.actionModifyColumn,
    modifyIndex => l.actionModifyIndex,
  };
}

/// A name as one part of a node key: a slash in it would make the node
/// look like a child of another.
String _segment(String name) => Uri.encodeComponent(name);
