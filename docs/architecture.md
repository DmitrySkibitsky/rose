# Architecture

Decisions that shape the code, with the reason for each. The rules that follow from these
decisions are in [CONTRIBUTING.md](../CONTRIBUTING.md).

## UI/UX reference: DataGrip

DataGrip is the reference for how the app looks and behaves. Where a choice is a matter of taste
(keyboard shortcuts, selection, copy formats, how NULL looks, panels and their layout), do what
DataGrip does, so its users feel at home. A deliberate deviation is listed here with the reason.

Deviations: none yet.

## Layers

```
features (UI)  ──►  state (Riverpod)  ──►  drivers  ──►  core
      │                                                    ▲
      └──────────────►  grid  ─────────────────────────────┘
```

Dependencies point one way only.

| Layer      | Contents                                                        | May import |
|------------|-----------------------------------------------------------------|------------|
| `core`     | `TableData`, column vectors, value types, result chunks         | Dart only |
| `drivers`  | the driver interface, SQL dialects, SQLite, PostgreSQL and MariaDB drivers | `core`, Dart only |
| `l10n`     | the interface's strings, generated from the ARB files            | Flutter |
| `grid`     | the data grid render object and its text rendering               | `core`, `l10n`, Flutter |
| `state`    | Riverpod providers and notifiers                                 | `core`, `drivers` |
| `features` | screens and panels: connections, schema tree, editor, results    | everything above |

`core` and `drivers` import no Flutter, so they run in background isolates and are tested with
plain `dart test`-style unit tests. The grid knows only `TableData`, so it does not change when a
driver is added.

Target layout of `lib/` (directories appear as the milestones need them):

```
lib/
  core/
  drivers/
    sqlite/
    postgres/
    mariadb/
  grid/
  state/
  features/
    connections/
    schema/
    editor/
    results/
  app/           # shell, theme, shortcuts, routing
```

Once the grid's API settles (after milestone 1) it moves into a local package
(`packages/rosebase_grid`, Dart pub workspace), which makes the "grid knows only `TableData`"
rule a compile-time boundary.

## Data grid

One render object paints the visible cells directly; there is no widget per cell. Text comes from
a glyph atlas drawn with a single `drawRawAtlas` call, and uncached text is laid out within a
per-frame budget. Implementation details are in [CLAUDE.md](../CLAUDE.md#architecture-facts);
measurements in [development.md](development.md#grid-lab-and-benchmark).

Performance targets, checked with `make bench` (100k × 300, profile build):

| Scenario                  | Target |
|---------------------------|--------|
| Mouse-wheel scrolling     | UI p99 under 4 ms, no blank cells |
| Dragging the scrollbar    | UI p99 under 8 ms, blank cells only for a frame or two |
| Opening a result          | first rows visible before the query finishes |

## Result sets

A query result arrives as a **stream of chunks**. A chunk holds a few thousand rows stored by
column in typed arrays (the same `ColumnVector`s as today), so it moves between isolates without
per-cell objects. The grid reads a **growing table**: an implementation of `TableData` whose row
count increases as chunks arrive. The grid extends its scroll range and keeps the scroll position.

Large results are not loaded whole by default: the driver fetches a page of rows and pauses,
and more as the user pages on (the last page and an export fetch everything). Memory stays
bounded by what the user looks at.

## Drivers

```dart
abstract interface class DatabaseDriver {
  Future<Connection> connect(ConnectionProfile profile);
}

abstract interface class Connection {
  Stream<ResultChunk> execute(String sql, {List<Object?> parameters});
  Future<void> cancel();
  Future<Catalog> introspect();
  Future<void> close();
}
```

- **One isolate per connection.** The connection object on the UI side is a proxy that sends
  messages; the real driver runs in its own isolate. A slow query, a large result or a blocking
  FFI call never stalls the UI. The message protocol is a set of sealed request and response
  classes; chunks travel as `TransferableTypedData`, without copying.
- **Cancellation** is part of the interface from the start: SQLite interrupts the statement,
  PostgreSQL and MariaDB stop the statement from a side connection.
- **Per-statement outcomes**: a driver splits a script itself and sends a
  `QueryStatementFinished` (the statement's range and time) after each statement that succeeds;
  a failure carries the failing statement's range in its `SqlError`. A statement whose result
  pauses is reported at its first pause, timed to its first page (`StatementReporter`): the
  rest of its rows may never be fetched. For the same reason a console's query goes into the
  history at its first pause, not when it ends. A console keeps these as
  `QueryTabState.statementRuns`, by their offsets in the editor and their text: the editor
  (`lib/features/editor/statement_marks.dart`) shows a check or a cross beside a statement's
  first line and its time after its last, as long as the statement's text is unchanged. A run
  replaces the outcomes of the statements in the text it runs and keeps the others.
- **`SqlDialect`** holds what differs between databases: identifier quoting, catalog queries,
  type mapping to `ColumnKind`, the `LIMIT` syntax.
- **SQLite first**: the `sqlite3` package (FFI), no server, tests run on files generated by the
  test itself. **PostgreSQL second**: the `postgres` package (pure Dart), tested against a
  container started by CI. **MariaDB third**: a wire-protocol client of our own (pure Dart),
  tested the same way.

PostgreSQL specifics, as built in M4:

- Statements run one by one with the simple query protocol, so every value arrives as the
  server's own text: exact numerics, timestamptz in the session time zone (set to the system
  zone), JSON as written. A codec for every built-in type OID keeps the bytes undecoded; they go
  straight into chunk buffers. Column kinds come from type OIDs.
- The last SELECT / VALUES / TABLE / read-only WITH is read through a server-side cursor
  (`DECLARE … NO SCROLL CURSOR`, then `FETCH`), in a transaction of its own when the session
  is idle, so a paused result holds only the fetched rows. Other statements are read whole.
- Cancelling runs `pg_cancel_backend(pid)` on a short second connection (allowed for one's own
  sessions); `package:postgres` has a cancel request too, but internal.
- Error positions are 1-based characters in the statement (or in its DECLARE, whose prefix is
  subtracted).

MariaDB specifics, as built in M6.5:

- The client (`lib/drivers/mariadb/mariadb_protocol.dart`) is ours, not a package: the result
  must stream with backpressure, a statement must be stoppable from a second connection, and
  values must stay the server's text. The pub.dev clients each miss one of these. It speaks
  protocol 4.1 with `mysql_native_password` (MariaDB's default), `caching_sha2_password` (MySQL
  8; a cold cache needs TLS, the RSA exchange is not implemented) and TLS through the handshake's
  SSL request; MariaDB's `client_ed25519` is not supported. Checked against MariaDB 11.4, and
  once by hand against MySQL 8.4.
- Statements are split on our side (strings with backslash escapes, `` ` `` identifiers, `#`
  and `-- ` comments, client-side `DELIMITER` for routine bodies) and sent one by one with the
  text protocol, so every value is the server's text. Binary strings and geometry show as
  `0x` hex, BIT as a number. CALL's extra result sets are read and dropped.
- There are no cursors in the text protocol: rows stream as the server sends them. The worker
  stops reading the socket when 4 MiB are buffered, so a paused result waits in the socket
  and the server's send buffer, not in memory; the session's `net_write_timeout` is raised to a
  day so the server does not give up on a paused result. The connection is busy until the
  result is read or cancelled.
- Cancelling runs `KILL QUERY <thread id>` on a short second connection, then reads and drops
  what the server still sends. The next statement waits for the kill, so it cannot hit a later
  statement.
- UPDATE counts matched rows (`CLIENT_FOUND_ROWS`), as the one-row check of an edit needs.
  Literals with a backslash are written in hex (`_utf8mb4 X'…'`), which reads the same whether
  or not `NO_BACKSLASH_ESCAPES` is set.
- Databases are the tree's schemas; the profile's database is the default and may be empty.
- `information_schema` is read quickly only when a query names the schema and table with
  constants; a join or a correlated subquery on it opens every table of every database (EXPLAIN
  says "Scanned all databases"). Metadata queries filter by constants only and combine results
  in Dart: a table's primary key comes from its index rows.
- Error positions come from the message's `near '…' at line N`.

SQLite specifics, as built in M2:

- The bundled SQLite is compiled with `SQLITE_OMIT_DECLTYPE`, so a result does not say which
  types its columns were declared with. Column kinds come from the values in each chunk (see
  `DynamicColumnBuilder`); declared types for the schema tree come from `PRAGMA table_info`.
- A script is split into statements by our own lexer and each statement is prepared only after
  the previous one ran: preparing all at once fails on `CREATE TABLE t …; INSERT INTO t …`.
- Rows are read with the raw statement API straight into chunk buffers (text as UTF-8, no Dart
  string per value). The API is marked experimental in `package:sqlite3`; the driver tests
  cover every use of it.
- Cancelling calls `sqlite3_interrupt` from the UI isolate on a borrowed handle of the
  worker's connection: the worker may be inside one long step and unable to read messages.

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
| `appDatabaseProvider` | the local app database; `main` overrides it |
| `profilesProvider` | saved data sources, most recently used first |
| `settingsProvider` | interface language, theme, the light and dark colour schemes, the high-contrast mode, the font families of the interface, the grid and the SQL editor, the data views' and the interface's font sizes, row height, interface scale, tab placement, page size |
| `workspaceProvider` | open tabs (consoles, table data, the settings) and the active one |
| `queryTabProvider(tabId)` | a tab's connection and the result of its last query |
| `connectionOpenerProvider` | how a profile becomes a connection (faked in tests) |
| `schemaConnectionProvider(profileId)` | a connection only for reading the schema |
| `schemaObjectsProvider`, `tableDetailsProvider` | the tree's tables, views, routines, columns, indexes |
| `tableEditorProvider(key)` | a table tab's pending changes and transaction mode |
| `paneSizesProvider` | the sizes the user dragged the panes to ([Pane sizes](#pane-sizes)) |
| `sessionWriterProvider` | writes of what changes often, waiting to be saved ([Session](#session)) |
| `treeSessionProvider` | the tree's open nodes, selection and scroll of the last session |

A query tab's notifier lives until the tab closes (`close` invalidates it, which closes the
connection); schema providers auto-dispose when their branch of the tree collapses.

## Tabs

Tabs sit in a column on the right (the default) or in a row on top (a setting). The row
scrolls with the mouse wheel, brings the active tab into view and ends in a menu of every tab
and the settings button, which tabs that do not fit pass under; it builds every tile, so any
tab can be scrolled to. Over the column, a block as high as a table tab's toolbar, so that
their lines meet, holds the settings button at its right end; the block stays when no tab is
open. The column starts as wide as the first tab's
title needs (until it is resized, [Pane sizes](#pane-sizes)) and cannot be made narrower; longer titles are cut and show in full in a tooltip.
A table tab names its schema only when its data source shows more than one
(`showsSeveralSchemasProvider`): with one database picked, the name alone is unambiguous.
The tab list takes the keyboard on a click like the tree: arrows switch tabs, typing searches
the titles (`lib/features/search/speed_search.dart`, shared with the tree), Enter hands the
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
closes a tab.

## Settings

The settings open in a tab (`SettingsTab`, at most one; Ctrl+Alt+S or the gear by the tabs):
the chosen category's settings on the left, a search field over the categories on the right,
by the tabs and the settings button.
Every change applies and is saved at once. Each setting is a `SettingEntry` in
`lib/features/settings/settings_catalog.dart`: its category, title, description, the values its
control offers and keywords it never shows, all in the interface language. A search keeps the
settings in which every word occurs in any of those (or in the category's name), in the
interface language or in English, hides the categories left without one and marks the words
in titles and descriptions; a new setting is an entry there.

The light and the dark theme each have a colour scheme of their own; each picker offers only
the schemes of its brightness. A scheme (`ColorTheme`, `lib/state/color_themes.dart`) is a
`Palette` of a few colours from the scheme's published palette: background, panels, text,
muted text, borders, accent, selection, error and eight syntax colours. `appTheme`
(`lib/app/app_theme.dart`) derives the Material `ColorScheme` from it (the surface ladder is
mixed from the background, the panel and the text; roles a palette does not name come from a
scheme seeded with the accent) and hands the syntax colours to the SQL editor as the
`CodeColors` theme extension. The grid takes its colours from the `ColorScheme`, so it needs
nothing of its own. A new scheme is a new value of the enum.

The **High contrast** switch applies to whichever schemes are picked, instead of being a
scheme of its own: `Palette.contrasted` keeps the background and the panel and moves every
colour drawn on them away from them in lightness, with its hue, until it reaches a WCAG
contrast ratio against both: 12:1 for text, 7:1 for muted text, syntax colours and errors,
4.5:1 for comments and the accent, 3:1 for borders. A colour that already has it stays, so the
High Contrast schemes barely change. Where a mid-grey panel makes a ratio unreachable, the
colour ends at black or white.

## Localization

The interface is translated with `gen-l10n` (`l10n.yaml`): `lib/l10n/app_en.arb` is the source,
with a description for every string whose context is not obvious, and `app_<language>.arb`
holds each translation. The generated `AppLocalizations` is committed; `flutter pub get` and
every build regenerate it when an ARB file changes (`flutter gen-l10n` does it by hand).
Widgets read the strings with `context.l10n` (`lib/l10n/l10n.dart`), which falls back to English
where the app's localizations are not set up, as in a widget test that pumps a bare widget.

The language is a setting (`AppLanguage`); its default, **System default**, follows the
desktop's locale, and a language the app has no translation for falls back to English. Each
language is listed by its own name. Material's own strings and date formats follow through
`GlobalMaterialLocalizations`.

What is translated and what stays:

- Every string the user reads in the interface goes through the ARB files, with ICU plurals
  where a number decides the word.
- Layers below `features` hold no interface text: `core`, `drivers` and `state` report what
  happened as types (`DelimitedProblem`, `EditingBlocked`, `EditFailure`, `SchemaNoun`), and
  the widget that shows them switches over them exhaustively for the words.
- Messages that come from a database server, a database library or a driver's protocol code
  stay as they arrive, in English or the server's language: they are not the app's text.
- Product, format and type names (SQLite, CSV, `int8`), SQL keywords, keyboard shortcuts and
  `<null>` are the same in every language. So are the colour schemes' names and the grid lab.
- Keys of saved state never use a translated word: an open tree folder is saved under its
  English id, not under its label.

## Pane sizes

Every block the user can resize keeps its size between sessions, the main window included.
Inside the window these are the panes split by a draggable divider (`SplitView`,
`lib/app/split_view.dart`): the explorer's width, the console editor's height, the settings'
category list and the tab column on the right.

- Each such pane is a value of `Pane` (`lib/state/pane_sizes.dart`), and `SplitView` requires
  one, so a new divider cannot be added without a saved size. A new resizable block of another
  kind follows the same rule: a `Pane` value, its size in `paneSizesProvider`.
- The size is saved in the app database's settings (`pane_size.<name>`, logical pixels) when a
  drag ends, not on every move. What is saved is the size shown, after the minimums.
- A pane that was never resized has its default from the call site. The minimums still apply
  to a saved size, so a size saved in a larger window fits a smaller one without being
  overwritten.
- A pane shown in several places at once shares one size: every console's editor takes the
  height dragged in any of them.

The main window keeps its size, position and maximized state the same way
(`lib/app/window_geometry.dart`, `linux/runner/window_geometry.cc`):

- Before `runApp`, the app hands the saved geometry to the runner over `rosebase/window`. The
  window is shown only on the first frame (`my_application.cc`), so it opens in place. The grid
  lab and the benchmarks skip this and keep the default 1280×720, so their reports compare.
- The runner reports a change once the window has rested for 300 ms, and at once when the
  window is closed; the app saves it in the settings (`window_x`, `window_y`, `window_width`,
  `window_height`, `window_maximized`), in the desktop's window coordinates.
- While the desktop places the window (maximized, tiled, full screen), only the maximized flag
  is reported: the last size of its own stays saved to restore when the window is restored.
- A saved position is used only when at least 100×50 of the window falls on a monitor's work
  area, so a window saved on a monitor that is gone does not open out of reach.
- The desktop has the last word: a tiling compositor (niri, for one) gives the window its
  column's size whatever is restored, and under XWayland it never sees a position.

## Visual style

Controls are rounded and flat rather than Material's underlined fields and pill buttons:
`appTheme` (`lib/app/app_theme.dart`) gives fields, buttons, segmented buttons, menus, dialogs and
tooltips the radii in `Corners` (8 for controls, 6 for list items, 10 for groups and dialogs).
`lib/app/controls.dart` holds what the theme cannot express: `SelectBox`, a drop-down in a frame
that turns the accent colour with the keyboard, and `NavItem`, a rounded navigation row. The
chosen item of a list (the active tab, the selected tree node, the settings category shown) is a
rounded fill in `chosenItem`, with a `chosenItemBorder` frame where it shows that its list has
the keyboard. The settings of a category sit in one bordered group, a row per setting, as
wide as their pane.

Every list that drops down or pops up is a `showChoiceMenu` (`lib/app/choice_menu.dart`), not
Material's `PopupMenuButton`, `DropdownButton` or `showMenu`: a toolbar's `MenuButton`, a
setting's `SelectBox`, a dialog's `SelectField`, the tree's context menus. It opens under the
widget that asked for it, starting at its left edge (over it when there is more room above,
moved left at the screen's edge), or at the pointer for a context menu. A search field on top
has the keyboard as soon as the list opens, so typing narrows it at once; Up and Down move,
Enter picks, Escape or a click outside closes. Rows are `UiFont.scale(28)` high in the body
text size, the chosen value ticked, and the list as wide as its longest item. The schema
picker, which ticks several values, is framed the same way.

Completion lists (`CompletionList`: the SQL editor, the WHERE and ORDER BY fields) are built
from the same `ChoicePanel` and `ChoiceRow`, with the typed part of the word marked, but are
not a route: the keyboard stays in the text, which keeps taking keys while the list is open.
A list is as wide as its longest suggestion and up to eight rows high (`CompletionList.sizeFor`);
the editor's popup must get that size itself, as `re_editor` lays it out with loose constraints.

Everything the app tells the user about how something went, an error above all, is an `Alert`
(`lib/app/alert.dart`): the kind's icon and the message in a rounded frame (`Corners.card`)
tinted with the kind's colour, the message selectable. The kinds are an `AlertKind`: info in
the accent, success, warning and error in `StatusColors`, which the palette fills (a scheme
without its own warning or success gets an amber or a green for its brightness, made to
contrast like the other colours in the high-contrast mode). A failed query, a data source
that cannot be opened and a connection test show one in place; a row of the database tree
shows a dense one, a line high with the whole message in a tooltip; and what used to be a
snack bar is one too, floating at the bottom (`showAlert`). Coloured text alone does not
report a failure, except where a field or a mark shows its own state (a search without
matches, an invalid date, a failed statement's gutter mark, the history's status line).

Every pane of the workspace is a `Panel` (`lib/app/panel.dart`): a `PanelHeader` band, a line,
the body. Bands are equally high and the body keeps its content `Panel.inset` from the pane's
edges and from the line, so panes side by side (the tree, a table tab's toolbar, the settings'
title and search, the tab column) have their lines and their first items level. A field in a
band or a body is `Panel.fieldHeight` high; a search field is a `SearchField`. A new pane is
built from these rather than with its own heights and paddings.

The interface font size and the data views' font size are separate settings, each typed into a
`NumberBox` and kept within the same bounds. The interface size scales the theme's text styles
(`appTheme`), so the grid and the SQL editor, which set their own sizes, keep theirs. Fixed heights
of rows and bars are written for the base size of 14 and pass through `UiFont.scale`, so they grow
with the text; icons keep their size. A grid row is never lower than its font needs
(`GridStyle.minRowHeight`), whatever the row height setting says.

### Fonts

The interface, the data grid and the SQL editor each have a font family setting; null, the
default, is the system's. Flutter's own default on Linux is a fixed list (Roboto, then Ubuntu,
Cantarell, DejaVu Sans…), not the desktop's font, so the Linux runner answers the
`rosebase/system_fonts` channel (`linux/runner/system_fonts.cc`): `defaults` reads the
`font-name` and `monospace-font-name` keys of `org.gnome.desktop.interface`, which desktops
other than GNOME fill in too, falling back to GTK's `gtk-font-name` for the interface font;
`families` lists the installed families through Pango, each with whether it is monospaced.
`main` asks for the defaults before the first frame, so the text never changes font after it;
the families are listed when the settings first show.

`SystemFonts.resolve` (`lib/app/system_fonts.dart`) turns the settings into `AppFonts`, a theme
extension: the system default is the desktop's interface font for the interface and the grid,
and its monospace font for the editor and other SQL text (filters, DDL, value viewer). Without a
desktop font the interface and the grid keep Flutter's default and SQL text uses fontconfig's
`monospace` alias. Families are passed to Flutter by name: the engine finds installed fonts
through fontconfig, and characters a family lacks fall back to other installed fonts. The grid
takes its family as `GridStyle.fontFamily`, which its glyph atlas and column fitter use.
`FontChoice` is the picker: a button with the family's name in that family, and a list under it
that narrows as the user types.

## Commands and shortcuts

User actions are Flutter `Intent`s handled by `Action`s, bound to keys with `Shortcuts`. One
action serves the menu, the keyboard and, later, a command palette.

The keys come from the keymap (`lib/state/keymap.dart`), which the user edits in the settings:

- Each command with a shortcut is a value of `Command`, with its scope (the workspace, or a
  table tab being edited, whose shortcuts win there) and its default shortcuts.
  `intentOf` (`lib/app/commands.dart`) gives its intent and `shortcutsOf` builds the
  `Shortcuts` of a scope. A new command is a new value, its intent and its title and
  description in the ARB files.
- A shortcut (`KeyCombo`) is a key and the modifiers held with it. It matches the key's
  position (`PhysicalKeyboardKey`), not what the key types, and is named by its US-layout label
  (`Ctrl+Alt+S`): a shortcut stays on the same keys and has the same name under a Russian, a
  German or a Dvorak layout, and in every interface language.
- `Keymap` stores only the commands the user changed, as JSON in the `keymap` setting; the
  others follow their defaults, so a default changed in a later version reaches them.
- A shortcut belongs to one command at most, across scopes: a table tab's would hide the
  workspace's. Recording one that another command has is refused with that command's name,
  and **Reassign** moves it. A shortcut needs Ctrl, Alt or Super unless its key types nothing
  by itself (F1–F12).
- The SQL editor drops its own bindings that a workspace command uses (Ctrl+Enter runs a
  query); a table tab's shortcuts do not take its keys (Ctrl+Y stays the editor's).
- Tooltips and hints show a command's first shortcut from the keymap (`withShortcut`); no
  interface string spells a command's keys. Keys that belong to a widget, not to a command
  (the grid's arrows, Shift+Enter, Alt+Down, Escape in a field), are fixed.

The keymap is a settings category with an entry per command: its shortcuts can be removed,
added by pressing them, and reset to the defaults. The settings search finds a command by its
title, description or shortcuts; the keyboard button next to it searches by a pressed shortcut
instead and shows the command bound to it.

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
  key or scroll step, so they go through `SessionWriter`: written once they rest for 500 ms,
  and at once when the window is closed (`AppLifecycleListener.onExitRequested`, which the
  Linux embedder calls on the window's `delete-event`) and when a console's tab closes.
- A saved console never starts with the example query, even when its saved text is empty.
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

## Connections and profiles

The app works with many data sources at once: SQLite files and database servers side by side
in one list. A **profile** is a saved data source (a SQLite file, or a server with its host,
port, user and options); each query tab opens its own connection to one profile, so several
tabs on different servers run in parallel. For a server, the schema tree shows its databases
and schemas under the profile.

The tree shows the schemas the user picked: the "shown of all" count next to a profile opens a
searchable list with checkboxes (the schemas shown when it opened first, then all of them; rows
keep their places while ticked), and the choice is saved with the profile
(`ConnectionProfile.shownSchemas`). Until a choice is made a MariaDB profile with a default
database shows only that database, as a connection to one database is meant to; other profiles
show every schema. The default database is always shown. Under a schema, objects are grouped
in `tables`, `views` and `routines` folders, each only when the schema has such objects;
routines list without extension-owned PostgreSQL functions, which belong to the extension.

## Local storage

- Connection profiles, query history, settings and the session ([Session](#session)): a local
  SQLite database through the same `sqlite3` package (no second storage technology). Its schema
  changes through numbered migrations tracked by `PRAGMA user_version`, applied on start, so new
  profile fields (e.g. for PostgreSQL) keep the profiles users already saved.
- Passwords: the desktop keyring, never in the local database. The app speaks the freedesktop
  Secret Service API over D-Bus itself (`package:dbus`, `lib/storage/secret_store.dart`), which
  gnome-keyring and KWallet both provide. `flutter_secure_storage` was the first choice; it
  needs libsecret as a native library at build and run time, which the Flutter toolchain in
  nixpkgs does not provide, while the D-Bus protocol needs nothing native. Windows and macOS
  will need their own `SecretStore`.

## SQL editor

The riskiest component: a Flutter text field is not a code editor. The editor is `re_editor` with
`re_highlight` grammars (`sql` for SQLite and MariaDB, `pgsql`), chosen after a spike (`make bench-editor`, 10,000 lines
of SQL): a keystroke in the middle of the script costs about 5 ms of UI time at p90, with or
without highlighting. Known risk: single frames of 0.2–0.6 s after the first edit of a very
large script (highlighting and layout of the whole text); measure again with the window on
screen before optimizing. A hidden window gets almost no frames, so frame rates measured then
mean nothing; UI time per frame still does.

The gutter is the line numbers (right-aligned in room for three digits), a gap as wide as the
two digits left free before short line numbers, and a column for statement outcomes. Times are
painted over the editor after the text of a statement's last line: `re_editor` reports its
visible lines (with their offsets, scrolling applied) only to the indicator builder, so the
painter takes them from there and starts at the gutter's right edge.

Completion (`lib/features/editor/sql_completion.dart`) reads tokens, not a full SQL parser: the
statement at the caret gives the table references (`FROM a x, b AS y JOIN c`, `UPDATE`,
`INTO`) and the place of the word decides between tables, an alias's columns, and columns plus
keywords. Unqualified tables come from the profile's default schema. The schemas (MariaDB's
databases) the tree shows (`visibleSchemasProvider`) are offered with the tables, and
`schema.` lists that schema's tables, for queries across databases; they come from the tree's
own `schemaObjectsProvider`s, kept open while a console is, so `schema.` has them as the dot
is typed. `schema.table.` and `table.` give that table's columns even when the statement does
not refer to it yet. Columns load lazily through the queued `SchemaReader`. A suggestion
matches when the parts typed start words of it (`z_mems` finds `z_members_scopes`, as the
tree's and the lists' searches do, but without their letters-in-order fallback, which would
match nearly everything while typing); the closest matches (fewest separate runs) come first. A real parser (for SQLite, `sqlparser`) comes when completion needs scope
information (subqueries, CTE columns).

Keyboard: the app's commands (`defaultShortcuts`) are removed from the editor's own bindings, so
Ctrl+Enter runs instead of inserting a line break. The editor lets the focus go on a click
elsewhere; the workspace is a `FocusScope` inside the shortcuts, so commands keep working.

## Editing data

A table tab's rows are editable when a row can be found again (`rowKey` in
`lib/drivers/edit_statements.dart`): by the primary key, if the result holds all of its
columns; else by a unique index over NOT NULL columns; else, like DataGrip, by the values of
every column that compares as text, which leaves out blobs, floats (their text may not read back
to the same bits) and PostgreSQL types without `=` (json, xml, geometric). Duplicate rows then
match together, and the one-row check of a submit refuses the change; an info icon in the edit
bar says so in its tooltip. When none of this works (only blobs, say), or the definition cannot
be read, an icon there says why and nothing can be changed. A failed submit shows a red icon
there; a click opens the whole error. The toolbar holds no sentences: on a narrow window they
would be cut off.

- **Pending changes** (`lib/core/table_edits.dart`) are kept beside the rows, not in them:
  `EditedTable` shows the fetched `TableData` with new values in place, new rows after the
  fetched ones and deleted rows kept in place, tinted red. Values are text as the grid shows it; an edit set
  back to the original value disappears. The grid only tints cells (`cellChange`) and opens an
  editor over a cell (`onEditCell`); it knows nothing about databases.
- **Statements** (`lib/drivers/edit_statements.dart`): deletes, then updates, then inserts.
  Rows are found by their key values as read. Values go in as string literals, so the
  database converts them: PostgreSQL types the literal by the column, SQLite by its affinity,
  MariaDB converts it to the column's type.
  Blob columns are not editable (the grid shows only a preview of them).
- **Date and time pickers**: the editor of a date, time or timestamp cell opens with a panel
  under it (above it when the window has more room there): a calendar, the time of day, or both
  (`lib/grid/temporal_picker.dart`). The kind comes from the column's declared type
  (`TemporalKind.ofDeclaredType`), the same for every driver: SQLite results carry no types.
  - Look: the grid's font, sizes derived from it, the frame of the theme's popup menus (the
    grid cannot import the app's `Corners`). The calendar's page has one size for days (always
    six weeks), months and years, so the panel never changes size; its title goes up from a
    month's days to the year's months to twelve years, and a click on a year or a month comes
    back down.
  - Keyboard: only the hours, minutes and seconds fields take it (typed, Up and Down, Tab
    between them); everything else is clicked, so the value can be typed in the editor while
    the panel is open. The edit ends when the keyboard leaves both the editor and the panel.
    Escape or the close button hide the panel and give the keyboard back to the editor;
    Alt+Down or the icon in the editor bring it back. Typing into a cell opens the editor
    without the panel.
  - A pick rewrites only the date or the time: fractional seconds, a zone offset and a `T`
    separator stay as written. Text the panel cannot read (`infinity`, MariaDB's
    `0000-00-00`, a time over 24 hours) is left alone until a pick.
- The cell editor's frame covers its cell exactly and shows the value where the cell does,
  without the theme's letter spacing. It is as wide as the column, wider only when a date's
  value and the picker's icon need more room.
- **One editor, one set of rules.** The editor is `CellEditor` (`lib/grid/cell_editor.dart`),
  with `CellEdit` for what an edit starts with and ends with (a NULL left empty stays NULL)
  and `CellEditEnd` for how it ended (Enter, Escape, Tab, Shift+Tab, the keyboard leaving).
  The grid shows it over the cell; the side panel's Record tab in a field. Which cells can be
  edited, which are dates and where a value goes is one `CellEditing` the result panel makes in
  the result's coordinates: the grid's callbacks turn its cell back and call it, the record
  calls it directly, so both edit by the same rules, turned or not. Change tints come from
  `GridStyle.changeFill` in both.
- **Writing** (`TableEditorNotifier.submit`): every UPDATE and DELETE must change exactly one
  row and every INSERT one row, else everything written in this submit is undone and the
  changes stay pending. A row changed or deleted by someone else after it was read thus
  fails loudly instead of being missed. Auto-commit wraps a submit in `BEGIN … COMMIT`;
  manual mode opens one transaction, puts each submit under a savepoint, and leaves Commit and
  Rollback to the user. The rows are read again after each submit, inside that transaction.
- Statements run on the tab's own connection (`QueryTabNotifier.execute`), which leaves the
  shown result alone; a result paused at the fetch limit is closed first.

### The table toolbar

A table tab has one toolbar over the grid, then a WHERE and an ORDER BY field:

- **Pages**: the tab shows one page of rows at a time (`QueryTabState.page`), read with
  `LIMIT size + 1 OFFSET n`; the extra row, hidden by `FirstRows`, tells that another page
  follows ("of 501+"). First, previous, next and last page; the range ("1-500") opens the page
  size (`QueryTabState.pageSize`), which starts at the **Page size** setting (1,000 rows by
  default; consoles use it too) and follows it until a size is picked here, for this tab only.
  "of N" counts the rows on a short-lived connection of its own: the tab's connection may hold
  a paused result, and counting a large table is slow. The last page counts first, and a page
  with nothing after it gives the count too. Paging waits while changes are pending: another
  page would drop them. Row numbers count from the page's place in the table; an export writes
  the shown page. The shown page stays until the next one has arrived and then gives way to it
  in one frame, at the top, with the column widths kept (the grid keeps widths for rows of the
  same columns): the grid never blanks between pages.
- **Reload**, **auto-refresh** (a timer that skips a tick while a query runs or changes are
  pending) and **Stop**.
- **Editing**: add, delete, revert, preview and submit, and the transaction mode.
- **The panel over the grid** (`TableToolPanel`, `lib/features/query/table_panel.dart`):
  **Preview**, **DDL** and the history button open it, on Changes, DDL or History. It covers
  the lower part of the grid instead of taking height from it, its top edge sets its height
  (`Pane.tablePanel`, shared by every table tab), and it closes with its own button. Panels
  shown once keep their state while another is shown. A tab of the workspace is kept for
  what stands on its own, a console; what belongs to a table stays in its tab.
  - Changes and DDL are consoles embedded in the panel (`ConsoleView.embedded`), on
    connections of their own: their query tabs are the table tab's id and the panel's name
    (`panelQueryTabId`), their queries go into the table tab's history (`historyTabOf`), and
    closing the table tab closes them.
  - The Changes console holds the statements of the pending changes: while the panel is
    open, every change to them (an edit, a deletion, a revert, a submit) replaces its text,
    with nothing once none are pending. **Preview** shows it. A run there is outside the table tab's transaction and has no one-row check
    (that is **Submit**). When a run ends, the table tab reads its page again
    (`tableWritesProvider`), which drops the pending changes. Not after a failure: the
    statements, the failed one too, would go with the pending changes. They stay to be fixed
    and run again, the ones that ran marked in the editor; the rows show what was read
    before.
  - **DDL** reads the statements into the DDL console from the driver
    (`DatabaseConnection.tableDdl`). SQLite and MariaDB keep the text; PostgreSQL's is put
    together from the catalog: columns with defaults, identity and generated expressions,
    constraints, then indexes not behind a constraint.
- **Export** (`lib/core/table_export.dart`): CSV, TSV, JSON or INSERT statements, of every row.
  A paused result is fetched to the end first. NULL is an empty unquoted CSV field and an empty
  string a quoted one, so the two read back apart. Values are the grid's text, so a SQLite
  blob exports as its preview.
- **Import** reads CSV or TSV with a header naming the columns and adds the rows as pending
  inserts: they are checked and written by Submit like rows added by hand.
- The toolbar and the filter fields are `RowsToolbar` and `FilterBar`
  (`lib/features/query/rows_toolbar.dart`), shared with a console's result; the editing controls,
  the DDL and Import are the table tab's (`RowsEditing`).

### A console's result and history

Under a console's editor are two tabs: **Database Output** and **History**.

- **Database Output** (`ConsoleResult`) is a table tab's grid and toolbar, read-only: pages,
  the count, reload, auto-refresh, sorting by a column's header, WHERE and ORDER BY, export,
  the side panel.
- Its pages are windows on the rows read so far (`RowWindow`): the query paused after a page,
  and the next page fetches one more. The query does not run again, so every result pages, also
  one a derived table would refuse: `SELECT *` over a join has duplicate column names, which
  MariaDB does not allow in a derived table. The last page fetches every row.
- Filtering, sorting, reloading and counting run the query again
  (`QueryTabNotifier.requery`), as `SELECT * FROM (<query>) q WHERE … ORDER BY …` once a filter
  or a sort is applied. Only a result whose statement just reads rows has them
  (`isReadQuery`: SELECT, VALUES, TABLE, WITH without data-modifying statements), so a reload
  never repeats an INSERT … RETURNING. A requery is not recorded in the history, and its
  errors have no place in the editor text.
- A new query of the user's starts on its first page, unfiltered (`QueryTabState.resultRun`).
- **History** (`ConsoleHistory`) lists the queries run in this console, newest first, with a
  search, or every query on its data source; the list shows each query on one line, the
  chosen one is shown whole beside it, both highlighted with the editor's grammar, to copy or
  put into the editor. A history entry keeps its console's id (`history.tab_id`), and a
  console keeps its id between sessions, so a console opened again shows its own queries.
  The history command (Ctrl+H by default) shows the tab with the keyboard in the search.
- A table tab has a history too: every query it sends (its pages, counts, the statements a
  submit writes, and those its panel's consoles run) goes into the history with its id, and
  its history button or the history command shows the same list (`QueryHistory`) in its
  panel. A console's requeries stay out of its history: the user did not write them.
- **To console** in a table's history puts the chosen query at the end of the table's query
  console, a tab (`TableConsole.queries`, "people console", one per table), opening it if
  needed:
  on a line of its own, the text before it and the query each closed with a semicolon so they
  stay apart as statements, as one edit that undo takes back. The text waits in
  `consoleAppendsProvider` until the console's view takes it, so a console just opened gets it
  too.
- WHERE and ORDER BY are SQL pasted into the table's SELECT (`QueryTabState.filter`), so a
  reload after a submit keeps them. Both fields highlight SQL with the editor's grammar and
  complete the table's column names (`CompletionField`, the editor's popup list); a name goes
  in bare only when the database reads it back unchanged and it is no keyword, so
  PostgreSQL's `UserId` is inserted as `"UserId"`.
- **Sorting** from the headers: every column header of a table tab has a sort icon at its right
  end, showing how the applied ORDER BY sorts the column (an arrow up or down, a muted pair of
  chevrons when it does not; with several sorted columns, its place in ORDER BY). A click goes
  ascending, descending, unsorted, sorting on that column alone; Shift+click keeps the other
  terms. The new ORDER BY is written into the field with an explicit `ASC` or `DESC` and
  applied from the first page, with the WHERE that is applied, not the one typed. Terms the
  click does not touch stay as written; a term counts as the column's when it is the column's
  name, maybe qualified, bare in any case or quoted exactly (`lib/core/order_by.dart`), so an
  ORDER BY typed by hand shows on the icons too. Like paging, sorting waits while changes are
  pending. The grid knows only each column's `ColumnSort` and reports the click
  (`DataGrid.columnSorts`, `onSort`); the name and the type stop before the icon and end in an
  ellipsis when cut, so fitted columns make room for the icon (not for the order beside it).
- **A column header's menu** (a secondary click on the header, in a table tab and in a
  console's output) selects the column and lists, in groups with an icon each: copy its name;
  pin or unpin it, pin the columns up to it, unpin all (when some are pinned); hide it or the
  others, show all again (when some are hidden); fit the columns to the window, reset their
  widths; and, where the rows can be sorted, ORDER BY ascending or descending, which writes
  ORDER BY with that column alone as a sort icon click does. The items are DataGrip's, plus
  Unpin, Unpin All and Show All, without which pinning and hiding could not be undone short of
  a new result. Groups start with `Choice.startsGroup`: a line over the item while the list is
  not searched.
  - What shows is a `ColumnArrangement` (`lib/core/column_view.dart`) kept by the result
    panel: the pinned columns first, in the order they were pinned, then the others in the
    result's order, without the hidden ones. The grid gets a `ColumnView` of the rows in that
    order and the number of pinned columns; it knows nothing of hiding, and the panel maps its
    columns back to the result's for edits, the change tints, the editors and Set NULL. The
    arrangement stays while the result has the same column names (another page, a reload, a
    sort) and is dropped for another result.
  - Pinned columns (`DataGrid.pinnedColumns`) are painted in an area of their own left of the
    scrolled columns, which scroll from its right edge; the scroll range does not change, and
    painting stays within the visible columns of each area. Pinning that would leave no room
    for the other columns pins nothing.
  - Widths follow the columns through `DataGrid.columnKeys` (the panel passes the result's
    column index with a counter bumped for another result): a column hidden and shown again,
    or moved, keeps its width. Fitting to the window scales the widths to the grid's width,
    keeping their proportions; resetting fits them to the content as when the rows arrived.
- **Transpose** (the view menu, an eye in the toolbar, as in DataGrip) shows each row of the
  page as a column, headed by its number, and each column as a row, headed in the gutter by
  its name and type. The panel gives the grid a `TransposedTable` (`lib/core/`) of the arranged
  rows and their columns as `DataGrid.rowHeaders`; the grid then sizes the gutter to the
  headers (up to `ColumnFitter.maxRowHeaderWidth`) and drops the types from the column
  headers. Everything that reaches the result (edits, change tints, the editors, Set NULL,
  deleting the selected rows, which are the selected columns, and the side panel) turns the
  grid's cell back first. A column's menu opens from its row's header in the gutter
  (`DataGrid.onRowHeaderMenu`), without pinning, which the grid has for columns only; a
  record's header offers the widths alone. The sort icons move to the row headers
  (`DataGrid.rowSorts`, `onRowSort`) and act as a column's do. The gutter's right edge drags
  to resize it, within the grid's width, and a double click fits it to the headers again; the
  width stays for the grid's life, as column widths do. Values all read as text from the left, since a
  column now mixes kinds. A result without rows shows as it is, with its columns and the empty
  message. The table is made again when the page gains rows, so a streaming result resets the
  selection as it grows; widths follow the row numbers through `columnKeys`.
- **The side panel** (`ResultSidePanel`, the panel button in the toolbar) stands beside the
  grid with two tabs, as in DataGrip. **Record** lists every shown column of the focused row,
  its name and kind above its value on one line; the focused column is outlined and scrolled
  into view, and a click on a field selects that column of the row in the grid
  (`DataGridState.select`, which scrolls to it) and, when the cell can be edited, edits it in
  place with the grid's editor ([Editing data](#editing-data)); otherwise the grid takes the
  keyboard. Enter and Escape end the edit and give the grid the keyboard, Tab goes on to the
  next field. **Value** shows the
  focused cell whole: wrapped text, JSON pretty-printed and highlighted. Both read the
  arranged result, not the grid's view, so they look the same transposed. Fields have a fixed
  height: the list scrolls to one without laying out the others; a JSON value is coloured on
  its line as in the Value tab. Shift+Enter opens the Value tab, or closes the panel showing
  it; the button keeps the last tab. The panel's left edge drags to resize it
  (`Pane.resultSidePanel`, shared by every result); the grid keeps its state across the split
  through its global key.

## Platform

Linux first. The runner works around a Flutter 3.50 Wayland deadlock by preferring X11
(see [development.md](development.md#environment)); the workaround goes away when the fix ships.
Windows and macOS come after the first release; nothing above is Linux-specific except the
keyring backend.
