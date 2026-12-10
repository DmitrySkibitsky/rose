import 'package:rose_shell/rose_shell.dart';

export 'package:rose_shell/rose_shell.dart'
    show
        FloatingPaneNotifier,
        PaneFolding,
        PaneHiddenNotifier,
        PaneSizeNotifier,
        PaneSpec,
        floatingPaneProvider,
        paneHiddenProvider,
        paneSizeProvider;

/// Rosebase's panes ([PaneSpec]).
enum Pane({@override final double? foldsBelow}) implements PaneSpec {
  /// The width of the database explorer left of the tabs.
  explorer(foldsBelow: 900),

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
  settingsCategories(foldsBelow: 1080),

  /// The width of the tab column when the tabs are on the right. It folds
  /// while the content still has about 560 pixels beside a column
  /// [explorerWidth] wide and the folded explorer's strip.
  tabColumn(foldsBelow: 880),

  /// The width of the Record and Value panel beside a result's grid;
  /// every result shares it.
  resultSidePanel,

  /// The width of the tree in a structure tab; every one shares it.
  structureTree,

  /// The height of the statements' preview in a structure tab; every one
  /// shares it.
  structurePreview;

  /// The explorer's width until the user resizes it, and the tab column's
  /// until the user resizes that, in logical pixels.
  static const explorerWidth = 280.0;
}
