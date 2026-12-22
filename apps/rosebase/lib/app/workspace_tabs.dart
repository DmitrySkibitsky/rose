import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../core/table_export.dart';
import '../features/explorer/source_color.dart';
import '../features/forms/access_form_view.dart';
import '../features/forms/vba_module_view.dart';
import '../features/reports/report_view.dart';
import '../features/query/console_view.dart';
import '../features/query/table_data_view.dart';
import '../features/results/export_result.dart';
import '../features/settings/settings_page.dart';
import '../features/structure/structure_view.dart';
import '../grid/move_flash.dart';
import '../drivers/connection_profile.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';
import '../state/profiles.dart';
import '../state/query_tab.dart';
import '../state/requests.dart';
import '../state/schema_providers.dart';
import '../state/settings.dart';
import '../state/table_editor.dart';
import '../state/unsaved_files.dart';
import '../state/workspace.dart';
import 'commands.dart';
import 'empty_workspace.dart';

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
        .queries => l.queryConsoleTitle(table(tab, name, schema)),
        // Panels of a table tab, never tabs.
        .ddl || .changes => tab.title,
      },
    ConsoleTab(:final title) => title,
    StructureTab(table: final name, :final schema) => l.structureTabTitle(
      table(tab, name, schema),
    ),
    FormTab(:final form) => form,
    ModuleTab(:final module) => module,
    ReportTab(:final report) => report,
    SettingsTab() => l.settingsTabTitle,
  };
}

/// The open tabs and the active one's content, with the tabs in a row on
/// top or in a resizable column on the right ([TabPlacement]).
class const WorkspaceTabs({
  super.key,

  /// Grows each time the active tab's content should take the keyboard:
  /// on Enter in the tab list, or from the workspace.
  required final ValueNotifier<int> contentFocusRequests,
}) extends ConsumerStatefulWidget {
  /// The narrowest a tab's content gets beside the panes, in logical
  /// pixels: a table's toolbar keeps its actions up to Submit in sight
  /// (`test/app/workspace/content_width_test.dart`).
  static double contentMinWidth(BuildContext context) =>
      UiFont.of(context).scale(590);

  /// The narrowest the tabs and their content get together: the content's
  /// least, and the tab column at its least beside it. A wider column gives
  /// way to the content (its own split keeps the content's least).
  static double minWidth(BuildContext context, WidgetRef ref) {
    final content = contentMinWidth(context);
    return switch (ref.watch(
      shellSettingsProvider.select((s) => s.tabPlacement),
    )) {
      .top => content,
      .right => content + _TabColumn.minWidth,
    };
  }

  @override
  ConsumerState<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState() extends ConsumerState<WorkspaceTabs> {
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

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _focus.dispose();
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
    widget.contentFocusRequests.value++;
  }

  /// The tab list takes the keyboard, its column shown first.
  /// In the column the keyboard goes to the search field over the tabs,
  /// which names the keys that lead here and walks the tabs too.
  void _enterList() {
    if (ref.read(shellSettingsProvider).tabPlacement == .right) {
      _searchFocus.requestFocus();
      return;
    }
    _focus.requestFocus();
  }

  /// Arrows go to the previous or next tab (the previous or next match
  /// while searching), typing searches the titles, Enter gives the
  /// keyboard to the tab's content.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // The search field edits the query itself, and its keys bubble up here.
    if (_searchFocus.hasPrimaryFocus || !isListKey(event)) {
      return .ignored;
    }
    final query = editSpeedSearch(_query, event);
    if (query != null) {
      _setQuery(query);
      return .handled;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowRight:
        _next();
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.arrowLeft:
        _previous();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        _enterContent();
      default:
        return .ignored;
    }
    return .handled;
  }

  /// In the search field, Up and Down go from match to match, Enter gives
  /// the keyboard to the tab's content and Escape clears the search; the
  /// other keys edit the text.
  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (!isListKey(event)) return .ignored;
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
        return .ignored;
    }
    return .handled;
  }

  int get _matchCount => [
    for (var i = 0; i < _titles.length; i++)
      if (_matches(i)) i,
  ].length;

  /// [list] taking the keyboard on a click, with the search over it: a
  /// field in the column on the right, which then shows only the matching
  /// tabs, a bar over the row while searching.
  Widget _focusable(Widget list, {required bool column}) => FocusBlock(
    kind: WorkspaceBlock.tabs,
    onEnter: _enterList,
    child: _listFocus(list, column: column),
  );

  Widget _listFocus(Widget list, {required bool column}) => Focus(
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
      mainAxisSize: column ? .max : .min,
      crossAxisAlignment: .stretch,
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
                suffix: switch (ref
                    .watch(keymapProvider)
                    .primary(DbCommand.goToTabs)
                    ?.label) {
                  final keys? => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Center(widthFactor: 1, child: KeyHint(keys)),
                  ),
                  null => null,
                },
              ),
            ),
          )
        else if (_query.isNotEmpty)
          SpeedSearchBar(query: _query, matches: _matchCount),
        Flexible(
          fit: column ? .tight : .loose,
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
      contentFocusRequests: widget.contentFocusRequests,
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
            FormTab() => AccessFormView(tab: tab),
            ModuleTab() => VbaModuleView(tab: tab),
            ReportTab() => ReportView(tab: tab),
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
          ? const EmptyWorkspace()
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
    switch (placement) {
      case .top:
        return Column(
          crossAxisAlignment: .stretch,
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
            Expanded(child: content),
          ],
        );
      case .right:
        // As wide as the explorer until the user resizes it; never from the
        // tabs' titles, which would make it jump as tabs open and close.
        // Longer titles are cut to it.
        return SplitView(
          pane: Pane.tabColumn,
          axis: .horizontal,
          fixedSecond: true,
          initialSize:
              ref.watch(paneSizeProvider(Pane.explorer)) ?? Pane.explorerWidth,
          minSize: _TabColumn.minWidth,
          minRestSize: WorkspaceTabs.contentMinWidth(context),
          first: content,
          // The column draws its edge: the active tab covers it, and so
          // joins the content beside it.
          showsLine: false,
          second: DecoratedBox(
            decoration: BoxDecoration(
              color: Shades.of(context).chrome,
              border: Border(left: BorderSide(color: Shades.of(context).line)),
            ),
            child: _focusable(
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
                grouped: ref.watch(
                  dbSettingsProvider.select((s) => s.groupTabs),
                ),
              ),
              column: true,
            ),
          ),
        );
    }
  }
}

/// Opens the settings; in the title bar.
class const SettingsButton({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: context.l10n.withShortcut(
      context.l10n.settingsButtonTooltip,
      ref.watch(keymapProvider).primary(CommonCommand.openSettings),
    ),
    iconSize: 18,
    onPressed: () => ref.read(workspaceProvider.notifier).openSettings(),
    icon: const Icon(Icons.settings_outlined),
  );
}

/// Tabs side by side; the mouse wheel scrolls them, and the active tab is
/// scrolled into view. The pinned tabs ([_PinnedSplit]) stay at the start.
class const _TabRow({
  required final List<WorkspaceTab> tabs,
  required final Set<String> pinned,
  required final String? activeId,
  required final String query,

  /// The tab list has the keyboard.
  required final bool focused,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TabRow> createState() => _TabRowState();
}

class _TabRowState() extends ConsumerState<_TabRow> {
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
      scrollDirection: .horizontal,
      child: _TabLine(
        axis: .horizontal,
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
    final shades = Shades.of(context);
    // A DecoratedBox, not a Container: the active tab covers the line under
    // the row, and so joins the content under it.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: shades.chrome,
        border: Border(bottom: BorderSide(color: shades.line)),
      ),
      child: SizedBox(
        height: _TabTile.rowHeight(context),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: _TabTile.rowTop, left: 8),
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
                                    constraints.maxWidth *
                                    _PinnedSplit.maxShare,
                              ),
                              child: line(pinned, controller: _pinnedScroll),
                            ),
                          Expanded(
                            child: _StuckLine(
                              scroll: _scroll,
                              axis: .horizontal,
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
            ),
            IconButton(
              tooltip: context.l10n.withShortcut(
                context.l10n.commandNewConsoleTitle,
                ref.watch(keymapProvider).primary(DbCommand.newConsole),
              ),
              iconSize: 18,
              onPressed: () =>
                  Actions.maybeInvoke(context, const NewConsoleIntent()),
              icon: const Icon(Icons.add),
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
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// Tabs one under another, as wide as their column; the active tab is
/// scrolled into view.
class const _TabColumn({
  required final List<WorkspaceTab> tabs,
  required final Set<String> pinned,
  required final String? activeId,
  required final String query,
  required final bool focused,

  /// Runs of one data source's tabs are titled with it.
  required final bool grouped,
}) extends StatefulWidget {
  static const minWidth = _TabTile.minWidth + 2 * padding;

  /// From the column's sides to the tiles' own gap, so that the tiles keep
  /// [Panel.inset] from them.
  static const padding = Panel.inset - _TabTile._gap;

  @override
  State<_TabColumn> createState() => _TabColumnState();
}

class _TabColumnState() extends State<_TabColumn> {
  final _keys = <String, GlobalKey>{};
  final _titledKeys = <String, GlobalKey>{};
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
        // With its data source's title when it has one over it.
        final context =
            _titledKeys[widget.activeId]?.currentContext ??
            _keys[widget.activeId]?.currentContext;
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
    _titledKeys.removeWhere((id, _) => !tabs.any((t) => t.id == id));
    if (tabs.isEmpty) {
      if (widget.query.isEmpty) return const SizedBox.shrink();
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          context.l10n.noMatchingTabs,
          textAlign: .center,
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
      bool titled = false,
    }) => SingleChildScrollView(
      controller: controller,
      // From the column's left edge, where the active tab joins the content;
      // the tiles keep their own room on the right.
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: _TabLine(
        axis: .vertical,
        tabs: tabs,
        keys: {
          for (final tab in tabs)
            tab.id: _keys.putIfAbsent(tab.id, GlobalKey.new),
        },
        titledKeys: {
          for (final tab in tabs)
            tab.id: _titledKeys.putIfAbsent(tab.id, GlobalKey.new),
        },
        activeId: widget.activeId,
        query: widget.query,
        focused: widget.focused,
        titled: titled,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: .stretch,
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
              axis: .vertical,
              shown: pinned.isNotEmpty,
              child: line(rest, controller: _scroll, titled: widget.grouped),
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
class const _StuckLine({
  required final ScrollController scroll,
  required final Axis axis,

  /// There are pinned tabs to stick.
  required final bool shown,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // The same structure without pinned tabs: pinning the first one must
    // not build the scrolling tabs again, which would lose their offset.
    final vertical = axis == .vertical;
    return Stack(
      fit: .passthrough,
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
abstract final class _PinnedSplit() {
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

/// Tiles one after another along [axis]; dragging a tile moves its tab, and
/// dragging a data source's title moves the run of tabs under it.
///
/// A dragged tab becomes active, a copy of what is dragged follows the
/// pointer above the others, and the tiles between its old and new place
/// step aside. The tabs move on release. A run goes only between other
/// runs, never into one.
class const _TabLine({
  required final Axis axis,
  required final List<WorkspaceTab> tabs,

  /// The key of each tab's tile, by tab id: the owner scrolls tiles into
  /// view with them.
  required final Map<String, GlobalKey> keys,

  /// The key of a tab titled with its data source, around its title and
  /// tile: the owner scrolls both into view with it.
  final Map<String, GlobalKey> titledKeys = const {},
  required final String? activeId,

  /// See [_TabTile.query] and [_TabTile.focused].
  required final String query,
  required final bool focused,

  /// Runs of one data source's tabs are titled with it: the column's line
  /// of tabs that are not pinned.
  final bool titled = false,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TabLine> createState() => _TabLineState();
}

/// Tiles being dragged, in the line's coordinates (logical pixels).
class _TabDrag(
  final int from,

  /// How many tabs move from [from]: one, or a data source's run.
  final int count,

  /// A data source's run is dragged by its title.
  final bool run,

  /// The dragged tiles' place when the drag started, with their title when
  /// it moves with them.
  final Rect block,

  /// The other tiles the dragged ones pass, as the index of their first
  /// tile, how many they are and their place: each alone, or, for a run,
  /// the other runs.
  final List<({int first, int count, Rect rect})> others,

  /// Where the pointer went down, along the line.
  final double grab,
) {
  this : target = from;

  bool moves(int index) => from <= index && index < from + count;

  /// The copy of the dragged tile that follows the pointer, kept until the
  /// line changes.
  Widget? copy;

  /// How far the dragged tile is from its place, along the line.
  double delta = 0;

  /// How many of the other tabs end before the dragged ones on release.
  int target;
}

class _TabLineState() extends ConsumerState<_TabLine> {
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
    // Under a data source's title its tabs are set in, to read as its own.
    final indented = widget.titled && tab is ConnectionTab;
    final kept = _tileOf[tab.id];
    if (kept != null &&
        identical(kept.tab, tab) &&
        kept.active == active &&
        kept.query == widget.query &&
        kept.focused == widget.focused &&
        kept.indented == indented) {
      return kept;
    }
    return _tileOf[tab.id] = _TabTile(
      tab: tab,
      active: active,
      vertical: !_horizontal,
      query: widget.query,
      focused: widget.focused,
      indented: indented,
    );
  }

  /// In the column, the data source a run of its tabs starts, over the
  /// first of them.
  ConnectionTab? _groupAt(int i) {
    if (!widget.titled) return null;
    final tab = widget.tabs[i];
    if (tab is! ConnectionTab) return null;
    final before = i == 0 ? null : widget.tabs[i - 1];
    return before is ConnectionTab && before.profile.id == tab.profile.id
        ? null
        : tab;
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

  bool get _horizontal => widget.axis == .horizontal;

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

  /// The tabs from [index] that are titled with one data source.
  int _runAt(int index) {
    final tabs = widget.tabs;
    final first = tabs[index];
    if (first is! ConnectionTab) return 1;
    bool same(WorkspaceTab tab) =>
        tab is ConnectionTab && tab.profile.id == first.profile.id;
    var end = index + 1;
    while (end < tabs.length && same(tabs[end])) {
      end++;
    }
    return end - index;
  }

  /// Starts dragging tab [index], or with [run] the run of tabs under the
  /// data source's title over it.
  void _onStart(int index, DragStartDetails details, {bool run = false}) {
    final count = run ? _runAt(index) : 1;
    final line = _box;
    Rect? place(GlobalKey? key) =>
        switch (key?.currentContext?.findRenderObject()) {
          final RenderBox box =>
            box.localToGlobal(Offset.zero, ancestor: line) & box.size,
          _ => null,
        };
    final slots = [for (final tab in widget.tabs) ?place(widget.keys[tab.id])];
    if (slots.length != widget.tabs.length) return;
    final block = run
        ? (place(widget.titledKeys[widget.tabs[index].id]) ?? slots[index])
              .expandToInclude(slots[index + count - 1])
        : slots[index];
    final others = <({int first, int count, Rect rect})>[];
    for (var i = 0; i < widget.tabs.length; i++) {
      if (i == index) {
        i += count - 1;
        continue;
      }
      // A run passes others whole: it never lands inside one.
      final size = run ? _runAt(i) : 1;
      others.add((
        first: i,
        count: size,
        rect: slots[i].expandToInclude(slots[i + size - 1]),
      ));
      i += size - 1;
    }
    setState(
      () => _drag = _TabDrag(
        index,
        count,
        run,
        block,
        others,
        _pointer(details.globalPosition),
      ),
    );
    if (!run) {
      ref.read(workspaceProvider.notifier).activate(widget.tabs[index].id);
    }
  }

  void _onUpdate(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final block = drag.block;
    final length = _horizontal ? _box.size.width : _box.size.height;
    // The tiles stay within the line.
    final delta = (_pointer(details.globalPosition) - drag.grab).clamp(
      -_start(block),
      length - _start(block) - _extent(block),
    );
    // A tile is passed when the dragged tile's leading edge crosses its
    // middle: a test on the dragged tile's middle would never pass a last
    // tile narrower than the dragged one or as wide.
    final start = _start(block) + delta;
    final end = start + _extent(block);
    var target = 0;
    for (final other in drag.others) {
      if (other.first < drag.from && start >= _center(other.rect) ||
          other.first > drag.from && end > _center(other.rect)) {
        target += other.count;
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
    if (drag.target == drag.from) return;
    final moved = [
      for (final (i, tab) in widget.tabs.indexed)
        if (drag.moves(i)) tab.id,
    ];
    final others = [
      for (final (i, tab) in widget.tabs.indexed)
        if (!drag.moves(i)) tab.id,
    ];
    // Next to the tab it was dropped by: a line that shows only some of
    // the tabs counts them differently from the workspace.
    final rest = [
      for (final tab in ref.read(workspaceProvider).tabs)
        if (!moved.contains(tab.id)) tab.id,
    ];
    final index = drag.target < others.length
        ? rest.indexOf(others[drag.target])
        : rest.indexOf(others.last) + 1;
    ref.read(workspaceProvider.notifier).moveAll(moved, index);
  }

  /// How far tile [index] steps aside to make room for the dragged ones.
  double _shift(int index) {
    final drag = _drag;
    if (drag == null || drag.moves(index)) return 0;
    final room = _extent(drag.block);
    if (index < drag.from) return index >= drag.target ? room : 0;
    return index - drag.count < drag.target ? -room : 0;
  }

  @override
  Widget build(BuildContext context) {
    final drag = _drag;
    Widget keyed(int i, WorkspaceTab tab) => KeyedSubtree(
      key: widget.keys[tab.id],
      child: Opacity(
        // The copy above the line shows the dragged tile.
        opacity: drag?.moves(i) ?? false ? 0 : 1,
        child: _tiles[i],
      ),
    );
    // A data source's title stands outside the tile under it: the tile
    // alone is measured, dragged and scrolled to. The title moves with its
    // tile as the drag makes room, and goes while its own tile is dragged.
    final tiles = [
      for (final (i, tab) in widget.tabs.indexed)
        Transform.translate(
          offset: _along(_shift(i)),
          child: switch (_groupAt(i)) {
            null => keyed(i, tab),
            final group => Column(
              key: widget.titledKeys[tab.id],
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Opacity(
                  opacity: i == drag?.from ? 0 : 1,
                  child: RawGestureDetector(
                    gestures: {
                      _TabDragRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            _TabDragRecognizer
                          >(
                            _TabDragRecognizer.new,
                            (recognizer) => recognizer
                              ..dragStartBehavior = DragStartBehavior.down
                              ..onStart = ((details) =>
                                  _onStart(i, details, run: true))
                              ..onUpdate = _onUpdate
                              ..onEnd = ((_) => _onEnd())
                              ..onCancel = _onEnd,
                          ),
                    },
                    child: _TitlePadding(_GroupTitle(group.profile)),
                  ),
                ),
                keyed(i, tab),
              ],
            ),
          },
        ),
    ];
    return Stack(
      fit: .passthrough,
      children: [
        Flex(
          direction: widget.axis,
          crossAxisAlignment: .stretch,
          children: tiles,
        ),
        if (drag != null)
          Positioned.fromRect(
            rect: drag.block.shift(_along(drag.delta)),
            child: drag.copy ??= IgnorePointer(
              child: Material(
                elevation: 4,
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(Corners.item),
                child: switch (drag.run) {
                  false => _tile(widget.tabs[drag.from]),
                  true => Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    children: [
                      _TitlePadding(
                        _GroupTitle(
                          (widget.tabs[drag.from] as ConnectionTab).profile,
                        ),
                      ),
                      for (var i = drag.from; i < drag.from + drag.count; i++)
                        _tile(widget.tabs[i]),
                    ],
                  ),
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// A drag that starts only after the pointer has moved a few pixels, so a
/// click that shakes a little still activates or closes the tab.
class _TabDragRecognizer() extends PanGestureRecognizer {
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

class _TabFlashes() extends Notifier<(Set<String>, int)?> {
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
class const _TabFlash({
  required final String tabId,
  required final Color color,
  required final RoundedRectangleBorder shape,

  /// The active tab's line: along every side but its open one, where it
  /// joins the content.
  final ({Color color, _OpenSide open})? outline,
  required final Widget child,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_TabFlash> createState() => _TabFlashState();
}

class _TabFlashState()
    extends ConsumerState<_TabFlash>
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
      child: switch (widget.outline) {
        final outline? => CustomPaint(
          foregroundPainter: _OpenOutline(outline.color, outline.open),
          child: widget.child,
        ),
        null => widget.child,
      },
    );
  }
}

/// The side of the active tab that joins the content.
enum _OpenSide() {
  bottom,
  left,
}

/// A tab's outline, rounded away from its [open] side, which is left
/// without a line.
final class _OpenOutline(final Color color, final _OpenSide open)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const r = 7.0;
    const radius = Radius.circular(r);
    final right = size.width - 0.5;
    final bottom = size.height - 0.5;
    final path = switch (open) {
      .bottom =>
        Path()
          ..moveTo(0.5, size.height)
          ..lineTo(0.5, r)
          ..arcToPoint(const Offset(r, 0.5), radius: radius)
          ..lineTo(right - r + 0.5, 0.5)
          ..arcToPoint(Offset(right, r), radius: radius)
          ..lineTo(right, size.height),
      .left =>
        Path()
          ..moveTo(0, 0.5)
          ..lineTo(right - r + 0.5, 0.5)
          ..arcToPoint(Offset(right, r), radius: radius)
          ..lineTo(right, bottom - r + 0.5)
          ..arcToPoint(Offset(right - r + 0.5, bottom), radius: radius)
          ..lineTo(0, bottom),
    };
    canvas.drawPath(
      path,
      Paint()
        ..style = .stroke
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_OpenOutline old) =>
      old.color != color || old.open != open;
}

class const _TabTile({
  required final WorkspaceTab tab,
  required final bool active,

  /// In the column on the right: the title is cut to the column's width.
  required final bool vertical,

  /// The search typed into the tab list: matching letters are marked.
  required final String query,

  /// The tab list has the keyboard: the active tab shows it.
  required final bool focused,

  /// Its icon and title are set in by [_groupIndent], under its data
  /// source's title; the tile itself still starts at the column's edge,
  /// where the active one joins the content.
  final bool indented = false,
}) extends ConsumerWidget {
  /// Space around a tile, along the line and across it.
  static const _gap = 3.0;
  static const _leftPadding = 10.0;
  static const _iconWidth = 15.0 + 6;
  static const _closeWidth = 4.0 + 24 + 4;

  /// A tile's width besides its title's.
  static const _chrome = 2 * _gap + _leftPadding + _iconWidth + _closeWidth;

  /// The narrowest tile, in logical pixels.
  static const minWidth = 140.0;

  /// The row of tabs on top: the space above the tabs, in logical pixels,
  /// and the row's height with the line under it, which the active tab
  /// covers.
  static const rowTop = 6.0;
  static double rowHeight(BuildContext context) =>
      rowTop + UiFont.of(context).scale(30) + 1;

  /// A tab's title: a table's name in the code font, as the tree shows it.
  static TextStyle? titleStyle(BuildContext context, WorkspaceTab tab) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return switch (tab) {
      TableTab() || StructureTab() => style?.copyWith(
        fontFamily: AppFonts.of(context).code,
        fontSize: UiFont.of(context).text(12),
      ),
      _ => style,
    };
  }

  /// The width a tile needs to show [title] whole, within limits that keep
  /// a long title from taking the window.
  static double widthFor(BuildContext context, WorkspaceTab tab, String title) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: titleStyle(context, tab)),
      textDirection: .ltr,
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
    final shades = Shades.of(context);
    // Rounded away from the content, which the active tab joins: on top
    // above it, in the column on its right.
    final shape = RoundedRectangleBorder(
      borderRadius: vertical
          ? const BorderRadius.horizontal(right: Radius.circular(7))
          : const BorderRadius.vertical(top: Radius.circular(7)),
    );
    final pinned = ref.watch(
      workspaceProvider.select((w) => w.isPinned(tab.id)),
    );
    final title = tabTitle(context, ref, tab);
    final mark = switch (tab) {
      ConnectionTab(:final profile) => ref.watch(
        profileColorProvider(profile.id),
      ),
      SettingsTab() => null,
    };
    // Followed as the data source is switched, with the tab open.
    final readOnly = switch (tab) {
      ConnectionTab(:final profile) => ref.watch(
        profileReadOnlyProvider(profile.id),
      ),
      SettingsTab() => false,
    };
    final text = Text.rich(
      highlightMatches(
        title,
        query.isEmpty ? null : fuzzyMatch(query, title),
        colors,
      ),
      maxLines: 1,
      softWrap: false,
      overflow: vertical ? .ellipsis : .clip,
      style: titleStyle(context, tab)?.copyWith(
        color: active ? colors.onSurface : colors.onSurfaceVariant,
        fontWeight: active ? FontWeight.w600 : null,
      ),
    );
    // A title too long for the column loses its middle: tables named
    // alike differ at their ends.
    final Widget label = vertical
        ? Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cut =
                    widthFor(context, tab, title) - _chrome >
                    constraints.maxWidth;
                if (!cut) return text;
                return Tooltip(
                  message: title,
                  child: query.isEmpty
                      ? Text(
                          _middleCut(
                            title,
                            text.style,
                            constraints.maxWidth,
                            MediaQuery.textScalerOf(context),
                          ),
                          maxLines: 1,
                          softWrap: false,
                          style: text.style,
                        )
                      : text,
                );
              },
            ),
          )
        : text;
    final pending = switch (tab) {
      final TableTab table => ref.watch(
        tableEditorProvider(tableEditorKeyOf(table))
            .select((e) => e.hasChanges),
      ),
      ConsoleTab() => ref.watch(
        unsavedFilesProvider.select((ids) => ids.contains(tab.id)),
      ),
      _ => false,
    };
    // One node for a screen reader: the title and whether it is the tab
    // shown. The close button shows on the active tab and the one the
    // pointer is over; the others keep its room, so nothing moves.
    final tile = _Hovered(
      builder: (hovered) => Semantics(
        container: true,
        button: true,
        selected: active,
        child: Listener(
          // Middle click closes a tab, as its close button would: a pinned tab
          // has none.
          onPointerDown: (e) {
            if (e.buttons == kMiddleMouseButton && !pinned) {
              unawaited(closeTabs(context, ref, .tab, tab.id));
            }
          },
          child: Padding(
            padding: vertical
                ? const EdgeInsets.fromLTRB(0, 1, 8, 1)
                : const EdgeInsets.only(right: 2),
            child: _TabFlash(
              tabId: tab.id,
              // The colour of the content it joins: the settings stand on
              // the side panels' colour, every other tab on the content's. A
              // data source's colour marks only the tab's icon.
              color: active
                  ? switch (tab) {
                      SettingsTab() => shades.panel,
                      ConnectionTab() => shades.background,
                    }
                  : Colors.transparent,
              shape: shape,
              outline: active
                  ? (
                      color: focused ? colors.chosenItemBorder : shades.line,
                      open: vertical ? _OpenSide.left : _OpenSide.bottom,
                    )
                  : null,
              child: InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                customBorder: shape,
                onTap: () => workspace.activate(tab.id),
                onSecondaryTapUp: (d) => showTabMenu(
                  context,
                  ref,
                  tab,
                  d.globalPosition,
                  vertical: vertical,
                ),
                child: Container(
                  height: vertical ? UiFont.of(context).scale(30) : null,
                  padding: EdgeInsets.only(
                    left: _leftPadding + (indented ? _groupIndent : 0),
                    right: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        switch (tab) {
                          ConsoleTab(file: _?) => Icons.description_outlined,
                          ConsoleTab() => Icons.terminal,
                          TableTab() => Icons.table_chart_outlined,
                          StructureTab() => Icons.edit_note,
                          FormTab() => Icons.dynamic_form_outlined,
                          ModuleTab() => Icons.code,
                          ReportTab() => Icons.summarize_outlined,
                          SettingsTab() => Icons.settings_outlined,
                        },
                        size: 15,
                        color: switch (mark) {
                          final mark? => sourceColor(context, mark),
                          null when active => shades.text,
                          null => shades.muted,
                        },
                      ),
                      if (readOnly)
                        Tooltip(
                          message: context.l10n.readOnlySourceTooltip,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Icon(
                              Icons.lock_outline,
                              size: 13,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      const SizedBox(width: 6),
                      label,
                      if (pending) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: switch (tab) {
                            ConsoleTab() => context.l10n.unsavedChanges,
                            _ => context.l10n.pendingTabTooltip,
                          },
                          child: StatusDot(shades.warning),
                        ),
                      ],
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
                          onPressed: () =>
                              setPinned(ref, tab.id, pinned: false),
                          icon: const Icon(Icons.push_pin),
                        )
                      else
                        Opacity(
                          opacity: active || hovered ? 1 : 0,
                          child: IconButton(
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
                            onPressed: () =>
                                closeTabs(context, ref, .tab, tab.id),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tile;
  }
}

/// [text] cut in the middle, as much of its ends kept as [maxWidth] holds
/// in [style].
String _middleCut(
  String text,
  TextStyle? style,
  double maxWidth,
  TextScaler scaler,
) {
  final painter = TextPainter(
    textDirection: .ltr,
    textScaler: scaler,
    maxLines: 1,
  );
  bool fits(String candidate) {
    painter
      ..text = TextSpan(text: candidate, style: style)
      ..layout();
    return painter.width <= maxWidth;
  }

  String cut(int keep) {
    final head = (keep + 1) ~/ 2;
    return '${text.substring(0, head)}…'
        '${text.substring(text.length - (keep - head))}';
  }

  var low = 0;
  var high = text.length - 1;
  while (low < high) {
    final middle = (low + high + 1) ~/ 2;
    if (fits(cut(middle))) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  painter.dispose();
  return cut(low);
}

/// Builds its child again as the pointer comes over it and leaves.
class const _Hovered({required final Widget Function(bool hovered) builder})
    extends StatefulWidget {
  @override
  State<_Hovered> createState() => _HoveredState();
}

class _HoveredState() extends State<_Hovered> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: widget.builder(_hovered),
  );
}

/// What a tab's context menu does.
enum _TabAction() {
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
    ConsoleTab(target: null, file: final file?) => file,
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
  switch (choice.value) {
    case _TabAction.close:
      await closeTabs(context, ref, .tab, tab.id);
    case _TabAction.closeOthers:
      await closeTabs(context, ref, .others, tab.id);
    case _TabAction.closeAll:
      await closeTabs(context, ref, .all, tab.id);
    case _TabAction.closeAfter:
      await closeTabs(context, ref, .after, tab.id);
    case _TabAction.copyReference:
      await Clipboard.setData(ClipboardData(text: reference!));
    case _TabAction.pin:
      setPinned(ref, tab.id, pinned: true);
    case _TabAction.unpin:
      setPinned(ref, tab.id, pinned: false);
    case _TabAction.unpinAll:
      unpinAllTabs(ref);
    case _TabAction.reopenClosed:
      ref.read(workspaceProvider.notifier).reopenClosed();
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

/// How far a data source's tabs are set in under its title, in logical
/// pixels.
const _groupIndent = 12.0;

/// The title over a data source's tabs in the column: its colour as a short
/// bar, as the tree marks it, then its name.
/// The room around a data source's title over its tabs.
class const _TitlePadding(final Widget child) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: child);
}

class const _GroupTitle(final ConnectionProfile profile)
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A secondary click opens the data source's menu, as in the tree; a
    // drag moves its tabs, as a tab's tile does under the same hand.
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: .opaque,
        onSecondaryTapUp: (d) => ref
            .read(sourceMenuRequestProvider.notifier)
            .request(profile.id, d.globalPosition.dx, d.globalPosition.dy),
        child: Row(children: [Flexible(child: SourceLabel(profile))]),
      ),
    );
  }
}

/// Closes the tabs [how] closes from tab [id], after asking when any of
/// them has changes not saved to its SQL file.
Future<void> closeTabs(
  BuildContext context,
  WidgetRef ref,
  TabClosing how,
  String id,
) async {
  final workspace = ref.read(workspaceProvider);
  final closing = workspace.closedBy(how, id);
  final unsaved = ref.read(unsavedFilesProvider);
  final files = [
    for (final t in workspace.tabs)
      if (t case ConsoleTab(file: final file?)
          when closing.contains(t.id) && unsaved.contains(t.id))
        file,
  ];
  if (files.isNotEmpty) {
    final l = context.l10n;
    final close = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: l.closeUnsavedTitle,
        warning: l.closeUnsavedWarning,
        content: Text(files.join('\n')),
        confirmLabel: l.close,
        onConfirm: () => Navigator.of(context).pop(true),
      ),
    );
    if (close != true) return;
  }
  ref.read(workspaceProvider.notifier).closeBy(how, id);
}
