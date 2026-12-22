# App state

Part of the [architecture notes](README.md).

## State: Riverpod

The app state lives in Riverpod providers.

- Resources form a dependency graph: profile → connection → catalog → table data. Providers with
  `family` model it directly (`catalogProvider(connectionId)`), `AsyncValue` covers loading and
  errors, and auto-dispose closes a connection nobody uses any more.
- Notifiers hold behaviour (`QueryTabNotifier.run()`); widgets only `ref.watch` and call methods.
- Providers are written by hand, without code generation, until the boilerplate becomes a
  problem; adding `riverpod_generator` later is a mechanical change.
- `core`, `drivers` and `grid` never import Riverpod. The grid takes its data and controllers
  as constructor arguments, as it does now.
- Tests override providers (`ProviderContainer(overrides: …)`) with fakes instead of mocking
  drivers.

As built in M3 (`lib/state/`):

| Provider | Holds |
|----------|-------|
| `appDatabaseProvider` | the local app database; `main` overrides it and the shell's `shellDatabaseProvider` with `databaseOverrides` |
| `profilesProvider` | saved data sources, in the order the user drags them into; a new one last |
| `shellSettingsProvider` (shell), `dbSettingsProvider` | the family's settings: interface language, theme, the light and dark colour schemes, the high-contrast mode, the interface's font family and size, interface scale, tab placement, keymap; rosebase's: the font families of the grid and the SQL editor, the data views' font size, row height, page size |
| `workspaceProvider` | open tabs (consoles, table data, table structure, the settings) and the active one |
| `queryTabProvider(tabId)` | a tab's connection and the result of its last query |
| `connectionOpenerProvider` | how a profile becomes a connection (faked in tests); asks about an unknown SSH host key and tries again |
| `hostKeyQuestionsProvider` | SSH host keys waiting for the user to trust them ([SSH tunnels](002-drivers.md#ssh-tunnels)) |
| `schemaConnectionProvider(profileId)` | a connection only for reading the schema |
| `schemaObjectsProvider`, `tableDetailsProvider` | the tree's tables, views, routines, columns, indexes |
| `tableStructureProvider` | a table's keys and foreign keys, for the table toolbar's column list |
| `schemaIndexProvider` | the objects and columns read so far, per data source: what the global search finds without reading ([Global search](004-interface.md#global-search)) |
| `columnRequestProvider`, `settingsSearchProvider` | a column a table tab is to go to once its rows are there, and a search the settings are to show: what the global search opens |
| `schemaRefreshProvider` | asks for a profile, a schema or a table to be read again: Refresh in the tree, and a console that ran CREATE, ALTER, DROP or RENAME (again at the COMMIT that follows) |
| `tableEditorProvider(key)` | a table tab's pending changes and transaction mode |
| `structureEditorProvider(tabId)` | a structure tab's table as read and as edited, and the statements between them ([Editing structure](005-editing.md#editing-structure)) |
| `paneSizeProvider(pane)` | the size the user dragged a pane to ([Pane sizes](#pane-sizes)) |
| `floatingPaneProvider` | the pane shown over its neighbour in a narrow window, not saved ([Pane sizes](#pane-sizes)) |
| `sessionWriterProvider` | writes of what changes often, waiting to be saved ([Session](#session)) |
| `treeSessionProvider` | the tree's open nodes, selection and scroll of the last session |
| `privacyPolicyProvider` | the bundled privacy policy, parsed ([Privacy policy](007-diagnostics.md#privacy-policy)) |
| `linkOpenerProvider`, `folderOpenerProvider` (shell) | how a link opens in the desktop's browser and a folder in its file manager (faked in tests) |
| `updatesProvider`, `installKindProvider`, `releaseFetcherProvider` (shell) | what the checks for updates found, how the app was installed, and how the releases are read (faked in tests) ([Updates](006-app-family.md#updates)) |
| `settingsTransferProvider`, `settingsImportsProvider` (shell) | the settings as a file and their import, which keeps what it replaced; a count of imports that the settings' notifiers watch to read the database again ([Settings files](#settings-files)) |
| `updateInstallProvider`, `updateInstallerProvider` (shell) | where the installation of a release is, and how a release is put in place of the running app (faked in tests) ([Updates](006-app-family.md#updates)) |
| `appLogProvider`, `systemDescriptionProvider` (shell), `logTextProvider` | the log `main` opened, the system as a problem report names it, and the log's text ([Report a problem](007-diagnostics.md#report-a-problem)) |

What a tab owns (its query tabs, its table editor, the edits and requests waiting for it) lives
until the tab closes, not while a widget watches it: a hidden or not yet shown tab watches
nothing. These providers auto-dispose and keep themselves alive with `ref.keepWhileTabOpen`
(`lib/state/tab_lifetime.dart`); closing the tab releases them, which closes their
connections. Invalidating a provider without auto-dispose would not do: one nobody listens to
keeps its subscriptions, and through them the schema connection, until it is read again.
Schema providers auto-dispose when their branch of the tree collapses.

## Tabs

Tabs sit in a column on the right (the default) or in a row on top (a setting). The row
scrolls with the mouse wheel, brings the active tab into view and ends in a button for a new
console and a menu of every tab, which tabs that do not fit pass under; it builds every tile,
so any tab can be scrolled to. The column has no band over it: its search field, with the keys
that reach the tabs, is its top row, level with the tree's. A run of tabs of one data source is
titled (unless **Group tabs by data source** is off) with its colour's bar and its name
(`SourceLabel`, which a table tab's heading over its toolbar shows too, before the table's name
and an icon in the source's colour), its tabs' icons and titles set in under it while each tile
still starts at the column's edge, where the active one joins the content
(a secondary click on it opens the data source's menu of the tree, asked through
`sourceMenuRequestProvider`), a title too long for the column is cut in its middle (tables named alike
differ at their ends), and a table tab with changes not submitted shows a dot. The settings button is in the window's title bar. The column is as wide as the explorer until the user resizes it, then keeps the width
the user gives it ([Pane sizes](#pane-sizes)); the tabs' titles never set it, which would make
it jump as tabs open and close. Titles longer than it are cut and show in full in a tooltip.
A table tab names its schema only when its data source shows more than one
(`showsSeveralSchemasProvider`): with one database picked, the name alone is unambiguous.
The tab list takes the keyboard on a click like the tree: arrows switch tabs, typing searches
the titles (`packages/rose_ui/lib/src/speed_search.dart`, shared with the tree), Enter hands the
keyboard to the content. The column's tabs, like the tree, have a search field over them,
always shown; it shows the same search, and Up, Down, Enter and Escape work in it as in the
list, which a press on does not end the search. While they search, the column shows only the matching tabs and the tree only the matching
rows among those loaded, with the nodes they are in; rows that stick at the top of the tree
join its field, which loses its bottom corners;
a tab dragged among them takes the place of the one it is dropped on. A search ends when the
keyboard leaves the tabs. The tabs' content sits under a `GlobalKey`, so switching the placement moves it with its state
(an editor's text, a fetched result) instead of rebuilding it; each tab's content has one too,
so a tab keeps its state when it changes place.
Dragging a tab moves it, in the row and in the column: the tab becomes active, a copy of it
follows the pointer above the others, the tabs in between step aside, and the move happens on
release. A drag starts only after 6 pixels, so a click that shakes a little still activates or
closes a tab. Dragging a data source's title in the column moves the run of tabs under it the same
way (`WorkspaceNotifier.moveAll`), without switching tabs; it passes the other runs whole, so it
never lands inside one.

A tab's context menu closes it, the others, all or those after it, copies its table's name (a
console's data source name), pins or unpins it (on a pinned tab, also unpins all), reopens
the last closed tab and exports its rows; the groups are separated by lines. A tab that pinning
or unpinning moves flashes where it went (`MoveFlash`, as moved grid columns do), without the
list scrolling to it. Pinned tabs come first and are saved with the session; a pinned
tab shows an unpin button instead of the close button, a middle click does not close it, and
closing several tabs at once leaves it open. A tab moves only among its group: pinning puts
it after the other pinned tabs, unpinning right after those that stay pinned, which is where
it already is when it was the last of them. The pinned tabs stay at the start of the row (or
the top of the column) while the others scroll: they are a line of their own before the
scrolling one, taking at most `_PinnedSplit.maxShare` of the length and scrolling on their own
beyond it. While the others are scrolled, a line along their start edge shows it, as under a
tree's stuck rows. `WorkspaceNotifier` keeps the last
`closedLimit` closed tabs of the session with their console text and table filter, which go
with the tab's session row: reopening puts a tab back where it was, or shows its table (or
the settings) if that was opened again meanwhile, and skips one whose data source is gone.

## Session

The app opens as it was closed: the same tabs in the same order, the same one active, each
console with its text and selection, each table tab with its WHERE and ORDER BY, and the
database tree with the same nodes open, the same one selected and scrolled to the same place.

- The tabs are saved in the app database (`session_tabs`, the active one in the settings as
  `session.active_tab`) on every change of the tab list, by `WorkspaceNotifier`; a tab keeps its
  id, so a console's text stays with its row. Tabs of a data source removed since are dropped.
  A table's query console keeps its table (`queryConsole`). A table tab's panel and what it
  showed are not kept.
- A console's text and selection, and the tree's state (`session.tree`, JSON) change on every
  key or scroll step, so they go through `SessionWriter` (`packages/rose_shell/lib/src/session.dart`):
  written once they rest for 500 ms, and at once when the window is closed (`AppLifecycleListener.onExitRequested`, which the
  Linux embedder calls on the window's `delete-event`) and when a console's tab closes.
- A saved console never starts with the example query, even when its saved text is empty.
- A console on a SQL file (`sqlFile`, the path in `table_name`) reads the file when it is built.
  Its text goes into the session only while it differs from the file's
  (`unsavedFilesProvider`), so moving the caret in a large file writes nothing, and a draft the
  file has caught up with is dropped. Saving writes the file and forgets the draft; closing a
  tab with changes not saved asks first, for every way of closing tabs (`closeTabs`).
- A table tab keeps the WHERE and ORDER BY it last applied (`QueryTabNotifier.setFilter`), not
  text typed and never applied: the tab opens showing the rows it showed, and a half-written
  condition does not fail the first query.
- Restored tabs connect when they are first shown, not on start: ten tabs left open on servers
  would otherwise open ten connections at once and query every table tab's table. Results are
  not saved: a table tab reads its first page again, a console shows no result until it runs.
- The tree's scroll is saved as the node at the top of the list and how far the list was
  scrolled past it, with the pixel offset for when the node is gone. Open nodes load one level
  at a time, so the tree scrolls to it again on every frame until nothing above the node is
  loading and the list is long enough; a click, the wheel or a key in the tree stops that.
  Restoring open nodes opens the schema connections of their data sources on start.
- A start-up argument naming a data source with a console left open shows that console instead
  of opening another, so a launcher that always passes the same file does not pile them up.

## Pane sizes

Every block the user can resize keeps its size between sessions, the main window included.
Inside the window these are the panes split by a draggable divider (`SplitView`,
`packages/rose_shell/lib/src/split_view.dart`): the explorer's width, the console editor's height, the settings'
category list and the tab column on the right.

- Each such pane is a value of `Pane` (`lib/state/pane_sizes.dart`, an enum implementing the
  shell's `PaneSpec`), and `SplitView` requires
  one, so a new divider cannot be added without a saved size. A new resizable block of another
  kind follows the same rule: a `Pane` value, its size in `paneSizeProvider`.
- The size is saved in the app database's settings (`pane_size.<name>`, logical pixels) when a
  drag ends, not on every move. What is saved is the size shown, after the minimums.
- A pane that was never resized has its default from the call site. The minimums still apply
  to a saved size, so a size saved in a larger window fits a smaller one without being
  overwritten.
- A pane shown in several places at once shares one size: every console's editor takes the
  height dragged in any of them.
- The explorer and the tab column never squeeze a tab's content below its least width
  (`WorkspaceTabs.contentMinWidth`): the width at which a table's toolbar keeps its actions up
  to Submit in sight. The explorer's split counts the tab column at its own least, and the
  column's split gives way to the content.
- The explorer and the tab column are always in sight: neither hides nor folds. The window
  is never narrower than the app's `AppSpec.minimumWindowSize` (rosebase's holds the explorer,
  a tab's content and the tab column at their least), kept by the runner at the interface
  scale (`WindowMinimumSize`).
- In a window too narrow for them, the settings' categories fold to a strip by themselves:
  below their `PaneSpec.foldsBelow`, a width of the window in scaled logical pixels. The strip's
  toggle (`PaneToggle`, `lib/app/pane_toggle.dart`) shows them over the page, which keeps its
  size (`floatingPaneProvider`); a press beside them, Escape or choosing a category closes
  them. Nothing of this is saved.
- Without room for both minimums, the two panes of a split share what there is in proportion
  to them.

The main window keeps its size, position and maximized state the same way
(`packages/rose_shell/lib/src/window_geometry.dart`, and `window_geometry.cc` in the shell's Linux
plugin, `packages/rose_shell/linux/`):

- Before `runApp`, the app hands the saved geometry to the plugin through `WindowApi.restore`. The
  window is shown only on the first frame (`my_application.cc`), so it opens in place. The grid
  lab and the benchmarks skip this and keep the default 1280×720, so their reports compare.
- The plugin reports a change (`WindowEvents.changed`) once the window has rested for 300 ms, and at once when the
  window is maximized or restored (the title bar's button shows it) or closed; the app saves it in the settings (`window_x`, `window_y`, `window_width`,
  `window_height`, `window_maximized`), in the desktop's window coordinates.
- While the desktop places the window (maximized, tiled, full screen), only the maximized flag
  is reported: the last size of its own stays saved to restore when the window is restored.
- A saved position is used only when at least 100×50 of the window falls on a monitor's work
  area, so a window saved on a monitor that is gone does not open out of reach.
- The window cannot be made smaller than `WindowGeometry.minimumSize`, the smallest size the
  layouts are tested at, times the interface scale; `ShellApp` sends it again when the scale
  changes.
- The desktop has the last word: a tiling compositor (niri, for one) gives the window its
  column's size whatever is restored, and Wayland tells no window its position.

## Settings

The settings open in a tab (`SettingsTab`, at most one; Ctrl+Alt+S or the gear in the title bar):
the categories on the left with a search field over them, each with how many of its settings
differ from their defaults, and a button that resets them all after asking; on the right, in a
column, the chosen category's title, what it holds, and its settings in one frame. A setting
that differs from its default says so in a chip beside its title, which gives the default
back (`SettingEntry.changed` and `reset`); the colour schemes are cards with a sample of their
colours. Folded in a narrow window, the categories leave a strip with their icons.
A setting that does not apply now (`SettingEntry.disabledBecause`, such as grouping the tabs
by data source while they are on top) is shown off, with the reason under its text.
Every change applies and is saved at once. Each setting is a `SettingEntry` in
`lib/features/settings/settings_catalog.dart`: its category, title, description, the values its
control offers and keywords it never shows, all in the interface language. A search keeps the
settings in which every word occurs in any of those (or in the category's name), in the
interface language or in English, hides the categories left without one and marks the words
in titles and descriptions; a new setting is an entry there.

Two categories hold no settings but what the app tells of itself, as entries with a button, so
that the search finds them like any setting and the app needs no Help menu: **Privacy** (the
policy, [Privacy policy](007-diagnostics.md#privacy-policy)) and **About** (the version and
build, copied with the system's for a problem report by `AppVersion.describe`; the changelog and
the issues on GitHub, `AppLink` in `lib/app/branding.dart`; a problem report, [Report a problem](007-diagnostics.md#report-a-problem); the licences of the app and its
packages on Flutter's `LicensePage`; the policy again).

### Settings files

**Backup, Settings file** saves the settings and the keymap to a JSON file and takes them from
one (`packages/rose_shell/lib/src/settings_transfer.dart`, `lib/features/settings/settings_file.dart`):

```json
{"format": 1, "app": "Rosebase", "appVersion": "0.6.0", "settings": {"theme": "dark", "keymap": {}, ...}}
```

- **What travels is listed**, never the whole settings table: it also holds the window's place,
  the pane sizes, the session and the tree's open nodes, which name schemas and tables. Each
  setting is a value of an enum implementing `PortableSetting` (the shell's `ShellSetting`,
  rosebase's `DbSetting`), with its key in the table; the app names its own in
  `AppSpec.settings`. The file carries every listed setting, JSON ones (the keymap) as JSON.
- **Settings are compared as the app reads them.** Each group of settings (`PortableSettings`)
  normalizes what it is given: it reads the settings as its notifier does (`ShellSettings.read`,
  `DbSettings.read`) and writes them back as it stores them (`toStored`). A missing value, a
  default written as text or a value of the wrong type all become what the app would use, so an
  import lists only the settings it really changes, and writes only values the app reads.
- **Versions.** `format` is raised by a change an older app would read wrong, with a step that
  lifts the older format. A file of a newer format is refused, naming the version that wrote
  it; a file of another app is refused too.
- **An import** shows the settings it changes in a `ConfirmDialog`, keeps the settings it
  replaces in the table as a settings file, and bumps `settingsImportsProvider`, which the
  settings' notifiers watch to read the table again. **Undo the import** writes the kept file
  back; the next import replaces it.

### Settings backup to a gist

**Backup, GitHub Gist** saves the same settings file to a secret gist of the user's GitHub
account and restores it, such as on another computer (`lib/state/gist_backup.dart`,
`lib/storage/github.dart`).

- **Signing in** is GitHub's device flow with the OAuth app of `ROSEBASE_GITHUB_CLIENT_ID`
  ([build values](../development.md#build-values)): the app shows a code, the user enters it on
  GitHub, the app asks every few seconds until it is let in. It asks for the `gist` scope only,
  and needs no client secret, which a desktop app could not keep.
- **The token** goes to the keyring; the settings table keeps only the account's name and the
  gist's id. A token GitHub refuses signs the app out. Signing out forgets both; the gist stays.
- **The gist** is found by its file, `rosebase-settings.json`: another computer finds the one
  this one created. A secret gist is not listed or searched but readable by anyone with its
  link, which the file's contents allow: no data source, password or history.
- **Restoring** goes through the import of a settings file: the changes are shown, and the
  settings it replaces are kept to go back to.

The light and the dark theme each have a colour scheme of their own; each picker offers only
the schemes of its brightness. A scheme (`ColorTheme`, `packages/rose_ui/lib/src/color_themes.dart`) is a
`Palette` of a few colours from the scheme's published palette: background, panels, text,
muted text, borders, accent, selection, error and eight syntax colours. `appTheme`
(`packages/rose_ui/lib/src/app_theme.dart`) derives the Material `ColorScheme` from it (the surface ladder is
mixed from the background, the panel and the text; roles a palette does not name come from a
scheme seeded with the accent) and hands the syntax colours to the SQL editor as the
`CodeColors` theme extension. The grid takes its colours from the `ColorScheme`, so it needs
nothing of its own. A new scheme is a new value of the enum.

The **High contrast** switch, on by default, applies to whichever schemes are picked, instead
of being a scheme of its own: `Palette.contrasted` keeps the background and the panel and moves every
colour drawn on them away from them in lightness, with its hue, until it reaches a WCAG
contrast ratio against both: 12:1 for text, 7:1 for muted text, syntax colours and errors,
4.5:1 for comments and the accent, 3:1 for borders. A colour that already has it stays, so the
High Contrast schemes barely change. Where a mid-grey panel makes a ratio unreachable, the
colour ends at black or white.
