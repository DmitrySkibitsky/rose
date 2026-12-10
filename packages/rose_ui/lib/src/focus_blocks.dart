import 'package:material_ui/material_ui.dart';

/// Sends the keyboard from one [FocusBlock] of the window to another: to
/// the next or previous in their order, or to a block of a kind. Acts once
/// its [FocusBlocks] is built; does nothing before.
final class FocusBlocksController() {
  _FocusBlocksState? _state;

  /// Gives the keyboard to the block after the one that has it, or to the
  /// first; true when there was one.
  bool next() => _state?._step(1) ?? false;

  /// Gives the keyboard to the block before the one that has it, or to the
  /// last; true when there was one.
  bool previous() => _state?._step(-1) ?? false;

  /// Gives the keyboard to a block of [kind]: the one that had it last, or
  /// the next of that kind when one already has it; true when there was
  /// one.
  bool goTo(Object kind) => _state?._goTo(kind) ?? false;

  /// The kind of the block that has the keyboard; null when none has.
  Object? get current => _state?._current()?.widget.kind;
}

/// The blocks of the window the keyboard can be sent to
/// (`docs/architecture/004-interface.md#moving-without-a-mouse`): the
/// [FocusBlock]s under it, ordered by [rank], then from top to bottom and
/// from left to right.
class const FocusBlocks({
  super.key,
  required final FocusBlocksController controller,

  /// The place of a block's kind in the order; blocks of equal rank follow
  /// their places on the screen.
  required final int Function(Object kind) rank,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<FocusBlocks> createState() => _FocusBlocksState();
}

class _FocusBlocksState() extends State<FocusBlocks> {
  final _blocks = <_FocusBlockState>{};

  /// Counts the blocks' entries, so that the one entered last is known.
  int _entries = 0;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(FocusBlocks old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller._state == this) old.controller._state = null;
      widget.controller._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    super.dispose();
  }

  /// The blocks that can take the keyboard, in order.
  List<_FocusBlockState> _available() {
    final placed = [
      for (final block in _blocks)
        if (block._origin case final origin? when block._canEnter)
          (block: block, origin: origin),
    ];
    placed.sort((a, b) {
      final byRank = widget
          .rank(a.block.widget.kind)
          .compareTo(widget.rank(b.block.widget.kind));
      if (byRank != 0) return byRank;
      final byTop = a.origin.dy.compareTo(b.origin.dy);
      return byTop != 0 ? byTop : a.origin.dx.compareTo(b.origin.dx);
    });
    return [for (final p in placed) p.block];
  }

  /// The innermost block that has the keyboard.
  _FocusBlockState? _current() {
    _FocusBlockState? current;
    for (final block in _blocks) {
      if (block._node.hasFocus &&
          (current == null || block._node.ancestors.contains(current._node))) {
        current = block;
      }
    }
    return current;
  }

  bool _step(int step) {
    final blocks = _available();
    if (blocks.isEmpty) return false;
    final current = _current();
    final at = current == null ? -1 : blocks.indexOf(current);
    final next = at < 0
        ? (step > 0 ? 0 : blocks.length - 1)
        : (at + step) % blocks.length;
    blocks[next]._enter();
    return true;
  }

  bool _goTo(Object kind) {
    final blocks = [
      for (final block in _available())
        if (block.widget.kind == kind) block,
    ];
    if (blocks.isEmpty) return false;
    final current = _current();
    final at = current == null ? -1 : blocks.indexOf(current);
    final target = at >= 0
        ? blocks[(at + 1) % blocks.length]
        : blocks.reduce((a, b) => b._entered > a._entered ? b : a);
    target._enter();
    return true;
  }

  @override
  Widget build(BuildContext context) =>
      _FocusBlocksScope(state: this, child: widget.child);
}

class const _FocusBlocksScope({
  required final _FocusBlocksState state,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_FocusBlocksScope old) => old.state != state;
}

/// A part of the window that a command gives the keyboard to: the database
/// tree, the tabs, a toolbar, an editor, a grid. Tab moves through its
/// controls before it leaves it.
class const FocusBlock({
  super.key,

  /// What the block is; commands go to a block by its kind.
  required final Object kind,

  /// Gives the block the keyboard; null gives it to its first control.
  final VoidCallback? onEnter,
  required final Widget child,
}) extends StatefulWidget {
  /// Gives the keyboard to the first control under [node], in reading
  /// order; false when there is none.
  static bool focusFirst(FocusNode node) {
    final first = _firstOf(node);
    first?.requestFocus();
    return first != null;
  }

  static FocusNode? _firstOf(FocusNode node) {
    final descendants = node.traversalDescendants.toList();
    if (descendants.isEmpty) return null;
    return ReadingOrderTraversalPolicy()
        .sortDescendants(descendants, node)
        .firstOrNull;
  }

  @override
  State<FocusBlock> createState() => _FocusBlockState();
}

class _FocusBlockState() extends State<FocusBlock> {
  /// Tells whether the keyboard is in the block; it takes none itself.
  final _node = FocusNode(
    debugLabel: 'focus block',
    canRequestFocus: false,
    skipTraversal: true,
  );
  _FocusBlocksState? _owner;

  /// When the block last had the keyboard, in the owner's count of entries.
  int _entered = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = context
        .dependOnInheritedWidgetOfExactType<_FocusBlocksScope>()
        ?.state;
    if (owner != _owner) {
      _owner?._blocks.remove(this);
      _owner = owner?.._blocks.add(this);
    }
  }

  @override
  void dispose() {
    _owner?._blocks.remove(this);
    _node.dispose();
    super.dispose();
  }

  /// Hidden tabs and the like keep their blocks out of reach
  /// (`ExcludeFocus`).
  bool get _canEnter =>
      _node.context != null &&
      _node.ancestors.every((n) => n.descendantsAreFocusable) &&
      (widget.onEnter != null || FocusBlock._firstOf(_node) != null);

  /// The block's top left corner on the screen; null before its layout.
  Offset? get _origin => switch (context.findRenderObject()) {
    final RenderBox box when box.attached && box.hasSize => box.localToGlobal(
      Offset.zero,
    ),
    _ => null,
  };

  void _enter() {
    if (widget.onEnter case final enter?) {
      enter();
    } else {
      FocusBlock.focusFirst(_node);
    }
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    onFocusChange: (focused) {
      final owner = _owner;
      if (focused && owner != null) _entered = ++owner._entries;
    },
    child: FocusTraversalGroup(child: widget.child),
  );
}
