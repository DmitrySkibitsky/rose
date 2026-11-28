import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/query/console_view.dart';
import '../features/query/table_data_view.dart';
import '../state/schema_providers.dart';
import '../state/settings.dart';
import '../state/workspace.dart';
import 'split_view.dart';

/// [tab]'s title as the tabs show it: a table's schema only when its data
/// source shows several.
String tabTitle(WidgetRef ref, WorkspaceTab tab) => switch (tab) {
  TableTab(:final table, schema: _?)
      when !ref.watch(showsSeveralSchemasProvider(tab.profile.id)) =>
    table,
  _ => tab.title,
};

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

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(workspaceProvider);
    final placement = ref.watch(settingsProvider.select((s) => s.tabPlacement));
    final tabs = workspace.tabs;
    if (tabs.isEmpty) {
      return Center(
        child: Text(
          'Double-click a data source to open a console, or a table to see '
          'its data',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    final active = tabs.indexWhere((t) => t.id == workspace.activeId);
    final content = KeyedSubtree(
      key: _content,
      child: IndexedStack(
        index: active < 0 ? 0 : active,
        children: [
          for (final (i, tab) in tabs.indexed)
            KeyedSubtree(
              key: ValueKey(tab.id),
              // Hidden tabs keep their state but must not take focus or
              // keyboard shortcuts.
              child: ExcludeFocus(
                excluding: i != active,
                child: TickerMode(
                  enabled: i == active,
                  child: switch (tab) {
                    ConsoleTab() => ConsoleView(tab: tab),
                    TableTab() => TableDataView(tab: tab),
                  },
                ),
              ),
            ),
        ],
      ),
    );
    switch (placement) {
      case TabPlacement.top:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TabRow(tabs: tabs, activeId: workspace.activeId),
            const Divider(height: 1),
            Expanded(child: content),
          ],
        );
      case TabPlacement.right:
        // As wide as the first tab's title needs, and never narrower: later
        // titles are cut to the width instead.
        final width = _TabTile.widthFor(context, tabTitle(ref, tabs.first));
        return SplitView(
          axis: Axis.horizontal,
          fixedSecond: true,
          initialSize: width,
          minSize: width,
          minRestSize: 300,
          first: content,
          second: _TabColumn(tabs: tabs, activeId: workspace.activeId),
        );
    }
  }
}

/// Tabs side by side; the mouse wheel scrolls them, and the active tab is
/// scrolled into view.
class _TabRow extends ConsumerStatefulWidget {
  const _TabRow({required this.tabs, required this.activeId});

  final List<WorkspaceTab> tabs;
  final String? activeId;

  @override
  ConsumerState<_TabRow> createState() => _TabRowState();
}

class _TabRowState extends ConsumerState<_TabRow> {
  final _scroll = ScrollController();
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
      final position = _scroll.position;
      _scroll.jumpTo(
        (position.pixels + (delta.dy != 0 ? delta.dy : delta.dx)).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    _keys.removeWhere((id, _) => !tabs.any((t) => t.id == id));
    final workspace = ref.read(workspaceProvider.notifier);
    final titles = {for (final tab in tabs) tab.id: tabTitle(ref, tab)};
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          Expanded(
            child: Listener(
              onPointerSignal: _wheel,
              child: Scrollbar(
                controller: _scroll,
                thickness: 3,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  // Every tile is built, so any of them can be scrolled to.
                  child: SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final tab in tabs)
                          _TabTile(
                            key: _keys.putIfAbsent(tab.id, GlobalKey.new),
                            tab: tab,
                            active: tab.id == widget.activeId,
                            vertical: false,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'All tabs',
            iconSize: 18,
            icon: const Icon(Icons.expand_more),
            onSelected: workspace.activate,
            itemBuilder: (_) => [
              for (final tab in tabs)
                CheckedPopupMenuItem(
                  value: tab.id,
                  checked: tab.id == widget.activeId,
                  child: Text(titles[tab.id]!),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tabs one under another, as wide as their column.
class _TabColumn extends StatelessWidget {
  const _TabColumn({required this.tabs, required this.activeId});

  final List<WorkspaceTab> tabs;
  final String? activeId;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: ListView(
      children: [
        for (final tab in tabs)
          _TabTile(tab: tab, active: tab.id == activeId, vertical: true),
      ],
    ),
  );
}

class _TabTile extends ConsumerWidget {
  const _TabTile({
    super.key,
    required this.tab,
    required this.active,
    required this.vertical,
  });

  final WorkspaceTab tab;
  final bool active;

  /// In the column on the right: the title is cut to the column's width.
  final bool vertical;

  static const _leftPadding = 12.0;
  static const _iconWidth = 15.0 + 6;
  static const _closeWidth = 4.0 + 24 + 4;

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
    final width =
        _leftPadding + _iconWidth + painter.width.ceilToDouble() + _closeWidth;
    painter.dispose();
    return width.clamp(140.0, 420.0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.read(workspaceProvider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final marker = BorderSide(
      width: 2,
      color: active ? colors.primary : Colors.transparent,
    );
    final divider = BorderSide(color: colors.outlineVariant);
    final title = tabTitle(ref, tab);
    final text = Text(
      title,
      maxLines: 1,
      softWrap: false,
      overflow: vertical ? TextOverflow.ellipsis : TextOverflow.clip,
      style: theme.textTheme.bodyMedium,
    );
    final Widget label = vertical
        ? Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cut =
                    widthFor(context, title) -
                        _leftPadding -
                        _iconWidth -
                        _closeWidth >
                    constraints.maxWidth;
                return cut ? Tooltip(message: title, child: text) : text;
              },
            ),
          )
        : text;
    return Listener(
      // Middle click closes a tab.
      onPointerDown: (e) {
        if (e.buttons == kMiddleMouseButton) workspace.close(tab.id);
      },
      child: InkWell(
        onTap: () => workspace.activate(tab.id),
        child: Container(
          height: vertical ? 30 : null,
          // The left marker of a vertical tab is part of its padding.
          padding: EdgeInsets.only(
            left: vertical ? _leftPadding - 2 : _leftPadding,
            right: 4,
          ),
          decoration: BoxDecoration(
            color: active ? colors.surface : null,
            border: vertical
                ? Border(left: marker, bottom: divider)
                : Border(bottom: marker, right: divider),
          ),
          child: Row(
            children: [
              Icon(
                tab is TableTab ? Icons.table_chart_outlined : Icons.terminal,
                size: 15,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              label,
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Close (Ctrl+F4)',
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
    );
  }
}
