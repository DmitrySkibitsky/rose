import 'dart:async';

import 'package:flutter/widgets.dart';

/// A [ScrollController] whose wheel ticks glide: each tick scrolls with a
/// short animation instead of a jump, so the content and the scrollbar's
/// thumb move smoothly. Every scroll view of the app family takes one
/// (`docs/architecture/004-interface.md#scrolling`).
class GlidingScrollController extends ScrollController {
  GlidingScrollController({
    super.initialScrollOffset,
    super.keepScrollOffset,
    super.debugLabel,
  });

  /// How long a wheel tick scrolls.
  static const duration = Duration(milliseconds: 100);

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => GlidingScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    debugLabel: debugLabel,
  );
}

/// The position of a [GlidingScrollController]. A scrollable calls
/// [pointerScroll] for a wheel tick; a widget that handles the wheel
/// itself calls it too, so that its ticks glide the same way.
class GlidingScrollPosition extends ScrollPositionWithSingleContext {
  GlidingScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    super.initialPixels,
    super.keepScrollOffset,
    super.debugLabel,
  });

  /// Where the running glide goes; null when none runs. Ticks that come
  /// during a glide add to it.
  double? _target;

  @override
  void pointerScroll(double delta) {
    final from = _target ?? pixels;
    final target = (from + delta).clamp(minScrollExtent, maxScrollExtent);
    if (target == from) return;
    _target = target;
    // Completes when the glide ends or another scroll takes over, such as
    // a drag of the thumb.
    unawaited(
      animateTo(
        target,
        duration: GlidingScrollController.duration,
        curve: Curves.easeOutCubic,
      ).whenComplete(() {
        if (_target == target) _target = null;
      }),
    );
  }
}

/// Owns a [GlidingScrollController] for a scroll view whose widget keeps
/// no state of its own.
class GlidingScroll extends StatefulWidget {
  const GlidingScroll({super.key, required this.builder});

  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<GlidingScroll> createState() => _GlidingScrollState();
}

class _GlidingScrollState extends State<GlidingScroll> {
  final _controller = GlidingScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
