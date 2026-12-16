import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../drivers/connection_profile.dart';
import '../features/explorer/explorer_panel.dart';
import '../features/explorer/host_key_dialog.dart';
import '../features/explorer/password_dialog.dart';
import '../features/settings/updates.dart';
import '../l10n/l10n.dart';
import '../state/keymap.dart';
import '../state/pane_sizes.dart';
import '../state/profiles.dart';
import '../state/schema_providers.dart';
import '../state/workspace.dart';
import 'branding.dart';
import 'file_dialogs.dart';
import 'global_search.dart';
import 'menu_bar.dart';
import 'pane_toggle.dart';
import 'workspace_status.dart';
import 'workspace_tabs.dart';

/// The main window: the title bar, the database tree on the left, tabs on
/// the right, the status bar.
class const WorkspacePage({
  super.key,

  /// A saved data source (name or id) or a SQLite file to open in a
  /// console on start.
  final String? initialDatabase,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState() extends ConsumerState<WorkspacePage> {
  late final AppLifecycleListener _lifecycle;
  final _blocks = FocusBlocksController();

  /// Grows each time the active tab's content should take the keyboard.
  final _contentFocusRequests = ValueNotifier(0);

  /// Where the keyboard was before a command gave it to a pane that can
  /// be hidden: it goes back there when the pane hides again.
  FocusNode? _focusBeforePane;

  @override
  void initState() {
    super.initState();
    // Saves what is still waiting to be saved before the window closes.
    _lifecycle = AppLifecycleListener(
      onExitRequested: () async {
        ref.read(sessionWriterProvider).flush();
        return .exit;
      },
    );
    final path = widget.initialDatabase;
    // Providers cannot change while the tree builds: open after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (path != null) _openPath(path, reuse: true);
      // The checks for updates start with the app, whether or not a pane
      // that shows what they find is open.
      ref.read(updatesProvider);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _contentFocusRequests.dispose();
    super.dispose();
  }

  /// The block a pane holds, which takes the keyboard when a command
  /// shows the pane.
  static WorkspaceBlock? _blockOf(Pane pane) => switch (pane) {
    .explorer => .explorer,
    .tabColumn => .tabs,
    .consoleEditor ||
    .consoleHistory ||
    .tablePanel ||
    .panelResult ||
    .settingsCategories ||
    .resultSidePanel ||
    .structureTree ||
    .structurePreview => null,
  };

  /// Gives the keyboard to [block], remembering where it was when the
  /// block is in a pane that can be hidden.
  void _goTo(WorkspaceBlock block) {
    final current = _blocks.current;
    if (current != block &&
        (block == .explorer || block == .tabs) &&
        current != WorkspaceBlock.explorer &&
        current != WorkspaceBlock.tabs) {
      _focusBeforePane = FocusManager.instance.primaryFocus;
    }
    _blocks.goTo(block);
  }

  /// A command shows the pane with the keyboard in it, or hides it, the
  /// keyboard going back to where it was.
  void _togglePane(Pane pane) {
    final block = _blockOf(pane);
    if (block != null && !pane.isShown(context, ref)) {
      _goTo(block);
      return;
    }
    final hadKeyboard = block != null && _blocks.current == block;
    final floating = pane.foldsIn(context);
    pane.toggle(context, ref);
    // A pane over the tabs gives the keyboard back as it closes.
    if (hadKeyboard && !floating) _restoreFocus();
  }

  /// The keyboard goes back to where it was before a pane took it, or to
  /// the active tab's content when that is gone or hidden.
  void _restoreFocus() {
    final before = _focusBeforePane;
    _focusBeforePane = null;
    if (before != null && before.context != null && before.canRequestFocus) {
      before.requestFocus();
    } else {
      _contentFocusRequests.value++;
    }
  }

  /// A pane over the tabs closed: if the keyboard was in it, or went
  /// nowhere, it goes back.
  void _floatingClosed(PaneSpec pane) {
    // After the frame: a tab the pane opened takes the keyboard first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The window grew: the pane stands beside the tabs, in sight.
      if (!mounted || pane is! Pane || pane.isShown(context, ref)) return;
      final block = _blockOf(pane);
      final primary = FocusManager.instance.primaryFocus;
      final lost = primary == null || primary is FocusScopeNode;
      if (lost || (block != null && _blocks.current == block)) {
        _restoreFocus();
      }
    });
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
    if (saved == null && isPortalDocument(source)) {
      showAlert(
        ScaffoldMessenger.of(context),
        .error,
        context.l10n.flatpakFolderNotAllowed,
        duration: const Duration(seconds: 20),
      );
      return;
    }
    final profile = saved ?? profiles.addFile(source);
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
        for (final driver in DriverKind.values)
          if (driver.fileExtensions.isNotEmpty)
            XTypeGroup(
              label: switch (driver) {
                .access => l.fileTypeAccess,
                .sqlite => l.fileTypeSqlite,
                .postgres || .mariadb => driver.label,
              },
              extensions: driver.fileExtensions,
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

  void _zoom(ZoomIntent intent) =>
      ref.read(shellSettingsProvider.notifier).zoom(intent.direction);

  void _refreshSchema() {
    final profile = ref.read(workspaceProvider).activeProfile;
    if (profile != null) ref.invalidate(schemaConnectionProvider(profile.id));
  }

  Widget _titleBar(BuildContext context) => ShellTitleBar(
    icon: Image.asset(appIconAsset, excludeFromSemantics: true),
    start: const [AppMenuBar(), SettingsButton()],
    center: CommandField(
      hint: context.l10n.commandFieldHint,
      keys: ref.watch(
        keymapProvider.select((k) => k.primary(DbCommand.globalSearch)?.label),
      ),
      onPressed: () => showGlobalSearch(context),
    ),
    trailing: [
      if (ref.watch(updatesProvider.select((s) => s.latest != null)))
        const UpdateButton(),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final workspace = ref.read(workspaceProvider.notifier);
    ref.listen(floatingPaneProvider, (before, now) {
      if (before != null && now == null) _floatingClosed(before);
    });
    final placement = ref.watch(
      shellSettingsProvider.select((s) => s.tabPlacement),
    );
    // Escape closes a pane over the tabs. Given twice: inside the scaffold,
    // whose own Escape action (for a drawer) would take the key from what
    // is in it, and above it, for the keyboard in no widget.
    final dismiss = <Type, Action<Intent>>{
      if (ref.watch(floatingPaneProvider) != null)
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) => ref.read(floatingPaneProvider.notifier).close(),
        ),
    };
    return Shortcuts(
      shortcuts: ref.watch(keymapProvider).shortcutsOf(ShellScope.workspace),
      child: Actions(
        actions: {
          GlobalSearchIntent: CallbackAction<GlobalSearchIntent>(
            onInvoke: (_) => showGlobalSearch(context),
          ),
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
            onInvoke: (intent) => _togglePane(intent.pane),
          ),
          NextBlockIntent: CallbackAction<NextBlockIntent>(
            onInvoke: (_) => _blocks.next(),
          ),
          PreviousBlockIntent: CallbackAction<PreviousBlockIntent>(
            onInvoke: (_) => _blocks.previous(),
          ),
          GoToBlockIntent: CallbackAction<GoToBlockIntent>(
            onInvoke: (intent) => _goTo(intent.block),
          ),
          ...dismiss,
        },
        // A scope of its own, inside the shortcuts: when a widget lets the
        // focus go (the editor does on a click elsewhere), it falls back
        // here and commands keep working.
        child: FocusScope(
          autofocus: true,
          child: FocusBlocks(
            controller: _blocks,
            // Across the window, then through the tab's content from top
            // to bottom: the tab column on the right comes last.
            rank: (kind) => switch (kind as WorkspaceBlock) {
              .explorer => 0,
              .tabs => switch (placement) {
                .top => 1,
                .right => 3,
              },
              .toolbar || .editor || .grid => 2,
            },
            child: Scaffold(
              body: HostKeyPrompt(
                child: PasswordPrompt(
                  child: Actions(
                    actions: dismiss,
                    child: WindowFrame(
                      titleBar: _titleBar(context),
                      statusBar: const WorkspaceStatusBar(),
                      child: SplitView(
                        pane: Pane.explorer,
                        axis: .horizontal,
                        initialSize: Pane.explorerWidth,
                        minSize: 160,
                        minRestSize: WorkspaceTabs.minWidth(context, ref),
                        first: ExplorerPanel(onOpenFile: _pickFile),
                        hiddenSize: PaneToggle.hiddenWidth,
                        second: WorkspaceTabs(
                          contentFocusRequests: _contentFocusRequests,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
