import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/alert.dart';
import '../../app/app_theme.dart';
import '../../app/choice_menu.dart';
import '../../app/controls.dart';
import '../../app/panel.dart';
import '../../app/split_view.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/pane_sizes.dart';
import '../../state/settings.dart';
import '../../state/structure_editor.dart';
import '../../state/workspace.dart';
import '../editor/sql_highlight.dart';
import 'structure_form.dart';

/// A structure tab: the table's items in a tree, the chosen one's
/// properties beside it, and the statements that make the changes under
/// both (`docs/architecture/005-editing.md#editing-structure`).
class StructureView extends ConsumerWidget {
  const StructureView({super.key, required this.tab});

  final StructureTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(structureEditorProvider(tab.id));
    final table = state.edited;
    if (table == null) {
      return Center(
        child: switch (state.loadError) {
          final error? => Padding(
            padding: const EdgeInsets.all(16),
            child: Alert(kind: AlertKind.error, message: '$error', code: true),
          ),
          null => Text(context.l10n.loading),
        },
      );
    }
    return SplitView(
      pane: Pane.structurePreview,
      axis: Axis.vertical,
      fixedSecond: true,
      initialSize: 200,
      minSize: 80,
      minRestSize: 220,
      first: SplitView(
        pane: Pane.structureTree,
        axis: Axis.horizontal,
        initialSize: 340,
        minSize: 200,
        minRestSize: 300,
        first: _TreePane(tab: tab, state: state, table: table),
        second: _PropertiesPane(tab: tab, state: state, table: table),
      ),
      second: _PreviewPane(tab: tab, state: state),
    );
  }
}

/// The folder each kind of item is listed in, in the interface language.
String structureFolder(AppLocalizations l, StructureKind kind) =>
    switch (kind) {
      StructureKind.column => l.structureFolderColumns,
      StructureKind.key => l.structureFolderKeys,
      StructureKind.foreignKey => l.structureFolderForeignKeys,
      StructureKind.tableIndex => l.structureFolderIndexes,
      StructureKind.check => l.structureFolderChecks,
      StructureKind.trigger => l.structureFolderTriggers,
    };

String _kindLabel(AppLocalizations l, StructureKind kind) => switch (kind) {
  StructureKind.column => l.structureKindColumn,
  StructureKind.key => l.structureKindKey,
  StructureKind.foreignKey => l.structureKindForeignKey,
  StructureKind.tableIndex => l.structureKindIndex,
  StructureKind.check => l.structureKindCheck,
  StructureKind.trigger => l.structureKindTrigger,
};

IconData structureIcon(StructureItem? item, TableStructure table) =>
    switch (item) {
      null => Icons.table_chart_outlined,
      ColumnDef(:final name)
          when table.primaryKey?.columns.contains(name) ?? false =>
        Icons.key,
      ColumnDef() => Icons.view_column_outlined,
      KeyDef(primary: true) => Icons.key,
      KeyDef() => Icons.vpn_key_outlined,
      ForeignKeyDef() => Icons.link,
      IndexDef() => Icons.bolt_outlined,
      CheckDef() => Icons.rule,
      TriggerDef() => Icons.play_circle_outline,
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
  if (node.kind == StructureKind.column &&
      !state.dialect.has(StructureFeature.columnOrder)) {
    return false;
  }
  final to = node.index + offset;
  return to >= 0 && to < table.itemsOf(node.kind).length;
}

class _TreePane extends ConsumerWidget {
  const _TreePane({
    required this.tab,
    required this.state,
    required this.table,
  });

  final StructureTab tab;
  final StructureEditorState state;
  final TableStructure table;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final editor = ref.read(structureEditorProvider(tab.id).notifier);
    final enabled = !state.applying;
    final item = state.selectedItem;
    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon),
        );
    return Panel(
      headerPadding: const EdgeInsets.symmetric(horizontal: 4),
      header: Row(
        children: [
          MenuButton<StructureKind>(
            tooltip: l.structureAdd,
            enabled: enabled,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add),
            choices: () => [
              for (final kind in StructureKind.values)
                Choice(
                  kind,
                  _kindLabel(l, kind),
                  alsoMatches: _kindLabel(englishStrings, kind),
                ),
            ],
            onSelected: editor.add,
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
      body: _StructureTree(tab: tab, state: state, table: table),
    );
  }
}

/// A line of the tree: the table, a folder or an item.
typedef _Line = ({
  int level,
  StructureNode? node,
  StructureKind? folder,
  bool isTable,
});

class _StructureTree extends ConsumerStatefulWidget {
  const _StructureTree({
    required this.tab,
    required this.state,
    required this.table,
  });

  final StructureTab tab;
  final StructureEditorState state;
  final TableStructure table;

  @override
  ConsumerState<_StructureTree> createState() => _StructureTreeState();
}

class _StructureTreeState extends ConsumerState<_StructureTree> {
  final _focus = FocusNode(debugLabel: 'StructureTree');
  final _collapsed = <StructureKind>{};

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  List<_Line> _lines() => [
    (level: 0, node: null, folder: null, isTable: true),
    for (final kind in StructureKind.values) ...[
      (level: 1, node: null, folder: kind, isTable: false),
      if (!_collapsed.contains(kind))
        for (var i = 0; i < widget.table.itemsOf(kind).length; i++)
          (
            level: 2,
            node: (kind: kind, index: i),
            folder: null,
            isTable: false,
          ),
    ],
  ];

  StructureEditorNotifier get _editor =>
      ref.read(structureEditorProvider(widget.tab.id).notifier);

  bool _isSelected(_Line line) =>
      (line.isTable && widget.state.selected == null) ||
      (line.node != null && line.node == widget.state.selected);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final offset = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.arrowDown => 1,
      _ => 0,
    };
    if (offset == 0) return KeyEventResult.ignored;
    final selectable = _lines().where((l) => l.isTable || l.node != null);
    final list = selectable.toList();
    final at = list.indexWhere(_isSelected);
    final next = (at + offset).clamp(0, list.length - 1);
    _editor.select(list[next].node);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines();
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: ListView.builder(
        padding: const EdgeInsets.all(Panel.inset),
        itemCount: lines.length,
        itemBuilder: (context, i) => _line(context, lines[i]),
      ),
    );
  }

  Widget _line(BuildContext context, _Line line) {
    final l = context.l10n;
    final table = widget.table;
    final state = widget.state;
    final status = StatusColors.from(context);
    if (line.folder case final kind?) {
      final collapsed = _collapsed.contains(kind);
      return _TreeLine(
        level: line.level,
        expanded: !collapsed,
        icon: Icons.folder_outlined,
        label: structureFolder(l, kind),
        detail: '${table.itemsOf(kind).length}',
        selected: false,
        focused: false,
        onTap: () => setState(
          () => collapsed ? _collapsed.remove(kind) : _collapsed.add(kind),
        ),
      );
    }
    final node = line.node;
    final item = node == null ? null : table.itemsOf(node.kind)[node.index];
    final original = state.original;
    final Color? tint = switch (item) {
      null when original != null && !original.sameTableProperties(table) =>
        status.info,
      null => null,
      StructureItem(origin: null) => status.success,
      final item when !(state.originalOf(item)?.sameDefinition(item) ?? true) =>
        status.info,
      _ => null,
    };
    return _TreeLine(
      level: line.level,
      icon: structureIcon(item, table),
      label: switch (item) {
        null => table.name,
        StructureItem(name: '') => l.structureUnnamed,
        StructureItem(:final name) => name,
      },
      detail: item == null ? table.schema : _detail(l, item),
      tint: tint,
      bold: item == null,
      selected: _isSelected(line),
      focused: _focus.hasFocus,
      onTap: () {
        _focus.requestFocus();
        _editor.select(node);
      },
    );
  }
}

class _TreeLine extends StatelessWidget {
  const _TreeLine({
    required this.level,
    required this.icon,
    required this.label,
    required this.selected,
    required this.focused,
    required this.onTap,
    this.detail,
    this.expanded,
    this.tint,
    this.bold = false,
  });

  final int level;
  final IconData icon;
  final String label;
  final String? detail;

  /// Null for a line that does not open.
  final bool? expanded;

  /// The label's colour for an added or changed item.
  final Color? tint;
  final bool bold;
  final bool selected;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final expanded = this.expanded;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: UiFont.of(context).scale(24),
        decoration: !selected
            ? null
            : BoxDecoration(
                borderRadius: BorderRadius.circular(Corners.item),
                // Dimmer while another part of the window has the keyboard.
                color: focused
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
                  : Icon(
                      expanded ? Icons.expand_more : Icons.chevron_right,
                      size: 16,
                    ),
            ),
            Icon(icon, size: 15, color: tint ?? colors.onSurfaceVariant),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tint,
                  fontWeight: bold ? FontWeight.w600 : null,
                ),
              ),
            ),
            if (detail case final detail? when detail.isNotEmpty) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  detail,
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
    );
  }
}

class _PropertiesPane extends StatelessWidget {
  const _PropertiesPane({
    required this.tab,
    required this.state,
    required this.table,
  });

  final StructureTab tab;
  final StructureEditorState state;
  final TableStructure table;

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
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
      body: StructureForm(
        // A field of another item starts from its own text.
        key: ValueKey(state.selected),
        tab: tab,
        state: state,
        table: table,
      ),
    );
  }
}

class _PreviewPane extends ConsumerWidget {
  const _PreviewPane({required this.tab, required this.state});

  final StructureTab tab;
  final StructureEditorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final editor = ref.read(structureEditorProvider(tab.id).notifier);
    final ready = state.hasChanges && !state.applying;
    final fontSize = ref.watch(settingsProvider.select((s) => s.fontSize)) + 1;
    final code = TextStyle(
      fontFamily: AppFonts.of(context).code,
      fontSize: fontSize,
      height: 1.4,
      color: theme.colorScheme.onSurface,
    );
    final error = switch (state.applyError) {
      StructureConnectFailed(:final error) => l.structureConnectFailed(
        '$error',
      ),
      StructureStatementFailed(:final error) => error.message,
      null => null,
    };
    return Panel(
      headerPadding: const EdgeInsets.only(left: 12, right: Panel.inset),
      header: Row(
        children: [
          Text(l.structurePreview, style: theme.textTheme.titleSmall),
          const Spacer(),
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
            onPressed: ready ? editor.apply : null,
            child: Text(l.structureExecute),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Panel.inset + 4),
        children: [
          if (error != null) ...[
            Alert(kind: AlertKind.error, message: error, code: true),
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
    );
  }
}
