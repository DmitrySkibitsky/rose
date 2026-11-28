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
  bool _dragging = false;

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
        final sign = widget.fixedSecond ? -1 : 1;

        final handle = MouseRegion(
          cursor: horizontal
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) => setState(() => _dragging = true),
            onPanEnd: (_) => setState(() => _dragging = false),
            onPanUpdate: (details) => setState(() {
              _size =
                  size +
                  sign * (horizontal ? details.delta.dx : details.delta.dy);
            }),
            child: SizedBox(
              width: horizontal ? _handle : null,
              height: horizontal ? null : _handle,
              child: Center(
                child: Container(
                  width: horizontal ? 1 : null,
                  height: horizontal ? null : 1,
                  color: _hovered || _dragging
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
