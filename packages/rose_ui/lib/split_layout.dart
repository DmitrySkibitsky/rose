import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'panel.dart';

/// Two panes with a draggable divider between them.
///
/// One pane ([fixedSecond] picks which) keeps its size in logical pixels
/// when the window resizes; the other takes the rest. Both keep at least
/// their minimum; without room for both minimums, they share what there is
/// in proportion to them. Where the size is kept is up to the caller: it passes
/// [size] and hears of a drag's result in [onResized].
class SplitLayout extends StatefulWidget {
  const SplitLayout({
    super.key,
    required this.axis,
    required this.first,
    required this.second,
    required this.initialSize,
    this.size,
    this.onResized,
    this.fixedSecond = false,
    this.minSize = 120,
    this.minRestSize = 120,
    this.collapsedSize,
    this.floating = false,
    this.onDismissed,
  });

  /// [Axis.horizontal]: side by side; [Axis.vertical]: one above the other.
  final Axis axis;
  final Widget first;
  final Widget second;

  /// The second pane keeps its size instead of the first.
  final bool fixedSecond;

  /// Size of the fixed pane while [size] is null.
  final double initialSize;

  /// Size of the fixed pane, in logical pixels; the minimums still apply.
  final double? size;

  /// Called once when a drag ends, with the size shown after the minimums.
  final ValueChanged<double>? onResized;

  /// Smallest size of the fixed pane.
  final double minSize;

  /// Smallest size of the other pane.
  final double minRestSize;

  /// How much of the fixed pane stays in sight while it is folded away, in
  /// logical pixels; null while it is shown.
  final double? collapsedSize;

  /// The folded pane is shown over the other one, which keeps its place
  /// beside the strip. Only with [collapsedSize].
  final bool floating;

  /// Called on a press beside the [floating] pane.
  final VoidCallback? onDismissed;

  @override
  State<SplitLayout> createState() => _SplitLayoutState();
}

class _SplitLayoutState extends State<SplitLayout> {
  static const _handle = 6.0;

  bool _hovered = false;

  /// Where in the handle the pointer took it, while dragging.
  double? _grab;

  /// The size the pointer asks for, while dragging; it is reported only on
  /// release, so a caller that saves it writes once per drag.
  double? _dragged;

  /// The limits of the fixed pane's size in the last layout.
  ({double min, double max}) _limits = (min: 0, max: double.infinity);

  ({double min, double max}) _limitsIn(double total) {
    final room = math.max(0.0, total - _handle);
    // Over the other pane, it leaves only a strip to press beside it.
    if (widget.collapsedSize case final strip?) {
      final max = math.max(0.0, room - strip);
      return (min: math.min(widget.minSize, max), max: max);
    }
    final minimums = widget.minSize + widget.minRestSize;
    if (room < minimums) {
      final share = room * widget.minSize / minimums;
      return (min: share, max: share);
    }
    return (min: widget.minSize, max: room - widget.minRestSize);
  }

  /// Reports the size shown, after the minimums; the release can come
  /// before the frame that lays out the last move.
  void _release() {
    final dragged = _dragged;
    setState(() => _grab = _dragged = null);
    if (dragged != null) {
      widget.onResized?.call(dragged.clamp(_limits.min, _limits.max));
    }
  }

  /// [global] along the axis in this widget's coordinates, which differ
  /// from the screen's under the interface scale.
  double _local(Offset global) {
    final local = (context.findRenderObject()! as RenderBox).globalToLocal(
      global,
    );
    return widget.axis == Axis.horizontal ? local.dx : local.dy;
  }

  /// Under the first pane, the second is not at the window's top edge.
  Widget get _second => switch (widget.axis) {
    Axis.horizontal => widget.second,
    Axis.vertical => WindowEdge(atTop: false, child: widget.second),
  };

  @override
  Widget build(BuildContext context) {
    final horizontal = widget.axis == Axis.horizontal;
    final colors = Theme.of(context).colorScheme;
    final strip = widget.collapsedSize;
    final floating = strip != null && widget.floating;
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = horizontal ? constraints.maxWidth : constraints.maxHeight;
        final limits = _limits = _limitsIn(total);
        final size = (_dragged ?? widget.size ?? widget.initialSize).clamp(
          limits.min,
          limits.max,
        );
        final handleStart = widget.fixedSecond ? total - size - _handle : size;

        final handle = MouseRegion(
          cursor: horizontal
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          // The handle is placed where the pointer is, not moved by each
          // event's delta: deltas of several events in one frame would
          // add to a stale size, and a clamped size would leave the
          // pointer ahead of the handle.
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) =>
                setState(() => _grab = _local(e.position) - handleStart),
            onPointerMove: (e) {
              final grab = _grab;
              if (grab == null) return;
              final start = _local(e.position) - grab;
              setState(
                () => _dragged = widget.fixedSecond
                    ? total - _handle - start
                    : start,
              );
            },
            onPointerUp: (_) => _release(),
            onPointerCancel: (_) => _release(),
            child: SizedBox(
              width: horizontal ? _handle : null,
              height: horizontal ? null : _handle,
              child: Center(
                child: Container(
                  width: horizontal ? 1 : null,
                  height: horizontal ? null : 1,
                  color: _hovered || _grab != null
                      ? colors.primary
                      : colors.outlineVariant,
                ),
              ),
            ),
          ),
        );

        // Everything is placed from the fixed pane's outer edge. A folded
        // pane keeps its size and slides under that edge: the strip left in
        // sight is its edge next to the other pane, and works as the pane
        // does. Keys keep both panes' state as the layout changes.
        Widget place(_Part part, double start, double extent, Widget child) {
          final fromEnd = widget.fixedSecond;
          return Positioned(
            key: ValueKey(part),
            left: !horizontal ? 0 : (fromEnd ? null : start),
            right: !horizontal ? 0 : (fromEnd ? start : null),
            top: horizontal ? 0 : (fromEnd ? null : start),
            bottom: horizontal ? 0 : (fromEnd ? start : null),
            width: horizontal ? extent : null,
            height: horizontal ? null : extent,
            child: child,
          );
        }

        final restStart = strip ?? size + _handle;
        final restExtent = math.max(0.0, total - restStart);
        final (fixed, rest) = widget.fixedSecond
            ? (_second, widget.first)
            : (widget.first, _second);
        final restPart = place(_Part.rest, restStart, restExtent, rest);
        final fixedPart = place(
          _Part.fixed,
          strip == null || floating ? 0 : strip - size,
          size,
          fixed,
        );
        final handlePart = place(
          _Part.handle,
          size,
          _handle,
          // Over the other pane, the handle hides what is under it.
          ColoredBox(
            color: floating ? colors.surface : Colors.transparent,
            child: handle,
          ),
        );
        return Stack(
          children: strip == null
              // Side by side, in the order they are seen.
              ? widget.fixedSecond
                    ? [restPart, handlePart, fixedPart]
                    : [fixedPart, handlePart, restPart]
              : [
                  restPart,
                  if (floating)
                    place(
                      _Part.barrier,
                      restStart,
                      restExtent,
                      ModalBarrier(
                        color: colors.scrim.withValues(alpha: 0.2),
                        onDismiss: widget.onDismissed,
                      ),
                    ),
                  place(
                    _Part.shadow,
                    floating ? size + _handle : strip,
                    _FoldedPaneShadow.depth,
                    _FoldedPaneShadow(
                      axis: widget.axis,
                      fromEnd: widget.fixedSecond,
                    ),
                  ),
                  fixedPart,
                  if (floating) handlePart,
                ],
        );
      },
    );
  }
}

enum _Part { rest, barrier, shadow, fixed, handle }

/// A shadow cast over the other pane by a folded pane's strip, which tells
/// that something is folded away at that edge, or by a floating pane.
class _FoldedPaneShadow extends StatelessWidget {
  const _FoldedPaneShadow({required this.axis, required this.fromEnd});

  /// Logical pixels.
  static const depth = 10.0;

  final Axis axis;

  /// The folded pane is after the other: right of it or below it.
  final bool fromEnd;

  @override
  Widget build(BuildContext context) {
    final shadow = Theme.of(context).colorScheme.shadow;
    final edge = switch ((axis, fromEnd)) {
      (Axis.horizontal, false) => Alignment.centerLeft,
      (Axis.horizontal, true) => Alignment.centerRight,
      (Axis.vertical, false) => Alignment.topCenter,
      (Axis.vertical, true) => Alignment.bottomCenter,
    };
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: edge,
            end: Alignment(-edge.x, -edge.y),
            colors: [
              shadow.withValues(alpha: 0.35),
              shadow.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
