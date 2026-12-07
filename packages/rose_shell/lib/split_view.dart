import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_ui/split_layout.dart';

import 'pane_sizes.dart';

/// A [SplitLayout] whose fixed pane keeps its size as [pane]'s: saved when
/// a drag ends, and taken by every split view of that pane
/// (`docs/architecture/003-state.md#pane-sizes`).
class SplitView extends ConsumerWidget {
  const SplitView({
    super.key,
    required this.pane,
    required this.axis,
    required this.first,
    required this.second,
    required this.initialSize,
    this.fixedSecond = false,
    this.minSize = 120,
    this.minRestSize = 120,
    this.hiddenSize,
  });

  final PaneSpec pane;

  /// See [SplitLayout.axis].
  final Axis axis;
  final Widget first;
  final Widget second;

  /// The second pane keeps its size instead of the first.
  final bool fixedSecond;

  /// Size of the fixed pane while [pane] has no saved size.
  final double initialSize;

  /// Smallest size of the fixed pane.
  final double minSize;

  /// Smallest size of the other pane.
  final double minRestSize;

  /// How much of the fixed pane stays in sight while [pane] is hidden
  /// (`paneHiddenProvider`) or folded in a narrow window
  /// ([PaneSpec.foldsBelow]), in logical pixels; null for a pane that can be
  /// neither.
  final double? hiddenSize;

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
    );
  }
}
