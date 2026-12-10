import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'alert.dart';
import 'app_theme.dart';
import 'context_menu.dart';
import 'controls.dart';
import 'fuzzy_match.dart';
import 'gliding_scroll.dart';
import 'panel.dart';
import 'speed_search.dart';

/// A tree of rows that the caller builds flat, each with its [TreeLine.level]:
/// the open nodes stick over the top of the list while their rows scroll
/// away, a search field over it shows only the matching rows with the nodes
/// they are in, and the keyboard moves through it.
class const TreeView({
  super.key,

  /// Every row, in order; a search shows those that match.
  required final List<TreeLine> rows,

  /// The [TreeNode.nodeKey] of the selected row.
  required final String? selected,
  required final ValueChanged<String> onSelected,

  /// The other rows selected with [selected], the one the keyboard moves
  /// from. A context menu is for all of them: a secondary click on one
  /// leaves the selection as it is.
  final Set<String> alsoSelected = const {},

  /// Ctrl+click on a row: the owner adds it to the selection or takes it
  /// out. Null when only one row can be selected: then it is a click.
  final ValueChanged<String>? onToggleSelected,
  required final String searchHint,

  /// The colour behind the rows, under the rows stuck over the list.
  required final Color background,

  /// Each root and the rows inside it make a card, apart from the next.
  final bool cards = false,

  /// From the sides to the search field and the rows (or the cards), in
  /// logical pixels.
  final double inset = Panel.inset,

  /// A [GlidingScrollController], so that the wheel glides; the view owns
  /// one when it is null.
  final ScrollController? controller,

  /// The user scrolled, clicked or pressed a key in the tree.
  final VoidCallback? onUserMove,

  /// The rows' focus, for an owner that gives the tree the keyboard; the
  /// view owns one when it is null.
  final FocusNode? focusNode,

  /// Lets a root be dragged to another place among the roots, while the
  /// tree is not searched: called on the drop with the root's
  /// [TreeNode.nodeKey] and its new index among the roots.
  final void Function(String nodeKey, int index)? onMoveRoot,
}) extends StatefulWidget {
  @override
  State<TreeView> createState() => TreeViewState();
}

class TreeViewState() extends State<TreeView> {
  ({String key, Duration time})? _lastDown;
  bool _arrowDown = false;
  final _listKey = GlobalKey();

  /// [TreeView.selected], ahead of it between a selection and the build
  /// that passes it back: keys pressed in a row each move from the last.
  late String? _selected = widget.selected;

  @override
  void didUpdateWidget(TreeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) _selected = widget.selected;
  }

  /// The tree takes the keyboard when clicked: arrows move through it.
  FocusNode get _focus =>
      widget.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'tree'));
  FocusNode? _ownFocus;
  ScrollController? _ownScroll;
  ScrollController get _scroll =>
      widget.controller ?? (_ownScroll ??= GlidingScrollController());

  /// The rows of the last build, in order: the matches while searching.
  List<TreeLine> _rows = const [];
  _TreeLayout _layout = _TreeLayout(const [], 0, cards: false);

  /// A node opened from the keyboard, whose first child is selected as
  /// soon as it has one.
  String? _descendInto;

  /// What the user typed into the tree: only the rows whose labels match
  /// it loosely ([fuzzyMatch]) are shown, with the nodes they are in;
  /// their letters are marked, and up and down go from one match to the
  /// next. Empty when not searching.
  String _query = '';

  /// The nodes opened during the search: they show all their rows, not only
  /// the matches. Forgotten when the search ends.
  final _openedInSearch = <String>{};

  /// The nodes closed during the search: they stay in sight, though the
  /// matches they held no longer show. Forgotten when the search ends.
  final _closedInSearch = <String>{};

  /// The root being dragged to another place; null while none is.
  _RootDrag? _drag;

  /// A root pressed on, and where: it is dragged once the pointer moves
  /// far enough away.
  ({String key, Offset at})? _pressed;

  /// How far the pointer moves before a press on a root becomes a drag, in
  /// logical pixels: a click that shakes a little stays a click.
  static const _dragSlop = 6.0;

  /// The field over the tree, which shows [_query] and edits it.
  final _searchText = TextEditingController();
  late final _searchFocus = FocusNode(
    debugLabel: 'tree search',
    onKeyEvent: _onSearchKey,
  );

  double get _rowHeight => UiFont.of(context).scale(24);

  /// How many rows may stick over the top of a list [viewport] logical
  /// pixels high: at most a third of it.
  int _stickyLimit(double viewport) =>
      math.min(5, math.max(1, viewport ~/ (3 * _rowHeight)));

  @override
  void dispose() {
    _ownFocus?.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    _ownScroll?.dispose();
    super.dispose();
  }

  /// The node at the top of the list and how far it is scrolled past, in
  /// logical pixels; null above the first node.
  ({String key, double offset})? topNode() {
    if (!_scroll.hasClients) return null;
    final pixels = _scroll.position.pixels;
    final tops = _layout.tops;
    var top = -1;
    for (var i = 0; i < tops.length && tops[i] <= pixels; i++) {
      if (_rows[i] is TreeNode) top = i;
    }
    if (top < 0) return null;
    return (key: (_rows[top] as TreeNode).nodeKey, offset: pixels - tops[top]);
  }

  /// Where the row of node [key] starts in the list, in logical pixels;
  /// null when it is not shown.
  double? topOf(String key) {
    final index = _indexOf(key);
    return index < 0 ? null : _layout.tops[index];
  }

  int _indexOf(String? key) =>
      _rows.indexWhere((r) => r is TreeNode && r.nodeKey == key);

  /// Selects [row]; a second primary click soon after counts as a double
  /// click. A secondary click selects the row its context menu is for.
  void _press(TreeNode row, PointerDownEvent event) {
    final toggle = widget.onToggleSelected;
    final keyboard = HardwareKeyboard.instance;
    switch (event.buttons) {
      case kPrimaryButton
          when toggle != null &&
              (keyboard.isControlPressed || keyboard.isMetaPressed):
        _lastDown = null;
        // On the arrow it opens the node, the selection as it is: what is
        // to be selected next may be inside.
        if (!_arrowDown) toggle(row.nodeKey);
        _arrowDown = false;
        return;
      case kPrimaryButton:
        final last = _lastDown;
        if (_arrowDown) {
          // The arrow toggles the node itself: a second click on it is not
          // a double click on the row.
          _arrowDown = false;
          _lastDown = null;
        } else if (last != null &&
            last.key == row.nodeKey &&
            event.timeStamp - last.time < kDoubleTapTimeout) {
          _lastDown = null;
          _open(row);
        } else {
          _lastDown = (key: row.nodeKey, time: event.timeStamp);
        }
      case kSecondaryButton:
        _lastDown = null;
        final others = widget.alsoSelected;
        if (others.contains(row.nodeKey) ||
            others.isNotEmpty && row.nodeKey == _selected) {
          return;
        }
      default:
        return;
    }
    _choose(row.nodeKey);
  }

  void _choose(String key) {
    setState(() => _selected = key);
    widget.onSelected(key);
  }

  /// Opens or closes [row]'s node.
  void _toggle(TreeNode row) {
    if (_query.isNotEmpty) {
      if (row.expanded ?? false) {
        _openedInSearch.remove(row.nodeKey);
        _closedInSearch.add(row.nodeKey);
      } else {
        _openedInSearch.add(row.nodeKey);
        _closedInSearch.remove(row.nodeKey);
      }
    }
    row.onToggle?.call();
  }

  /// Double click or Enter: the row's action, or else opening or closing it.
  void _open(TreeNode row) {
    if (row.onOpen != null) {
      row.onOpen!();
    } else if (row.expanded != null) {
      _toggle(row);
    }
  }

  /// The first node from [from] in [step] direction, or null.
  int? _nodeFrom(int from, int step) {
    for (var i = from; i >= 0 && i < _rows.length; i += step) {
      if (_rows[i] is TreeNode) return i;
    }
    return null;
  }

  bool _isMatch(TreeLine row) =>
      row is TreeNode && fuzzyMatch(_query, row.label) != null;

  /// The rows of [all] that match the search, each with the nodes it is in,
  /// so that a column found shows under its table, the rows inside the
  /// nodes opened during the search and the nodes closed during it.
  List<TreeLine> _found(List<TreeLine> all) {
    final shown = <int>{};
    // The rows the current one is in, nearest last.
    final path = <int>[];
    for (final (i, row) in all.indexed) {
      while (path.isNotEmpty && all[path.last].level >= row.level) {
        path.removeLast();
      }
      if (_isMatch(row) ||
          (row is TreeNode && _closedInSearch.contains(row.nodeKey)) ||
          path.any(
            (p) => _openedInSearch.contains((all[p] as TreeNode).nodeKey),
          )) {
        shown.addAll([...path, i]);
      }
      if (row is TreeNode) path.add(i);
    }
    return [
      for (final (i, row) in all.indexed)
        if (shown.contains(i)) row,
    ];
  }

  /// The first match from [from] in [step] direction, or null.
  int? _matchFrom(int from, int step) {
    for (var i = from; i >= 0 && i < _rows.length; i += step) {
      if (_isMatch(_rows[i])) return i;
    }
    return null;
  }

  /// Sets the query and selects the nearest match from the selection on,
  /// or before it when none follows.
  void _search(String query) {
    // From the selection's place among all the rows: the search may have
    // hidden it.
    final all = widget.rows;
    final at = all.indexWhere((r) => r is TreeNode && r.nodeKey == _selected);
    setState(() {
      _query = query;
      if (query.isEmpty) {
        _openedInSearch.clear();
        _closedInSearch.clear();
      }
      // The matches are in the rows of the next build.
      _rows = query.isEmpty ? widget.rows : _found(widget.rows);
      _layout = _TreeLayout(_rows, _rowHeight, cards: widget.cards);
    });
    if (_searchText.text != query) {
      _searchText.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    if (query.isEmpty) return;
    final from = at < 0 ? 0 : at;
    int? matchFrom(int step) {
      for (var i = from; i >= 0 && i < all.length; i += step) {
        if (_isMatch(all[i])) return i;
      }
      return null;
    }

    final match = matchFrom(1) ?? matchFrom(-1);
    if (match != null) _select(_indexOf((all[match] as TreeNode).nodeKey));
  }

  void _select(int? index) {
    if (index == null) return;
    _choose((_rows[index] as TreeNode).nodeKey);
    _reveal(index);
  }

  /// Scrolls the list just enough to show row [index] below the rows that
  /// stick over the top of the list: its ancestors.
  void _reveal(int index) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final level = _rows[index].level;
    final top = level == 0
        ? _layout.tops[index]
        : _layout.contentTop(index) -
              math.min(level, _stickyLimit(position.viewportDimension)) *
                  _rowHeight;
    final bottom = _layout.tops[index] + _layout.extents[index];
    if (top < position.pixels) {
      _scrollTo(top);
    } else if (bottom > position.pixels + position.viewportDimension) {
      _scrollTo(bottom - position.viewportDimension);
    }
  }

  /// Opens the selected row's context menu, under the row's label where a
  /// secondary click on it would.
  void _showSelectedMenu() {
    final index = _indexOf(_selected);
    if (index < 0) return;
    final row = _rows[index] as TreeNode;
    final menu = row.onSecondaryTap;
    if (menu == null) return;
    _reveal(index);
    final list = _listKey.currentContext?.findRenderObject();
    if (list is! RenderBox || !_scroll.hasClients) return;
    final bottom =
        _layout.tops[index] + _layout.extents[index] - _scroll.offset;
    menu(list.localToGlobal(Offset(widget.inset + row.level * 16.0, bottom)));
  }

  void _scrollTo(double offset) {
    final position = _scroll.position;
    _scroll.jumpTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// Up and down move through the rows; left closes an open node, or else
  /// goes to the row's parent; right opens a node and goes into it, or on a leaf goes on to
  /// the next row; Enter does what a double click does.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // The search field edits the query itself, and its keys bubble up here.
    if (_searchFocus.hasPrimaryFocus || !isListKey(event)) {
      return .ignored;
    }
    widget.onUserMove?.call();
    final query = editSpeedSearch(_query, event);
    if (query != null) {
      _search(query);
      return .handled;
    }
    return _move(event.logicalKey);
  }

  /// In the search field, Up, Down, Left, Right and Enter work as in the
  /// tree and Escape clears the search; the other keys edit the text.
  /// Left and Right move the caret only while no row is selected.
  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (!isListKey(event)) return .ignored;
    widget.onUserMove?.call();
    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape when _query.isNotEmpty:
        _search('');
        return .handled;
      case LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.arrowLeft ||
          LogicalKeyboardKey.arrowRight ||
          LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter:
        return _move(event.logicalKey);
      default:
        return .ignored;
    }
  }

  KeyEventResult _move(LogicalKeyboardKey key) {
    final index = _indexOf(_selected);
    final row = index < 0 ? null : _rows[index] as TreeNode;
    final searching = _query.isNotEmpty;
    switch (key) {
      case LogicalKeyboardKey.arrowDown when searching:
        _select(_matchFrom(index + 1, 1));
      case LogicalKeyboardKey.arrowUp when searching:
        _select(index < 0 ? null : _matchFrom(index - 1, -1));
      case LogicalKeyboardKey.arrowDown:
        _select(row == null ? _nodeFrom(0, 1) : _nodeFrom(index + 1, 1));
      case LogicalKeyboardKey.arrowUp:
        _select(row == null ? _nodeFrom(0, 1) : _nodeFrom(index - 1, -1));
      case LogicalKeyboardKey.arrowLeft when row?.expanded ?? false:
        _toggle(row!);
      case LogicalKeyboardKey.arrowLeft when row != null:
        var parent = index - 1;
        while (parent >= 0 &&
            (_rows[parent] is! TreeNode || _rows[parent].level >= row.level)) {
          parent--;
        }
        if (parent >= 0) _select(parent);
      case LogicalKeyboardKey.arrowRight when row != null:
        switch (row.expanded) {
          case null:
            _select(_nodeFrom(index + 1, 1));
          case false:
            _descendInto = row.nodeKey;
            _toggle(row);
          case true:
            final next = _nodeFrom(index + 1, 1);
            if (next != null && _rows[next].level > row.level) _select(next);
        }
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when row != null:
        _open(row);
      default:
        return .ignored;
    }
    return .handled;
  }

  /// Selects the first child of [_descendInto] once it has one; gives up
  /// when the node turns out empty.
  void _descendWhenLoaded() {
    final key = _descendInto;
    if (key == null) return;
    // A search hides the rows that do not match, except in the nodes opened
    // during it: the next row shown need not be the node's child.
    if (_query.isNotEmpty && !_openedInSearch.contains(key)) {
      _descendInto = null;
      return;
    }
    final index = _indexOf(key);
    if (index < 0 || index + 1 >= _rows.length) {
      _descendInto = null;
      return;
    }
    final next = _rows[index + 1];
    if (next is! TreeNode) return; // still loading
    _descendInto = null;
    if (next.level > _rows[index].level) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _select(index + 1);
      });
    }
  }

  /// The rows of the roots, in order.
  List<int> get _roots => [
    for (final (i, row) in _rows.indexed)
      if (row is TreeNode && row.level == 0) i,
  ];

  /// [global], a pointer position, along the list's content, in logical
  /// pixels: the list converts it itself, the interface scale may differ.
  ({double local, double content})? _alongList(Offset global) {
    final list = _listKey.currentContext?.findRenderObject();
    if (list is! RenderBox || !_scroll.hasClients) return null;
    final local = list.globalToLocal(global).dy;
    return (local: local, content: local + _scroll.offset);
  }

  // Alone in the gesture arena, the recognizer wins on the press, before
  // the pointer moves: the drag itself starts here, past the slop.
  void _onDragStart(String key, DragStartDetails details) =>
      _pressed = (key: key, at: details.globalPosition);

  void _startDrag(String key, Offset origin) {
    final index = _indexOf(key);
    final at = _alongList(origin);
    if (index < 0 || at == null) return;
    final roots = _roots;
    setState(
      () => _drag = _RootDrag(
        key,
        from: roots.indexOf(index),
        grab: at.content - _layout.contentTop(index),
        pointer: at.local,
      ),
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_drag == null) {
      final pressed = _pressed;
      if (pressed == null ||
          (details.globalPosition - pressed.at).distance <= _dragSlop) {
        return;
      }
      _startDrag(pressed.key, pressed.at);
    }
    final drag = _drag;
    final at = _alongList(details.globalPosition);
    if (drag == null || at == null) return;
    // Near an edge the list scrolls under the pointer, so that a root can
    // be taken past what is in sight.
    final position = _scroll.position;
    final edge = _rowHeight;
    if (at.local < edge) {
      _scrollTo(position.pixels - edge / 2);
    } else if (at.local > position.viewportDimension - edge) {
      _scrollTo(position.pixels + edge / 2);
    }
    final y = at.local + _scroll.offset;
    // Before every root whose card's middle is below the pointer.
    var target = 0;
    for (final root in _roots) {
      final last = _layout.lastDescendants[root];
      final bottom = _layout.tops[last] + _layout.extents[last];
      if ((_layout.tops[root] + bottom) / 2 < y) target++;
    }
    setState(() {
      drag
        ..pointer = at.local
        ..target = target;
    });
  }

  void _onDragEnd() {
    _pressed = null;
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    final to = drag.target > drag.from ? drag.target - 1 : drag.target;
    if (to != drag.from) widget.onMoveRoot?.call(drag.key, to);
  }

  /// Where a root dropped now would go: a line in the gap before the
  /// target root's card, or after the last one; null while nothing is
  /// dragged.
  double? _dropLine() {
    final drag = _drag;
    final roots = _roots;
    if (drag == null || roots.isEmpty || !_scroll.hasClients) return null;
    final layout = _layout;
    final double y;
    if (drag.target < roots.length) {
      final root = roots[drag.target];
      y = layout.tops[root] + layout.gapAbove(root) / 2;
    } else {
      final last = layout.lastDescendants[roots.last];
      y = layout.tops[last] + layout.extents[last] + _cardGap / 2;
    }
    return y - _scroll.offset;
  }

  /// [row] as a root the user may drag, when the owner lets roots move.
  Widget _draggable(TreeLine row) {
    if (widget.onMoveRoot == null ||
        _query.isNotEmpty ||
        row is! TreeNode ||
        row.level != 0) {
      return row;
    }
    return RawGestureDetector(
      gestures: {
        PanGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
              PanGestureRecognizer.new,
              (recognizer) => recognizer
                // The row follows the point it was grabbed by.
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = ((details) => _onDragStart(row.nodeKey, details))
                ..onUpdate = _onDragUpdate
                ..onEnd = ((_) => _onDragEnd())
                ..onCancel = _onDragEnd,
            ),
      },
      child: Opacity(opacity: _drag?.key == row.nodeKey ? 0.4 : 1, child: row),
    );
  }

  /// The dragged root's row under the pointer, and the line where it would
  /// go.
  List<Widget> _dragged(BuildContext context) {
    final drag = _drag;
    final line = _dropLine();
    if (drag == null || line == null) return const [];
    final index = _indexOf(drag.key);
    if (index < 0) return const [];
    final colors = Theme.of(context).colorScheme;
    return [
      Positioned(
        left: widget.inset,
        right: widget.inset,
        top: line - 1,
        height: 2,
        child: ColoredBox(color: colors.primary),
      ),
      Positioned(
        left: widget.inset,
        right: widget.inset,
        top: drag.pointer - drag.grab,
        height: _rowHeight,
        child: IgnorePointer(
          child: Material(
            elevation: 4,
            color: colors.surface,
            borderRadius: BorderRadius.circular(Corners.item),
            child: _rows[index],
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows = _query.isEmpty ? widget.rows : _found(widget.rows);
    final layout = _layout = _TreeLayout(rows, _rowHeight, cards: widget.cards);
    _descendWhenLoaded();
    final inset = widget.inset;
    return Actions(
      actions: {
        ShowContextMenuIntent: CallbackAction<ShowContextMenuIntent>(
          onInvoke: (_) => _showSelectedMenu(),
        ),
      },
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        // A search lasts while the tree (or its field) has the keyboard.
        onFocusChange: (focused) {
          // The selection shows whether the tree has the keyboard.
          setState(() {});
          if (!focused && _query.isNotEmpty) _search('');
        },
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              // The first row adds its own gap under it.
              padding: EdgeInsets.fromLTRB(inset, Panel.inset, inset, 0),
              child: SizedBox(
                height: Panel.fieldHeight(context),
                // Rows stuck under the field join their card to it, with no
                // corners between.
                child: ListenableBuilder(
                  listenable: _scroll,
                  builder: (context, _) => SearchField(
                    squareBottom: widget.cards && _hasStuckRows,
                    controller: _searchText,
                    focusNode: _searchFocus,
                    hint: widget.searchHint,
                    noMatches: _query.isNotEmpty && !rows.any(_isMatch),
                    onChanged: _search,
                  ),
                ),
              ),
            ),
            // A press on the tree does not take the keyboard from the search
            // field, which would end the search; the tree takes it on release.
            Expanded(
              child: TextFieldTapRegion(
                child: Listener(
                  // A click anywhere in the tree takes the keyboard. On
                  // release: on press the editor still drops its focus, which
                  // would undo the request.
                  onPointerUp: (_) => _focus.requestFocus(),
                  onPointerDown: (_) => widget.onUserMove?.call(),
                  onPointerSignal: (_) => widget.onUserMove?.call(),
                  child: _TreeScope(
                    selected: _selected,
                    alsoSelected: widget.alsoSelected,
                    focused: _focus.hasFocus,
                    query: _query,
                    onPress: _press,
                    onArrowPress: () => _arrowDown = true,
                    onToggle: _toggle,
                    child: LayoutBuilder(
                      // The scrollbar over the stuck rows, not under them
                      // with the list.
                      builder: (context, constraints) => Scrollbar(
                        controller: _scroll,
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context)
                              .copyWith(scrollbars: false),
                          child: Stack(
                            key: _listKey,
                            children: [
                              ListView(
                                controller: _scroll,
                                itemExtentBuilder: (i, _) =>
                                    i < layout.extents.length
                                    ? layout.extents[i]
                                    : null,
                                padding: const EdgeInsets.only(
                                  bottom: _cardGap,
                                ),
                                children: [
                                  for (var i = 0; i < rows.length; i++)
                                    _slice(
                                      gap: layout.gapAbove(i),
                                      first: rows[i].level == 0,
                                      last: layout.isCardLast(i),
                                      child: _draggable(rows[i]),
                                    ),
                                ],
                              ),
                              Positioned.fill(
                                child: ListenableBuilder(
                                  listenable: _scroll,
                                  builder: (context, _) => _stickyRows(
                                    layout,
                                    _stickyLimit(constraints.maxHeight),
                                  ),
                                ),
                              ),
                              ..._dragged(context),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A row in the list: its slice of its root's card, or the row alone.
  Widget _slice({
    required Widget child,
    double gap = 0,
    bool first = false,
    bool last = false,
    bool divider = false,
  }) {
    if (widget.cards) {
      return _CardSlice(
        margin: widget.inset,
        gap: gap,
        first: first,
        last: last,
        divider: divider,
        child: child,
      );
    }
    final padded = Padding(
      padding: EdgeInsets.fromLTRB(widget.inset, gap, widget.inset, 0),
      child: child,
    );
    if (!divider) return padded;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: padded,
    );
  }

  bool get _hasStuckRows =>
      _scroll.hasClients &&
      _layout.sticky(_scroll.position.pixels, 1).isNotEmpty;

  /// Copies of the open nodes whose rows have scrolled away above the
  /// rows shown under them: the root on top, then the nodes inside it, so
  /// that the user sees where the list is.
  Widget _stickyRows(_TreeLayout layout, int limit) {
    if (!_scroll.hasClients) return const SizedBox.shrink();
    final stuck = layout.sticky(_scroll.position.pixels, limit);
    // The stuck rows lie over the list, outside its scrollable: the wheel
    // over them scrolls the list as it would anywhere else.
    return Listener(
      onPointerSignal: _wheel,
      child: Stack(
        children: [
          // Deeper rows first: one pushed up by the end of its node slides
          // under its parent's.
          for (final (depth, row) in stuck.indexed.toList().reversed)
            Positioned(
              top: row.top,
              left: 0,
              right: 0,
              height: _rowHeight,
              child: Listener(
                // Brings the node itself to where its copy is. On release:
                // the press may still become a tap on the copy's arrow.
                onPointerUp: (_) => _scrollTo(
                  layout.contentTop(row.index) - depth * _rowHeight,
                ),
                child: ColoredBox(
                  color: widget.background,
                  child: _slice(
                    divider: depth == stuck.length - 1,
                    child: _rows[row.index],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_scroll.hasClients) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      widget.onUserMove?.call();
      _scroll.position.pointerScroll(
        (event as PointerScrollEvent).scrollDelta.dy,
      );
    });
  }
}

/// A root being dragged ([TreeView.onMoveRoot]).
class _RootDrag(
  final String key, {

  /// The root's index among the roots.
  required final int from,

  /// How far below its row's top the root was grabbed, in logical pixels.
  required final double grab,

  /// Where the pointer is, down the list's view, in logical pixels.
  required var double pointer,
}) {
  this : target = from;

  /// The index among the roots it goes before: the roots' count after the
  /// last one.
  int target;
}

/// The tree's selection and focus, and its handler of clicks on rows.
class const _TreeScope({
  required final String? selected,
  required final Set<String> alsoSelected,
  required final bool focused,

  /// The search typed into the tree; matching letters are highlighted.
  required final String query,
  required final void Function(TreeNode row, PointerDownEvent event) onPress,

  /// A press on a node's arrow, which reaches [onPress] next.
  required final VoidCallback onArrowPress,
  required final void Function(TreeNode row) onToggle,
  required super.child,
}) extends InheritedWidget {
  static _TreeScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TreeScope>()!;

  @override
  bool updateShouldNotify(_TreeScope old) =>
      old.selected != selected ||
      !setEquals(old.alsoSelected, alsoSelected) ||
      old.focused != focused ||
      old.query != query;
}

/// A line of a [TreeView], [level] steps deep: a node or a message.
sealed class const TreeLine({super.key, required final int level})
    extends StatelessWidget;

/// A line that is not a node: loading, empty or an error. One row high,
/// like the nodes; an error is a dense [Alert].
class const TreeMessage(
  final String text, {
  super.key,
  required super.level,
  final bool isError = false,

  /// Rows will take its place.
  final bool isLoading = false,
}) extends TreeLine {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(left: level * 16.0 + 28),
      child: Align(
        alignment: Alignment.centerLeft,
        child: isError
            ? Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Alert(kind: .error, message: text, dense: true),
              )
            : Text(
                text,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.textTheme.bodySmall,
              ),
      ),
    );
  }
}

/// A node of a [TreeView]: a root's label is bold.
class const TreeNode({
  super.key,

  /// Identifies the node across rebuilds, for the selection.
  required final String nodeKey,
  required super.level,
  required final IconData icon,
  required final String label,

  /// What a double click or Enter does; without it they open or close the
  /// node.
  final VoidCallback? onOpen,

  /// Null for a node that does not open or close. A root that does not
  /// has no room for the arrow either.
  final bool? expanded,
  final String? detail,

  /// Shown right after the label.
  final Widget? trailing,

  /// The colour of the icon and the label, such as a changed item's.
  final Color? tint,

  /// The colour of the icon alone, such as a data source's mark.
  final Color? iconColor,

  /// What the row is washed with while it is not selected, such as a data
  /// source's mark.
  final Color? wash,
  final VoidCallback? onToggle,
  final void Function(Offset globalPosition)? onSecondaryTap,
}) extends TreeLine {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final expanded = this.expanded;
    final scope = _TreeScope.of(context);
    final selected =
        scope.selected == nodeKey || scope.alsoSelected.contains(nodeKey);
    // One node for a screen reader: the label, whether it is open, and
    // whether it is the selected row.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      expanded: expanded,
      // Opaque: the whole line takes a click, not only its icon and text.
      child: Listener(
        behavior: .opaque,
        onPointerDown: (e) => scope.onPress(this, e),
        child: GestureDetector(
          behavior: .opaque,
          onSecondaryTapDown: onSecondaryTap == null
              ? null
              : (d) => onSecondaryTap!(d.globalPosition),
          child: Container(
            height: UiFont.of(context).scale(24),
            // Dimmer while another part of the window has the keyboard.
            decoration: switch ((selected, wash)) {
              (true, _) => BoxDecoration(
                borderRadius: BorderRadius.circular(Corners.item),
                color: scope.focused
                    ? colors.chosenItem
                    : colors.onSurface.withValues(alpha: 0.08),
              ),
              (false, final wash?) => BoxDecoration(
                borderRadius: BorderRadius.circular(Corners.item),
                color: wash,
              ),
              (false, null) => null,
            },
            padding: EdgeInsets.only(left: level * 16.0),
            child: Row(
              children: [
                if (expanded != null || level > 0)
                  SizedBox(
                    width: 20,
                    child: expanded == null
                        ? null
                        : Listener(
                            onPointerDown: (_) => scope.onArrowPress(),
                            child: GestureDetector(
                              onTap: () => scope.onToggle(this),
                              child: Icon(
                                expanded
                                    ? Icons.expand_more
                                    : Icons.chevron_right,
                                size: 16,
                              ),
                            ),
                          ),
                  ),
                Icon(
                  icon,
                  size: 15,
                  color: tint ?? iconColor ?? colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: CustomMultiChildLayout(
                    delegate: _RowTextLayout(),
                    children: [
                      LayoutId(
                        id: _RowText.label,
                        child: Text.rich(
                          highlightMatches(
                            label,
                            scope.query.isEmpty
                                ? null
                                : fuzzyMatch(scope.query, label),
                            colors,
                          ),
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tint,
                            fontWeight: level == 0 ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                      if (trailing case final trailing?)
                        LayoutId(id: _RowText.trailing, child: trailing),
                      if (detail case final detail? when detail.isNotEmpty)
                        LayoutId(
                          id: _RowText.detail,
                          child: Text(
                            detail,
                            maxLines: 1,
                            overflow: .ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.outline,
                            ),
                          ),
                        ),
                    ],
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

enum _RowText() {
  label,
  trailing,
  detail,
}

/// A row's label, trailing widget and detail, one after another. A flex
/// would halve the row between label and detail; here the detail has only
/// what the label leaves.
class _RowTextLayout() extends MultiChildLayoutDelegate {
  static const _trailingGap = 6.0;
  static const _detailGap = 8.0;

  /// The largest share of the row the trailing widget takes.
  static const _trailingShare = 0.6;

  @override
  void performLayout(Size size) {
    var x = 0.0;
    void place(_RowText id, Size child) {
      positionChild(id, Offset(x, (size.height - child.height) / 2));
      x += child.width;
    }

    BoxConstraints within(double width) =>
        BoxConstraints.loose(Size(math.max(0, width), size.height));

    final trailing = hasChild(_RowText.trailing)
        ? layoutChild(_RowText.trailing, within(size.width * _trailingShare))
        : null;
    final reserved = trailing == null ? 0 : trailing.width + _trailingGap;
    place(
      _RowText.label,
      layoutChild(_RowText.label, within(size.width - reserved)),
    );
    if (trailing != null) {
      x += _trailingGap;
      place(_RowText.trailing, trailing);
    }
    if (hasChild(_RowText.detail)) {
      x += _detailGap;
      place(
        _RowText.detail,
        layoutChild(_RowText.detail, within(size.width - x)),
      );
    }
  }

  @override
  bool shouldRelayout(_RowTextLayout old) => false;
}

/// Space above each card, or above the first row without cards, and below
/// the last, in logical pixels.
const _cardGap = Panel.inset;

/// From a card's edges to its rows, in logical pixels.
const _cardPadding = 3.0;

/// Where the tree's rows sit in the list and how they nest. With [cards],
/// a root and the rows inside it make one card, [_cardGap] apart from the
/// next.
class _TreeLayout(
  List<TreeLine> rows,
  final double rowHeight, {
  required final bool cards,
}) {
  this : levels = [for (final row in rows) row.level] {
    final open = <int>[];
    var y = 0.0;
    for (var i = 0; i < levels.length; i++) {
      while (open.isNotEmpty && levels[open.last] >= levels[i]) {
        open.removeLast();
      }
      parents.add(open.isEmpty ? -1 : open.last);
      lastDescendants.add(i);
      for (final ancestor in open) {
        lastDescendants[ancestor] = i;
      }
      open.add(i);
      tops.add(y);
      extents.add(
        contentTop(i) -
            y +
            rowHeight +
            (cards && isCardLast(i) ? _cardPadding : 0),
      );
      y += extents[i];
    }
  }

  final List<int> levels;

  /// Each row's parent, or -1 for a root.
  final List<int> parents = [];

  /// The last row inside each row, or the row itself when nothing is.
  final List<int> lastDescendants = [];

  /// Where each row's slot starts in the list, the gap above its card
  /// included, and how high it is, in logical pixels.
  final List<double> tops = [];
  final List<double> extents = [];

  double gapAbove(int i) => (cards ? levels[i] == 0 : i == 0) ? _cardGap : 0;

  bool isCardLast(int i) => i == levels.length - 1 || levels[i + 1] == 0;

  /// Where row [i] itself starts, below the gap and the card's padding.
  double contentTop(int i) =>
      tops[i] + gapAbove(i) + (cards && levels[i] == 0 ? _cardPadding : 0);

  /// The row whose slot holds [y], or -1 when there are no rows.
  int rowAt(double y) {
    var low = 0;
    var high = tops.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      if (tops[middle] <= y) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return high;
  }

  /// The open nodes that stick over the top of a list scrolled by [offset],
  /// at most [limit], outermost first, with their tops in the viewport.
  /// A node sticks while its row is above the rows stuck over its
  /// children, and is pushed up as the last row inside it scrolls away.
  List<({int index, double top})> sticky(double offset, int limit) {
    final stuck = <({int index, double top})>[];
    while (stuck.length < limit) {
      final depth = stuck.length;
      final y = offset + depth * rowHeight;
      var node = rowAt(y);
      while (node >= 0 && levels[node] > depth) {
        node = parents[node];
      }
      if (node < 0 ||
          levels[node] != depth ||
          contentTop(node) >= y ||
          lastDescendants[node] == node) {
        break;
      }
      final end = contentTop(lastDescendants[node]) + rowHeight - offset;
      final top = math.min(depth * rowHeight, end - rowHeight);
      stuck.add((index: node, top: top));
      if (top < depth * rowHeight) break;
    }
    return stuck;
  }
}

/// A row's slice of its root's card: the top edge on the root's row, the
/// bottom edge on the card's last row and the sides on every row.
class const _CardSlice({
  required final Widget child,

  /// From the list's sides to the card, in logical pixels.
  required final double margin,

  /// Space above the card, in logical pixels.
  final double gap = 0,
  final bool first = false,
  final bool last = false,

  /// A line under the row: the lowest of the rows stuck over the list.
  final bool divider = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, gap, margin, 0),
      child: CustomPaint(
        painter: _CardPainter(
          first: first,
          last: last,
          divider: divider,
          fill: colors.surfaceContainer,
          border: colors.outlineVariant,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _cardPadding,
            first ? _cardPadding : 0,
            _cardPadding,
            last ? _cardPadding : 0,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CardPainter({
  required final bool first,
  required final bool last,
  required final bool divider,
  required final Color fill,
  required final Color border,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // The whole card's outline, cut to this slice. Without anti-aliasing
    // the slices of one card meet without a seam.
    const radius = Corners.card;
    final card = RRect.fromLTRBR(
      0.5,
      first ? 0.5 : -radius - 1,
      size.width - 0.5,
      last ? size.height - 0.5 : size.height + radius + 1,
      const Radius.circular(radius),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = border;
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..drawRRect(card, Paint()..color = fill)
      ..drawRRect(card, line);
    if (divider) {
      canvas.drawLine(
        Offset(0, size.height - 0.5),
        Offset(size.width, size.height - 0.5),
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CardPainter old) =>
      old.first != first ||
      old.last != last ||
      old.divider != divider ||
      old.fill != fill ||
      old.border != border;
}
