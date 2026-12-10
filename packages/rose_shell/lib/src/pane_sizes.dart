import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shell_database.dart';

/// A pane the user resizes with a divider; it keeps its size between
/// sessions (`docs/architecture/003-state.md#pane-sizes`). Each app lists
/// its panes as an enum that implements this; the name keys the saved
/// size, so names are unique within an app.
abstract interface class PaneSpec() implements Enum {
  /// The window's width, in logical pixels, below which the pane folds away
  /// and is shown over its neighbour; null for a pane that never does.
  double? get foldsBelow;
}

/// The size the user gave [PaneSpec], in logical pixels; null while it was
/// never resized and has its default.
final paneSizeProvider =
    NotifierProvider.family<PaneSizeNotifier, double?, PaneSpec>(
      PaneSizeNotifier.new,
    );

class PaneSizeNotifier(final PaneSpec pane) extends Notifier<double?> {
  String get _key => 'pane_size.${pane.name}';

  @override
  double? build() =>
      double.tryParse(ref.watch(shellDatabaseProvider).setting(_key) ?? '');

  void resize(double size) {
    if (state == size) return;
    ref.read(shellDatabaseProvider).setSetting(_key, '$size');
    state = size;
  }
}

/// Whether the user hid [PaneSpec] with its toggle; a hidden pane leaves a
/// strip with the button that shows it again, and keeps its size for then.
final paneHiddenProvider =
    NotifierProvider.family<PaneHiddenNotifier, bool, PaneSpec>(
      PaneHiddenNotifier.new,
    );

class PaneHiddenNotifier(final PaneSpec pane) extends Notifier<bool> {
  String get _key => 'pane_hidden.${pane.name}';

  @override
  bool build() => ref.watch(shellDatabaseProvider).setting(_key) == 'true';

  void toggle() {
    ref.read(shellDatabaseProvider).setSetting(_key, '${!state}');
    state = !state;
  }
}

/// The pane shown over its neighbour in a window too narrow for both, one
/// at a time; null while none is. Not saved: it is open only for the moment.
final floatingPaneProvider = NotifierProvider<FloatingPaneNotifier, PaneSpec?>(
  FloatingPaneNotifier.new,
);

class FloatingPaneNotifier() extends Notifier<PaneSpec?> {
  @override
  PaneSpec? build() => null;

  void toggle(PaneSpec pane) => state = state == pane ? null : pane;

  void close() => state = null;
}

extension PaneFolding on PaneSpec {
  /// Whether the window is too narrow for the pane to stand beside its
  /// neighbour.
  bool foldsIn(BuildContext context) => switch (foldsBelow) {
    final width? => MediaQuery.sizeOf(context).width < width,
    null => false,
  };

  /// Whether the pane is in sight whole, beside its neighbour or over it.
  bool watchShown(BuildContext context, WidgetRef ref) => foldsIn(context)
      ? ref.watch(floatingPaneProvider) == this
      : !ref.watch(paneHiddenProvider(this));

  /// [watchShown] without watching: for code that acts on a command.
  bool isShown(BuildContext context, WidgetRef ref) => foldsIn(context)
      ? ref.read(floatingPaneProvider) == this
      : !ref.read(paneHiddenProvider(this));

  /// Shows or hides the pane. In a narrow window this leaves the saved
  /// choice for wider ones as it is.
  void toggle(BuildContext context, WidgetRef ref) => foldsIn(context)
      ? ref.read(floatingPaneProvider.notifier).toggle(this)
      : ref.read(paneHiddenProvider(this).notifier).toggle();
}
