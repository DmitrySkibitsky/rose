import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'choice_menu.dart';
import 'choice_route.dart';
import 'fuzzy_match.dart';
import 'gliding_scroll.dart';
import 'ui_strings.dart';

/// A group of a [showCheckMenu] list, under its [heading] when it has one.
final class const CheckGroup<T>(
  final List<Choice<T>> choices, {
  final String? heading,
});

/// Lists [groups] of check boxes under the widget of [context], [checked]
/// ticked; every change is given to [onChanged] at once, the list staying
/// open. A choice that is not [Choice.enabled] keeps its tick.
///
/// The search field over the items keeps the keyboard: typing narrows the
/// list, Up, Down, Page Up and Page Down move, Enter ticks or unticks,
/// Escape or a click outside closes. Tab reaches the buttons that tick or
/// untick every item found.
///
/// A value may be listed in several groups, such as the ones ticked when
/// the list opened and all of them; its boxes go together.
Future<void> showCheckMenu<T>(
  BuildContext context, {
  required List<CheckGroup<T>> groups,
  required Set<T> checked,
  required ValueChanged<Set<T>> onChanged,
  String? searchHint,
}) {
  final anchor = choiceAnchor(context);
  return Navigator.of(context).push(
    ChoiceRoute<void>(
      anchor: anchor,
      alignEnd: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      builder: (context, room) => CheckMenu<T>(
        groups: groups,
        checked: checked,
        onChanged: onChanged,
        anchorWidth: anchor.width,
        maxHeight: room,
        searchHint: searchHint,
      ),
    ),
  );
}

/// The list [showCheckMenu] opens.
class const CheckMenu<T>({
  super.key,
  required final List<CheckGroup<T>> groups,
  required final Set<T> checked,
  required final ValueChanged<Set<T>> onChanged,
  required final double anchorWidth,

  /// In logical pixels.
  required final double maxHeight,
  final String? searchHint,
}) extends StatefulWidget {
  @override
  State<CheckMenu<T>> createState() => _CheckMenuState<T>();
}

/// A line of the list: a group's heading, or one of its choices.
sealed class const _Line<T>();

final class const _Heading<T>(final String text, {required final bool first})
    implements _Line<T>;

final class const _Item<T>(final Choice<T> choice, final List<int> marks)
    implements _Line<T>;

class _CheckMenuState<T>() extends State<CheckMenu<T>> {
  final _query = TextEditingController();
  final _scroll = GlidingScrollController();
  late final Set<T> _checked = {...widget.checked};

  late List<_Line<T>> _lines = _filter();

  /// The line Enter ticks, an index into [_lines]; -1 when none can be.
  late int _highlight = _moved(-1, 1);

  /// Enter was handled as a key: the field's submit that may follow it is
  /// the same press.
  bool _enterByKey = false;

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<_Line<T>> _filter() {
    final query = _query.text.trim();
    final lines = <_Line<T>>[];
    for (final group in widget.groups) {
      final found = [
        for (final c in group.choices)
          if (query.isEmpty)
            _Item(c, const [])
          else if (fuzzyMatch(query, c.label) case final marks?)
            _Item(c, marks),
      ];
      if (found.isEmpty) continue;
      if (group.heading case final heading?) {
        lines.add(_Heading(heading, first: lines.isEmpty));
      }
      lines.addAll(found);
    }
    return lines;
  }

  Iterable<Choice<T>> get _found => [
    for (final line in _lines)
      if (line case _Item(:final choice) when choice.enabled) choice,
  ];

  bool _canTick(int index) =>
      index >= 0 &&
      index < _lines.length &&
      switch (_lines[index]) {
        _Item(:final choice) => choice.enabled,
        _Heading() => false,
      };

  /// [by] lines that can be ticked from [from], to the last one in reach;
  /// [from] itself when there is none.
  int _moved(int from, int by) {
    var next = from;
    var left = by.abs();
    final step = by.sign;
    for (var i = from + step; i >= 0 && i < _lines.length; i += step) {
      if (_canTick(i)) {
        next = i;
        if (--left == 0) break;
      }
    }
    return next;
  }

  void _onQuery() => setState(() {
    _lines = _filter();
    _highlight = _moved(-1, 1);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  void _set(Iterable<T> values, bool on) {
    setState(() => on ? _checked.addAll(values) : _checked.removeAll(values));
    widget.onChanged({..._checked});
  }

  void _toggle(Choice<T> choice) {
    if (choice.enabled) _set([choice.value], !_checked.contains(choice.value));
  }

  void _toggleHighlighted() {
    if (!_canTick(_highlight)) return;
    _toggle((_lines[_highlight] as _Item<T>).choice);
  }

  void _move(int by) {
    setState(() => _highlight = _moved(_highlight, by));
    _reveal();
  }

  double get _itemHeight => UiFont.of(context).scale(ChoiceMetrics.itemHeight);

  double get _separatorHeight =>
      UiFont.of(context).scale(ChoiceMetrics.separatorHeight);

  double _heightOf(_Line<T> line) => switch (line) {
    _Heading(:final first) => _itemHeight + (first ? 0 : _separatorHeight),
    _Item() => _itemHeight,
  };

  /// Scrolls the highlighted line into view.
  void _reveal() {
    if (!_scroll.hasClients || _highlight < 0) return;
    var top = 0.0;
    for (var i = 0; i < _highlight; i++) {
      top += _heightOf(_lines[i]);
    }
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
      case LogicalKeyboardKey.escape:
        Navigator.of(context).pop();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        // A held Enter would tick and untick in turn.
        if (event is KeyDownEvent) {
          _enterByKey = true;
          _toggleHighlighted();
        }
      default:
        return .ignored;
    }
    return .handled;
  }

  Widget _line(int index) => switch (_lines[index]) {
    _Heading(:final text, :final first) => _HeadingLine(
      text: text,
      first: first,
      height: _itemHeight,
      separatorHeight: _separatorHeight,
    ),
    _Item(:final choice, :final marks) => SizedBox(
      height: _itemHeight,
      child: _row(choice, marks: marks, highlighted: index == _highlight),
    ),
  };

  ChoiceRow _row(
    Choice<T> choice, {
    List<int> marks = const [],
    bool highlighted = false,
  }) => ChoiceRow(
    label: choice.label,
    marks: marks,
    highlighted: highlighted,
    onTap: () => _toggle(choice),
    // Not a stop of its own: the search field has the keyboard.
    leading: ExcludeFocus(
      child: SizedBox.square(
        dimension: UiFont.of(context).scale(20),
        child: Checkbox(
          value: _checked.contains(choice.value),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: .shrinkWrap,
          onChanged: choice.enabled ? (_) => _toggle(choice) : null,
        ),
      ),
    ),
    detail: choice.detail,
    labelStyle: choice.labelStyle,
    enabled: choice.enabled,
  );

  Widget _buttons(BuildContext context) {
    final strings = context.uiStrings;
    final found = _found.map((c) => c.value).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ChoiceMetrics.padding),
      child: Row(
        children: [
          Flexible(
            child: TextButton.icon(
              onPressed: found.every(_checked.contains)
                  ? null
                  : () => _set(found, true),
              icon: const Icon(Icons.done_all, size: 16),
              label: Text(strings.selectAll, overflow: .ellipsis),
            ),
          ),
          Flexible(
            child: TextButton.icon(
              onPressed: found.any(_checked.contains)
                  ? () => _set(found, false)
                  : null,
              icon: const Icon(Icons.remove_done, size: 16),
              label: Text(strings.deselectAll, overflow: .ellipsis),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Every choice, not only the found ones: the list keeps its width while
    // the search narrows it.
    final width = ChoiceRow.listWidth(context, [
      for (final group in widget.groups) ...group.choices.map(_row),
    ], minWidth: math.max(widget.anchorWidth, UiFont.of(context).scale(260)));
    const padding = ChoiceMetrics.padding;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width, maxHeight: widget.maxHeight),
      child: SizedBox(
        width: width,
        child: ChoicePanel(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(padding),
                child: Focus(
                  onKeyEvent: _key,
                  child: TextField(
                    controller: _query,
                    autofocus: true,
                    style: theme.textTheme.bodyMedium,
                    onChanged: (_) => _onQuery(),
                    // Enter ticks: the field keeps the keyboard.
                    onEditingComplete: () {},
                    onSubmitted: (_) {
                      if (!_enterByKey) _toggleHighlighted();
                      _enterByKey = false;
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
              _buttons(context),
              const Divider(height: 1),
              if (_lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    context.uiStrings.nothingFound,
                    textAlign: .center,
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
                    padding: const EdgeInsets.all(padding),
                    itemCount: _lines.length,
                    itemBuilder: (_, i) => _line(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _HeadingLine({
  required final String text,

  /// The list's first line, with no group above to separate it from.
  required final bool first,
  required final double height,
  required final double separatorHeight,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (!first)
          Divider(
            height: separatorHeight,
            thickness: 1,
            indent: 6,
            endIndent: 6,
          ),
        SizedBox(
          height: height,
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
              child: Text(
                text,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
