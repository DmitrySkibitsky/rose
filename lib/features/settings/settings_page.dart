import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../../app/controls.dart';
import '../../app/split_view.dart';
import '../../app/tab_focus.dart';
import '../../state/pane_sizes.dart';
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
      child: SplitView(
        pane: Pane.settingsCategories,
        axis: Axis.horizontal,
        initialSize: 240,
        minSize: 160,
        minRestSize: _pageMinWidth(context),
        first: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: _SearchField(controller: _search, focusNode: _searchFocus),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final c in categories)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: NavItem(
                        icon: c.icon,
                        label: c.label,
                        selected: c == shown,
                        onTap: () => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        second: shown == null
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
    );
  }
}

const _pagePadding = EdgeInsets.fromLTRB(24, 20, 24, 24);

/// The narrowest a category's page gets, in logical pixels: its card stays
/// wide enough for the widest control with some text beside or above it.
double _pageMinWidth(BuildContext context) =>
    UiFont.of(context).scale(420) + _pagePadding.horizontal;

/// A setting's text and its control: side by side while the text keeps at
/// least [minTextWidth] logical pixels beside the control, and the control
/// under the text otherwise.
class _SettingLayout extends MultiChildRenderObjectWidget {
  _SettingLayout({
    required Widget text,
    required Widget control,
    required this.minTextWidth,
  }) : super(children: [text, control]);

  final double minTextWidth;

  @override
  _RenderSettingLayout createRenderObject(BuildContext context) =>
      _RenderSettingLayout(minTextWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSettingLayout renderObject,
  ) => renderObject.minTextWidth = minTextWidth;
}

class _SettingParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSettingLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SettingParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SettingParentData> {
  _RenderSettingLayout(this._minTextWidth);

  /// Between the text and the control beside it, and above the control
  /// under it, in logical pixels.
  static const _besideGap = 16.0;
  static const _belowGap = 10.0;

  double _minTextWidth;
  set minTextWidth(double value) {
    if (value == _minTextWidth) return;
    _minTextWidth = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SettingParentData) {
      child.parentData = _SettingParentData();
    }
  }

  @override
  void performLayout() {
    final text = firstChild!;
    final control = childAfter(text)!;
    final width = constraints.maxWidth;
    control.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
    final beside = width - control.size.width - _besideGap;
    final textAt = text.parentData! as _SettingParentData;
    final controlAt = control.parentData! as _SettingParentData;
    if (beside >= _minTextWidth) {
      text.layout(BoxConstraints(maxWidth: beside), parentUsesSize: true);
      final height = math.max(text.size.height, control.size.height);
      textAt.offset = Offset(0, (height - text.size.height) / 2);
      controlAt.offset = Offset(
        width - control.size.width,
        (height - control.size.height) / 2,
      );
      size = constraints.constrain(Size(width, height));
    } else {
      text.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
      textAt.offset = Offset.zero;
      controlAt.offset = Offset(0, text.size.height + _belowGap);
      size = constraints.constrain(
        Size(width, controlAt.offset.dy + control.size.height),
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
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

    final rows = [
      for (final entry in entries)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: _SettingLayout(
            minTextWidth: UiFont.of(context).scale(200),
            text: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  marked(entry.title),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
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
            control: entry.control(settings, update),
          ),
        ),
    ];
    final list = ListView(
      padding: _pagePadding,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    category.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(Corners.card),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      for (final (i, row) in rows.indexed) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                        row,
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    // Narrower than the settings stay readable, the page scrolls sideways.
    return LayoutBuilder(
      builder: (context, constraints) {
        final min = _pageMinWidth(context);
        if (constraints.maxWidth >= min) return list;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: min,
            height: constraints.maxHeight,
            child: list,
          ),
        );
      },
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
