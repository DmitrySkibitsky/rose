import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/structure/table_structure.dart';
import '../../l10n/l10n.dart';
import '../../state/schema_providers.dart';

/// The table a table tab shows, as the side panel's Structure and
/// Relations tabs read it.
typedef InspectedTable = ({ProfileId profileId, String? schema, String table});

/// The side panel's Structure tab: the table's columns with their types and
/// keys, then its indexes.
class const TableStructureSummary(final InspectedTable table, {super.key})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _Loaded(table: table, builder: _build);

  Widget _build(BuildContext context, TableStructure structure) {
    final l = context.l10n;
    final shades = Shades.of(context);
    final primary = structure.primaryKey?.columns ?? const <String>[];
    final referencing = {for (final fk in structure.foreignKeys) ...fk.columns};
    return _List(
      children: [
        _Caption(
          [
            l.columnCount(structure.columns.length),
            if (structure.engine.isNotEmpty) structure.engine,
            if (structure.collation.isNotEmpty) structure.collation,
          ].join(' · '),
        ),
        for (final column in structure.columns)
          _Line(
            leading: primary.contains(column.name)
                ? Tooltip(
                    message: l.primaryKeyTooltip,
                    child: Icon(Icons.key, size: 14, color: shades.warning),
                  )
                : referencing.contains(column.name)
                ? Tooltip(
                    message: l.foreignKeyTooltip,
                    child: Icon(Icons.link, size: 14, color: shades.link),
                  )
                : null,
            name: column.name,
            detail: [column.type, if (!column.notNull) 'null'].join(' · '),
          ),
        if (structure.indexes.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(l.treeIndexes),
          const SizedBox(height: 4),
          for (final index in structure.indexes)
            _Line(
              name: index.name,
              detail: [
                '(${index.columns.join(', ')})',
                if (index.unique) 'UNIQUE',
              ].join(' '),
            ),
        ],
      ],
    );
  }
}

/// The side panel's Relations tab: the tables the table's foreign keys
/// point to, then the tables whose foreign keys point at it, each key with
/// what a delete or an update of the referenced row does.
class const TableRelations(final InspectedTable table, {super.key})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => _Loaded(
    table: table,
    builder: (context, structure) => _build(
      context,
      structure,
      ref.watch(incomingReferencesProvider(table)),
    ),
  );

  Widget _build(
    BuildContext context,
    TableStructure structure,
    AsyncValue<List<IncomingReference>> incoming,
  ) {
    final l = context.l10n;
    final shades = Shades.of(context);
    String table(String? schema, String name) =>
        '${schema == null ? '' : '$schema.'}$name';
    final referencedBy = incoming.value ?? const <IncomingReference>[];
    if (structure.foreignKeys.isEmpty &&
        incoming.hasValue &&
        referencedBy.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l.noRelations,
            textAlign: .center,
            style: TextStyle(color: shades.muted),
          ),
        ),
      );
    }
    return _List(
      children: [
        if (structure.foreignKeys.isNotEmpty) ...[
          SectionTitle(l.referencesTitle),
          const SizedBox(height: 6),
          for (final fk in structure.foreignKeys)
            _Reference(
              icon: Icons.north_east,
              text:
                  '${fk.columns.join(', ')} → '
                  '${table(fk.targetSchema, fk.targetTable)}'
                  '(${fk.targetColumns.join(', ')})',
              reference: fk,
            ),
        ],
        if (structure.foreignKeys.isNotEmpty && referencedBy.isNotEmpty)
          const SizedBox(height: 14),
        if (referencedBy.isNotEmpty) ...[
          SectionTitle(l.referencedByTitle),
          const SizedBox(height: 6),
          for (final r in referencedBy)
            _Reference(
              icon: Icons.south_west,
              text:
                  '${table(r.schema, r.table)}(${r.key.columns.join(', ')})'
                  ' → ${r.key.targetColumns.join(', ')}',
              reference: r.key,
            ),
        ],
        switch (incoming) {
          AsyncError(:final error) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Alert(kind: .error, message: '$error', dense: true),
          ),
          AsyncLoading() => const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Center(
              child: SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          _ => const SizedBox.shrink(),
        },
      ],
    );
  }
}

/// A foreign key as [text], with what a delete or an update of the
/// referenced row does.
class const _Reference({
  required final IconData icon,
  required final String text,
  required final ForeignKeyDef reference,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final code = AppFonts.of(context).code;
    final font = UiFont.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: shades.background,
        border: Border.all(color: shades.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            spacing: 6,
            children: [
              Icon(icon, size: 14, color: shades.link),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontFamily: code,
                    fontSize: font.text(12),
                    color: shades.link,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'ON DELETE ${reference.onDelete.sql} · '
            'ON UPDATE ${reference.onUpdate.sql}',
            style: TextStyle(fontSize: font.text(11.5), color: shades.muted),
          ),
        ],
      ),
    );
  }
}

/// [builder] once [table]'s definition is read; until then a progress
/// indicator, and why it failed when it does.
class const _Loaded({
  required final InspectedTable table,
  required final Widget Function(BuildContext, TableStructure) builder,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(tableStructureProvider(table))) {
        AsyncData(:final value) => builder(context, value),
        AsyncError(:final error) => Padding(
          padding: const EdgeInsets.all(12),
          child: Alert(kind: .error, message: '$error'),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
}

class const _List({required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlidingScroll(
    builder: (context, scroll) => ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      children: children,
    ),
  );
}

class const _Caption(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: UiFont.of(context).text(12),
        color: Shades.of(context).muted,
      ),
    ),
  );
}

/// A column or an index: its mark, its name, and its type or columns.
class const _Line({
  final Widget? leading,
  required final String name,
  required final String detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final code = AppFonts.of(context).code;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: shades.line)),
      ),
      child: Row(
        spacing: 8,
        children: [
          SizedBox(width: 15, child: leading),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: .ellipsis,
              style: TextStyle(
                fontFamily: code,
                fontSize: font.text(12),
                color: shades.text,
              ),
            ),
          ),
          Flexible(
            child: Text(
              detail,
              maxLines: 1,
              overflow: .ellipsis,
              textAlign: .end,
              style: TextStyle(
                fontFamily: code,
                fontSize: font.text(11),
                color: shades.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
