import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/tab_focus.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import '../search/speed_search.dart';
import 'settings_catalog.dart';

/// The settings tab: a search field over the categories on the left, the
/// chosen category's settings on the right. Every change applies and is
/// saved at once.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, required this.tab});

  final SettingsTab tab;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'Settings search');
  SettingsCategory _category = SettingsCategory.values.first;
  ValueNotifier<int>? _focusRequests;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusIfActive();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requests = TabFocusScope.of(context)?.contentFocusRequests;
    if (requests != _focusRequests) {
      _focusRequests?.removeListener(_takeFocusIfActive);
      _focusRequests = requests?..addListener(_takeFocusIfActive);
    }
  }

  @override
  void dispose() {
    _focusRequests?.removeListener(_takeFocusIfActive);
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _focusIfActive() {
    if (TabFocusScope.of(context)?.listFocus.hasFocus ?? false) return;
    _takeFocusIfActive();
  }

  void _takeFocusIfActive() {
    if (ref.read(workspaceProvider).activeId == widget.tab.id) {
      _searchFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      // After the frame: the tab must be visible before it takes the focus.
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusIfActive();
        });
      }
    });
    final settings = ref.watch(settingsProvider);
    void update(AppSettings next) =>
        ref.read(settingsProvider.notifier).update(next);
    final query = _search.text;
    final found = settingEntries.where((e) => e.matches(query)).toList();
    final categories = [
      for (final c in SettingsCategory.values)
        if (found.any((e) => e.category == c)) c,
    ];
    // A search that leaves the chosen category empty shows the first one
    // that has a match, without forgetting the choice.
    final shown = categories.contains(_category)
        ? _category
        : categories.firstOrNull;
    final theme = Theme.of(context);

    // A Material, not a ColoredBox: the category tiles paint on it.
    return Material(
      color: theme.colorScheme.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: _SearchField(
                    controller: _search,
                    focusNode: _searchFocus,
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final c in categories)
                        ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          leading: Icon(c.icon, size: 18),
                          title: Text(c.label),
                          selected: c == shown,
                          onTap: () => setState(() => _category = c),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: shown == null
                ? Center(
                    child: Text(
                      'No settings match "${query.trim()}"',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : _CategoryView(
                    category: shown,
                    entries: [
                      for (final e in found)
                        if (e.category == shown) e,
                    ],
                    query: query,
                    settings: settings,
                    update: update,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focusNode});

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): controller.clear,
    },
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search settings',
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear (Esc)',
                iconSize: 16,
                onPressed: controller.clear,
                icon: const Icon(Icons.close),
              ),
        border: const OutlineInputBorder(),
      ),
    ),
  );
}

class _CategoryView extends StatelessWidget {
  const _CategoryView({
    required this.category,
    required this.entries,
    required this.query,
    required this.settings,
    required this.update,
  });

  final SettingsCategory category;
  final List<SettingEntry> entries;
  final String query;
  final AppSettings settings;
  final ValueChanged<AppSettings> update;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final words = searchWords(query);
    TextSpan marked(String text) =>
        highlightMatches(text, _positions(text, words), colors);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text(category.label, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            marked(entry.title),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 2),
                          Text.rich(
                            marked(entry.description),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    entry.control(settings, update),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Where [words] occur in [text], ignoring case.
  static List<int> _positions(String text, List<String> words) {
    final lower = text.toLowerCase();
    final at = <int>{};
    for (final word in words) {
      for (
        var i = lower.indexOf(word);
        i >= 0;
        i = lower.indexOf(word, i + 1)
      ) {
        for (var j = i; j < i + word.length; j++) {
          at.add(j);
        }
      }
    }
    return at.toList()..sort();
  }
}
