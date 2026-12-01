import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shell_database.dart';

/// A pane the user resizes with a divider; it keeps its size between
/// sessions (`docs/architecture/003-state.md#pane-sizes`). Each app lists
/// its panes as an enum that implements this; the name keys the saved
/// size, so names are unique within an app.
abstract interface class PaneSpec implements Enum {}

/// The size the user gave [PaneSpec], in logical pixels; null while it was
/// never resized and has its default.
final paneSizeProvider =
    NotifierProvider.family<PaneSizeNotifier, double?, PaneSpec>(
      PaneSizeNotifier.new,
    );

class PaneSizeNotifier extends Notifier<double?> {
  PaneSizeNotifier(this.pane);

  final PaneSpec pane;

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

class PaneHiddenNotifier extends Notifier<bool> {
  PaneHiddenNotifier(this.pane);

  final PaneSpec pane;

  String get _key => 'pane_hidden.${pane.name}';

  @override
  bool build() => ref.watch(shellDatabaseProvider).setting(_key) == 'true';

  void toggle() {
    ref.read(shellDatabaseProvider).setSetting(_key, '${!state}');
    state = !state;
  }
}
