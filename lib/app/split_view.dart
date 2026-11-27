import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Two panes with a draggable divider between them.
///
/// The first pane keeps its size in logical pixels when the window
/// resizes; the second takes the rest. Both keep at least their minimum.
class SplitView extends StatefulWidget {
  const SplitView({
    super.key,
    required this.axis,
    required this.first,
    required this.second,
    required this.initialFirstSize,
    this.minFirstSize = 120,
    this.minSecondSize = 120,
  });

  /// [Axis.horizontal]: side by side; [Axis.vertical]: one above the other.
  final Axis axis;
  final Widget first;
  final Widget second;
  final double initialFirstSize;
  final double minFirstSize;
  final double minSecondSize;

  @override
  State<SplitView> createState() => _SplitViewState();
}

class _SplitViewState extends State<SplitView> {
  static const _handle = 6.0;

  late double _firstSize = widget.initialFirstSize;
  bool _hovered = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final horizontal = widget.axis == Axis.horizontal;
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final total = horizontal ? constraints.maxWidth : constraints.maxHeight;
        final maxFirst = math.max(
          widget.minFirstSize,
          total - _handle - widget.minSecondSize,
        );
        final first = _firstSize.clamp(widget.minFirstSize, maxFirst);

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
              _firstSize =
                  first + (horizontal ? details.delta.dx : details.delta.dy);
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

        final children = [
          SizedBox(
            width: horizontal ? first : null,
            height: horizontal ? null : first,
            child: widget.first,
          ),
          handle,
          Expanded(child: widget.second),
        ];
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
