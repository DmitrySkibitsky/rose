import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import 'app_spec.dart';
import 'app_version.dart';
import 'messages.g.dart';
import 'settings.dart';
import 'window_geometry.dart';

/// Whether the app draws the window's title bar ([WindowControls.ownTitleBar]);
/// `main` overrides it with the runner's answer.
final ownTitleBarProvider = Provider<bool>((ref) => false);

/// The app's [TitleBar]: its mark and name, and the window's buttons where
/// the app draws the title bar. On macOS the desktop's buttons stay, over
/// the bar's start; on Windows the bar's top edge resizes the window.
class const ShellTitleBar({
  super.key,

  /// The app's icon, shown before its name; null for none.
  final Widget? icon,

  /// Buttons right after the app's name, such as the settings'.
  final List<Widget> start = const [],
  final Widget? center,
  final List<Widget> trailing = const [],
}) extends ConsumerWidget {
  /// The room macOS' window buttons take at the bar's start, in points.
  static const macButtonsWidth = 62.0;

  /// How far into the bar its top edge resizes the window on Windows, in
  /// points, and how wide its corners are.
  static const resizeEdge = 5.0;
  static const resizeCorner = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(ownTitleBarProvider);
    final platform = own ? defaultTargetPlatform : null;
    // The interface scale magnifies the bar; the desktop's sizes do not grow
    // with it.
    final scale = ref.watch(shellSettingsProvider.select((s) => s.uiScale));
    final shown = ref.watch(
      shellSettingsProvider.select((s) => s.windowButtons),
    );
    final bar = TitleBar(
      leading: Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          if (platform == .macOS) SizedBox(width: macButtonsWidth / scale),
          _AppMark(icon: icon),
          ...start,
        ],
      ),
      center: center,
      trailing: trailing,
      onMove: own ? WindowControls.startMove : null,
      onDoubleTap: own ? WindowControls.doubleClickTitleBar : null,
      windowButtons: own && platform != .macOS && shown.isNotEmpty
          ? ValueListenableBuilder(
              valueListenable: WindowControls.maximized,
              builder: (_, maximized, _) => WindowButtons(
                maximized: maximized,
                onMinimize: WindowControls.minimize,
                onToggleMaximize: WindowControls.toggleMaximize,
                onClose: WindowControls.close,
                shown: shown,
              ),
            )
          : null,
    );
    return switch (platform) {
      .macOS => _MacButtonsPlace(
        height: (UiFont.of(context).scale(TitleBar.height) + 1) * scale,
        child: bar,
      ),
      .windows => Stack(
        children: [
          bar,
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            child: _ResizeEdge(scale: scale),
          ),
        ],
      ),
      _ => bar,
    };
  }
}

/// Tells macOS how high the app's title bar is, in points, so that the
/// window's buttons sit in its middle.
class const _MacButtonsPlace({
  required final double height,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_MacButtonsPlace> createState() => _MacButtonsPlaceState();
}

class _MacButtonsPlaceState() extends State<_MacButtonsPlace> {
  @override
  void initState() {
    super.initState();
    WindowControls.setTitleBarHeight(widget.height);
  }

  @override
  void didUpdateWidget(_MacButtonsPlace old) {
    super.didUpdateWidget(old);
    if (old.height != widget.height) {
      WindowControls.setTitleBarHeight(widget.height);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The top edge of a window whose title bar is the app's on Windows: the
/// pointer resizes the window from it, as from the frame's other edges.
/// Gone while the window is maximized.
class const _ResizeEdge({required final double scale}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: WindowControls.maximized,
    builder: (context, maximized, _) {
      if (maximized) return const SizedBox.shrink();
      Widget part(WindowEdge edge, MouseCursor cursor) => MouseRegion(
        cursor: cursor,
        child: GestureDetector(
          behavior: .opaque,
          onPanStart: (_) => WindowControls.startResize(edge),
        ),
      );
      final corner = ShellTitleBar.resizeCorner / scale;
      return SizedBox(
        height: ShellTitleBar.resizeEdge / scale,
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            SizedBox(
              width: corner,
              child: part(.topLeft, SystemMouseCursors.resizeUpLeft),
            ),
            Expanded(child: part(.top, SystemMouseCursors.resizeUp)),
            SizedBox(
              width: corner,
              child: part(.topRight, SystemMouseCursors.resizeUpRight),
            ),
          ],
        ),
      );
    },
  );
}

/// The app's icon, name and release stage, with its version in a tooltip.
class const _AppMark({final Widget? icon}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(appSpecProvider).name;
    final version = ref.watch(appVersionProvider);
    final shades = Shades.of(context);
    final font = UiFont.of(context);
    final text = Theme.of(context).textTheme;
    return Tooltip(
      message: '$name ${version.version}',
      child: Row(
        mainAxisSize: .min,
        children: [
          if (icon case final icon?) ...[
            SizedBox.square(dimension: font.scale(20), child: icon),
            const SizedBox(width: 8),
          ],
          Text(
            name,
            style: text.bodyMedium?.copyWith(
              fontWeight: .w600,
              color: shades.text,
            ),
          ),
          if (version.channel.label case final stage?) ...[
            const SizedBox(width: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: shades.hover,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                child: Text(
                  stage,
                  style: text.bodySmall?.copyWith(color: shades.secondary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
