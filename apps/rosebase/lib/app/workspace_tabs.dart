import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/fuzzy_match.dart';
import 'package:rose_ui/gliding_scroll.dart';
import 'package:rose_ui/panel.dart';
import 'package:rose_ui/speed_search.dart';
import 'package:rose_ui/tab_focus.dart';

import '../core/table_export.dart';
import '../features/query/console_view.dart';
import '../features/query/table_data_view.dart';
import '../features/results/export_result.dart';
import '../features/settings/settings_page.dart';
import '../features/structure/structure_view.dart';
import '../grid/move_flash.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';
import '../state/query_tab.dart';
import '../state/schema_providers.dart';
import '../state/settings.dart';
import '../state/workspace.dart';
import 'commands.dart';
import 'pane_toggle.dart';

/// [tab]'s title as the tabs show it: a table's schema only when its data
/// source shows several.
String tabTitle(BuildContext context, WidgetRef ref, WorkspaceTab tab) {
  String table(ConnectionTab tab, String name, String? schema) =>
      schema == null || !ref.watch(showsSeveralSchemasProvider(tab.profile.id))
      ? name
      : '$schema.$name';
  final l = context.l10n;
  return switch (tab) {
    TableTab(table: final name, :final schema) => table(tab, name, schema),
    ConsoleTab(target: (:final kind, table: final name, :final schema)?) =>
      switch (kind) {
        TableConsole.queries => l.queryConsoleTitle(table(tab, name, schema)),
        // Panels of a table tab, never tabs.
        TableConsole.ddl || TableConsole.changes => tab.title,
      },
    ConsoleTab(:final title) => title,
    StructureTab(table: final name, :final schema) => l.structureTabTitle(
      table(tab, name, schema),
    ),
    SettingsTab() => l.settingsTabTitle,
  };
}

/// The open tabs and the active one's content, with the tabs in a row on
/// top or in a resizable column on the right ([TabPlacement]).
class WorkspaceTabs extends ConsumerStatefulWidget {
  const WorkspaceTabs({super.key});

  @override
  ConsumerState<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends ConsumerState<WorkspaceTabs> {
  /// Moves the tabs' content, with its state, when the placement changes.
  final _content = GlobalKey();

  /// Keep each tab's content when the tab changes place: [IndexedStack]
  /// wraps its children in widgets without keys, so a local key would only
  /// be matched within the same place.
  final _tabKeys = <String, GlobalKey>{};

  /// Each open tab's view, in the order the tabs were opened. The content
  /// keeps that order, not the tab list's: [IndexedStack] matches children
  /// by position, so a moved tab would move every view it passed to another
  /// parent, and rebuild it. A view is kept while its tab is the same
  /// object, so that switching tabs does not rebuild the hidden ones.
  final _views = <String, ({WorkspaceTab tab, Widget view})>{};

  /// The tab list takes the keyboard when clicked: arrows switch tabs and
  /// typing searches their titles.
  final _focus = FocusNode(debugLabel: 'workspace tabs');
  final _contentFocusRequests = ValueNotifier(0);

  /// The search typed into the tab list; empty when not searching.
  String _query = '';

  /// The tab column's search field, which shows [_query] and edits it.
  final _search = TextEditingController();
  late final _searchFocus = FocusNode(
    debugLabel: 'tab search',
    onKeyEvent: _onSearchKey,
  );

  /// The titles shown in the last build, in tab order.
  List<String> _titles = const [];

  /// Whether the last build had tabs; null before the first build, so that
  /// tabs restored on start keep the column's saved width.
  bool? _hadTabs;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _focus.dispose();
    _contentFocusRequests.dispose();
    super.dispose();
  }

  bool _matches(int index) =>
      _query.isEmpty || fuzzyMatch(_query, _titles[index]) != null;

  /// The first tab from [from] in [step] direction that matches the search,
  /// or null.
  int? _tabFrom(int from, int step) {
    for (var i = from; i >= 0 && i < _titles.length; i += step) {
      if (_matches(i)) return i;
    }
    return null;
  }

  void _activate(int? index) {
    if (index == null) return;
    final workspace = ref.read(workspaceProvider.notifier);
    workspace.activate(ref.read(workspaceProvider).tabs[index].id);
  }

  int get _activeIndex {
    final workspace = ref.read(workspaceProvider);
    return workspace.tabs.indexWhere((t) => t.id == workspace.activeId);
  }

  /// Searches for [query], going to the nearest matching tab.
  void _setQuery(String query) {
    setState(() => _query = query);
    if (_search.text != query) {
      _search.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    if (query.isEmpty) return;
    final from = math.max(0, _activeIndex);
    _activate(_tabFrom(from, 1) ?? _tabFrom(from, -1));
  }

  void _previous() {
    final index = _activeIndex;
    _activate(index < 0 ? null : _tabFrom(index - 1, -1));
  }

  void _next() => _activate(_tabFrom(_activeIndex + 1, 1));

  /// Gives the keyboard to the active tab's content, uncovering it.
  void _enterContent() {
    ref.read(floatingPaneProvider.notifier).close();
    _contentFocusRequests.value++;
  }

  /// Arrows go to the previous or next tab (the previous or next match
  /// while searching), typing searches the titles, Enter gives the
  /// keyboard to the tab's content.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // The search field edits the query itself, and its keys bubble up here.
    if (_searchFocus.hasPrimaryFocus || !isListKey(event)) {
      return KeyEventResult.ignored;
    }
    final query = editSpeedSearch(_query, event);
    if (query != null) {
      _setQuery(query);
      return KeyEventResult.handled;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowRight:
        _next();
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.arrowLeft:
        _previous();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _enterContent();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// In the search field, Up and Down go from match to match, Enter gives
  /// the keyboard to the tab's content and Escape clears the search; the
  /// other keys edit the text.
  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (!isListKey(event)) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _next();
      case LogicalKeyboardKey.arrowUp:
        _previous();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _enterContent();
      case LogicalKeyboardKey.escape when _query.isNotEmpty:
        _setQuery('');
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  int get _matchCount => [
    for (var i = 0; i < _titles.length; i++)
      if (_matches(i)) i,
  ].length;

  /// [list] taking the keyboard on a click, with the search over it: a
  /// field in the column on the right, which then shows only the matching
  /// tabs, a bar over the row while searching.
  Widget _focusable(Widget list, {required bool column}) => Focus(
    focusNode: _focus,
    onKeyEvent: _onKey,
    // A search lasts while the list (or its field) has the keyboard.
    onFocusChange: (focused) {
      // The active tab shows whether the list has the keyboard.
      setState(() {});
      if (!focused && _query.isNotEmpty) _setQuery('');
    },
    child: Column(
      // A row of tabs is as high as it is; a column takes its pane.
      mainAxisSize: column ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (column)
          Padding(
            // The tiles under it add their own gap.
            padding: const EdgeInsets.fromLTRB(
              Panel.inset,
              Panel.inset,
              Panel.inset,
              Panel.inset - _TabTile._gap,
            ),
            child: SizedBox(
              height: Panel.fieldHeight(context),
              child: SearchField(
                controller: _search,
                focusNode: _searchFocus,
                hint: context.l10n.tabSearchHint,
                noMatches: _query.isNotEmpty && _matchCount == 0,
                onChanged: _setQuery,
              ),
            ),
          )
        else if (_query.isNotEmpty)
          SpeedSearchBar(query: _query, matches: _matchCount),
        Flexible(
          fit: column ? FlexFit.tight : FlexFit.loose,
          // A press on the tabs does not take the keyboard from the search
          // field, which would end the search and show every tab under the
          // pointer; the list takes it on release.
          child: TextFieldTapRegion(
            child: Listener(
              // On release: on press the editor still drops its focus, which
              // would undo the request.
              onPointerUp: (_) => _focus.requestFocus(),
              child: list,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return TabFocusScope(
      listFocus: _focus,
      contentFocusRequests: _contentFocusRequests,
      child: _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final workspace = ref.watch(workspaceProvider);
    final placement = ref.watch(
      shellSettingsProvider.select((s) => s.tabPlacement),
    );
    final tabs = workspace.tabs;
    _tabKeys.removeWhere((id, _) => !tabs.any((t) => t.id == id));
    _titles = [for (final tab in tabs) tabTitle(context, ref, tab)];
    final focused = _focus.hasFocus;
    final open = {for (final tab in tabs) tab.id};
    _views.removeWhere((id, _) => !open.contains(id));
    for (final tab in tabs) {
      if (!identical(_views[tab.id]?.tab, tab)) {
        _views[tab.id] = (
          tab: tab,
          view: switch (tab) {
            ConsoleTab() => ConsoleView(tab: tab),
            TableTab() => TableDataView(tab: tab),
            StructureTab() => StructureView(tab: tab),
            SettingsTab() => SettingsPage(tab: tab),
          },
        );
      }
    }
    final order = _views.keys.toList();
    final active = order.indexOf(workspace.activeId ?? '');
    final content = KeyedSubtree(
      key: _content,
      child: tabs.isEmpty
          ? Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.all(16),
              child: Text(
                context.l10n.noTabsHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : IndexedStack(
              index: active < 0 ? 0 : active,
              children: [
                for (final (i, id) in order.indexed)
                  KeyedSubtree(
                    key: _tabKeys.putIfAbsent(id, GlobalKey.new),
                    // Hidden tabs keep their state but must not take focus or
                    // keyboard shortcuts. Their tooltips go at once: a tooltip
                    // fades out on its tab's ticker, which a hidden tab stops,
                    // so a button that switches tabs would leave its tooltip
                    // standing.
                    child: ExcludeFocus(
                      excluding: i != active,
                      child: TooltipVisibility(
                        visible: i == active,
                        child: TickerMode(
                          enabled: i == active,
                          child: _views[id]!.view,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
    final firstOpened = _hadTabs == false && tabs.isNotEmpty;
    _hadTabs = tabs.isNotEmpty;
    switch (placement) {
      case TabPlacement.top:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _focusable(
              _TabRow(
                tabs: tabs,
                pinned: workspace.pinned,
                activeId: workspace.activeId,
                query: _query,
                focused: focused,
              ),
              column: false,
            ),
            const Divider(height: 1),
            Expanded(child: WindowEdge(atTop: false, child: content)),
          ],
        );
      case TabPlacement.right:
        // The tab that opens into an empty column sets its width, as wide as
        // its title needs; from then on only the user resizes the column, and
        // longer titles are cut to it.
        final width =
            _TabTile.widthFor(
              context,
              tabs.isEmpty ? '' : tabTitle(context, ref, tabs.first),
            ) +
            2 * _TabColumn.padding;
        if (firstOpened) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(paneSizeProvider(Pane.tabColumn).notifier).resize(width);
          });
        }
        return SplitView(
          pane: Pane.tabColumn,
          axis: Axis.horizontal,
          fixedSecond: true,
          initialSize: width,
          minSize: _TabTile.minWidth + 2 * _TabColumn.padding,
          minRestSize: 300,
          first: content,
          hiddenSize: PaneToggle.hiddenWidth,
          second: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Panel(
              headerPadding: const EdgeInsets.symmetric(horizontal: 4),
              header: const Row(
                children: [PaneToggle.tabColumn(), Spacer(), _SettingsButton()],
              ),
              body: _focusable(
                _TabColumn(
                  tabs: _query.isEmpty
                      ? tabs
                      : [
                          for (final (i, tab) in tabs.indexed)
                            if (_matches(i)) tab,
                        ],
                  pinned: workspace.pinned,
                  activeId: workspace.activeId,
                  query: _query,
                  focused: focused,
                ),
                column: true,
              ),
            ),
          ),
        );
    }
  }
}

class _SettingsButton extends ConsumerWidget {
  const _SettingsButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: context.l10n.withShortcut(
      context.l10n.settingsButtonTooltip,
      ref.watch(keymapProvider).primary(CommonCommand.openSettings),
    ),
    iconSize: 18,
    onPressed: () {
      ref.read(floatingPaneProvider.notifier).close();
      ref.read(workspaceProvider.notifier).openSettings();
    },
    icon: const Icon(Icons.settings_outlined),
  );
}

/// Tabs side by side; the mouse wheel scrolls them, and the active tab is
/// scrolled into view. The pinned tabs ([_PinnedSplit]) stay at the start.
class _TabRow extends ConsumerStatefulWidget {
  const _TabRow({
    required this.tabs,
    required this.pinned,
    required this.activeId,
    required this.query,
    required this.focused,
  });

  final List<WorkspaceTab> tabs;
  final Set<String> pinned;
  final String? activeId;
  final String query;

  /// The tab list has the keyboard.
  final bool focused;

  @override
  ConsumerState<_TabRow> createState() => _TabRowState();
}

class _TabRowState extends ConsumerState<_TabRow> {
  final _scroll = GlidingScrollController();
  final _pinnedScroll = GlidingScrollController();
  final _keys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealActive());
  }

  @override
  void didUpdateWidget(_TabRow old) {
    super.didUpdateWidget(old);
    if (old.activeId != widget.activeId ||
        old.tabs.length != widget.tabs.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealActive());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pinnedScroll.dispose();
    super.dispose();
  }

  void _revealActive() {
    final context = _keys[widget.activeId]?.currentContext;
    if (!mounted || context == null) return;
    for (final policy in const [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  }

  /// A vertical wheel scrolls the row: a mouse has no horizontal one.
  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_scroll.hasClients) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      final delta = (event as PointerScrollEvent).scrollDelta;
      _scroll.position.pointerScroll(delta.dy != 0 ? delta.dy : delta.dx);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    _keys.removeWhere((id, _) => !tabs.any((t) => t.id == id));
    final workspace = ref.read(workspaceProvider.notifier);
    final titles = {
      for (final tab in tabs) tab.id: tabTitle(context, ref, tab),
    };
    final (:pinned, :rest) = _PinnedSplit.of(tabs, widget.pinned);
    // Every tile is built, so any of them can be scrolled to.
    Widget line(
      List<WorkspaceTab> tabs, {
      required ScrollController controller,
    }) => SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      child: _TabLine(
        axis: Axis.horizontal,
        tabs: tabs,
        keys: {
          for (final tab in tabs)
            tab.id: _keys.putIfAbsent(tab.id, GlobalKey.new),
        },
        activeId: widget.activeId,
        query: widget.query,
        focused: widget.focused,
      ),
    );
    return Container(
      // As high as the bands of the panes beside it.
      height: PanelHeader.height(context),
      padding: EdgeInsets.only(bottom: WindowEdge.insetBelow(context)),
      child: Row(
        children: [
          Expanded(
            child: Listener(
              onPointerSignal: _wheel,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context)
                    .copyWith(scrollbars: false),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      if (pinned.isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth:
                                constraints.maxWidth * _PinnedSplit.maxShare,
                          ),
                          child: line(pinned, controller: _pinnedScroll),
                        ),
                      Expanded(
                        child: _StuckLine(
                          scroll: _scroll,
                          axis: Axis.horizontal,
                          shown: pinned.isNotEmpty,
                          child: Scrollbar(
                            controller: _scroll,
                            thickness: 3,
                            child: line(rest, controller: _scroll),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          MenuButton<String>(
            tooltip: context.l10n.allTabsTooltip,
            icon: const Icon(Icons.expand_more),
            selected: widget.activeId,
            onSelected: workspace.activate,
            choices: () => [
              for (final tab in tabs) Choice(tab.id, titles[tab.id]!),
            ],
          ),
          const _SettingsButton(),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Tabs one under another, as wide as their column; the active tab is
/// scrolled into view.
class _TabColumn extends StatefulWidget {
  const _TabColumn({
    required this.tabs,
    required this.pinned,
    required this.activeId,
    required this.query,
    required this.focused,
  });

  final List<WorkspaceTab> tabs;
  final Set<String> pinned;
  final String? activeId;
  final String query;
  final bool focused;

  /// From the column's sides to the tiles' own gap, so that the tiles keep
  /// [Panel.inset] from them.
  static const padding = Panel.inset - _TabTile._gap;

  @override
  State<_TabColumn> createState() => _TabColumnState();
}

class _TabColumnState extends State<_TabColumn> {
  final _keys = <String, GlobalKey>{};
  final _scroll = GlidingScrollController();
  final _pinnedScroll = GlidingScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    _pinnedScroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_TabColumn old) {
    super.didUpdateWidget(old);
    if (old.activeId != widget.activeId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _keys[widget.activeId]?.currentContext;
        if (!mounted || context == null) return;
        for (final policy in const [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          Scrollable.ensureVisible(context, alignmentPolicy: policy);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    _keys.removeWhere((id, _) => !tabs.any((t) => t.id == id));
    if (tabs.isEmpty) {
      if (widget.query.isEmpty) return const SizedBox.shrink();
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          context.l10n.noMatchingTabs,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    final (:pinned, :rest) = _PinnedSplit.of(tabs, widget.pinned);
    // Every tile is built, so any of them can be scrolled to.
    Widget line(
      List<WorkspaceTab> tabs, {
      required ScrollController controller,
    }) => SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.symmetric(horizontal: _TabColumn.padding),
      child: _TabLine(
        axis: Axis.vertical,
        tabs: tabs,
        keys: {
          for (final tab in tabs)
            tab.id: _keys.putIfAbsent(tab.id, GlobalKey.new),
        },
        activeId: widget.activeId,
        query: widget.query,
        focused: widget.focused,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pinned.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * _PinnedSplit.maxShare,
              ),
              child: line(pinned, controller: _pinnedScroll),
            ),
          Expanded(
            child: _StuckLine(
              scroll: _scroll,
              axis: Axis.vertical,
              shown: pinned.isNotEmpty,
              child: line(rest, controller: _scroll),
            ),
          ),
        ],
      ),
    );
  }
}

/// The line along the start edge of the scrolling tabs while they are
/// scrolled, as under a tree's stuck rows: the pinned tabs before it stay
/// while the others pass under it. It lies over the tabs, so they do not
/// move when it shows.
class _StuckLine extends StatelessWidget {
  const _StuckLine({
    required this.scroll,
    required this.axis,
    required this.shown,
    required this.child,
  });

  final ScrollController scroll;
  final Axis axis;

  /// There are pinned tabs to stick.
  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The same structure without pinned tabs: pinning the first one must
    // not build the scrolling tabs again, which would lose their offset.
    final vertical = axis == Axis.vertical;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned(
          left: 0,
          top: 0,
          right: vertical ? 0 : null,
          bottom: vertical ? null : 0,
          width: vertical ? null : 1,
          height: vertical ? 1 : null,
          child: IgnorePointer(
            child: ListenableBuilder(
              listenable: scroll,
              builder: (context, _) => Visibility(
                visible:
                    shown &&
                    // Revealing the first tab scrolls by up to its tile's
                    // gap, which hides nothing.
                    scroll.positions.any(
                      (p) => p.hasPixels && p.pixels > _TabTile._gap,
                    ),
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The pinned tabs stay at the start of the tab row or column while the
/// others scroll: they are a line of their own before the scrolling one.
/// The workspace keeps them first and moves a tab only within its group
/// ([WorkspaceNotifier.move]), so dragging stays within each line.
abstract final class _PinnedSplit {
  /// The most of the row's width (or the column's height) the pinned tabs
  /// take; beyond it they scroll on their own, and the others stay in view.
  static const maxShare = 0.6;

  static ({List<WorkspaceTab> pinned, List<WorkspaceTab> rest}) of(
    List<WorkspaceTab> tabs,
    Set<String> pinned,
  ) => (
    pinned: [
      for (final t in tabs)
        if (pinned.contains(t.id)) t,
    ],
    rest: [
      for (final t in tabs)
        if (!pinned.contains(t.id)) t,
    ],
  );
}

/// Tiles one after another along [axis]; dragging a tile moves its tab.
///
/// The dragged tab becomes active, a copy of its tile follows the pointer
/// above the others, and the tiles between its old and new place step
/// aside. The tab moves on release.
class _TabLine extends ConsumerStatefulWidget {
  const _TabLine({
    required this.axis,
    required this.tabs,
    required this.keys,
    required this.activeId,
    required this.query,
    required this.focused,
  });

  final Axis axis;
  final List<WorkspaceTab> tabs;

  /// The key of each tab's tile, by tab id: the owner scrolls tiles into
  /// view with them.
  final Map<String, GlobalKey> keys;

  final String? activeId;

  /// See [_TabTile.query] and [_TabTile.focused].
  final String query;
  final bool focused;

  @override
  ConsumerState<_TabLine> createState() => _TabLineState();
}

/// A tile being dragged, in the line's coordinates (logical pixels).
class _TabDrag {
  _TabDrag(this.from, this.slots, this.grab) : target = from;

  final int from;

  /// The copy of the dragged tile that follows the pointer, kept until the
  /// line changes.
  Widget? copy;

  /// Every tile's place when the drag started.
  final List<Rect> slots;

  /// Where the pointer went down, along the line.
  final double grab;

  /// How far the dragged tile is from its place, along the line.
  double delta = 0;

  /// The index the dragged tab moves to on release.
  int target;
}

class _TabLineState extends ConsumerState<_TabLine> {
  _TabDrag? _drag;

  /// The tiles with their drag handlers, built when the line changes: a
  /// drag only moves them, and must not rebuild every tile on each pointer
  /// move.
  late List<Widget> _tiles = _buildTiles();

  /// Each tab's tile, kept while it would be built the same: switching or
  /// moving a tab rebuilds only the tiles that change.
  final _tileOf = <String, _TabTile>{};

  _TabTile _tile(WorkspaceTab tab) {
    final active = tab.id == widget.activeId;
    final kept = _tileOf[tab.id];
    if (kept != null &&
        identical(kept.tab, tab) &&
        kept.active == active &&
        kept.query == widget.query &&
        kept.focused == widget.focused) {
      return kept;
    }
    return _tileOf[tab.id] = _TabTile(
      tab: tab,
      active: active,
      vertical: !_horizontal,
      query: widget.query,
      focused: widget.focused,
    );
  }

  List<Widget> _buildTiles() {
    final open = {for (final tab in widget.tabs) tab.id};
    _tileOf.removeWhere((id, _) => !open.contains(id));
    return [
      for (final (i, tab) in widget.tabs.indexed)
        RawGestureDetector(
          gestures: {
            _TabDragRecognizer:
                GestureRecognizerFactoryWithHandlers<_TabDragRecognizer>(
                  _TabDragRecognizer.new,
                  (recognizer) => recognizer
                    // The tile follows the point it was grabbed by.
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onStart = ((details) => _onStart(i, details))
                    ..onUpdate = _onUpdate
                    ..onEnd = ((_) => _onEnd())
                    ..onCancel = _onEnd,
                ),
          },
          child: _tile(tab),
        ),
    ];
  }

  bool get _horizontal => widget.axis == Axis.horizontal;

  double _start(Rect rect) => _horizontal ? rect.left : rect.top;

  double _extent(Rect rect) => _horizontal ? rect.width : rect.height;

  double _center(Rect rect) => _start(rect) + _extent(rect) / 2;

  Offset _along(double distance) =>
      _horizontal ? Offset(distance, 0) : Offset(0, distance);

  RenderBox get _box => context.findRenderObject()! as RenderBox;

  /// The pointer's position along the line. The line converts it itself:
  /// the interface scale makes screen and line coordinates differ.
  double _pointer(Offset global) {
    final local = _box.globalToLocal(global);
    return _horizontal ? local.dx : local.dy;
  }

  @override
  void didUpdateWidget(_TabLine old) {
    super.didUpdateWidget(old);
    // The measured places are wrong once a tab opens, closes or moves.
    if (!listEquals(old.tabs, widget.tabs)) _drag = null;
    _drag?.copy = null;
    _tiles = _buildTiles();
  }

  void _onStart(int index, DragStartDetails details) {
    final line = _box;
    final slots = [
      for (final tab in widget.tabs)
        if (widget.keys[tab.id]!.currentContext?.findRenderObject()
            case final RenderBox tile)
          tile.localToGlobal(Offset.zero, ancestor: line) & tile.size,
    ];
    if (slots.length != widget.tabs.length) return;
    setState(
      () => _drag = _TabDrag(index, slots, _pointer(details.globalPosition)),
    );
    ref.read(workspaceProvider.notifier).activate(widget.tabs[index].id);
  }

  void _onUpdate(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final slot = drag.slots[drag.from];
    final length = _horizontal ? _box.size.width : _box.size.height;
    // The tile stays within the line.
    final delta = (_pointer(details.globalPosition) - drag.grab).clamp(
      -_start(slot),
      length - _start(slot) - _extent(slot),
    );
    // A tile is passed when the dragged tile's leading edge crosses its
    // middle: a test on the dragged tile's middle would never pass a last
    // tile narrower than the dragged one or as wide.
    final start = _start(slot) + delta;
    final end = start + _extent(slot);
    var target = 0;
    for (final (i, other) in drag.slots.indexed) {
      if (i < drag.from && start >= _center(other) ||
          i > drag.from && end > _center(other)) {
        target++;
      }
    }
    setState(() {
      drag
        ..delta = delta
        ..target = target;
    });
  }

  void _onEnd() {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    if (drag.target != drag.from) {
      // Into the place of the tab it was dropped on: a line that shows
      // only some of the tabs counts them differently from the workspace.
      final target = widget.tabs[drag.target].id;
      ref
          .read(workspaceProvider.notifier)
          .move(
            widget.tabs[drag.from].id,
            ref.read(workspaceProvider).tabs.indexWhere((t) => t.id == target),
          );
    }
  }

  /// How far tile [index] steps aside to make room for the dragged one.
  double _shift(int index) {
    final drag = _drag;
    if (drag == null || index == drag.from) return 0;
    final room = _extent(drag.slots[drag.from]);
    if (drag.from < index && index <= drag.target) return -room;
    if (drag.target <= index && index < drag.from) return room;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final drag = _drag;
    final tiles = [
      for (final (i, tab) in widget.tabs.indexed)
        KeyedSubtree(
          key: widget.keys[tab.id],
          child: Transform.translate(
            offset: _along(_shift(i)),
            child: Opacity(
              // The copy above the line shows the dragged tile.
              opacity: i == drag?.from ? 0 : 1,
              child: _tiles[i],
            ),
          ),
        ),
    ];
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Flex(
          direction: widget.axis,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: tiles,
        ),
        if (drag != null)
          Positioned.fromRect(
            rect: drag.slots[drag.from].shift(_along(drag.delta)),
            child: drag.copy ??= IgnorePointer(
              child: Material(
                elevation: 4,
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(Corners.item),
                child: _tile(widget.tabs[drag.from]),
              ),
            ),
          ),
      ],
    );
  }
}

/// A drag that starts only after the pointer has moved a few pixels, so a
/// click that shakes a little still activates or closes the tab.
class _TabDragRecognizer extends PanGestureRecognizer {
  _TabDragRecognizer();

  static const _slop = 6.0;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > _slop;
}

/// The tabs whose tiles flash, with a count that makes each request new.
final _tabFlashProvider = NotifierProvider<_TabFlashes, (Set<String>, int)?>(
  _TabFlashes.new,
);

class _TabFlashes extends Notifier<(Set<String>, int)?> {
  var _count = 0;

  @override
  (Set<String>, int)? build() => null;

  void flash(Set<String> tabIds) => state = (tabIds, ++_count);
}

/// Pins or unpins tab [tabId] and flashes its tile: it changes place, and
/// the flash shows where it went.
void setPinned(WidgetRef ref, String tabId, {required bool pinned}) {
  final workspace = ref.read(workspaceProvider.notifier);
  pinned ? workspace.pin(tabId) : workspace.unpin(tabId);
  ref.read(_tabFlashProvider.notifier).flash({tabId});
}

/// Unpins every tab and flashes the ones that were pinned.
void unpinAllTabs(WidgetRef ref) {
  final pinned = ref.read(workspaceProvider).pinned;
  ref.read(workspaceProvider.notifier).unpinAll();
  ref.read(_tabFlashProvider.notifier).flash(pinned);
}

/// A tab tile's background, flashing ([MoveFlash]) when the tile is asked
/// to.
class _TabFlash extends ConsumerStatefulWidget {
  const _TabFlash({
    required this.tabId,
    required this.color,
    required this.shape,
    required this.child,
  });

  final String tabId;
  final Color color;
  final RoundedRectangleBorder shape;
  final Widget child;

  @override
  ConsumerState<_TabFlash> createState() => _TabFlashState();
}

class _TabFlashState extends ConsumerState<_TabFlash>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: MoveFlash.duration,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_tabFlashProvider, (_, flash) {
      if (flash?.$1.contains(widget.tabId) ?? false) {
        _controller.forward(from: 0);
      }
    });
    final accent = Theme.of(context).colorScheme.primary;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final k = _controller.isAnimating
            ? MoveFlash.strength(_controller.value)
            : 0.0;
        return Material(
          color: k == 0
              ? widget.color
              : Color.alphaBlend(
                  accent.withValues(alpha: MoveFlash.fillOpacity * k),
                  widget.color,
                ),
          shape: k == 0
              ? widget.shape
              : widget.shape.copyWith(
                  side: BorderSide(color: accent.withValues(alpha: k)),
                ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _TabTile extends ConsumerWidget {
  const _TabTile({
    required this.tab,
    required this.active,
    required this.vertical,
    required this.query,
    required this.focused,
  });

  final WorkspaceTab tab;
  final bool active;

  /// The search typed into the tab list: matching letters are marked.
  final String query;

  /// The tab list has the keyboard: the active tab shows it.
  final bool focused;

  /// In the column on the right: the title is cut to the column's width.
  final bool vertical;

  /// Space around a tile, along the line and across it.
  static const _gap = 3.0;
  static const _leftPadding = 10.0;
  static const _iconWidth = 15.0 + 6;
  static const _closeWidth = 4.0 + 24 + 4;

  /// A tile's width besides its title's.
  static const _chrome = 2 * _gap + _leftPadding + _iconWidth + _closeWidth;

  /// The narrowest tile, in logical pixels.
  static const minWidth = 140.0;

  /// The width a tile needs to show [title] whole, within limits that keep
  /// a long title from taking the window.
  static double widthFor(BuildContext context, String title) {
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = _chrome + painter.width.ceilToDouble();
    painter.dispose();
    return width.clamp(minWidth, 420.0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.read(workspaceProvider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.item),
      side: active && focused
          ? BorderSide(color: colors.chosenItemBorder)
          : BorderSide.none,
    );
    final pinned = ref.watch(
      workspaceProvider.select((w) => w.isPinned(tab.id)),
    );
    final title = tabTitle(context, ref, tab);
    final text = Text.rich(
      highlightMatches(
        title,
        query.isEmpty ? null : fuzzyMatch(query, title),
        colors,
      ),
      maxLines: 1,
      softWrap: false,
      overflow: vertical ? TextOverflow.ellipsis : TextOverflow.clip,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: active ? colors.onSurface : colors.onSurfaceVariant,
        fontWeight: active ? FontWeight.w600 : null,
      ),
    );
    final Widget label = vertical
        ? Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cut =
                    widthFor(context, title) - _chrome > constraints.maxWidth;
                return cut ? Tooltip(message: title, child: text) : text;
              },
            ),
          )
        : text;
    // One node for a screen reader: the title and whether it is the tab
    // shown.
    return Semantics(
      container: true,
      button: true,
      selected: active,
      child: Listener(
        // Middle click closes a tab, as its close button would: a pinned tab
        // has none.
        onPointerDown: (e) {
          if (e.buttons == kMiddleMouseButton && !pinned) {
            workspace.close(tab.id);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(_gap),
          child: _TabFlash(
            tabId: tab.id,
            color: active ? colors.chosenItem : Colors.transparent,
            shape: shape,
            child: InkWell(
              customBorder: shape,
              onTap: () {
                ref.read(floatingPaneProvider.notifier).close();
                workspace.activate(tab.id);
              },
              onSecondaryTapUp: (d) => showTabMenu(
                context,
                ref,
                tab,
                d.globalPosition,
                vertical: vertical,
              ),
              child: Container(
                height: vertical
                    ? UiFont.of(context).scale(30) - 2 * _gap
                    : null,
                padding: const EdgeInsets.only(left: _leftPadding, right: 4),
                child: Row(
                  children: [
                    Icon(
                      switch (tab) {
                        ConsoleTab() => Icons.terminal,
                        TableTab() => Icons.table_chart_outlined,
                        StructureTab() => Icons.edit_note,
                        SettingsTab() => Icons.settings_outlined,
                      },
                      size: 15,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    label,
                    const SizedBox(width: 4),
                    if (pinned)
                      IconButton(
                        tooltip: context.l10n.unpinTabTooltip,
                        iconSize: 14,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 24,
                          height: 24,
                        ),
                        onPressed: () => setPinned(ref, tab.id, pinned: false),
                        icon: const Icon(Icons.push_pin),
                      )
                    else
                      IconButton(
                        tooltip: context.l10n.withShortcut(
                          context.l10n.closeTabTooltip,
                          ref
                              .watch(keymapProvider)
                              .primary(CommonCommand.closeTab),
                        ),
                        iconSize: 14,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 24,
                          height: 24,
                        ),
                        onPressed: () => workspace.close(tab.id),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a tab's context menu does.
enum _TabAction {
  close,
  closeOthers,
  closeAll,
  closeAfter,
  copyReference,
  pin,
  unpin,
  unpinAll,
  reopenClosed,
  export;

  /// [vertical]: the tabs are in a column, so the tabs after one are below
  /// it.
  String label(AppLocalizations l, {required bool vertical}) => switch (this) {
    close => l.tabMenuClose,
    closeOthers => l.tabMenuCloseOthers,
    closeAll => l.tabMenuCloseAll,
    closeAfter => vertical ? l.tabMenuCloseBelow : l.tabMenuCloseRight,
    copyReference => l.tabMenuCopyReference,
    pin => l.tabMenuPin,
    unpin => l.tabMenuUnpin,
    unpinAll => l.tabMenuUnpinAll,
    reopenClosed => l.tabMenuReopenClosed,
    export => l.tabMenuExport,
  };

  IconData icon({required bool vertical}) => switch (this) {
    close => Icons.close,
    closeOthers => Icons.tab_unselected,
    closeAll => Icons.clear_all,
    closeAfter => vertical ? Icons.vertical_align_bottom : Icons.keyboard_tab,
    copyReference => Icons.content_copy,
    pin => Icons.push_pin_outlined,
    unpin => Icons.push_pin,
    unpinAll => Icons.layers_clear_outlined,
    reopenClosed => Icons.history,
    export => Icons.download,
  };

  /// The first item of its group: closing, copying, pinning, reopening,
  /// exporting.
  bool get startsGroup => switch (this) {
    copyReference || pin || unpin || reopenClosed || export => true,
    close || closeOthers || closeAll || closeAfter || unpinAll => false,
  };

  /// The command with the same effect, whose shortcut the menu shows.
  CommandSpec? get command => switch (this) {
    close => CommonCommand.closeTab,
    reopenClosed => CommonCommand.reopenClosedTab,
    closeOthers ||
    closeAll ||
    closeAfter ||
    copyReference ||
    pin ||
    unpin ||
    unpinAll ||
    export => null,
  };
}

/// The context menu of [tab], at [position] on the screen. [vertical]: the
/// tabs are in a column.
Future<void> showTabMenu(
  BuildContext context,
  WidgetRef ref,
  WorkspaceTab tab,
  Offset position, {
  required bool vertical,
}) async {
  final l = context.l10n;
  final colors = Theme.of(context).colorScheme;
  final keymap = ref.read(keymapProvider);
  final workspace = ref.read(workspaceProvider);
  final index = workspace.tabs.indexWhere((t) => t.id == tab.id);
  bool closable(WorkspaceTab t) => t.id != tab.id && !workspace.isPinned(t.id);
  final reference = switch (tab) {
    ConsoleTab(target: null, :final profile) => profile.name,
    ConnectionTab(:final title) => title,
    SettingsTab() => null,
  };
  final actions = [
    _TabAction.close,
    _TabAction.closeOthers,
    _TabAction.closeAll,
    _TabAction.closeAfter,
    if (reference != null) _TabAction.copyReference,
    if (workspace.isPinned(tab.id)) ...[
      _TabAction.unpin,
      _TabAction.unpinAll,
    ] else
      _TabAction.pin,
    _TabAction.reopenClosed,
    if (tab is TableTab || tab is ConsoleTab) _TabAction.export,
  ];
  final choice = await showChoiceMenu<_TabAction>(
    context,
    position: position,
    choices: [
      for (final action in actions)
        Choice(
          action,
          action.label(l, vertical: vertical),
          leading: Icon(
            action.icon(vertical: vertical),
            size: 16,
            color: colors.onSurfaceVariant,
          ),
          detail: switch (action.command) {
            final command? => keymap.primary(command)?.label,
            null => null,
          },
          startsGroup: action.startsGroup,
          alsoMatches: action.label(englishStrings, vertical: vertical),
          enabled: switch (action) {
            _TabAction.closeOthers => workspace.tabs.any(closable),
            _TabAction.closeAll => workspace.tabs.any(
              (t) => !workspace.isPinned(t.id),
            ),
            _TabAction.closeAfter =>
              workspace.tabs.skip(index + 1).any(closable),
            _TabAction.reopenClosed => workspace.canReopen,
            _TabAction.export =>
              ref.read(queryTabProvider(tab.id)).table != null,
            _TabAction.close ||
            _TabAction.copyReference ||
            _TabAction.pin ||
            _TabAction.unpin ||
            _TabAction.unpinAll => true,
          },
        ),
    ],
  );
  if (choice == null || !context.mounted) return;
  final notifier = ref.read(workspaceProvider.notifier);
  switch (choice.value) {
    case _TabAction.close:
      notifier.close(tab.id);
    case _TabAction.closeOthers:
      notifier.closeOthers(tab.id);
    case _TabAction.closeAll:
      notifier.closeAll();
    case _TabAction.closeAfter:
      notifier.closeAfter(tab.id);
    case _TabAction.copyReference:
      await Clipboard.setData(ClipboardData(text: reference!));
    case _TabAction.pin:
      setPinned(ref, tab.id, pinned: true);
    case _TabAction.unpin:
      setPinned(ref, tab.id, pinned: false);
    case _TabAction.unpinAll:
      unpinAllTabs(ref);
    case _TabAction.reopenClosed:
      notifier.reopenClosed();
    case _TabAction.export:
      if (tab is! ConnectionTab) return;
      final format = await showChoiceMenu<ExportFormat>(
        context,
        position: position,
        choices: [
          for (final f in ExportFormat.values)
            Choice(f, exportFormatLabel(l, f)),
        ],
      );
      if (format == null || !context.mounted) return;
      await exportTabResult(context, ref, tab, format.value);
  }
}
