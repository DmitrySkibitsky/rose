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

/// The settings tab: the categories with a search field over them on the
/// left, the chosen category's settings on the right. Every change applies and is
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
    final folds = Pane.settingsCategories.foldsIn(context);
    final search = Row(
      spacing: 4,
      children: [
        Expanded(
          key: const ValueKey('search'),
          child: SizedBox(
            height: Panel.fieldHeight(context),
            child: _byShortcut
                ? ShortcutSearchBox(
                    focusNode: _shortcutFocus,
                    combo: shortcut,
                    onCombo: (c) => setState(() => _shortcut = c),
                    onCancel: () => _searchByShortcut(false),
                  )
                : _SearchField(controller: _search, focusNode: _searchFocus),
          ),
        ),
        IconButton(
          tooltip: l.findByShortcutTooltip,
          iconSize: 18,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 28, height: 28),
          isSelected: _byShortcut,
          onPressed: () => _searchByShortcut(!_byShortcut),
          icon: const Icon(Icons.keyboard_outlined),
        ),
        if (folds) const PaneToggle.settingsCategories(),
      ],
    );

    // A Material, not a ColoredBox: the category tiles paint on it.
    return Material(
      color: Shades.of(context).panel,
      child: SplitView(
        pane: Pane.settingsCategories,
        axis: .horizontal,
        initialSize: 250,
        minSize: 180,
        minRestSize: _pageMinWidth(context),
        // The strip has the search's end and the toggle.
        hiddenSize: PaneToggle.hiddenWidth,
        // The categories draw their edge.
        showsLine: false,
        first: _CategoryNav(
          search: search,
          categories: categories,
          shown: shown,
          onChosen: (c) => setState(() => _category = c),
        ),
        second: _CategoryPage(
          shown: shown,
          entries: [
            for (final e in found)
              if (e.category == shown) e,
          ],
          query: query,
          shortcut: shortcut,
        ),
      ),
    );
  }
}

/// The narrowest the categories beside it leave a category's page, in
/// logical pixels.
double _pageMinWidth(BuildContext context) =>
    UiFont.of(context).scale(420) + 2 * _pageSide;

/// The width below which a category's page scrolls sideways, in logical
/// pixels: its card stays wide enough for the widest control.
double _pageScrollWidth(BuildContext context) =>
    UiFont.of(context).scale(340) + 2 * _pageSide;

/// From the page's sides to its column, in logical pixels.
const _pageSide = 32.0;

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
  required final SettingsCategory category,
  required final List<SettingEntry> entries,
  required final String query,
}) extends ConsumerWidget {
  /// The page's column at most, in logical pixels at the base text size.
  static const _maxWidth = 760.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final l = context.l10n;
    final words = searchWords(query);
    TextSpan marked(String text) =>
        highlightMatches(text, _positions(text, words), colors);

    Widget row(SettingEntry entry) {
      final changed = entry.changed?.call(ref) ?? false;
      final disabled = entry.disabledBecause?.call(ref);
      final text = Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: .center,
            children: [
              Text.rich(
                marked(entry.title),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: font.text(13.5),
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (changed) _ChangedChip(onReset: () => entry.reset?.call(ref)),
            ],
          ),
          const SizedBox(height: 2),
          Text.rich(
            marked(entry.description),
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: font.text(12.5),
              height: 1.45,
              color: shades.secondary,
            ),
          ),
          if (disabled case final reason?) ...[
            const SizedBox(height: 6),
            Alert(kind: .info, message: reason, dense: true),
          ],
        ],
      );
      // Shown but off while it does not apply, the reason under its text.
      final control = disabled == null
          ? entry.control(ref)
          : IgnorePointer(
              child: Opacity(opacity: 0.45, child: entry.control(ref)),
            );
      return Padding(
        // Keeps a command's recording with it when a search moves rows.
        key: ValueKey((entry.category, entry.title)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: entry.wide
            ? Column(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: [text, control],
              )
            : _SettingLayout(
                minTextWidth: font.scale(200),
                text: text,
                control: control,
              ),
      );
    }

    final page = GlidingScroll(
      builder: (context, scroll) => SingleChildScrollView(
        controller: scroll,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: font.scale(_maxWidth)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_pageSide, 28, _pageSide, 40),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Text(
                    category.label(l),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: font.text(22),
                      fontWeight: FontWeight.w700,
                      color: shades.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category.description(l),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: font.text(13.5),
                      color: shades.secondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _Card(
                    child: Column(
                      children: [
                        for (final (i, entry) in entries.indexed) ...[
                          if (i > 0) const Divider(height: 1),
                          row(entry),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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

/// Says a setting differs from its default; a click gives the default
/// back.
class const _ChangedChip({required final VoidCallback onReset})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    final l = context.l10n;
    return Tooltip(
      message: l.settingResetTooltip,
      child: Material(
        color: shades.warningSoft,
        shape: const StadiumBorder(),
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          customBorder: const StadiumBorder(),
          onTap: onReset,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            child: Row(
              mainAxisSize: .min,
              spacing: 5,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: shades.warning,
                    shape: .circle,
                  ),
                ),
                Text(
                  l.settingChanged,
                  style: TextStyle(
                    fontSize: UiFont.of(context).text(11),
                    fontWeight: .w500,
                    color: shades.text,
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

/// The settings of a category: a frame on the page's background.
class const _Card({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shades = Shades.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: shades.background,
        borderRadius: BorderRadius.circular(Corners.card),
        border: Border.all(color: shades.line),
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
    final l = context.l10n;
    final shortcut = this.shortcut;
    return switch (shown) {
      final shown? => _CategoryView(
        category: shown,
        entries: entries,
        query: query,
      ),
      null => Center(
        child: Text(
          shortcut != null
              ? l.shortcutNotBound(shortcut.label)
              : l.settingsNoMatch(query.trim()),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    };
  }
}

/// The search over the categories, the categories with a match, each with
/// how many of its settings differ from their defaults, and a button that
/// gives every setting its default back.
class const _CategoryNav({
  required final Widget search,
  required final List<SettingsCategory> categories,
  required final SettingsCategory? shown,
  required final ValueChanged<SettingsCategory> onChosen,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final shades = Shades.of(context);
    if (!Pane.settingsCategories.watchShown(context, ref)) {
      // Folded, the strip at the pane's inner edge holds the toggle and the
      // categories' icons, which work.
      return DecoratedBox(
        decoration: BoxDecoration(
          color: shades.panel,
          border: Border(right: BorderSide(color: shades.line)),
        ),
        child: Align(
          alignment: AlignmentDirectional.topEnd,
          child: SizedBox(
            width: PaneToggle.hiddenWidth,
            child: GlidingScroll(
              builder: (context, scroll) => SingleChildScrollView(
                controller: scroll,
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: PaneToggle.settingsCategories(),
                    ),
                    for (final c in categories)
                      IconButton(
                        tooltip: c.label(l),
                        iconSize: 18,
                        isSelected: c == shown,
                        onPressed: () => onChosen(c),
                        icon: Icon(c.icon),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final keymap = ref.watch(keymapProvider);
    final changed = <SettingsCategory, List<SettingEntry>>{};
    for (final entry in settingEntries(l, keymap)) {
      if (entry.changed?.call(ref) ?? false) {
        (changed[entry.category] ??= []).add(entry);
      }
    }
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: shades.muted, height: 1.5);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: shades.panel,
        border: Border(right: BorderSide(color: shades.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            search,
            const SizedBox(height: 10),
            Expanded(
              child: GlidingScroll(
                builder: (context, scroll) => ListView(
                  controller: scroll,
                  children: [
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: NavItem(
                          icon: c.icon,
                          label: c.label(l),
                          selected: c == shown,
                          trailing: switch (changed[c]?.length) {
                            final n? => Text(
                              '$n',
                              style: TextStyle(
                                fontFamily: AppFonts.of(context).code,
                                fontSize: UiFont.of(context).text(11),
                                // The warning colour is lost on the chosen
                                // category's fill.
                                color: c == shown
                                    ? shades.text
                                    : shades.warning,
                                fontWeight: c == shown ? .w600 : null,
                              ),
                            ),
                            null => null,
                          },
                          onTap: () {
                            ref.read(floatingPaneProvider.notifier).close();
                            onChosen(c);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: shades.line),
            const SizedBox(height: 10),
            Text(l.settingsChangedNote, style: small),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                style: const ButtonStyle(visualDensity: .compact),
                onPressed: changed.isEmpty
                    ? null
                    : () => _resetAll(context, ref, [
                        for (final list in changed.values) ...list,
                      ]),
                child: Text(l.settingsResetAll),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _resetAll(
    BuildContext context,
    WidgetRef ref,
    List<SettingEntry> entries,
  ) {
    final l = context.l10n;
    return showDialog<void>(
      context: context,
      builder: (dialog) => ConfirmDialog(
        title: l.settingsResetAllTitle(entries.length),
        warning: l.settingsResetAllWarning,
        content: Text(entries.map((e) => e.title).join('\n')),
        confirmLabel: l.settingsResetAll,
        onConfirm: () {
          for (final entry in entries) {
            entry.reset?.call(ref);
          }
          Navigator.of(dialog).pop();
        },
      ),
    );
  }
}
