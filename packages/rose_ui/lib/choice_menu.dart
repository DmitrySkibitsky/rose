import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'controls.dart';
import 'fuzzy_match.dart';
import 'gliding_scroll.dart';
import 'speed_search.dart';
import 'ui_strings.dart';

/// An item of a [showChoiceMenu] list.
class Choice<T> {
  const Choice(
    T value,
    this.label, {
    this.leading,
    this.detail,
    this.labelStyle,
    this.alsoMatches = '',
    this.enabled = true,
    this.startsGroup = false,
  }) : _value = value,
       children = const [];

  /// An item that is not picked itself but opens [children] beside it. A
  /// submenu holds no submenus.
  const Choice.submenu(
    this.label, {
    required this.children,
    this.leading,
    this.alsoMatches = '',
    this.startsGroup = false,
  }) : _value = null,
       detail = null,
       labelStyle = null,
       enabled = true;

  final T? _value;

  /// Not to be read from a submenu, which has none.
  T get value => _value as T;

  /// The items of a submenu; empty for an item that is picked.
  final List<Choice<T>> children;

  bool get isSubmenu => children.isNotEmpty;

  /// The item's text, which typing searches and marks.
  final String label;

  /// Before the label, such as an icon or a colour sample.
  final Widget? leading;

  /// Muted text after the label.
  final String? detail;

  /// Merged into the label's style, such as a font family to show.
  final TextStyle? labelStyle;

  /// Text that finds the item without being shown, such as the English
  /// name of a translated label.
  final String alsoMatches;
  final bool enabled;

  /// A line separates the item from the one above, while the list is not
  /// searched: a search mixes the groups.
  final bool startsGroup;
}

/// Lists [choices] under the widget of [context] (over it where there is
/// more room above), or at [position] when given, a pointer position on
/// the screen. A search field over the items takes the keyboard: typing
/// narrows the list, Up and Down move, Enter picks, Escape or a click
/// outside closes. [selected] is ticked and highlighted first.
///
/// A submenu ([Choice.submenu]) opens under the pointer, on a click, Enter
/// or Right; Left or Escape closes it. The search finds its items too and
/// lists them in its place.
///
/// Returns the picked choice, or null when the list was closed.
Future<Choice<T>?> showChoiceMenu<T>(
  BuildContext context, {
  required List<Choice<T>> choices,
  T? selected,
  Offset? position,
  String? searchHint,
  String? emptyMessage,
}) {
  assert(choices.every((c) => c.children.every((child) => !child.isSubmenu)));
  final navigator = Navigator.of(context);
  // In the overlay's coordinates: the interface scale sits between the
  // screen and the navigator.
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final Rect anchor;
  if (position != null) {
    anchor = overlay.globalToLocal(position) & Size.zero;
  } else {
    final box = context.findRenderObject()! as RenderBox;
    anchor = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  }
  return navigator.push(
    _ChoiceRoute<T>(
      anchor: anchor,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      builder: (context, room) => _ChoiceList<T>(
        choices: choices,
        selected: selected,
        anchorWidth: anchor.width,
        maxHeight: room,
        searchHint: searchHint,
        emptyMessage: emptyMessage,
      ),
    ),
  );
}

/// Sizes of the choice lists and of the completion lists built from
/// [ChoicePanel] and [ChoiceRow], in logical pixels before the interface
/// font scale.
abstract final class ChoiceMetrics {
  static const gap = 4.0;
  static const itemHeight = 28.0;
  static const maxHeight = 360.0;
  static const minWidth = 160.0;
  static const maxWidth = 420.0;

  /// A line between groups of items, with room around it.
  static const separatorHeight = 9.0;

  /// Around the items, inside the panel's frame.
  static const padding = 6.0;
}

/// The frame of a list of choices.
class ChoicePanel extends StatelessWidget {
  const ChoicePanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// One item of a list of choices: an optional tick, [leading], the label
/// with the searched characters marked, and muted [detail].
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.highlighted,
    required this.onTap,
    this.marks = const [],
    this.chosen,
    this.leading,
    this.detail,
    this.labelStyle,
    this.enabled = true,
    this.submenu = false,
  });

  final String label;

  /// Positions in [label] that the search matched.
  final List<int> marks;

  /// The item Enter picks.
  final bool highlighted;
  final VoidCallback onTap;

  /// Ticked when true; null leaves out the tick's column.
  final bool? chosen;
  final Widget? leading;
  final String? detail;

  /// Merged into the label's style.
  final TextStyle? labelStyle;
  final bool enabled;

  /// Ends with an arrow: the item opens a submenu.
  final bool submenu;

  static const _arrowSize = 16.0;

  static TextStyle? _label(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium;

  static TextStyle? _muted(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  /// The width of a list showing [rows] whole, between [minWidth] and the
  /// widest a list gets; it leaves room for the paddings and a scrollbar.
  static double listWidth(
    BuildContext context,
    Iterable<ChoiceRow> rows, {
    double minWidth = 0,
  }) {
    final ui = UiFont.of(context);
    final direction = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final label = _label(context);
    final muted = _muted(context);
    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    var widest = 0.0;
    for (final row in rows) {
      var w = measure(row.label, label?.merge(row.labelStyle));
      if (row.detail case final detail?) w += 12 + measure(detail, muted);
      if (row.leading != null) w += ui.scale(28);
      if (row.chosen != null) w += ui.scale(22);
      if (row.submenu) w += 12 + _arrowSize;
      widest = math.max(widest, w);
    }
    // The paddings of the row and of the list, and a scrollbar.
    widest += 12 + 2 * ChoiceMetrics.padding + 12;
    return widest
        .clamp(
          math.max(minWidth, ui.scale(ChoiceMetrics.minWidth)),
          math.max(minWidth, ui.scale(ChoiceMetrics.maxWidth)),
        )
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = _label(context)
        ?.merge(labelStyle)
        .copyWith(
          color: enabled ? null : colors.onSurface.withValues(alpha: 0.38),
        );
    return Material(
      color: highlighted && enabled ? colors.chosenItem : Colors.transparent,
      borderRadius: BorderRadius.circular(Corners.item),
      child: InkWell(
        borderRadius: BorderRadius.circular(Corners.item),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              if (chosen case final chosen?)
                SizedBox(
                  width: UiFont.of(context).scale(22),
                  child: chosen
                      ? Icon(Icons.check, size: 16, color: colors.primary)
                      : null,
                ),
              if (leading case final leading?) ...[
                leading,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text.rich(
                  highlightMatches(label, marks, colors),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              if (detail case final detail?) ...[
                const SizedBox(width: 12),
                Text(detail, style: _muted(context)),
              ],
              if (submenu) ...[
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right,
                  size: _arrowSize,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceRoute<T> extends PopupRoute<Choice<T>> {
  _ChoiceRoute({
    required this.anchor,
    required this.barrierLabel,
    required this.builder,
  });

  final Rect anchor;
  final Widget Function(BuildContext context, double room) builder;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = UiFont.of(context).scale(ChoiceMetrics.gap);
      final below = constraints.maxHeight - anchor.bottom - 2 * gap;
      final above = anchor.top - 2 * gap;
      final max = UiFont.of(context).scale(ChoiceMetrics.maxHeight);
      final downwards = below >= max || below >= above;
      return CustomSingleChildLayout(
        delegate: _Placement(anchor, gap: gap, downwards: downwards),
        child: builder(context, math.min(max, downwards ? below : above)),
      );
    },
  );
}

/// Under [anchor] or over it, starting at its left edge, moved left as far
/// as the list would leave the screen.
class _Placement extends SingleChildLayoutDelegate {
  _Placement(this.anchor, {required this.gap, required this.downwards});

  final Rect anchor;
  final double gap;
  final bool downwards;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final left = math.max(
      0.0,
      math.min(anchor.left, size.width - child.width - gap),
    );
    final top = downwards
        ? anchor.bottom + gap
        : anchor.top - gap - child.height;
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_Placement old) =>
      old.anchor != anchor || old.gap != gap || old.downwards != downwards;
}

/// Beside the [row] that opens it, its first item level with the row: on
/// the right, or on the left where the right has no room.
class _SubmenuPlacement extends SingleChildLayoutDelegate {
  _SubmenuPlacement(this.row, {required this.gap});

  final Rect row;
  final double gap;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(EdgeInsets.all(gap));

  @override
  Offset getPositionForChild(Size size, Size child) {
    const padding = ChoiceMetrics.padding;
    final right = row.right + padding;
    final left = row.left - padding - child.width;
    final lastLeft = size.width - child.width - gap;
    return Offset(
      right <= lastLeft || left < 0 ? math.min(right, lastLeft) : left,
      math.max(
        gap,
        math.min(row.top - padding, size.height - child.height - gap),
      ),
    );
  }

  @override
  bool shouldRelayout(_SubmenuPlacement old) =>
      old.row != row || old.gap != gap;
}

/// A choice the list shows: with the positions the query marks in its
/// label and, when the search found it in a submenu, that submenu.
class _Shown<T> {
  const _Shown(this.choice, {this.marks = const [], this.parent});

  final Choice<T> choice;
  final List<int> marks;
  final Choice<T>? parent;
}

class _ChoiceList<T> extends StatefulWidget {
  const _ChoiceList({
    required this.choices,
    required this.selected,
    required this.anchorWidth,
    required this.maxHeight,
    this.searchHint,
    this.emptyMessage,
  });

  final List<Choice<T>> choices;
  final T? selected;
  final double anchorWidth;
  final double maxHeight;
  final String? searchHint;
  final String? emptyMessage;

  @override
  State<_ChoiceList<T>> createState() => _ChoiceListState<T>();
}

class _ChoiceListState<T> extends State<_ChoiceList<T>> {
  final _query = TextEditingController();
  final _scroll = GlidingScrollController();

  final _submenuScroll = GlidingScrollController();

  late List<_Shown<T>> _shown = _filter();

  /// The item Enter picks, an index into [_shown].
  late int _highlight = _initialHighlight();

  /// The open submenu, an index into [_shown].
  int? _open;

  /// The item of the open submenu Enter picks; null while the keyboard is
  /// in the list itself, as after the pointer opened the submenu.
  int? _submenuHighlight;

  final _portals = <Choice<T>, OverlayPortalController>{};

  /// Opens or closes a submenu after the pointer rested on an item.
  Timer? _hover;

  static const _openDelay = Duration(milliseconds: 150);

  /// Longer: on its way into the open submenu the pointer crosses other
  /// items.
  static const _leaveDelay = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    _hover?.cancel();
    _query.dispose();
    _scroll.dispose();
    _submenuScroll.dispose();
    super.dispose();
  }

  List<_Shown<T>> _filter() {
    final query = _query.text.trim();
    if (query.isEmpty) return [for (final c in widget.choices) _Shown(c)];
    return [
      for (final found in _pickable())
        if (_match(query, found) case final marks?)
          _Shown(found.choice, marks: marks, parent: found.parent),
    ];
  }

  /// Every choice that can be picked, those of submenus included.
  Iterable<_Shown<T>> _pickable() sync* {
    for (final c in widget.choices) {
      if (c.isSubmenu) {
        yield* c.children.map((child) => _Shown(child, parent: c));
      } else {
        yield _Shown(c);
      }
    }
  }

  static List<int>? _match(String query, _Shown<Object?> item) {
    final c = item.choice;
    final words = query.toLowerCase().split(RegExp(r'\s+'));
    final text = [
      c.label,
      ?c.detail,
      c.alsoMatches,
      ?item.parent?.label,
      ?item.parent?.alsoMatches,
    ].join(' ').toLowerCase();
    if (words.every(text.contains)) {
      return fuzzyMatch(query, c.label) ?? const [];
    }
    return fuzzyMatch(query, c.label);
  }

  bool _isSelected(Choice<T> c) => !c.isSubmenu && c.value == widget.selected;

  int _initialHighlight() {
    final chosen = _shown.indexWhere(
      (e) => e.choice.enabled && _isSelected(e.choice),
    );
    return chosen >= 0 ? chosen : _firstEnabled(_shown);
  }

  static int _firstEnabled(List<_Shown<Object?>> items) =>
      math.max(0, items.indexWhere((e) => e.choice.enabled));

  double get _itemHeight => UiFont.of(context).scale(ChoiceMetrics.itemHeight);

  bool _separated(List<_Shown<T>> items, int index) =>
      index > 0 &&
      items[index].choice.startsGroup &&
      _query.text.trim().isEmpty;

  /// Where item [index] starts in its list, its separator left out.
  double _topOf(List<_Shown<T>> items, int index) {
    final separator = UiFont.of(context).scale(ChoiceMetrics.separatorHeight);
    var top = 0.0;
    for (var i = 0; i <= index && i < items.length; i++) {
      if (_separated(items, i)) top += separator;
      if (i < index) top += _itemHeight;
    }
    return top;
  }

  void _onQuery() {
    _closeSubmenu();
    setState(() {
      _shown = _filter();
      _highlight = _firstEnabled(_shown);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  List<_Shown<T>> get _submenuItems => switch (_open) {
    final open? => [for (final c in _shown[open].choice.children) _Shown(c)],
    null => const [],
  };

  /// Shows the submenu of item [index]; [enter] gives it the keyboard.
  void _openSubmenu(int index, {bool enter = false}) {
    _hover?.cancel();
    if (_open != index) _closeSubmenu();
    setState(() {
      _open = _highlight = index;
      if (enter) _submenuHighlight = _firstEnabled(_submenuItems);
    });
    _portalOf(_shown[index].choice).show();
  }

  void _closeSubmenu() {
    _hover?.cancel();
    final open = _open;
    if (open == null) return;
    _portalOf(_shown[open].choice).hide();
    setState(() => _open = _submenuHighlight = null);
  }

  OverlayPortalController _portalOf(Choice<T> choice) =>
      _portals.putIfAbsent(choice, OverlayPortalController.new);

  void _pointerOver(int index) {
    _hover?.cancel();
    if (index == _open) return;
    final delay = _open == null ? _openDelay : _leaveDelay;
    if (_shown[index].choice.isSubmenu) {
      _hover = Timer(delay, () => _openSubmenu(index));
    } else if (_open != null) {
      _hover = Timer(delay, _closeSubmenu);
    }
  }

  void _move(int by) {
    if (_submenuHighlight case final highlight?) {
      final next = _moved(_submenuItems, highlight, by);
      setState(() => _submenuHighlight = next);
    } else {
      _closeSubmenu();
      setState(() => _highlight = _moved(_shown, _highlight, by));
    }
    _reveal();
  }

  /// [by] items from [from], over disabled ones, to the last enabled one in
  /// reach.
  static int _moved(List<_Shown<Object?>> items, int from, int by) {
    var next = from;
    var left = by.abs();
    final step = by.sign;
    for (var i = from + step; i >= 0 && i < items.length; i += step) {
      if (items[i].choice.enabled) {
        next = i;
        if (--left == 0) break;
      }
    }
    return next;
  }

  /// Scrolls the highlighted item into view.
  void _reveal() {
    if (!mounted) return;
    final (items, index, scroll) = switch (_submenuHighlight) {
      final highlight? => (_submenuItems, highlight, _submenuScroll),
      null => (_shown, _highlight, _scroll),
    };
    if (!scroll.hasClients) return;
    final top = _topOf(items, index);
    final position = scroll.position;
    final view = position.viewportDimension;
    if (top < position.pixels) {
      scroll.jumpTo(top);
    } else if (top + _itemHeight > position.pixels + view) {
      scroll.jumpTo(
        math.min(top + _itemHeight - view, position.maxScrollExtent),
      );
    }
  }

  /// Set once the list closes: Enter can arrive both as a key and as the
  /// field's submit, and a second pop would close the route below.
  bool _closed = false;

  void _close([Choice<T>? choice]) {
    if (_closed) return;
    _closed = true;
    Navigator.of(context).pop(choice);
  }

  void _pick(Choice<T> choice) {
    if (choice.enabled) _close(choice);
  }

  bool get _onSubmenu =>
      _highlight < _shown.length && _shown[_highlight].choice.isSubmenu;

  void _enter() {
    if (_submenuHighlight case final highlight?) {
      _pick(_submenuItems[highlight].choice);
    } else if (_onSubmenu) {
      _openSubmenu(_highlight, enter: true);
    } else if (_highlight < _shown.length) {
      _pick(_shown[_highlight].choice);
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(1);
      case LogicalKeyboardKey.arrowUp:
        _move(-1);
      case LogicalKeyboardKey.pageDown:
        _move(10);
      case LogicalKeyboardKey.pageUp:
        _move(-10);
      case LogicalKeyboardKey.arrowRight when _onSubmenu:
        if (_submenuHighlight == null) _openSubmenu(_highlight, enter: true);
      case LogicalKeyboardKey.arrowLeft when _open != null:
        _closeSubmenu();
      case LogicalKeyboardKey.escape:
        _open == null ? _close() : _closeSubmenu();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        // A held Enter that opened a submenu must not pick in it.
        if (event is KeyDownEvent) _enter();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  ChoiceRow _row(_Shown<T> item, {bool highlighted = false, int? index}) {
    final choice = item.choice;
    final detail = [?item.parent?.label, ?choice.detail].join('  ');
    return ChoiceRow(
      label: choice.label,
      marks: item.marks,
      highlighted: highlighted,
      onTap: () => choice.isSubmenu ? _openSubmenu(index!) : _pick(choice),
      chosen: _isSelected(choice),
      leading: choice.leading,
      detail: detail.isEmpty ? null : detail,
      labelStyle: choice.labelStyle,
      enabled: choice.enabled,
      submenu: choice.isSubmenu,
    );
  }

  /// [row] of [items] at its height, under the line that starts its group.
  Widget _spaced(List<_Shown<T>> items, int index, Widget row) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_separated(items, index))
        Divider(
          height: UiFont.of(context).scale(ChoiceMetrics.separatorHeight),
          thickness: 1,
          indent: 6,
          endIndent: 6,
        ),
      SizedBox(height: _itemHeight, child: row),
    ],
  );

  Widget _listRow(int index) {
    final item = _shown[index];
    final row = MouseRegion(
      onEnter: (_) => _pointerOver(index),
      onExit: (_) => _hover?.cancel(),
      child: _row(
        item,
        index: index,
        highlighted: index == _highlight && _submenuHighlight == null,
      ),
    );
    if (!item.choice.isSubmenu) return row;
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portalOf(item.choice),
      overlayChildBuilder: (context, info) => CustomSingleChildLayout(
        delegate: _SubmenuPlacement(
          MatrixUtils.transformRect(
            info.childPaintTransform,
            Offset.zero & info.childSize,
          ),
          gap: UiFont.of(context).scale(ChoiceMetrics.gap),
        ),
        child: _submenu(context),
      ),
      child: row,
    );
  }

  Widget _submenu(BuildContext context) {
    final items = _submenuItems;
    return MouseRegion(
      onEnter: (_) => _hover?.cancel(),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: ChoiceRow.listWidth(context, items.map(_row)),
          maxHeight: UiFont.of(context).scale(ChoiceMetrics.maxHeight),
        ),
        child: ChoicePanel(
          child: ListView.builder(
            controller: _submenuScroll,
            shrinkWrap: true,
            padding: const EdgeInsets.all(ChoiceMetrics.padding),
            itemCount: items.length,
            itemBuilder: (_, i) => _spaced(
              items,
              i,
              _row(items[i], highlighted: i == _submenuHighlight),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyMedium;
    // Every choice, not only the shown ones: the list keeps its width
    // while the search narrows it.
    final width = ChoiceRow.listWidth(context, [
      for (final c in widget.choices) _row(_Shown(c)),
      for (final item in _pickable())
        if (item.parent != null) _row(item),
    ], minWidth: widget.anchorWidth);
    const padding = ChoiceMetrics.padding;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width, maxHeight: widget.maxHeight),
      child: SizedBox(
        width: width,
        child: ChoicePanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(padding),
                child: Focus(
                  onKeyEvent: _key,
                  child: TextField(
                    controller: _query,
                    autofocus: true,
                    style: labelStyle,
                    onChanged: (_) => _onQuery(),
                    // A click that opens a submenu and Enter on one leave
                    // the keyboard here.
                    onTapOutside: (_) {},
                    onEditingComplete: () {},
                    // With a submenu open, the key has already been handled.
                    onSubmitted: (_) {
                      if (_open == null) _enter();
                    },
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.searchHint ?? context.uiStrings.search,
                      prefixIcon: const Icon(Icons.search, size: 16),
                      prefixIconConstraints: const BoxConstraints(minWidth: 28),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                    ),
                  ),
                ),
              ),
              if (_shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Text(
                    widget.emptyMessage ?? context.uiStrings.nothingFound,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    controller: _scroll,
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                      padding,
                      0,
                      padding,
                      padding,
                    ),
                    itemCount: _shown.length,
                    itemBuilder: (_, i) => _spaced(_shown, i, _listRow(i)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button that opens a [showChoiceMenu] under itself: an icon button
/// when [icon] is given, otherwise [child] made clickable.
class MenuButton<T> extends StatelessWidget {
  const MenuButton({
    super.key,
    required this.choices,
    required this.onSelected,
    this.selected,
    this.icon,
    this.child,
    this.tooltip,
    this.enabled = true,
    this.visualDensity,
  }) : assert((icon == null) != (child == null));

  /// Built when the list opens, so it shows the current state.
  final List<Choice<T>> Function() choices;
  final ValueChanged<T> onSelected;
  final T? selected;
  final Widget? icon;
  final Widget? child;
  final String? tooltip;
  final bool enabled;
  final VisualDensity? visualDensity;

  Future<void> _open(BuildContext context) async {
    final choice = await showChoiceMenu(
      context,
      choices: choices(),
      selected: selected,
    );
    if (choice != null) onSelected(choice.value);
  }

  @override
  Widget build(BuildContext context) {
    // A Builder: the list opens under the button itself.
    if (icon case final icon?) {
      return Builder(
        builder: (context) => IconButton(
          tooltip: tooltip,
          iconSize: 18,
          visualDensity: visualDensity,
          onPressed: enabled ? () => _open(context) : null,
          icon: icon,
        ),
      );
    }
    final button = Builder(
      builder: (context) => InkWell(
        borderRadius: BorderRadius.circular(Corners.item),
        onTap: enabled ? () => _open(context) : null,
        child: child,
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// A form field whose value is picked from a [showChoiceMenu], framed and
/// labelled like the text fields beside it.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<Choice<T>> choices;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final chosen = choices.where((c) => c.value == value).firstOrNull;
    return Builder(
      builder: (context) => InkWell(
        borderRadius: BorderRadius.circular(Corners.control),
        onTap: () async {
          final choice = await showChoiceMenu(
            context,
            choices: choices,
            selected: value,
          );
          if (choice != null && choice.value != value) onChanged(choice.value);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.expand_more, size: 18),
          ),
          child: Text(
            chosen?.label ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
