import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_shell/split_view.dart';
import 'package:rose_ui/app_theme.dart';
import 'package:rose_ui/controls.dart';
import 'package:rose_ui/gliding_scroll.dart';
import 'package:rose_ui/panel.dart';
import 'package:rose_ui/speed_search.dart';
import 'package:rose_ui/tab_focus.dart';

import '../../app/pane_toggle.dart';
import '../../l10n/l10n.dart';
import '../../state/keymap.dart';
import '../../state/pane_sizes.dart';
import '../../state/settings.dart';
import '../../state/workspace.dart';
import 'keymap_settings.dart';
import 'settings_catalog.dart';

/// The settings tab: a search field over the categories on the left, the
/// chosen category's settings on the right. Every change applies and is
/// saved at once. The search can instead take a pressed shortcut and show
/// the command it is bound to.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, required this.tab});

  final SettingsTab tab;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'Settings search');
  final _shortcutFocus = FocusNode(debugLabel: 'Settings shortcut search');
  SettingsCategory _category = SettingsCategory.values.first;

  /// Whether the search takes a shortcut instead of words.
  bool _byShortcut = false;

  /// The shortcut searched for, once one is pressed.
  KeyCombo? _shortcut;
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
              if (e.category == SettingsCategory.keymap) e,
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
        axis: Axis.horizontal,
        // On the right, by the tabs and their settings button.
        fixedSecond: true,
        initialSize: 240,
        minSize: 160,
        minRestSize: _pageMinWidth(context),
        // The strip has the categories' icons, which work.
        hiddenSize: PaneToggle.hiddenWidth,
        first: Panel(
          header: Text(
            shown?.label(l) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
              : _CategoryView(
                  entries: [
                    for (final e in found)
                      if (e.category == shown) e,
                  ],
                  query: query,
                ),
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
          body: GlidingScroll(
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
                                setState(() => _category = c);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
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

class _CategoryView extends ConsumerWidget {
  const _CategoryView({required this.entries, required this.query});

  final List<SettingEntry> entries;
  final String query;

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
            scrollDirection: Axis.horizontal,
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
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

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
