import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/pane_sizes.dart';
import '../../state/profiles.dart';
import '../../state/settings.dart';
import '../../state/structure_editor.dart';
import '../../state/workspace.dart';
import '../editor/sql_highlight.dart';
import 'structure_form.dart';

/// A structure tab: the table's items in a tree, the chosen one's
/// properties beside it, and the statements that make the changes under
/// both (`docs/architecture/005-editing.md#editing-structure`).
class const StructureView({super.key, required final StructureTab tab})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(structureEditorProvider(tab.id));
    final table = state.edited;
    if (table == null) {
      return Center(
        child: switch (state.loadError) {
          final error? => Padding(
            padding: const EdgeInsets.all(16),
            child: Alert(kind: .error, message: '$error', code: true),
          ),
          null => Text(context.l10n.loading),
        },
      );
    }
    return SplitView(
      pane: Pane.structurePreview,
      axis: .vertical,
      fixedSecond: true,
      initialSize: 200,
      minSize: 80,
      minRestSize: 220,
      first: _JoinedBodies(
        child: SplitView(
          pane: Pane.structureTree,
          axis: .horizontal,
          initialSize: 340,
          minSize: 200,
          minRestSize: 300,
          first: _TreePane(tab: tab, state: state, table: table),
          second: _PropertiesPane(tab: tab, state: state, table: table),
        ),
      ),
      second: _PreviewPane(tab: tab, state: state),
    );
  }
}

/// One card under the bodies of the tree and the properties, so that the
/// two read as one block: drawn behind both panes, the split handle's line
/// crosses it between them. A card in each pane would leave the handle's
/// width open in its frame.
class const _JoinedBodies({required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      fit: .expand,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            Panel.inset,
            PanelHeader.height(context) + 1 + Panel.inset,
            Panel.inset,
            Panel.inset,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(Corners.card),
              border: Border.all(color: colors.outlineVariant),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// A body's scroll view inside the card of [_JoinedBodies]: it starts
/// within the frame and is cut to its corners, so rows scrolled away do
/// not show over the frame or the gap around it. [start] for the pane on
/// the left.
class const _InCard({required final bool start, required final Widget child})
    extends StatelessWidget {
  /// From the pane's outer sides to the inside of the card's frame, in
  /// logical pixels.
  static const frame = Panel.inset + 1;

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(Corners.card - 1);
    return Padding(
      padding: start
          ? const EdgeInsets.fromLTRB(frame, frame, 0, frame)
          : const EdgeInsets.fromLTRB(0, frame, frame, frame),
      child: ClipRRect(
        borderRadius: start
            ? const BorderRadius.horizontal(left: corner)
            : const BorderRadius.horizontal(right: corner),
        child: child,
      ),
    );
  }
}

/// The folder each kind of item is listed in, in the interface language.
String structureFolder(AppLocalizations l, StructureKind kind) =>
    switch (kind) {
      .column => l.structureFolderColumns,
      .key => l.structureFolderKeys,
      .foreignKey => l.structureFolderForeignKeys,
      .tableIndex => l.structureFolderIndexes,
      .check => l.structureFolderChecks,
      .trigger => l.structureFolderTriggers,
    };

String structureKindLabel(AppLocalizations l, StructureKind kind) =>
    switch (kind) {
      .column => l.structureKindColumn,
      .key => l.structureKindKey,
      .foreignKey => l.structureKindForeignKey,
      .tableIndex => l.structureKindIndex,
      .check => l.structureKindCheck,
      .trigger => l.structureKindTrigger,
    };

IconData structureKindIcon(StructureKind kind) => switch (kind) {
  .column => Icons.view_column_outlined,
  .key => Icons.vpn_key_outlined,
  .foreignKey => Icons.link,
  .tableIndex => Icons.bolt_outlined,
  .check => Icons.rule,
  .trigger => Icons.play_circle_outline,
};

IconData structureIcon(StructureItem? item, TableStructure table) =>
    switch (item) {
      null => Icons.table_chart_outlined,
      ColumnDef(:final name)
          when table.primaryKey?.columns.contains(name) ?? false =>
        Icons.key,
      KeyDef(primary: true) => Icons.key,
      _ => structureKindIcon(item.kind),
    };

/// What the tree shows after an item's name.
String _detail(AppLocalizations l, StructureItem item) => switch (item) {
  ColumnDef(:final type, :final autoIncrement) =>
    autoIncrement ? '$type (${l.structureAutoIncrementTag})' : type,
  KeyDef(:final columns) => '(${columns.join(', ')})',
  ForeignKeyDef(:final columns, :final targetTable, :final targetColumns) =>
    '(${columns.join(', ')}) → $targetTable(${targetColumns.join(', ')})',
  IndexDef(:final columns, :final unique) =>
    '(${columns.join(', ')})${unique ? ' UNIQUE' : ''}',
  CheckDef(:final expression) => expression,
  TriggerDef(:final timing, :final events) =>
    '${timing.sql} ${events.map((e) => e.sql).join(' OR ')}',
};

/// Whether the selected item can move [offset] places among its kind.
bool _canMove(StructureEditorState state, int offset) {
  final node = state.selected;
  final table = state.edited;
  if (node == null || table == null) return false;
  if (node.kind == .column && !state.dialect.has(.columnOrder)) {
    return false;
  }
  final to = node.index + offset;
  return to >= 0 && to < table.itemsOf(node.kind).length;
}

class const _TreePane({
  required final StructureTab tab,
  required final StructureEditorState state,
  required final TableStructure table,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final editor = ref.read(structureEditorProvider(tab.id).notifier);
    final enabled = !state.applying;
    final item = state.selectedItem;
    ToolbarAction button(IconData icon, String label, VoidCallback? onPressed) {
      final action = enabled ? onPressed : null;
      return ToolbarAction(
        label: label,
        icon: icon,
        onPressed: action,
        child: IconButton(
          tooltip: label,
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: action,
          icon: Icon(icon),
        ),
      );
    }

    return Panel(
      headerPadding: const EdgeInsets.symmetric(horizontal: 4),
      header: FocusBlock(
        kind: WorkspaceBlock.toolbar,
        child: ToolbarRow(
          padding: EdgeInsets.zero,
          actions: [
            ToolbarAction(
              label: l.structureAdd,
              icon: Icons.add,
              choices: enabled
                  ? () => [
                      for (final kind in StructureKind.values)
                        Choice(
                          () => editor.add(kind),
                          structureKindLabel(l, kind),
                          alsoMatches: structureKindLabel(englishStrings, kind),
                        ),
                    ]
                  : null,
              child: MenuButton<StructureKind>(
                tooltip: l.structureAdd,
                enabled: enabled,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add),
                choices: () => [
                  for (final kind in StructureKind.values)
                    Choice(
                      kind,
                      structureKindLabel(l, kind),
                      alsoMatches: structureKindLabel(englishStrings, kind),
                    ),
                ],
                onSelected: editor.add,
              ),
            ),
            button(
              Icons.remove,
              l.structureRemove,
              item == null ? null : editor.removeSelected,
            ),
            button(
              Icons.copy_outlined,
              l.structureDuplicate,
              item == null ? null : editor.duplicateSelected,
            ),
            button(
              Icons.arrow_upward,
              l.structureMoveUp,
              _canMove(state, -1) ? () => editor.moveSelected(-1) : null,
            ),
            button(
              Icons.arrow_downward,
              l.structureMoveDown,
              _canMove(state, 1) ? () => editor.moveSelected(1) : null,
            ),
          ],
        ),
      ),
      body: _InCard(
        start: true,
        child: _StructureTree(tab: tab, state: state, table: table),
      ),
    );
  }
}

class const _StructureTree({
  required final StructureTab tab,
  required final StructureEditorState state,
  required final TableStructure table,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<_StructureTree> createState() => _StructureTreeState();
}

class _StructureTreeState() extends ConsumerState<_StructureTree> {
  final _collapsed = <StructureKind>{};
  final _focus = FocusNode(debugLabel: 'structure tree');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// A folder chosen in the tree; it has no properties, so the editor keeps
  /// its selection. Null when the editor's selection is the tree's.
  StructureKind? _folder;

  static const _tableKey = 'table';

  static String _folderKey(StructureKind kind) => 'f:${kind.name}';

  static String _itemKey(StructureNode node) =>
      '${node.kind.name}:${node.index}';

  StructureEditorNotifier get _editor =>
      ref.read(structureEditorProvider(widget.tab.id).notifier);

  @override
  void didUpdateWidget(_StructureTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An item added, removed or chosen elsewhere is the tree's selection.
    if (widget.state.selected != oldWidget.state.selected) _folder = null;
  }

  void _select(String key) {
    if (key == _tableKey) {
      setState(() => _folder = null);
      _editor.select(null);
      return;
    }
    for (final kind in StructureKind.values) {
      if (key == _folderKey(kind)) {
        setState(() => _folder = kind);
        return;
      }
      final items = widget.table.itemsOf(kind);
      for (var i = 0; i < items.length; i++) {
        final node = (kind: kind, index: i);
        if (key == _itemKey(node)) {
          setState(() => _folder = null);
          _editor.select(node);
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final table = widget.table;
    final state = widget.state;
    final status = StatusColors.from(context);
    final original = state.original;
    final rows = <TreeLine>[
      TreeNode(
        nodeKey: _tableKey,
        level: 0,
        icon: structureIcon(null, table),
        label: table.name,
        detail: table.schema,
        tint: original != null && !original.sameTableProperties(table)
            ? status.info
            : null,
      ),
      for (final kind in StructureKind.values) ...[
        TreeNode(
          nodeKey: _folderKey(kind),
          level: 1,
          expanded: !_collapsed.contains(kind),
          icon: Icons.folder_outlined,
          label: structureFolder(l, kind),
          detail: '${table.itemsOf(kind).length}',
          onToggle: () => setState(
            () => _collapsed.contains(kind)
                ? _collapsed.remove(kind)
                : _collapsed.add(kind),
          ),
        ),
        if (!_collapsed.contains(kind))
          for (final (i, item) in table.itemsOf(kind).indexed)
            TreeNode(
              nodeKey: _itemKey((kind: kind, index: i)),
              level: 2,
              icon: structureIcon(item, table),
              label: item.name.isEmpty ? l.structureUnnamed : item.name,
              detail: _detail(l, item),
              tint: switch (item) {
                StructureItem(origin: null) => status.success,
                _
                    when !(state.originalOf(item)?.sameDefinition(item) ??
                        true) =>
                  status.info,
                _ => null,
              },
            ),
      ],
    ];
    final selected = switch ((_folder, state.selected)) {
      (final folder?, _) => _folderKey(folder),
      (null, null) => _tableKey,
      (null, final node?) => _itemKey(node),
    };
    return FocusBlock(
      kind: WorkspaceBlock.editor,
      onEnter: _focus.requestFocus,
      child: TreeView(
        rows: rows,
        selected: selected,
        onSelected: _select,
        searchHint: l.structureSearchHint,
        background: Theme.of(context).colorScheme.surfaceContainer,
        // The table's icon under the toolbar's first button.
        inset: PanelHeader.titlePadding.left - _InCard.frame,
        focusNode: _focus,
      ),
    );
  }
}

class const _PropertiesPane({
  required final StructureTab tab,
  required final StructureEditorState state,
  required final TableStructure table,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = state.selectedItem;
    final l = context.l10n;
    return Panel(
      header: Row(
        children: [
          Icon(
            structureIcon(item, table),
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              switch (item) {
                null => table.name,
                StructureItem(name: '') => l.structureUnnamed,
                StructureItem(:final name) => name,
              },
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
      body: _InCard(
        start: false,
        child: FocusBlock(
          kind: WorkspaceBlock.editor,
          child: StructureForm(
            // A field of another item starts from its own text.
            key: ValueKey(state.selected),
            tab: tab,
            state: state,
            table: table,
          ),
        ),
      ),
    );
  }
}

class const _PreviewPane({
  required final StructureTab tab,
  required final StructureEditorState state,
}) extends ConsumerWidget {
  /// What became of the changes when the connection was lost.
  String _lost(AppLocalizations l, StructureConnectionLost lost) {
    final reason = lost.error.message;
    final uncertain = lost.uncertain;
    if (lost.unchanged) return l.structureLostUnchanged(reason);
    if (uncertain == null || state.dialect.transactionalDdl) {
      return l.structureLostCommit(reason);
    }
    return [
      l.structureLostPartly(lost.applied.length, reason),
      state.dialect.script([uncertain]),
      if (lost.notRun.isNotEmpty) ...[
        l.structureNotRun,
        state.dialect.script(lost.notRun),
      ],
    ].join('\n\n');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final editor = ref.read(structureEditorProvider(tab.id).notifier);
    final ready = state.hasChanges && !state.applying;
    final readOnly = ref.watch(profileStructureLockedProvider(tab.profile.id));
    final sourceReadOnly = ref.watch(profileReadOnlyProvider(tab.profile.id));
    final fontSize =
        ref.watch(dbSettingsProvider.select((s) => s.fontSize)) + 1;
    final code = TextStyle(
      fontFamily: AppFonts.of(context).code,
      fontSize: fontSize,
      height: 1.4,
      color: theme.colorScheme.onSurface,
    );
    final error = switch (state.applyError) {
      StructureConnectFailed(:final error?) => l.structureConnectFailed(
        '$error',
      ),
      StructureConnectFailed() => l.refusedNotConnected,
      StructureStatementFailed(:final error, :final applied)
          when applied.isNotEmpty =>
        '${error.message}\n\n'
            '${l.structureAppliedBefore(tab.profile.driver.label)}',
      StructureStatementFailed(:final error) => error.message,
      final StructureConnectionLost lost => _lost(l, lost),
      null => null,
    };
    return Panel(
      headerPadding: const EdgeInsets.only(left: 12, right: Panel.inset),
      header: Row(
        children: [
          Text(l.structurePreview, style: theme.textTheme.titleSmall),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FocusBlock(
                kind: WorkspaceBlock.toolbar,
                child: GlidingScroll(
                  builder: (context, scroll) => SingleChildScrollView(
                    controller: scroll,
                    scrollDirection: .horizontal,
                    // Without room for every button, the one that executes is in sight.
                    reverse: true,
                    child: Row(
                      children: [
                        if (state.applying)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        TextButton(
                          onPressed: ready ? editor.reset : null,
                          child: Text(l.structureReset),
                        ),
                        const SizedBox(width: 4),
                        TextButton(
                          onPressed: ready
                              ? () => ref
                                    .read(workspaceProvider.notifier)
                                    .appendToTableConsole(
                                      tab.profile,
                                      state.original!.name,
                                      state.script,
                                      schema: tab.schema,
                                    )
                              : null,
                          child: Text(l.structureOpenInConsole),
                        ),
                        const SizedBox(width: 4),
                        FilledButton(
                          onPressed: ready && !readOnly ? editor.apply : null,
                          child: Text(l.structureExecute),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: GlidingScroll(
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(Panel.inset + 4),
          children: [
            if (readOnly) ...[
              Alert(
                kind: .info,
                message: sourceReadOnly
                    ? l.readOnlyStructure
                    : l.structureNotAltered(tab.profile.driver.label),
              ),
              const SizedBox(height: Panel.inset),
            ],
            if (error != null) ...[
              Alert(kind: .error, message: error, code: true),
              const SizedBox(height: Panel.inset),
            ],
            if (state.hasChanges)
              SelectableText.rich(
                highlightSql(
                  context,
                  tab.profile.driver,
                  state.script,
                  style: code,
                ),
              )
            else
              Text(
                l.structureNoChanges,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
