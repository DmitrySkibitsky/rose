import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/panel.dart';

import '../../l10n/l10n.dart';
import '../../state/pane_sizes.dart';
import '../../state/workspace.dart';
import 'console_view.dart';
import 'query_history.dart';

/// What a table tab's panel shows.
enum TablePanel { changes, ddl, history }

/// A table tab's tools over the lower part of its grid: the pending
/// changes and the DDL in consoles of their own, and the queries the tab
/// ran. Its top edge sets its height, which every table tab shares; the
/// grid keeps its own.
class TableToolPanel extends ConsumerStatefulWidget {
  const TableToolPanel({
    super.key,
    required this.tab,
    required this.shown,
    required this.maxHeight,
    required this.historySearch,
    required this.onShow,
    required this.onClose,
  });

  final TableTab tab;
  final TablePanel shown;

  /// The most the panel may cover, in logical pixels.
  final double maxHeight;

  /// The history's search field, which the history command focuses.
  final FocusNode historySearch;
  final ValueChanged<TablePanel> onShow;
  final VoidCallback onClose;

  @override
  ConsumerState<TableToolPanel> createState() => _TableToolPanelState();
}

class _TableToolPanelState extends ConsumerState<TableToolPanel> {
  static const _defaultHeight = 300.0;

  /// Room for the band, a console's toolbar, and its editor and result at
  /// their smallest.
  static const _minHeight = 280.0;
  static const _handle = 6.0;

  /// Panels shown once: they keep their state while another is shown.
  final _built = <TablePanel>{};

  /// The height the pointer asks for, while dragging; saved on release.
  double? _dragged;

  /// How far below the panel's top edge the pointer took it, while
  /// dragging.
  double? _grab;

  void _release() {
    final dragged = _dragged;
    setState(() => _grab = _dragged = null);
    if (dragged != null) {
      ref
          .read(paneSizeProvider(Pane.tablePanel).notifier)
          .resize(_height(dragged));
    }
  }

  bool _hovered = false;

  late final ConsoleTab _changes = _console(TableConsole.changes);
  late final ConsoleTab _ddl = _console(TableConsole.ddl);

  ConsoleTab _console(TableConsole kind) => ConsoleTab(
    id: panelQueryTabId(widget.tab.id, kind),
    profile: widget.tab.profile,
    target: (kind: kind, table: widget.tab.table, schema: widget.tab.schema),
  );

  double _height(double saved) =>
      (_dragged ?? saved).clamp(_minHeight, widget.maxHeight).toDouble();

  Widget _content(TablePanel panel) => switch (panel) {
    TablePanel.changes => ConsoleView(tab: _changes, embedded: true),
    TablePanel.ddl => ConsoleView(tab: _ddl, embedded: true),
    TablePanel.history => QueryHistory(
      profile: widget.tab.profile,
      tabId: widget.tab.id,
      searchFocus: widget.historySearch,
      onToConsole: (sql) => ref
          .read(workspaceProvider.notifier)
          .appendToTableConsole(
            widget.tab.profile,
            widget.tab.table,
            sql,
            schema: widget.tab.schema,
          ),
    ),
  };

  static String _label(AppLocalizations l, TablePanel panel) => switch (panel) {
    TablePanel.changes => l.tablePanelChanges,
    TablePanel.ddl => 'DDL',
    TablePanel.history => l.consoleHistoryTab,
  };

  @override
  Widget build(BuildContext context) {
    _built.add(widget.shown);
    final colors = Theme.of(context).colorScheme;
    final l = context.l10n;
    final saved =
        ref.watch(paneSizeProvider(Pane.tablePanel)) ?? _defaultHeight;
    final height = _height(saved);
    return SizedBox(
      height: height,
      child: Material(
        elevation: 8,
        color: colors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.resizeUpDown,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              // The height comes from where the pointer is, as in a
              // SplitView, not from each move's delta: moves past the
              // smallest or the largest height would be lost, and the edge
              // would leave the pointer behind.
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) =>
                    setState(() => _grab = e.localPosition.dy),
                onPointerMove: (e) {
                  final grab = _grab;
                  if (grab == null) return;
                  // From the panel's bottom, which stays where it is.
                  final box = context.findRenderObject()! as RenderBox;
                  final fromBottom =
                      box.size.height - box.globalToLocal(e.position).dy;
                  setState(() => _dragged = fromBottom + grab);
                },
                onPointerUp: (_) => _release(),
                onPointerCancel: (_) => _release(),
                child: Container(
                  height: _handle,
                  decoration: BoxDecoration(
                    color: _hovered || _grab != null
                        ? colors.primary.withValues(alpha: 0.3)
                        : colors.surfaceContainerLow,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                ),
              ),
            ),
            PanelHeader(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        for (final panel in TablePanel.values)
                          Flexible(
                            child: PanelTab(
                              label: _label(l, panel),
                              selected: panel == widget.shown,
                              onTap: () => widget.onShow(panel),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: IndexedStack(
                index: widget.shown.index,
                children: [
                  for (final panel in TablePanel.values)
                    _built.contains(panel) ? _content(panel) : const SizedBox(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
