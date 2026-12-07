import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'panel.dart';

/// Two panes with a draggable divider between them.
///
/// One pane ([fixedSecond] picks which) keeps its size in logical pixels
/// when the window resizes; the other takes the rest. Both keep at least
/// their minimum. Where the size is kept is up to the caller: it passes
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

  /// The largest size of the fixed pane in the last layout, which leaves
  /// the other pane its minimum.
  double _max = double.infinity;

  /// Reports the size shown, after the minimums; the release can come
  /// before the frame that lays out the last move.
  void _release() {
    final dragged = _dragged;
    setState(() => _grab = _dragged = null);
    if (dragged != null) {
      widget.onResized?.call(dragged.clamp(widget.minSize, _max));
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = horizontal ? constraints.maxWidth : constraints.maxHeight;
        final max = _max = math.max(
          widget.minSize,
          total - _handle - widget.minRestSize,
        );
        final size = (_dragged ?? widget.size ?? widget.initialSize).clamp(
          widget.minSize,
          max,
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

        // A folded pane keeps its size and slides under the window's edge:
        // the strip left in sight is its edge next to the other pane, and
        // works as the pane does. Only what is in sight takes the pointer.
        // The tree has the same structure either way, so the pane keeps its
        // state.
        Widget fixed(Widget child) => SizedBox(
          width: horizontal ? strip ?? size : null,
          height: horizontal ? null : strip ?? size,
          child: ClipRect(
            child: OverflowBox(
              alignment: switch ((horizontal, widget.fixedSecond)) {
                (true, false) => Alignment.centerRight,
                (true, true) => Alignment.centerLeft,
                (false, false) => Alignment.bottomCenter,
                (false, true) => Alignment.topCenter,
              },
              minWidth: horizontal ? size : null,
              maxWidth: horizontal ? size : null,
              minHeight: horizontal ? null : size,
              maxHeight: horizontal ? null : size,
              child: child,
            ),
          ),
        );
        Widget rest(Widget child) => Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              if (strip != null)
                _HiddenPaneShadow(
                  axis: widget.axis,
                  fromEnd: widget.fixedSecond,
                ),
            ],
          ),
        );
        final between = strip == null ? handle : const SizedBox.shrink();
        final children = widget.fixedSecond
            ? [rest(widget.first), between, fixed(_second)]
            : [fixed(widget.first), between, rest(_second)];
        return horizontal
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              );
      },
    );
  }
}

/// A shadow cast over the other pane by the strip of a folded pane, which
/// tells that something is folded away at that edge.
class _HiddenPaneShadow extends StatelessWidget {
  const _HiddenPaneShadow({required this.axis, required this.fromEnd});

  static const _depth = 10.0;

  final Axis axis;

  /// The strip is after the pane: right of it or below it.
  final bool fromEnd;

  @override
  Widget build(BuildContext context) {
    final horizontal = axis == Axis.horizontal;
    final shadow = Theme.of(context).colorScheme.shadow;
    final edge = switch ((horizontal, fromEnd)) {
      (true, false) => Alignment.centerLeft,
      (true, true) => Alignment.centerRight,
      (false, false) => Alignment.topCenter,
      (false, true) => Alignment.bottomCenter,
    };
    return IgnorePointer(
      child: Align(
        alignment: edge,
        child: SizedBox(
          width: horizontal ? _depth : double.infinity,
          height: horizontal ? double.infinity : _depth,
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
        ),
      ),
    );
  }
}
