import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import '../drivers/connection_profile.dart';
import '../features/settings/settings_catalog.dart';
import '../l10n/l10n.dart';
import '../state/profiles.dart';
import '../state/requests.dart';
import '../state/schema_index.dart';
import '../state/workspace.dart';
import 'workspace_tabs.dart';

/// What the global search lists; [all] lists every other.
enum SearchCategory() {
  all,
  dataSources,
  tables,
  columns,
  tabs,
  settings;

  String label(AppLocalizations l) => switch (this) {
    all => l.searchCategoryAll,
    dataSources => l.searchCategoryDataSources,
    tables => l.searchCategoryTables,
    columns => l.searchCategoryColumns,
    tabs => l.searchCategoryTabs,
    settings => l.searchCategorySettings,
  };

  /// Whether the category lists what was found in the schemas read, so
  /// the data sources not read yet go unsearched.
  bool get readsSchemas => switch (this) {
    all || tables || columns => true,
    dataSources || tabs || settings => false,
  };
}

/// Opens the search over the window: data sources, the tables and columns
/// of the schemas already read, open tabs and settings
/// (`docs/architecture/004-interface.md#global-search`).
Future<void> showGlobalSearch(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const GlobalSearch(),
);

/// The search field, the categories and what was found; Enter opens the
/// highlighted item, Tab and Shift+Tab change the category.
class const GlobalSearch({super.key}) extends ConsumerStatefulWidget {
  /// Items listed per category in [SearchCategory.all].
  static const perCategory = 6;

  /// Items listed in one category.
  static const inCategory = 200;

  @override
  ConsumerState<GlobalSearch> createState() => _GlobalSearchState();
}

/// An item found.
final class const _Found({
  required final SearchCategory category,
  required final String label,
  required final List<int> marks,
  required final String detail,
  required final IconData icon,

  /// Opens it; the search is closed already.
  required final void Function(WidgetRef ref) open,
}) {}

class _GlobalSearchState() extends ConsumerState<GlobalSearch> {
  final _text = TextEditingController();
  late final _field = FocusNode(debugLabel: 'global search', onKeyEvent: _key);
  final _scroll = GlidingScrollController();
  SearchCategory _category = .all;

  /// The highlighted item, in [_shown].
  int _highlighted = 0;

  /// The items of the last build, in the order shown.
  List<_Found> _shown = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _field.requestFocus();
    });
    _text.addListener(
      () => setState(() {
        _highlighted = 0;
        if (_scroll.hasClients) _scroll.jumpTo(0);
      }),
    );
  }

  @override
  void dispose() {
    _text.dispose();
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return .ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(1);
      case LogicalKeyboardKey.arrowUp:
        _move(-1);
      case LogicalKeyboardKey.pageDown:
        _move(10);
      case LogicalKeyboardKey.pageUp:
        _move(-10);
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when event is KeyDownEvent:
        _open(_shown.elementAtOrNull(_highlighted));
      case LogicalKeyboardKey.tab when event is KeyDownEvent:
        final step = HardwareKeyboard.instance.isShiftPressed ? -1 : 1;
        final count = SearchCategory.values.length;
        _choose(SearchCategory.values[(_category.index + step) % count]);
      default:
        return .ignored;
    }
    return .handled;
  }

  /// Up and Down go round, from the last item to the first and back; Page
  /// Up and Page Down stop at the ends.
  void _move(int by) {
    if (_shown.isEmpty) return;
    final last = _shown.length - 1;
    final from = _highlighted;
    final to = by.abs() == 1
        ? (from + by) % _shown.length
        : (from + by).clamp(0, last);
    setState(() => _highlighted = to);
    _reveal(down: to > from);
  }

  final _highlightedKey = GlobalKey();

  /// Scrolls the highlighted row into view, at the edge it comes in by.
  /// A row far from the shown ones is not built yet: the list goes to its
  /// end first.
  void _reveal({required bool down, bool again = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_highlightedKey.currentContext case final row?) {
        unawaited(
          Scrollable.ensureVisible(
            row,
            alignmentPolicy: down
                ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          ),
        );
      } else if (again) {
        final position = _scroll.position;
        _scroll.jumpTo(down ? position.maxScrollExtent : 0);
        _reveal(down: down, again: false);
      }
    });
  }

  void _choose(SearchCategory category) => setState(() {
    _category = category;
    _highlighted = 0;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  void _open(_Found? found) {
    if (found == null) return;
    Navigator.of(context).pop();
    found.open(ref);
  }

  /// What [query] finds, by category, best matches first: fewer separate
  /// runs of the label, then shorter labels.
  Map<SearchCategory, List<_Found>> _find(String query) {
    final l = context.l10n;
    final found = {for (final c in SearchCategory.values) c: <_Found>[]};
    void add(
      SearchCategory category,
      String label,
      String detail,
      IconData icon,
      void Function(WidgetRef ref) open,
    ) {
      final marks = fuzzyMatch(query, label);
      if (marks == null) return;
      found[category]!.add(
        _Found(
          category: category,
          label: label,
          marks: marks,
          detail: detail,
          icon: icon,
          open: open,
        ),
      );
    }

    final profiles = ref.watch(profilesProvider);
    final byId = {for (final p in profiles) p.id: p};
    for (final profile in profiles) {
      add(
        .dataSources,
        profile.name,
        profile.driver.label,
        profile.driver.isServer ? Icons.dns_outlined : Icons.storage_outlined,
        (ref) {
          ref.read(profilesProvider.notifier).markUsed(profile.id);
          ref.read(workspaceProvider.notifier).openConsole(profile);
        },
      );
    }
    for (final tab in ref.watch(workspaceProvider).tabs) {
      add(
        .tabs,
        tabTitle(context, ref, tab),
        switch (tab) {
          ConnectionTab(:final profile) => profile.name,
          SettingsTab() => '',
        },
        switch (tab) {
          ConsoleTab(file: _?) => Icons.description_outlined,
          ConsoleTab() => Icons.terminal,
          TableTab() => Icons.table_chart_outlined,
          StructureTab() => Icons.edit_note,
          FormTab() => Icons.dynamic_form_outlined,
          ModuleTab() => Icons.code,
          ReportTab() => Icons.summarize_outlined,
          SettingsTab() => Icons.settings_outlined,
        },
        (ref) => ref.read(workspaceProvider.notifier).activate(tab.id),
      );
    }
    // Tables, columns and settings are many: they wait for a query.
    if (query.isNotEmpty) {
      for (final MapEntry(key: id, value: source)
          in ref.watch(schemaIndexProvider).entries) {
        final profile = byId[id];
        if (profile == null) continue;
        _addTables(add, profile, source);
        _addColumns(add, profile, source);
      }
      for (final entry in findSettings(query, l)) {
        found[SearchCategory.settings]!.add(
          _Found(
            category: .settings,
            label: entry.title,
            marks: fuzzyMatch(query, entry.title) ?? const [],
            detail: entry.category.label(l),
            icon: entry.category.icon,
            open: (ref) {
              ref.read(workspaceProvider.notifier).openSettings();
              ref.read(settingsSearchProvider.notifier).request(entry.title);
            },
          ),
        );
      }
    }
    for (final MapEntry(:key, :value) in found.entries) {
      if (key == .settings) continue;
      value.sort((a, b) {
        final runs = matchRuns(a.marks).compareTo(matchRuns(b.marks));
        return runs != 0 ? runs : a.label.length.compareTo(b.label.length);
      });
    }
    return found;
  }

  void _addTables(
    void Function(
      SearchCategory,
      String,
      String,
      IconData,
      void Function(WidgetRef),
    )
    add,
    ConnectionProfile profile,
    SourceIndex source,
  ) {
    for (final MapEntry(key: schema, value: objects)
        in source.objects.entries) {
      for (final object in objects) {
        final IconData icon;
        void open(WorkspaceNotifier w) => switch (object.kind) {
          .form => w.openForm(profile, object.name),
          .module => w.openModule(profile, object.name),
          .report => w.openReport(profile, object.name),
          .table ||
          .view ||
          .routine => w.openTable(profile, object.name, schema: schema),
        };
        switch (object.kind) {
          case .routine:
            continue;
          case .form:
            icon = Icons.dynamic_form_outlined;
          case .module:
            icon = Icons.code;
          case .report:
            icon = Icons.summarize_outlined;
          case .view:
            icon = Icons.visibility_outlined;
          case .table:
            icon = Icons.table_chart_outlined;
        }
        add(
          .tables,
          object.name,
          [?schema, profile.name].join(' · '),
          icon,
          (ref) => open(ref.read(workspaceProvider.notifier)),
        );
      }
    }
  }

  void _addColumns(
    void Function(
      SearchCategory,
      String,
      String,
      IconData,
      void Function(WidgetRef),
    )
    add,
    ConnectionProfile profile,
    SourceIndex source,
  ) {
    for (final MapEntry(key: (:schema, :table), value: columns)
        in source.columns.entries) {
      for (final column in columns) {
        add(
          .columns,
          column.name,
          [
            if (column.declaredType.isNotEmpty) column.declaredType,
            schema == null ? table : '$schema.$table',
            profile.name,
          ].join(' · '),
          column.isPrimaryKey ? Icons.key : Icons.view_column_outlined,
          (ref) {
            final tab = ref
                .read(workspaceProvider.notifier)
                .openTable(profile, table, schema: schema);
            ref
                .read(columnRequestProvider.notifier)
                .request(tab.id, column.name);
          },
        );
      }
    }
  }

  /// The data sources whose schemas were not read: their tables and
  /// columns could not be searched.
  List<String> _notSearched() {
    final index = ref.watch(schemaIndexProvider);
    return [
      for (final profile in ref.watch(profilesProvider))
        if (index[profile.id]?.objects.isEmpty ?? true) profile.name,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final shades = Shades.of(context);
    final code = AppFonts.of(context).code;
    final query = _text.text.trim();
    final found = _find(query);
    final counts = {
      for (final c in SearchCategory.values)
        c: c == .all
            ? found.values.fold(0, (sum, items) => sum + items.length)
            : found[c]!.length,
    };
    final rows = <Widget>[];
    final shown = <_Found>[];
    void list(SearchCategory category, int limit) {
      for (final item in found[category]!.take(limit)) {
        final index = shown.length;
        shown.add(item);
        rows.add(
          ChoiceRow(
            key: index == _highlighted ? _highlightedKey : null,
            label: item.label,
            marks: item.marks,
            detail: item.detail.isEmpty ? null : item.detail,
            // Names of tables and columns, as the tree shows them.
            labelStyle: switch (item.category) {
              .tables || .columns => TextStyle(fontFamily: code),
              _ => null,
            },
            leading: Icon(item.icon, size: 16, color: shades.muted),
            highlighted: index == _highlighted,
            onTap: () => _open(item),
          ),
        );
      }
    }

    if (_category == .all) {
      for (final category in SearchCategory.values.skip(1)) {
        if (found[category]!.isEmpty) continue;
        rows.add(_Heading(text: category.label(l)));
        list(category, GlobalSearch.perCategory);
      }
    } else {
      list(_category, GlobalSearch.inCategory);
    }
    _shown = shown;
    if (_highlighted >= shown.length) _highlighted = 0;
    final notSearched = _category.readsSchemas && query.isNotEmpty
        ? _notSearched()
        : const <String>[];
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.fromLTRB(16, size.height * 0.1, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: shades.line),
      ),
      clipBehavior: .antiAlias,
      child: SizedBox(
        width: 680,
        height: size.height * 0.6,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: _Field(
                controller: _text,
                focusNode: _field,
                hint: l.globalSearchHint,
                noMatches: query.isNotEmpty && shown.isEmpty,
              ),
            ),
            _Categories(
              chosen: _category,
              counts: counts,
              onChosen: (category) {
                _choose(category);
                _field.requestFocus();
              },
            ),
            Divider(height: 1, color: shades.line),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text(
                        query.isEmpty ? l.globalSearchPrompt : l.nothingFound,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.all(Panel.inset),
                      children: rows,
                    ),
            ),
            if (notSearched.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Panel.inset,
                  0,
                  Panel.inset,
                  Panel.inset,
                ),
                child: Alert(
                  kind: .info,
                  dense: true,
                  message: l.globalSearchNotSearched(notSearched.join(', ')),
                ),
              ),
            const _KeysBar(),
          ],
        ),
      ),
    );
  }
}

/// The search field, framed in the accent colour: it always has the
/// keyboard while the search is open.
class const _Field({
  required final TextEditingController controller,
  required final FocusNode focusNode,
  required final String hint,
  required final bool noMatches,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: font.text(14));
    return Container(
      height: font.scale(38),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: shades.accent, width: 1.5),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(Icons.search, size: 16, color: shades.muted),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: style?.copyWith(
                color: noMatches ? shades.danger : shades.text,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: hint,
                hintStyle: style?.copyWith(color: shades.muted),
              ),
            ),
          ),
          const KeyHint('Esc'),
        ],
      ),
    );
  }
}

/// The keys of the search, under its items.
class const _KeysBar() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shades = Shades.of(context);
    final style = TextStyle(
      fontSize: UiFont.of(context).text(11.5),
      color: shades.muted,
    );
    Widget hint(String keys, String what) => Row(
      mainAxisSize: .min,
      spacing: 5,
      children: [
        KeyHint(keys),
        Text(what, style: style),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: shades.panel,
        border: Border(top: BorderSide(color: shades.line)),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          hint('↑↓', l.searchKeySelect),
          hint('Enter', l.searchKeyOpen),
          hint('Tab', l.searchKeyNextCategory),
        ],
      ),
    );
  }
}

class const _Heading({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The categories side by side, each with how many items it has.
class const _Categories({
  required final SearchCategory chosen,
  required final Map<SearchCategory, int> counts,
  required final ValueChanged<SearchCategory> onChosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    child: Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final category in SearchCategory.values)
          _CategoryChip(
            label: category.label(context.l10n),
            count: counts[category]!,
            chosen: category == chosen,
            onTap: () => onChosen(category),
          ),
      ],
    ),
  );
}

class const _CategoryChip({
  required final String label,
  required final int count,
  required final bool chosen,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    return Semantics(
      button: true,
      selected: chosen,
      child: Material(
        color: chosen ? shades.hover : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: SizedBox(
            height: font.scale(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              // As wide as its label, not the row.
              child: Center(
                widthFactor: 1,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$label '),
                      TextSpan(
                        text: '$count',
                        style: TextStyle(
                          fontFamily: AppFonts.of(context).code,
                          fontSize: font.text(11),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: font.text(12.5),
                    color: chosen ? shades.text : shades.secondary,
                    fontWeight: chosen ? .w600 : null,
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
