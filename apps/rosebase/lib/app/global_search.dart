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

  void _move(int by) {
    if (_shown.isEmpty) return;
    setState(
      () => _highlighted = (_highlighted + by).clamp(0, _shown.length - 1),
    );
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
            label: item.label,
            marks: item.marks,
            detail: item.detail.isEmpty ? null : item.detail,
            leading: Icon(
              item.icon,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
      child: SizedBox(
        width: 680,
        height: size.height * 0.6,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Panel.inset),
              child: SizedBox(
                height: Panel.fieldHeight(context),
                child: SearchField(
                  controller: _text,
                  focusNode: _field,
                  hint: l.globalSearchHint,
                  noMatches: query.isNotEmpty && shown.isEmpty,
                ),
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
            const Divider(height: 1),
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
          ],
        ),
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
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PanelHeader(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GlidingScroll(
        builder: (context, scroll) => SingleChildScrollView(
          controller: scroll,
          scrollDirection: .horizontal,
          child: Row(
            children: [
              for (final category in SearchCategory.values)
                PanelTab(
                  label: '${category.label(l)} ${counts[category]}',
                  selected: category == chosen,
                  onTap: () => onChosen(category),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
