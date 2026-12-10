import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/rose_shell.dart';
import 'package:rose_ui/rose_ui.dart';

import '../../app/pane_toggle.dart';
import '../../l10n/l10n.dart';
import '../../state/pane_sizes.dart';
import '../../state/requests.dart';
import '../../state/workspace.dart';
import 'keymap_settings.dart';
import 'settings_catalog.dart';

/// The settings tab: a search field over the categories on the left, the
/// chosen category's settings on the right. Every change applies and is
/// saved at once. The search can instead take a pressed shortcut and show
/// the command it is bound to.
class const SettingsPage({super.key, required final SettingsTab tab})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState() extends ConsumerState<SettingsPage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'Settings search');
  final _shortcutFocus = FocusNode(debugLabel: 'Settings shortcut search');
  SettingsCategory _category = SettingsCategory.values.first;

  /// Whether the search takes a shortcut instead of words.
  bool _byShortcut = false;

  /// The shortcut searched for, once one is pressed.
  Shortcut? _shortcut;
  ValueNotifier<int>? _focusRequests;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    // Opened to show a setting the global search found.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _takeSearch();
    });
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
    _shortcutFocus.dispose();
    super.dispose();
  }

  void _focusIfActive() {
    if (TabFocusScope.of(context)?.listFocus.hasFocus ?? false) return;
    _takeFocusIfActive();
  }

  void _takeFocusIfActive() {
    if (ref.read(workspaceProvider).activeId == widget.tab.id) {
      (_byShortcut ? _shortcutFocus : _searchFocus).requestFocus();
    }
  }

  /// Searches for what the global search asked for, if it did.
  void _takeSearch() {
    final query = ref.read(settingsSearchProvider.notifier).take();
    if (query == null) return;
    setState(() {
      _byShortcut = false;
      _shortcut = null;
    });
    _search.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
  }

  void _searchByShortcut(bool on) {
    setState(() {
      _byShortcut = on;
      _shortcut = null;
    });
    // After the frame: the field that takes the focus is not built yet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (on ? _shortcutFocus : _searchFocus).requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsSearchProvider, (_, query) {
      if (query != null) _takeSearch();
    });
    ref.listen(workspaceProvider.select((w) => w.activeId), (_, active) {
      // After the frame: the tab must be visible before it takes the focus.
      if (active == widget.tab.id) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusIfActive();
        });
      }
    });
    final keymap = ref.watch(keymapProvider);
    final query = _byShortcut ? '' : _search.text;
    final l = context.l10n;
    final shortcut = _shortcut;
    final found = !_byShortcut
        ? findSettings(query, l, keymap)
        : shortcut == null
        ? [
            for (final e in settingEntries(l, keymap))
              if (e.category == .keymap) e,
          ]
        : findShortcut(shortcut, l, keymap);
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
    final folds = Pane.settingsCategories.foldsIn(context);

    // A Material, not a ColoredBox: the category tiles paint on it.
    return Material(
      color: theme.colorScheme.surface,
      child: SplitView(
        pane: Pane.settingsCategories,
        axis: .horizontal,
        // On the right, by the tabs and their settings button.
        fixedSecond: true,
        initialSize: 240,
        minSize: 160,
        minRestSize: _pageMinWidth(context),
        // The strip has the categories' icons, which work.
        hiddenSize: PaneToggle.hiddenWidth,
        first: _CategoryPage(
          shown: shown,
          entries: [
            for (final e in found)
              if (e.category == shown) e,
          ],
          query: query,
          shortcut: shortcut,
        ),
        second: Panel(
          headerPadding: folds
              ? PanelHeader.fieldPadding.copyWith(left: 4)
              : PanelHeader.fieldPadding,
          header: Row(
            spacing: 4,
            children: [
              if (folds) const PaneToggle.settingsCategories(),
              Expanded(
                key: const ValueKey('search'),
                child: _byShortcut
                    ? ShortcutSearchBox(
                        focusNode: _shortcutFocus,
                        combo: shortcut,
                        onCombo: (c) => setState(() => _shortcut = c),
                        onCancel: () => _searchByShortcut(false),
                      )
                    : _SearchField(
                        controller: _search,
                        focusNode: _searchFocus,
                      ),
              ),
              IconButton(
                tooltip: l.findByShortcutTooltip,
                iconSize: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                isSelected: _byShortcut,
                onPressed: () => _searchByShortcut(!_byShortcut),
                icon: const Icon(Icons.keyboard_outlined),
              ),
            ],
          ),
          body: _CategoryNav(
            categories: categories,
            shown: shown,
            onChosen: (c) => setState(() => _category = c),
          ),
        ),
      ),
    );
  }
}

/// The narrowest the categories beside it leave a category's page, in
/// logical pixels.
double _pageMinWidth(BuildContext context) =>
    UiFont.of(context).scale(420) + 2 * Panel.inset;

/// The width below which a category's page scrolls sideways, in logical
/// pixels: its card stays wide enough for the widest control.
double _pageScrollWidth(BuildContext context) =>
    UiFont.of(context).scale(340) + 2 * Panel.inset;

/// A setting's text and its control: side by side while the text keeps at
/// least [minTextWidth] logical pixels beside the control, and the control
/// under the text otherwise.
// ignore: prefer_const_constructors_in_immutables, its children list is built at run time.
class _SettingLayout({
  required Widget text,
  required Widget control,
  required final double minTextWidth,
}) extends MultiChildRenderObjectWidget {
  this : super(children: [text, control]);

  @override
  _RenderSettingLayout createRenderObject(BuildContext context) =>
      _RenderSettingLayout(minTextWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSettingLayout renderObject,
  ) => renderObject.minTextWidth = minTextWidth;
}

class _SettingParentData() extends ContainerBoxParentData<RenderBox> {}

class _RenderSettingLayout(var double _minTextWidth)
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SettingParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SettingParentData> {
  /// Between the text and the control beside it, and above the control
  /// under it, in logical pixels.
  static const _besideGap = 16.0;
  static const _belowGap = 10.0;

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

class const _SearchField({
  required final TextEditingController controller,
  required final FocusNode focusNode,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): controller.clear,
    },
    child: SearchField(
      controller: controller,
      focusNode: focusNode,
      hint: context.l10n.settingsSearchHint,
      suffix: controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.clearSearchTooltip,
              iconSize: 16,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 24, height: 24),
              onPressed: controller.clear,
              icon: const Icon(Icons.close),
            ),
    ),
  );
}

class const _CategoryView({
  required final List<SettingEntry> entries,
  required final String query,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final words = searchWords(query);
    TextSpan marked(String text) =>
        highlightMatches(text, _positions(text, words), colors);

    final rows = [
      for (final entry in entries)
        Padding(
          // Keeps a command's recording with it when a search moves rows.
          key: ValueKey((entry.category, entry.title)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: _SettingLayout(
            minTextWidth: UiFont.of(context).scale(200),
            text: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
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
            control: entry.control(ref),
          ),
        ),
    ];
    final page = GlidingScroll(
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(Panel.inset),
        children: [
          _Card(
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
    );
    // Narrower than the settings stay readable, the page scrolls sideways.
    return LayoutBuilder(
      builder: (context, constraints) {
        final min = _pageScrollWidth(context);
        if (constraints.maxWidth >= min) return page;
        return GlidingScroll(
          builder: (context, scroll) => SingleChildScrollView(
            controller: scroll,
            scrollDirection: .horizontal,
            child: SizedBox(
              width: min,
              height: constraints.maxHeight,
              child: page,
            ),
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

/// A group of rows on the panel: the settings of a category, or the
/// categories.
class const _Card({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Corners.card),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

/// The page of the category shown, or why none is.
class const _CategoryPage({
  required final SettingsCategory? shown,
  required final List<SettingEntry> entries,
  required final String query,
  required final Shortcut? shortcut,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final shortcut = this.shortcut;
    return Panel(
      header: Text(
        shown?.label(l) ?? '',
        maxLines: 1,
        overflow: .ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      body: shown == null
          ? Center(
              child: Text(
                shortcut != null
                    ? l.shortcutNotBound(shortcut.label)
                    : l.settingsNoMatch(query.trim()),
                style: theme.textTheme.bodyMedium,
              ),
            )
          : _CategoryView(entries: entries, query: query),
    );
  }
}

/// The categories with a match, the one shown selected.
class const _CategoryNav({
  required final List<SettingsCategory> categories,
  required final SettingsCategory? shown,
  required final ValueChanged<SettingsCategory> onChosen,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return GlidingScroll(
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(Panel.inset),
        children: [
          if (categories.isNotEmpty)
            _Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  spacing: 2,
                  children: [
                    for (final c in categories)
                      NavItem(
                        icon: c.icon,
                        label: c.label(l),
                        selected: c == shown,
                        onTap: () {
                          ref.read(floatingPaneProvider.notifier).close();
                          onChosen(c);
                        },
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
