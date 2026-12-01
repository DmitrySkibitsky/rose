import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'profiles.dart';

/// The panes the user resizes with a divider; each keeps its size between
/// sessions (`docs/architecture/003-state.md#pane-sizes`).
enum Pane {
  /// The width of the database explorer left of the tabs.
  explorer,

  /// The height of a console's SQL editor; every console shares it.
  consoleEditor,

  /// The width of the query list in a console's history; every console
  /// shares it.
  consoleHistory,

  /// The height of a table tab's panel over its grid; every table tab
  /// shares it.
  tablePanel,

  /// The height of the result under the editor of a console in a table
  /// tab's panel.
  panelResult,

  /// The width of the settings' category list.
  settingsCategories,

  /// The width of the tab column when the tabs are on the right.
  tabColumn,

  /// The width of the Record and Value panel beside a result's grid;
  /// every result shares it.
  resultSidePanel,

  /// The width of the tree in a structure tab; every one shares it.
  structureTree,

  /// The height of the statements' preview in a structure tab; every one
  /// shares it.
  structurePreview;

  String get _storageKey => 'pane_size.$name';

  String get _hiddenKey => 'pane_hidden.$name';
}

/// Sizes the user gave the panes, in logical pixels; a pane missing from
/// the map was never resized and has its default.
final paneSizesProvider =
    NotifierProvider<PaneSizesNotifier, Map<Pane, double>>(
      PaneSizesNotifier.new,
    );

class PaneSizesNotifier extends Notifier<Map<Pane, double>> {
  @override
  Map<Pane, double> build() {
    final db = ref.watch(appDatabaseProvider);
    return {
      for (final pane in Pane.values)
        pane: ?double.tryParse(db.setting(pane._storageKey) ?? ''),
    };
  }

  void resize(Pane pane, double size) {
    if (state[pane] == size) return;
    ref.read(appDatabaseProvider).setSetting(pane._storageKey, '$size');
    state = {...state, pane: size};
  }
}

/// Panes the user hid with their toggle; a hidden pane leaves a strip with
/// the button that shows it again, and keeps its size for then.
final hiddenPanesProvider = NotifierProvider<HiddenPanesNotifier, Set<Pane>>(
  HiddenPanesNotifier.new,
);

class HiddenPanesNotifier extends Notifier<Set<Pane>> {
  @override
  Set<Pane> build() {
    final db = ref.watch(appDatabaseProvider);
    return {
      for (final pane in Pane.values)
        if (db.setting(pane._hiddenKey) == 'true') pane,
    };
  }

  void toggle(Pane pane) {
    final hidden = !state.contains(pane);
    ref.read(appDatabaseProvider).setSetting(pane._hiddenKey, '$hidden');
    state = hidden ? {...state, pane} : ({...state}..remove(pane));
  }
}
