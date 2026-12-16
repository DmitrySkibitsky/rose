import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/rose_ui.dart';

import 'pane_sizes.dart';

/// A [SplitLayout] whose fixed pane keeps its size as [pane]'s: saved when
/// a drag ends, and taken by every split view of that pane
/// (`docs/architecture/003-state.md#pane-sizes`).
class const SplitView({
  super.key,
  required final PaneSpec pane,

  /// See [SplitLayout.axis].
  required final Axis axis,
  required final Widget first,
  required final Widget second,

  /// Size of the fixed pane while [pane] has no saved size.
  required final double initialSize,

  /// The second pane keeps its size instead of the first.
  final bool fixedSecond = false,

  /// Smallest size of the fixed pane.
  final double minSize = 120,

  /// Smallest size of the other pane.
  final double minRestSize = 120,

  /// How much of the fixed pane stays in sight while [pane] is hidden
  /// (`paneHiddenProvider`) or folded in a narrow window
  /// ([PaneSpec.foldsBelow]), in logical pixels; null for a pane that can be
  /// neither.
  final double? hiddenSize,

  /// See [SplitLayout.showsLine].
  final bool showsLine = true,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folds = hiddenSize != null && pane.foldsIn(context);
    final hidden = folds || ref.watch(paneHiddenProvider(pane));
    final floating = ref.watch(floatingPaneProvider) == pane;
    final floatingPane = ref.read(floatingPaneProvider.notifier);
    if (floating && !folds && hiddenSize != null) {
      // The window grew: the pane is not to open by itself when it shrinks.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) floatingPane.close();
      });
    }
    return SplitLayout(
      axis: axis,
      first: first,
      second: second,
      fixedSecond: fixedSecond,
      initialSize: initialSize,
      size: ref.watch(paneSizeProvider(pane)),
      onResized: (size) =>
          ref.read(paneSizeProvider(pane).notifier).resize(size),
      minSize: minSize,
      minRestSize: minRestSize,
      collapsedSize: hidden ? hiddenSize : null,
      floating: folds && floating,
      onDismissed: floatingPane.close,
      showsLine: showsLine,
    );
  }
}
