import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../drivers/connection_profile.dart';
import '../../l10n/l10n.dart';
import '../../state/profiles.dart';

/// Opens the list of [choices] under the widget of [context] to pick the
/// schemas the tree shows for [profileId]. Every change is saved as it is
/// made.
Future<void> showSchemaPicker(
  BuildContext context, {
  required ProfileId profileId,
  required List<String> choices,
  required SchemaNoun noun,
}) {
  // In the overlay's coordinates: the interface scale sits between the
  // screen and the navigator.
  final overlay =
      Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
  final box = context.findRenderObject()! as RenderBox;
  final anchor = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return showDialog<void>(
    context: context,
    barrierColor: Colors.transparent,
    useSafeArea: false,
    builder: (_) => CustomSingleChildLayout(
      delegate: _BelowAnchor(anchor),
      child: SchemaPicker(profileId: profileId, choices: choices, noun: noun),
    ),
  );
}

class const SchemaPicker({
  super.key,
  required final ProfileId profileId,
  required final List<String> choices,

  /// What the choices are called, for the headings
  /// ([DriverKind.schemaNoun]).
  required final SchemaNoun noun,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<SchemaPicker> createState() => _SchemaPickerState();
}

class _SchemaPickerState() extends ConsumerState<SchemaPicker> {
  final _search = TextEditingController();

  /// The schemas shown when the picker opened, listed first. A schema
  /// ticked or unticked meanwhile keeps its place in both lists, so rows
  /// never move under the pointer.
  late final List<String> _shownAtOpen = [
    ...?ref
        .read(profilesProvider)
        .where((p) => p.id == widget.profileId)
        .firstOrNull
        ?.visibleSchemas(widget.choices),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _set(ConnectionProfile profile, Iterable<String> schemas, bool shown) {
    final visible = profile.visibleSchemas(widget.choices).toSet();
    shown ? visible.addAll(schemas) : visible.removeAll(schemas);
    ref.read(profilesProvider.notifier).showSchemas(profile.id, [
      for (final s in widget.choices)
        if (visible.contains(s) && s != profile.defaultSchema) s,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final profile = ref
        .watch(profilesProvider)
        .where((p) => p.id == widget.profileId)
        .firstOrNull;
    if (profile == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final visible = profile.visibleSchemas(widget.choices).toSet();
    final query = _search.text.trim().toLowerCase();
    bool matches(String s) => s.toLowerCase().contains(query);
    final all = widget.choices.where(matches).toList();
    // Not worth a list of its own when it holds everything.
    final shown = _shownAtOpen.length < widget.choices.length
        ? _shownAtOpen.where(matches).toList()
        : const <String>[];
    Widget row(String s) => _SchemaRow(
      name: s,
      checked: visible.contains(s),
      isDefault: s == profile.defaultSchema,
      onChanged: (on) => _set(profile, [s], on),
    );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.outline,
        ),
      ),
    );
    // Framed like a choice menu (lib/ui/choice_menu.dart).
    return Material(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: .antiAlias,
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(6),
            child: TextField(
              controller: _search,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                hintText: l.search,
                prefixIcon: const Icon(Icons.search, size: 16),
                prefixIconConstraints: const BoxConstraints(minWidth: 28),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
              ),
            ),
          ),
          // On the schemas found, all of them without a search; the default
          // one stays shown.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Flexible(
                  child: TextButton.icon(
                    onPressed: all.every(visible.contains)
                        ? null
                        : () => _set(profile, all, true),
                    icon: const Icon(Icons.done_all, size: 16),
                    label: Text(l.selectAllChoices, overflow: .ellipsis),
                  ),
                ),
                Flexible(
                  child: TextButton.icon(
                    onPressed:
                        all.any(
                          (s) =>
                              visible.contains(s) && s != profile.defaultSchema,
                        )
                        ? () => _set(profile, all, false)
                        : null,
                    icon: const Icon(Icons.remove_done, size: 16),
                    label: Text(l.deselectAllChoices, overflow: .ellipsis),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: all.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      context.uiStrings.nothingFound,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                : GlidingScroll(
                    builder: (context, scroll) => ListView(
                      controller: scroll,
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      children: [
                        if (shown.isNotEmpty) ...[
                          heading(switch (widget.noun) {
                            .schemas => l.shownSchemas,
                            .databases => l.shownDatabases,
                          }),
                          ...shown.map(row),
                          const Divider(height: 9),
                          heading(switch (widget.noun) {
                            .schemas => l.allSchemas,
                            .databases => l.allDatabases,
                          }),
                        ],
                        ...all.map(row),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class const _SchemaRow({
  required final String name,
  required final bool checked,

  /// The profile's default database: always shown, so it cannot be unticked.
  required final bool isDefault,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTap: isDefault ? null : () => onChanged(!checked),
      child: SizedBox(
        height: UiFont.of(context).scale(28),
        child: Row(
          children: [
            const SizedBox(width: 4),
            Checkbox(
              value: checked,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: .shrinkWrap,
              onChanged: isDefault ? null : (v) => onChanged(v ?? false),
            ),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            if (isDefault) ...[
              const SizedBox(width: 8),
              Text(
                context.l10n.defaultSchemaTag,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

/// Places the picker under its anchor, inside the window.
class const _BelowAnchor(final Rect anchor) extends SingleChildLayoutDelegate {
  static const _width = 280.0;
  static const _maxHeight = 420.0;
  static const _margin = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final below = constraints.maxHeight - anchor.bottom - _margin;
    return BoxConstraints(
      maxWidth: _width,
      minWidth: _width,
      maxHeight: below.clamp(120.0, _maxHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final left = anchor.left.clamp(
      _margin,
      size.width - childSize.width - _margin,
    );
    final top = (anchor.bottom + 2).clamp(
      _margin,
      size.height - childSize.height - _margin,
    );
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_BelowAnchor old) => old.anchor != anchor;
}
