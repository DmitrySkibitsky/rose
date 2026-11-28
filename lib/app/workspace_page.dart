import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/explorer/explorer_panel.dart';
import '../features/query/console_view.dart';
import '../features/query/table_data_view.dart';
import '../features/settings/settings_dialog.dart';
import '../state/profiles.dart';
import '../state/schema_providers.dart';
import '../state/settings.dart';
import '../state/workspace.dart';
import 'commands.dart';
import 'split_view.dart';
import 'ui_scale.dart';

/// The main window: the database tree on the left, tabs on the right.
class WorkspacePage extends ConsumerStatefulWidget {
  const WorkspacePage({super.key, this.initialDatabase});

  /// A saved data source (name or id) or a SQLite file to open in a
  /// console on start.
  final String? initialDatabase;

  @override
  ConsumerState<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends ConsumerState<WorkspacePage> {
  @override
  void initState() {
    super.initState();
    final path = widget.initialDatabase;
    // Providers cannot change while the tree builds: open after the frame.
    if (path != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPath(path));
    }
  }

  /// Opens a console on a saved data source named [source] (its name or
  /// id), or on [source] as a SQLite file.
  void _openPath(String source) {
    final profiles = ref.read(profilesProvider.notifier);
    final saved = ref
        .read(profilesProvider)
        .where((p) => p.id == source || p.name == source)
        .firstOrNull;
    final profile = saved ?? profiles.addSqliteFile(source);
    if (saved != null) profiles.markUsed(saved.id);
    ref.read(workspaceProvider.notifier).openConsole(profile);
  }

  Future<void> _pickFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'SQLite databases',
          extensions: ['sqlite', 'sqlite3', 'db', 'db3'],
        ),
        XTypeGroup(label: 'All files'),
      ],
    );
    if (file != null && mounted) _openPath(file.path);
  }

  void _newConsole() {
    final workspace = ref.read(workspaceProvider);
    final profile =
        workspace.active?.profile ?? ref.read(profilesProvider).firstOrNull;
    if (profile != null) {
      ref.read(workspaceProvider.notifier).openConsole(profile);
    }
  }

  void _closeTab() {
    final active = ref.read(workspaceProvider).activeId;
    if (active != null) ref.read(workspaceProvider.notifier).close(active);
  }

  void _zoom(ZoomIntent intent) {
    final settings = ref.read(settingsProvider);
    ref
        .read(settingsProvider.notifier)
        .update(
          settings.copyWith(
            uiScale: intent.direction == 0
                ? 1
                : UiScale.step(settings.uiScale, intent.direction),
          ),
        );
  }

  void _refreshSchema() {
    final profile = ref.read(workspaceProvider).active?.profile;
    if (profile != null) ref.invalidate(schemaConnectionProvider(profile.id));
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.read(workspaceProvider.notifier);
    return Shortcuts(
      shortcuts: defaultShortcuts,
      child: Actions(
        actions: {
          OpenFileIntent: CallbackAction<OpenFileIntent>(
            onInvoke: (_) => _pickFile(),
          ),
          NewConsoleIntent: CallbackAction<NewConsoleIntent>(
            onInvoke: (_) => _newConsole(),
          ),
          CloseTabIntent: CallbackAction<CloseTabIntent>(
            onInvoke: (_) => _closeTab(),
          ),
          NextTabIntent: CallbackAction<NextTabIntent>(
            onInvoke: (_) => workspace.cycle(1),
          ),
          PreviousTabIntent: CallbackAction<PreviousTabIntent>(
            onInvoke: (_) => workspace.cycle(-1),
          ),
          RefreshSchemaIntent: CallbackAction<RefreshSchemaIntent>(
            onInvoke: (_) => _refreshSchema(),
          ),
          OpenSettingsIntent: CallbackAction<OpenSettingsIntent>(
            onInvoke: (_) => showSettingsDialog(context),
          ),
          ZoomIntent: CallbackAction<ZoomIntent>(onInvoke: _zoom),
        },
        // A scope of its own, inside the shortcuts: when a widget lets the
        // focus go (the editor does on a click elsewhere), it falls back
        // here and commands keep working.
        child: FocusScope(
          autofocus: true,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(10),
              child: SplitView(
                axis: Axis.horizontal,
                initialFirstSize: 280,
                minFirstSize: 160,
                minSecondSize: 400,
                first: ExplorerPanel(onOpenFile: _pickFile),
                second: const _Tabs(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tabs extends ConsumerWidget {
  const _Tabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TabStrip(tabs: tabs, activeId: workspace.activeId),
        const Divider(height: 1),
        Expanded(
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
        ),
      ],
    );
  }
}

class _TabStrip extends ConsumerWidget {
  const _TabStrip({required this.tabs, required this.activeId});

  final List<WorkspaceTab> tabs;
  final String? activeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.read(workspaceProvider.notifier);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final tab in tabs)
            Listener(
              // Middle click closes a tab.
              onPointerDown: (e) {
                if (e.buttons == kMiddleMouseButton) workspace.close(tab.id);
              },
              child: InkWell(
                onTap: () => workspace.activate(tab.id),
                child: Container(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  decoration: BoxDecoration(
                    color: tab.id == activeId ? colors.surface : null,
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: tab.id == activeId
                            ? colors.primary
                            : Colors.transparent,
                      ),
                      right: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        tab is TableTab
                            ? Icons.table_chart_outlined
                            : Icons.terminal,
                        size: 15,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(tab.title, style: theme.textTheme.bodyMedium),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Close (Ctrl+F4)',
                        iconSize: 14,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => workspace.close(tab.id),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
