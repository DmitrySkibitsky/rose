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
    this.value,
    this.label, {
    this.leading,
    this.detail,
    this.labelStyle,
    this.alsoMatches = '',
    this.enabled = true,
    this.startsGroup = false,
  });

  final T value;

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
/// Returns the picked choice, or null when the list was closed.
Future<Choice<T>?> showChoiceMenu<T>(
  BuildContext context, {
  required List<Choice<T>> choices,
  T? selected,
  Offset? position,
  String? searchHint,
  String? emptyMessage,
}) {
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

  /// The shown choices with the positions the query marks in their labels.
  late List<(Choice<T>, List<int>)> _shown = _filter();

  /// The item Enter picks, an index into [_shown].
  late int _highlight = _initialHighlight();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<(Choice<T>, List<int>)> _filter() {
    final query = _query.text.trim();
    return [
      for (final c in widget.choices)
        if (_match(query, c) case final marks?) (c, marks),
    ];
  }

  static List<int>? _match(String query, Choice<Object?> c) {
    if (query.isEmpty) return const [];
    final words = query.toLowerCase().split(RegExp(r'\s+'));
    final text = '${c.label} ${c.detail ?? ''} ${c.alsoMatches}'.toLowerCase();
    if (words.every(text.contains)) {
      return fuzzyMatch(query, c.label) ?? const [];
    }
    return fuzzyMatch(query, c.label);
  }

  int _initialHighlight() {
    final chosen = _shown.indexWhere(
      (e) => e.$1.enabled && e.$1.value == widget.selected,
    );
    if (chosen >= 0) return chosen;
    return math.max(0, _shown.indexWhere((e) => e.$1.enabled));
  }

  double get _itemHeight => UiFont.of(context).scale(ChoiceMetrics.itemHeight);

  bool _separated(int index) =>
      index > 0 && _shown[index].$1.startsGroup && _query.text.trim().isEmpty;

  /// Where item [index] starts in the list, its separator left out.
  double _topOf(int index) {
    final separator = UiFont.of(context).scale(ChoiceMetrics.separatorHeight);
    var top = 0.0;
    for (var i = 0; i <= index && i < _shown.length; i++) {
      if (_separated(i)) top += separator;
      if (i < index) top += _itemHeight;
    }
    return top;
  }

  void _onQuery() => setState(() {
    _shown = _filter();
    _highlight = math.max(0, _shown.indexWhere((e) => e.$1.enabled));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  void _move(int by) {
    if (_shown.isEmpty) return;
    var next = _highlight;
    var left = by.abs();
    final step = by.sign;
    // Over disabled items, to the last enabled one in reach.
    for (var i = _highlight + step; i >= 0 && i < _shown.length; i += step) {
      if (_shown[i].$1.enabled) {
        next = i;
        if (--left == 0) break;
      }
    }
    setState(() => _highlight = next);
    _reveal();
  }

  /// Scrolls the highlighted item into view.
  void _reveal() {
    if (!mounted || !_scroll.hasClients) return;
    final top = _topOf(_highlight);
    final position = _scroll.position;
    final view = position.viewportDimension;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + _itemHeight > position.pixels + view) {
      _scroll.jumpTo(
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
      case LogicalKeyboardKey.escape:
        _close();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        if (_highlight < _shown.length) _pick(_shown[_highlight].$1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  ChoiceRow _row((Choice<T>, List<int>) entry, {required bool highlighted}) {
    final (choice, marks) = entry;
    return ChoiceRow(
      label: choice.label,
      marks: marks,
      highlighted: highlighted,
      onTap: () => _pick(choice),
      chosen: choice.value == widget.selected,
      leading: choice.leading,
      detail: choice.detail,
      labelStyle: choice.labelStyle,
      enabled: choice.enabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyMedium;
    // Every choice, not only the shown ones: the list keeps its width
    // while the search narrows it.
    final width = ChoiceRow.listWidth(context, [
      for (final c in widget.choices) _row((c, const []), highlighted: false),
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
                    onSubmitted: (_) {
                      if (_highlight < _shown.length) {
                        _pick(_shown[_highlight].$1);
                      }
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
                    itemBuilder: (context, i) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_separated(i))
                          Divider(
                            height: UiFont.of(context)
                                .scale(ChoiceMetrics.separatorHeight),
                            thickness: 1,
                            indent: 6,
                            endIndent: 6,
                          ),
                        SizedBox(
                          height: _itemHeight,
                          child: _row(_shown[i], highlighted: i == _highlight),
                        ),
                      ],
                    ),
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
