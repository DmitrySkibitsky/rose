import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Two panes with a draggable divider between them.
///
/// One pane ([fixedSecond] picks which) keeps its size in logical pixels
/// when the window resizes; the other takes the rest. Both keep at least
/// their minimum.
class SplitView extends StatefulWidget {
  const SplitView({
    super.key,
    required this.axis,
    required this.first,
    required this.second,
    required this.initialSize,
    this.fixedSecond = false,
    this.minSize = 120,
    this.minRestSize = 120,
  });

  /// [Axis.horizontal]: side by side; [Axis.vertical]: one above the other.
  final Axis axis;
  final Widget first;
  final Widget second;

  /// The second pane keeps its size instead of the first.
  final bool fixedSecond;

  /// Size of the fixed pane until the divider is dragged.
  final double initialSize;

  /// Smallest size of the fixed pane.
  final double minSize;

  /// Smallest size of the other pane.
  final double minRestSize;

  @override
  State<SplitView> createState() => _SplitViewState();
}

class _SplitViewState extends State<SplitView> {
  static const _handle = 6.0;

  late double _size = widget.initialSize;
  bool _hovered = false;

  /// Where in the handle the pointer took it, while dragging.
  double? _grab;

  /// [global] along the axis in this widget's coordinates, which differ
  /// from the screen's under the interface scale.
  double _local(Offset global) {
    final local = (context.findRenderObject()! as RenderBox).globalToLocal(
      global,
    );
    return widget.axis == Axis.horizontal ? local.dx : local.dy;
  }

  @override
  Widget build(BuildContext context) {
    final horizontal = widget.axis == Axis.horizontal;
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = horizontal ? constraints.maxWidth : constraints.maxHeight;
        final max = math.max(
          widget.minSize,
          total - _handle - widget.minRestSize,
        );
        final size = _size.clamp(widget.minSize, max);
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
                () => _size = widget.fixedSecond
                    ? total - _handle - start
                    : start,
              );
            },
            onPointerUp: (_) => setState(() => _grab = null),
            onPointerCancel: (_) => setState(() => _grab = null),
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

        Widget fixed(Widget child) => SizedBox(
          width: horizontal ? size : null,
          height: horizontal ? null : size,
          child: child,
        );
        final children = widget.fixedSecond
            ? [Expanded(child: widget.first), handle, fixed(widget.second)]
            : [fixed(widget.first), handle, Expanded(child: widget.second)];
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
