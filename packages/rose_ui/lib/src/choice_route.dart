import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'choice_menu.dart' show ChoiceMetrics;
import 'app_theme.dart';

/// Where a popup list opens from: the widget of [context], or [position],
/// a pointer position on the screen. In the overlay's coordinates: the
/// interface scale sits between the screen and the navigator.
Rect choiceAnchor(BuildContext context, {Offset? position}) {
  final overlay =
      Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
  if (position != null) return overlay.globalToLocal(position) & Size.zero;
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
}

/// A popup list under or over [anchor], in the overlay's coordinates: as
/// high as the room on the side with more of it, up to
/// [ChoiceMetrics.maxHeight]; [builder] gets that height.
class ChoiceRoute<R>({
  required final Rect anchor,
  required final bool alignEnd,
  @override required final String barrierLabel,
  required final Widget Function(BuildContext context, double room) builder,
}) extends PopupRoute<R> {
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
        delegate: _Placement(
          anchor,
          gap: gap,
          downwards: downwards,
          alignEnd: alignEnd,
        ),
        child: builder(context, math.min(max, downwards ? below : above)),
      );
    },
  );
}

/// Under [anchor] or over it, starting at its left edge (ending at its right
/// edge with [alignEnd]), moved as far as the list would leave the screen.
class _Placement(
  final Rect anchor, {
  required final double gap,
  required final bool downwards,
  required final bool alignEnd,
}) extends SingleChildLayoutDelegate {
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final left = math.max(
      0.0,
      math.min(
        alignEnd ? anchor.right - child.width : anchor.left,
        size.width - child.width - gap,
      ),
    );
    final top = downwards
        ? anchor.bottom + gap
        : anchor.top - gap - child.height;
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_Placement old) =>
      old.anchor != anchor ||
      old.gap != gap ||
      old.downwards != downwards ||
      old.alignEnd != alignEnd;
}
