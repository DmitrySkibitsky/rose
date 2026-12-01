import 'dart:ui' show AppExitResponse;

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/ui_scale.dart';

import '../features/explorer/explorer_panel.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';
import '../state/profiles.dart';
import '../state/schema_providers.dart';
import '../state/session.dart';
import '../state/settings.dart';
import '../state/workspace.dart';
import 'pane_toggle.dart';
import 'workspace_tabs.dart';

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
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Saves what is still waiting to be saved before the window closes.
    _lifecycle = AppLifecycleListener(
      onExitRequested: () async {
        ref.read(sessionWriterProvider).flush();
        return AppExitResponse.exit;
      },
    );
    final path = widget.initialDatabase;
    // Providers cannot change while the tree builds: open after the frame.
    if (path != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openPath(path, reuse: true),
      );
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Opens a console on a saved data source named [source] (its name or
  /// id), or on [source] as a SQLite file. With [reuse], a console already
  /// open on it is shown instead: the one the last session left open for
  /// the same start-up argument.
  void _openPath(String source, {bool reuse = false}) {
    final profiles = ref.read(profilesProvider.notifier);
    final saved = ref
        .read(profilesProvider)
        .where((p) => p.id == source || p.name == source)
        .firstOrNull;
    final profile = saved ?? profiles.addSqliteFile(source);
    if (saved != null) profiles.markUsed(saved.id);
    final workspace = ref.read(workspaceProvider.notifier);
    final open = ref
        .read(workspaceProvider)
        .tabs
        .whereType<ConsoleTab>()
        .where((t) => t.profile.id == profile.id && t.target == null)
        .firstOrNull;
    if (reuse && open != null) {
      workspace.activate(open.id);
    } else {
      workspace.openConsole(profile);
    }
  }

  Future<void> _pickFile() async {
    final l = context.l10n;
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: l.fileTypeSqlite,
          extensions: const ['sqlite', 'sqlite3', 'db', 'db3'],
        ),
        XTypeGroup(label: l.fileTypeAll),
      ],
    );
    if (file != null && mounted) _openPath(file.path);
  }

  void _newConsole() {
    final workspace = ref.read(workspaceProvider);
    final profile =
        workspace.activeProfile ?? ref.read(profilesProvider).firstOrNull;
    if (profile != null) {
      ref.read(workspaceProvider.notifier).openConsole(profile);
    }
  }

  void _closeTab() {
    final active = ref.read(workspaceProvider).activeId;
    if (active != null) ref.read(workspaceProvider.notifier).close(active);
  }

  void _zoom(ZoomIntent intent) {
    final settings = ref.read(shellSettingsProvider);
    ref
        .read(shellSettingsProvider.notifier)
        .update(
          settings.copyWith(
            uiScale: intent.direction == 0
                ? 1
                : UiScale.step(settings.uiScale, intent.direction),
          ),
        );
  }

  void _refreshSchema() {
    final profile = ref.read(workspaceProvider).activeProfile;
    if (profile != null) ref.invalidate(schemaConnectionProvider(profile.id));
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref.read(workspaceProvider.notifier);
    return Shortcuts(
      shortcuts: ref.watch(keymapProvider).shortcutsOf(ShellScope.workspace),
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
          ReopenClosedTabIntent: CallbackAction<ReopenClosedTabIntent>(
            onInvoke: (_) => workspace.reopenClosed(),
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
            onInvoke: (_) => workspace.openSettings(),
          ),
          ZoomIntent: CallbackAction<ZoomIntent>(onInvoke: _zoom),
          TogglePaneIntent: CallbackAction<TogglePaneIntent>(
            onInvoke: (intent) =>
                ref.read(paneHiddenProvider(intent.pane).notifier).toggle(),
          ),
        },
        // A scope of its own, inside the shortcuts: when a widget lets the
        // focus go (the editor does on a click elsewhere), it falls back
        // here and commands keep working.
        child: FocusScope(
          autofocus: true,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(5),
              child: SplitView(
                pane: Pane.explorer,
                axis: Axis.horizontal,
                initialSize: 280,
                minSize: 160,
                minRestSize: 400,
                first: ExplorerPanel(onOpenFile: _pickFile),
                hiddenSize: PaneToggle.hiddenWidth,
                second: const WorkspaceTabs(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
