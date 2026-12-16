import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import 'app_spec.dart';
import 'app_version.dart';
import 'window_geometry.dart';

/// Whether the app draws the window's title bar ([WindowControls.ownTitleBar]);
/// `main` overrides it with the runner's answer.
final ownTitleBarProvider = Provider<bool>((ref) => false);

/// The app's [TitleBar]: its mark and name, and the window's buttons where
/// the app draws the title bar.
class const ShellTitleBar({
  super.key,

  /// The app's icon, shown before its name; null for none.
  final Widget? icon,

  /// Buttons right after the app's name, such as the settings'.
  final List<Widget> start = const [],
  final Widget? center,
  final List<Widget> trailing = const [],
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = ref.watch(ownTitleBarProvider);
    return TitleBar(
      leading: Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          _AppMark(icon: icon),
          ...start,
        ],
      ),
      center: center,
      trailing: trailing,
      onMove: own ? WindowControls.startMove : null,
      onDoubleTap: own ? WindowControls.toggleMaximize : null,
      windowButtons: own
          ? ValueListenableBuilder(
              valueListenable: WindowControls.maximized,
              builder: (_, maximized, _) => WindowButtons(
                maximized: maximized,
                onMinimize: WindowControls.minimize,
                onToggleMaximize: WindowControls.toggleMaximize,
                onClose: WindowControls.close,
              ),
            )
          : null,
    );
  }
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
