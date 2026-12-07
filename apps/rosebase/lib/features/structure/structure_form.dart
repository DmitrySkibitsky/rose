import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/choice_menu.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/gliding_scroll.dart';
import 'package:rose_ui/panel.dart';

import '../../drivers/schema.dart';
import '../../drivers/structure/structure_dialect.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/schema_providers.dart';
import '../../state/structure_editor.dart';
import '../../state/workspace.dart';

/// The properties of the table or of the item chosen in a structure tab's
/// tree, as fields that change it at once.
class StructureForm extends ConsumerWidget {
  const StructureForm({
    super.key,
    required this.tab,
    required this.state,
    required this.table,
  });

  final StructureTab tab;
  final StructureEditorState state;
  final TableStructure table;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.read(structureEditorProvider(tab.id).notifier);
    final node = state.selected;
    final item = state.selectedItem;
    final fields = _Fields(
      context: context,
      ref: ref,
      tab: tab,
      dialect: state.dialect,
      table: table,
      enabled: !state.applying,
      renaming: state.renaming,
      onRenaming: editor.renamingStarted,
      update: (changed) =>
          node == null ? null : editor.updateItem(node, changed),
    );
    return GlidingScroll(
      builder: (context, scroll) => ListView(
        controller: scroll,
        // Inside the card StructureView puts it in, from the split handle
        // on the left: the labels under the header's icon.
        padding: EdgeInsets.fromLTRB(PanelHeader.titlePadding.left, 8, 8, 8),
        children: switch (item) {
          null => fields.tableProperties(editor.updateTable),
          final ColumnDef c => fields.column(c),
          final KeyDef k => fields.key(k),
          final ForeignKeyDef k => fields.foreignKey(k),
          final IndexDef i => fields.index(i),
          final CheckDef c => fields.check(c),
          final TriggerDef t => fields.trigger(t),
        },
      ),
    );
  }
}

/// Builds the rows of each kind's form.
class _Fields {
  _Fields({
    required this.context,
    required this.ref,
    required this.tab,
    required this.dialect,
    required this.table,
    required this.enabled,
    required this.renaming,
    required this.onRenaming,
    required this.update,
  });

  final BuildContext context;
  final WidgetRef ref;
  final StructureTab tab;
  final StructureDialect dialect;
  final TableStructure table;
  final bool enabled;
  final bool renaming;
  final VoidCallback onRenaming;
  final void Function(StructureItem item) update;

  AppLocalizations get l => context.l10n;

  bool has(StructureFeature feature) => dialect.has(feature);

  Widget _name(StructureItem item) => _Row(
    label: l.structureName,
    child: _TextBox(
      value: item.name,
      enabled: enabled,
      takesFocus: renaming,
      onFocusTaken: onRenaming,
      hint: switch (item) {
        KeyDef() || ForeignKeyDef() || CheckDef() => l.hintNamedByDatabase,
        IndexDef() when has(StructureFeature.unnamedIndexes) =>
          l.hintNamedByDatabase,
        IndexDef() || ColumnDef() || TriggerDef() => l.hintRequired,
      },
      onChanged: (name) => update(item.renamed(name)),
    ),
  );

  List<Widget> tableProperties(
    void Function(TableStructure Function(TableStructure)) change,
  ) => [
    _Row(
      label: l.structureName,
      child: _TextBox(
        value: table.name,
        enabled: enabled,
        takesFocus: renaming,
        onFocusTaken: onRenaming,
        hint: l.hintRequired,
        onChanged: (name) => change((t) => t.copyWith(name: name)),
      ),
    ),
    if (has(StructureFeature.tableComment))
      _Row(
        label: l.structureComment,
        child: _TextBox(
          value: table.comment,
          enabled: enabled,
          hint: l.hintNone,
          multiline: true,
          onChanged: (text) => change((t) => t.copyWith(comment: text)),
        ),
      ),
    if (has(StructureFeature.engine))
      _Row(
        label: l.structureEngine,
        child: _TextBox(
          value: table.engine,
          enabled: enabled,
          hint: l.hintDatabaseDefault,
          suggestions: dialect.engines,
          onChanged: (text) => change((t) => t.copyWith(engine: text)),
        ),
      ),
    if (has(StructureFeature.tableCollation))
      _Row(
        label: l.structureCollation,
        child: _TextBox(
          value: table.collation,
          enabled: enabled,
          hint: l.hintDatabaseDefault,
          suggestions: dialect.collations,
          onChanged: (text) => change((t) => t.copyWith(collation: text)),
        ),
      ),
    if (has(StructureFeature.autoIncrementValue))
      _Row(
        label: l.structureNextAutoIncrement,
        child: _TextBox(
          value: table.autoIncrement?.toString() ?? '',
          enabled: enabled,
          hint: l.hintDatabaseDefault,
          digits: true,
          onChanged: (text) => change(
            (t) => t.copyWith(autoIncrement: () => int.tryParse(text)),
          ),
        ),
      ),
    if (has(StructureFeature.tableOptions))
      _Row(
        label: l.structureOptions,
        child: _TextBox(
          value: table.options,
          enabled: enabled,
          hint: l.hintNone,
          code: true,
          suggestions: const ['STRICT', 'WITHOUT ROWID'],
          onChanged: (text) => change((t) => t.copyWith(options: text)),
        ),
      ),
  ];

  List<Widget> column(ColumnDef c) => [
    _name(c),
    if (has(StructureFeature.columnComment))
      _Row(
        label: l.structureComment,
        child: _TextBox(
          value: c.comment,
          enabled: enabled,
          hint: l.hintNone,
          multiline: true,
          onChanged: (text) => update(c.copyWith(comment: text)),
        ),
      ),
    _Row(
      label: l.structureDataType,
      child: _TextBox(
        value: c.type,
        enabled: enabled,
        hint: dialect.dataTypes.firstOrNull ?? l.hintRequired,
        code: true,
        suggestions: dialect.dataTypes,
        onChanged: (text) => update(c.copyWith(type: text)),
      ),
    ),
    _Row(
      child: Wrap(
        spacing: 24,
        children: [
          _Check(
            label: l.structureNotNull,
            value: c.notNull,
            enabled: enabled,
            onChanged: (v) => update(c.copyWith(notNull: v)),
          ),
          _Check(
            label: l.structureAutoIncrement,
            value: c.autoIncrement,
            enabled: enabled && !c.isGenerated,
            onChanged: (v) => update(c.copyWith(autoIncrement: v)),
          ),
          if (has(StructureFeature.hidden))
            _Check(
              label: l.structureHidden,
              value: c.hidden,
              enabled: enabled,
              onChanged: (v) => update(c.copyWith(hidden: v)),
            ),
        ],
      ),
    ),
    _Row(
      label: l.structureColumnKind,
      child: _Select<ColumnGeneration>(
        value: c.generation,
        enabled: enabled,
        choices: [
          Choice(ColumnGeneration.none, l.structureColumnKindNormal),
          if (has(StructureFeature.virtualColumns) ||
              c.generation == ColumnGeneration.virtual)
            Choice(ColumnGeneration.virtual, l.structureColumnKindVirtual),
          Choice(ColumnGeneration.stored, l.structureColumnKindStored),
        ],
        // A default is no generation expression, nor the other way round.
        onChanged: (g) => update(
          c.copyWith(
            generation: g,
            expression: (g == ColumnGeneration.none) == c.isGenerated
                ? () => null
                : null,
            autoIncrement: g == ColumnGeneration.none ? null : false,
            onUpdate: g == ColumnGeneration.none ? null : '',
          ),
        ),
      ),
    ),
    _Row(
      label: c.isGenerated ? l.structureExpression : l.structureDefault,
      child: _TextBox(
        value: c.expression ?? '',
        enabled: enabled,
        hint: c.isGenerated ? l.hintRequired : l.hintNoDefault,
        code: true,
        onChanged: (text) => update(
          c.copyWith(expression: () => text.trim().isEmpty ? null : text),
        ),
      ),
    ),
    if (has(StructureFeature.onUpdate))
      _Row(
        label: l.structureOnUpdate,
        child: _TextBox(
          value: c.onUpdate,
          enabled: enabled && !c.isGenerated,
          hint: l.hintNone,
          code: true,
          suggestions: const ['current_timestamp()'],
          onChanged: (text) => update(c.copyWith(onUpdate: text)),
        ),
      ),
    if (has(StructureFeature.columnCollation))
      _Row(
        label: l.structureCollation,
        child: _TextBox(
          value: c.collation,
          enabled: enabled,
          hint: l.hintDatabaseDefault,
          suggestions: dialect.collations,
          onChanged: (text) => update(c.copyWith(collation: text)),
        ),
      ),
  ];

  List<String> get _columnNames => [for (final c in table.columns) c.name];

  List<Widget> key(KeyDef k) => [
    _name(k),
    _Row(
      label: l.structureColumns,
      child: _ColumnsBox(
        value: k.columns,
        choices: _columnNames,
        enabled: enabled,
        onChanged: (columns) => update(k.copyWith(columns: columns)),
      ),
    ),
    _Row(
      child: _Check(
        label: l.structurePrimaryKey,
        value: k.primary,
        // One primary key per table.
        enabled:
            enabled &&
            (k.primary || table.keys.every((other) => !other.primary)),
        onChanged: (v) => update(k.copyWith(primary: v)),
      ),
    ),
  ];

  List<Widget> foreignKey(ForeignKeyDef k) {
    final targetSchema = k.targetSchema ?? table.schema;
    final tables = ref.watch(
      schemaObjectsProvider((profileId: tab.profile.id, schema: targetSchema)),
    );
    final targetColumns = k.targetTable.isEmpty
        ? null
        : k.targetTable == table.name && targetSchema == table.schema
        ? _columnNames
        : ref
              .watch(
                tableDetailsProvider((
                  profileId: tab.profile.id,
                  schema: targetSchema,
                  table: k.targetTable,
                )),
              )
              .value
              ?.columns
              .map((c) => c.name)
              .toList();
    final actions = [
      for (final action in ReferenceAction.values) Choice(action, action.sql),
    ];
    return [
      _name(k),
      _Row(
        label: l.structureColumns,
        child: _ColumnsBox(
          value: k.columns,
          choices: _columnNames,
          enabled: enabled,
          onChanged: (columns) => update(k.copyWith(columns: columns)),
        ),
      ),
      _Row(
        label: l.structureTargetTable,
        child: _TextBox(
          value: k.targetTable,
          enabled: enabled,
          hint: l.hintRequired,
          suggestions: [
            for (final o in tables.value ?? const <SchemaObject>[])
              if (o.kind == SchemaObjectKind.table) o.name,
          ],
          onChanged: (text) => update(k.copyWith(targetTable: text)),
        ),
      ),
      _Row(
        label: l.structureTargetColumns,
        child: _ColumnsBox(
          value: k.targetColumns,
          choices: targetColumns ?? const [],
          enabled: enabled,
          onChanged: (columns) => update(k.copyWith(targetColumns: columns)),
        ),
      ),
      _Row(
        label: l.structureOnUpdate,
        child: _Select<ReferenceAction>(
          value: k.onUpdate,
          enabled: enabled,
          choices: actions,
          onChanged: (a) => update(k.copyWith(onUpdate: a)),
        ),
      ),
      _Row(
        label: l.structureOnDelete,
        child: _Select<ReferenceAction>(
          value: k.onDelete,
          enabled: enabled,
          choices: actions,
          onChanged: (a) => update(k.copyWith(onDelete: a)),
        ),
      ),
    ];
  }

  List<Widget> index(IndexDef i) => [
    _name(i),
    _Row(
      label: l.structureColumns,
      child: _ColumnsBox(
        value: i.columns,
        choices: _columnNames,
        enabled: enabled,
        onChanged: (columns) => update(i.copyWith(columns: columns)),
      ),
    ),
    _Row(
      child: _Check(
        label: l.structureUnique,
        value: i.unique,
        enabled: enabled,
        onChanged: (v) => update(i.copyWith(unique: v)),
      ),
    ),
  ];

  List<Widget> check(CheckDef c) => [
    _name(c),
    _Row(
      label: l.structureExpression,
      child: _TextBox(
        value: c.expression,
        enabled: enabled,
        hint: l.hintRequired,
        code: true,
        multiline: true,
        onChanged: (text) => update(c.copyWith(expression: text)),
      ),
    ),
  ];

  List<Widget> trigger(TriggerDef t) => [
    _name(t),
    _Row(
      label: l.structureTiming,
      child: _Select<TriggerTiming>(
        value: t.timing,
        enabled: enabled,
        choices: [
          for (final timing in TriggerTiming.values) Choice(timing, timing.sql),
        ],
        onChanged: (timing) => update(t.copyWith(timing: timing)),
      ),
    ),
    _Row(
      label: l.structureEvents,
      child: has(StructureFeature.triggerEvents)
          ? Wrap(
              spacing: 24,
              children: [
                for (final event in TriggerEvent.values)
                  _Check(
                    label: event.sql,
                    value: t.events.contains(event),
                    // A trigger fires on one event at least.
                    enabled:
                        enabled &&
                        !(t.events.length == 1 && t.events.contains(event)),
                    onChanged: (on) => update(
                      t.copyWith(
                        events: on
                            ? {...t.events, event}
                            : ({...t.events}..remove(event)),
                      ),
                    ),
                  ),
              ],
            )
          : _Select<TriggerEvent>(
              value: t.events.firstOrNull ?? TriggerEvent.insert,
              enabled: enabled,
              choices: [
                for (final event in TriggerEvent.values)
                  Choice(event, event.sql),
              ],
              onChanged: (event) => update(t.copyWith(events: {event})),
            ),
    ),
    if (has(StructureFeature.statementTriggers))
      _Row(
        child: _Check(
          label: l.structureForEachRow,
          value: t.forEachRow,
          enabled: enabled,
          onChanged: (v) => update(t.copyWith(forEachRow: v)),
        ),
      ),
    if (has(StructureFeature.triggerCondition))
      _Row(
        label: l.structureCondition,
        child: _TextBox(
          value: t.condition,
          enabled: enabled,
          hint: l.hintNone,
          code: true,
          onChanged: (text) => update(t.copyWith(condition: text)),
        ),
      ),
    _Row(
      label: l.structureBody,
      child: _TextBox(
        value: t.body,
        enabled: enabled,
        hint: l.hintRequired,
        code: true,
        multiline: true,
        minLines: 6,
        onChanged: (text) => update(t.copyWith(body: text)),
      ),
    ),
  ];
}

/// A field with its label on the left, or above it where the form is too
/// narrow for both; a checkbox row has none.
class _Row extends StatelessWidget {
  const _Row({this.label, required this.child});

  /// Logical pixels.
  static const labelWidth = 170.0;

  /// The narrowest field beside its label, in logical pixels.
  static const _minFieldWidth = 160.0;

  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final above = constraints.maxWidth < labelWidth + _minFieldWidth;
        // The same structure either way: the field keeps its state and the
        // keyboard as the form is resized.
        return Flex(
          direction: above ? Axis.vertical : Axis.horizontal,
          mainAxisSize: above ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: above
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: above ? null : labelWidth,
              height: above && label == null ? 0 : null,
              child: Padding(
                padding: above
                    ? const EdgeInsets.only(bottom: 4)
                    : const EdgeInsets.only(top: 8, right: 12),
                child: Text(
                  label ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
            Expanded(flex: above ? 0 : 1, child: child),
          ],
        );
      },
    ),
  );
}

class _Check extends StatelessWidget {
  const _Check({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(Corners.item),
    onTap: enabled ? () => onChanged(!value) : null,
    child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: value,
            onChanged: enabled ? (v) => onChanged(v ?? false) : null,
          ),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: enabled ? null : Theme.of(context).disabledColor,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Select<T> extends StatelessWidget {
  const _Select({
    required this.value,
    required this.enabled,
    required this.choices,
    required this.onChanged,
  });

  final T value;
  final bool enabled;
  final List<Choice<T>> choices;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: SelectBox<T>(
      value: value,
      choices: choices,
      maxWidth: 320,
      onChanged: enabled ? onChanged : null,
    ),
  );
}

/// A text field that reports every change. The text it shows follows
/// [value] when that changes from outside (a reset), not while typing.
class _TextBox extends StatefulWidget {
  const _TextBox({
    required this.value,
    required this.enabled,
    required this.hint,
    required this.onChanged,
    this.code = false,
    this.multiline = false,
    this.minLines = 2,
    this.digits = false,
    this.suggestions = const [],
    this.takesFocus = false,
    this.onFocusTaken,
  });

  final String value;
  final bool enabled;

  /// What an empty field means, or an example of its value.
  final String hint;
  final ValueChanged<String> onChanged;

  /// SQL: in the code font.
  final bool code;
  final bool multiline;
  final int minLines;
  final bool digits;

  /// Offered in a list from a button at the field's end.
  final List<String> suggestions;

  /// Takes the keyboard, its text selected, then calls [onFocusTaken].
  final bool takesFocus;
  final VoidCallback? onFocusTaken;

  @override
  State<_TextBox> createState() => _TextBoxState();
}

class _TextBoxState extends State<_TextBox> {
  late final _controller = TextEditingController(text: widget.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.takesFocus) _takeFocus();
  }

  @override
  void didUpdateWidget(_TextBox old) {
    super.didUpdateWidget(old);
    if (widget.value != _controller.text) _controller.text = widget.value;
    if (widget.takesFocus && !old.takesFocus) _takeFocus();
  }

  void _takeFocus() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    _focus.requestFocus();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    widget.onFocusTaken?.call();
  });

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _suggest(BuildContext context) async {
    final choice = await showChoiceMenu<String>(
      context,
      choices: [for (final s in widget.suggestions) Choice(s, s)],
      selected: widget.value,
    );
    if (choice == null || choice.value == widget.value) return;
    _controller.text = choice.value;
    widget.onChanged(choice.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = widget.code
        ? theme.textTheme.bodyMedium?.copyWith(
            fontFamily: AppFonts.of(context).code,
          )
        : theme.textTheme.bodyMedium;
    // A Builder: the suggestions open under the field.
    return Builder(
      builder: (fieldContext) => TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.enabled,
        style: style,
        minLines: widget.multiline ? widget.minLines : 1,
        maxLines: widget.multiline ? null : 1,
        keyboardType: widget.multiline ? TextInputType.multiline : null,
        inputFormatters: [
          if (widget.digits) FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          isDense: true,
          hintText: widget.hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          suffixIcon: widget.suggestions.isEmpty
              ? null
              : IconButton(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.enabled
                      ? () => _suggest(fieldContext)
                      : null,
                  icon: const Icon(Icons.expand_more),
                ),
        ),
      ),
    );
  }
}

/// The columns of a key, an index or a foreign key, in order: each can be
/// removed, and others added from [choices].
class _ColumnsBox extends StatelessWidget {
  const _ColumnsBox({
    required this.value,
    required this.choices,
    required this.enabled,
    required this.onChanged,
  });

  final List<String> value;
  final List<String> choices;
  final bool enabled;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final free = [
      for (final c in choices)
        if (!value.contains(c)) c,
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final column in value)
          InputChip(
            label: Text(column),
            visualDensity: VisualDensity.compact,
            deleteButtonTooltipMessage: l.structureRemoveColumnFrom(column),
            onDeleted: enabled
                ? () => onChanged([
                    for (final c in value)
                      if (c != column) c,
                  ])
                : null,
          ),
        Builder(
          builder: (context) => IconButton(
            tooltip: l.structureAddColumnTo,
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            onPressed: enabled && free.isNotEmpty
                ? () async {
                    final choice = await showChoiceMenu<String>(
                      context,
                      choices: [for (final c in free) Choice(c, c)],
                    );
                    if (choice != null) onChanged([...value, choice.value]);
                  }
                : null,
            icon: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
