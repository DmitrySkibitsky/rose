# Interface

Part of the [architecture notes](README.md).

## Visual style

The interface's colours are roles of `Shades`, a theme extension
(`packages/rose_ui/lib/src/app_theme.dart`): the content, the side panels, the window's bars
(chrome), what the pointer is over, the line, three steps of text, the accent and its soft
background, the warning and its soft background, links, SQL words, the selection and every other
row of the grid. The default schemes, Everforest Light and Everforest Dark, give each role
exactly. Every role a Material widget may ask for (`ColorScheme`'s secondary and tertiary
included) is set from the palette, never left to Material to derive from the seed, which would
bring colours the scheme has not got. The letters a search matched are bold on a wash of the accent
(`highlightMatches`), stronger than a chosen row's fill; the accent marks what is chosen, ticked or focused and the main action (a
filled button), not icons, links or text buttons, which take the text's colours, so that a
scheme's accent stays as rare as in the editor it comes from; the other schemes' are derived from their palettes.

Controls are rounded and flat rather than Material's underlined fields and pill buttons:
`appTheme` (`packages/rose_ui/lib/src/app_theme.dart`) gives fields, buttons, segmented buttons, menus, dialogs and
tooltips the radii in `Corners` (8 for controls, 6 for list items, 10 for groups and dialogs).
`packages/rose_ui/lib/src/controls.dart` holds what the theme cannot express: `SelectBox`, a drop-down in a frame
that turns the accent colour with the keyboard, and `NavItem`, a rounded navigation row. A
control keeps its width whatever its value or status: a settings row's text wraps beside it, and
would wrap anew on every change. So `SelectBox` is as wide as its widest item, segmented buttons
of several choices show no tick, and a status goes under the buttons that set the width
(`UpdateSetting`). The
chosen item of a list (the selected tree node, the settings category shown) is a rounded fill in
`chosenItem`, with a `chosenItemBorder` frame where it shows that its list has the keyboard. The
active tab is not a fill but joins its content: in the content's colour, framed on every side
but the one towards the content (its bottom in the row on top, its left in the column on the
right), over the line between them; the row and the column are in the window bars' colour
(`Shades.chrome`), a table's name in the code font, and a tab's close button shows on the active
tab and the one under the pointer. Bands of panes (`PanelHeader`) are in the content's colour too, so the active
tab and the band under it make one surface. A table tab opens with the table's name and its
row count once counted, its toolbar, WHERE and ORDER BY in one frame, each after its keyword, and,
while changes wait, a band that counts them with buttons that show their SQL, revert and submit
them (`PendingChangesBar`). The panel beside a table's rows (the value panel) has, besides the
current row and the current value, the table's structure (its columns with their types, the
primary key and foreign key columns marked, and its indexes) and its relations (the tables its
foreign keys point to, then the tables whose foreign keys point at it, each with what a delete or
an update of the referenced row does), read with `tableStructureProvider` and
`incomingReferencesProvider` (`lib/features/results/table_inspector.dart`). The incoming keys
come from one catalog query filtered by the referenced table (`DatabaseConnection.referencesTo`),
never by reading every table's definition; MariaDB looks for them only in the table's own
database, where `information_schema` stays fast. The grid takes the same colours
(`GridStyle.fromTheme` reads `Shades`): every other row in `alternateRow`, the header and the row
numbers on the side panels' colour, its lines in `line`, and NULL reads `NULL` in muted italics.
The settings of a category sit in one bordered group, a row per setting, as
wide as their pane.

Everything that acts on a click shows the hand under the pointer. Material leaves the arrow over
its widgets on the desktop (`WidgetStateMouseCursor.adaptiveClickable`), so `appTheme` gives the
buttons, checkboxes, switches and list tiles `WidgetStateMouseCursor.clickable`, every `InkWell`
names it (`test/app/cursor_rule_test.dart`), and a clickable widget of our own sets it in its
`MouseRegion` (a tree's row, the window's buttons).

Every list that drops down or pops up is a `showChoiceMenu` (`packages/rose_ui/lib/src/choice_menu.dart`), not
Material's `PopupMenuButton`, `DropdownButton` or `showMenu`: a toolbar's `MenuButton`, a
setting's `SelectBox`, a dialog's `SelectField`, the tree's context menus. It opens under the
widget that asked for it, starting at its left edge (over it when there is more room above,
moved left at the screen's edge), or at the pointer for a context menu. A search field on top
has the keyboard as soon as the list opens, so typing narrows it at once; Up and Down move,
Enter picks, Escape or a click outside closes. Rows are `UiFont.scale(28)` high in the body
text size, the chosen value ticked, and the list as wide as its longest item.

A list that ticks several values, such as the schema picker, is a `showCheckMenu`
(`packages/rose_ui/lib/src/check_menu.dart`): placed and framed the same way, with the same search
field and keys, except that Enter ticks or unticks and the list stays open. Tab reaches its buttons
that tick or untick every item found.

An item may open a submenu beside it (`Choice.submenu`, one level deep): when the pointer rests on
it, on a click, Enter or Right; Left or Escape closes it. The one search field stays in charge:
typing lists the submenus' items among the others, each with its submenu's name after it, so an
item is as quick to reach by typing as in a flat list.

Every item of a context menu has an icon (`Choice.leading`: 16 pixels, `onSurfaceVariant`), and
so does every item of a menu of actions opened from a button: the icons make the actions quick
to tell apart. An action that opens a
tab takes the icon that tab shows (`Icons.terminal` for a console, `Icons.table_chart_outlined`
for a table's data, `Icons.edit_note` for a structure tab). Lists of values are left without:
formats, column names, a field's suggestions, a setting's options.

Completion lists (`CompletionList`: the SQL editor, the WHERE and ORDER BY fields) are built
from the same `ChoicePanel` and `ChoiceRow`, with the typed part of the word marked, but are
not a route: the keyboard stays in the text, which keeps taking keys while the list is open.
A list is as wide as its longest suggestion and up to eight rows high (`CompletionList.sizeFor`);
the editor's popup must get that size itself, as `re_editor` lays it out with loose constraints.

Everything the app tells the user about how something went, an error above all, is an `Alert`
(`packages/rose_ui/lib/src/alert.dart`): the kind's icon and the message in a rounded frame (`Corners.card`)
tinted with the kind's colour, the message selectable. The kinds are an `AlertKind`: info in
the accent, success, warning and error in `StatusColors`, which the palette fills (a scheme
without its own warning or success gets an amber or a green for its brightness, made to
contrast like the other colours in the high-contrast mode). A failed query, a data source
that cannot be opened and a connection test show one in place; a row of the database tree
shows a dense one, a line high with the whole message in a tooltip; and what used to be a
snack bar is one too, floating at the bottom (`showAlert`). Coloured text alone does not
report a failure, except where a field or a mark shows its own state (a search without
matches, an invalid date, a failed statement's gutter mark, the history's status line).

What cannot be undone is asked about in a `ConfirmDialog` (`packages/rose_ui/lib/src/confirm_dialog.dart`):
the question in the title, what is lost as a warning `Alert`, then what the app adds (the exact
statement, options), and a button in the error colour named after the action. Cancel has the
keyboard, so Enter pressed out of habit deletes nothing. While the action runs the dialog cannot be
closed and Cancel stops it; a failure is shown in the dialog. Changes that wait for Execute or Submit
need none.

The window of every app of the family is a `WindowFrame` (`packages/rose_ui/lib/src/panel.dart`):
a title bar, the content edge to edge, and a status bar. The title bar (`TitleBar`,
`packages/rose_ui/lib/src/window_bars.dart`; `ShellTitleBar` in `rose_shell` gives it the app's
mark and the window's buttons) has the app's icon, name and release stage at the start, then the
menus File, Edit, View, Query and Window (`AppMenuBar`, `lib/app/menu_bar.dart`: every command
the keymap has, in the menu `menuItemOf` gives it, with its icon and keys, run from the widget
that has the keyboard as its keys would, and greyed out where nothing there acts on it, as a
grid's commands in the settings; left out in a window narrower than 900) and the
settings button, and, in
the middle of the window, the field that opens the global search with its keys (Ctrl+K, or Shift
twice). The app draws the title bar itself on every desktop, and the window keeps the rest of its
frame: its shadow, snapping and the edges that resize it. The shell's plugin moves the window on a
drag of the bar's free space (`WindowApi.startMove`), and a double click does what the desktop's
title bar would (`doubleClickTitleBar`). Per desktop:

- **Linux**: the runner gives the window a header bar it never shows (`my_application.cc`), which
  hides the desktop's while GTK keeps drawing the frame. The bar shows minimize, maximize and
  close.
- **Windows**: asking `WindowApi.ownTitleBar` hides the caption: the client area reaches the
  window's top (`WM_NCCALCSIZE`) and keeps the frame's other sides. The bar shows minimize,
  maximize and close, and its top edge resizes the window (`startResize`, the cursor of a resize
  edge), as the caption's edge would; maximized, it does not.
- **macOS**: asking hides the title and lays the app's view under a transparent title bar. The
  desktop's buttons stay, over the bar's start, which leaves them room
  (`ShellTitleBar.macButtonsWidth`); the plugin centres them in the bar, whose height the app
  reports (`setTitleBarHeight`). A double click zooms, minimizes or does nothing, as the system
  settings say.

On Linux and Windows the setting Window buttons (`ShellSettings.windowButtons`) hides any of
the three: under a tiling window manager windows are seldom minimized or maximized.

The status bar (`StatusBar`; rosebase's `WorkspaceStatusBar`) names the active tab's data
source with a dot for how its connection stands, the table, what the last query returned and how
long it took, an open transaction, a read-only source, and the keys of the global search.

Every pane of the workspace is a `Panel` (`packages/rose_ui/lib/src/panel.dart`): a `PanelHeader` band, a line,
the body. Bands are equally high and the body keeps its content `Panel.inset` from the pane's
edges and from the line, so panes side by side (a table tab's toolbar, the settings' title and
search, the tab column) have their lines and their first items level. The database tree has no
band: its search field, the button that adds a data source and the one that hides the tree are
its top row. A field in a
band or a body is `Panel.fieldHeight` high; a search field is a `SearchField`. A new pane is
built from these rather than with its own heights and paddings.

A toolbar of actions is a `ToolbarRow` (`packages/rose_ui/lib/src/toolbar_row.dart`), never a row
that scrolls sideways: it shows as many actions as its width has room for and lists the rest in
a More menu at its end, each an item with its icon and name, its shortcut after it, a line where
the toolbar has one, and a control that is a menu itself as a submenu. A narrow window or the tab
column beside the content so never hides an action.

Every tree is a `TreeView` (`packages/rose_ui/lib/src/tree_view.dart`): the caller builds its rows flat, each with
its level, and the view adds what every tree shares. The open nodes stick over the top of the
list while their rows scroll away, a search field over it shows only the matching rows with the
nodes they are in, typing into the tree searches it, and the arrows walk it: Right opens a closed
node and stays on it, a second Right goes into it; Left closes an open node, or else goes to its
parent. Its owner may put
buttons beside the search field and a title under it. A root may be marked with a short coloured
bar instead of an icon, a row may end with a count or a state, and names of tables, columns and
where a data source is are in the code font. The database tree's title counts the data sources
and those connected; each data source shows where it is, RO for a read-only one, SSH for one
behind a tunnel, and a dot in the success colour while a connection of it (the tree's or a tab's)
is open. A table pinned from its menu (`pinnedTablesProvider`, saved by data source) shows starred
over the folders of its schema, and stays in its folder too. A folder of 30 tables or more groups
(unless **Group tables by prefix**, under Database tree, is off)
those whose names start alike: each under the longest start, up to an underscore, that at least
three share and not all do, a table's own name being one (`members` goes with the `members_…`
tables, `tablePrefixes`), in a node of its own where its first table was.
A structure tab's tree lies in the card it shares with the item's properties. A tree
whose owner passes `onMoveRoot` lets its roots be dragged among each other: a line shows where the root goes, the list scrolls near its
edges, and a drag starts only past a few pixels, so a shaky click still selects. One whose
owner passes `onToggleSelected` selects several rows: Ctrl+click adds a row or takes it out, a
click starts over, and a context menu on a selected row is for all of them. The database tree
lets go together only what one menu can act on (`_Selectable` in `explorer_panel.dart`): data
sources; the schemas of one data source; its tables and views. Ctrl+click on anything else
starts a new selection, and rows hidden by closing their node leave it, so that nothing out of
sight is changed. The menu then has the actions that take any number: refresh, copy, open data,
truncate (tables only) and drop, and for data sources the colour, read-only and remove.

The interface font size and the data views' font size are separate settings, each typed into a
`NumberBox` and kept within the same bounds. The interface size scales the theme's text styles
(`appTheme`), so the grid and the SQL editor, which set their own sizes, keep theirs. Fixed heights
of rows and bars are written for the base size of 14 and pass through `UiFont.scale`, so they grow
with the text; icons keep their size. A grid row is never lower than its font needs
(`GridStyle.minRowHeight`), whatever the row height setting says.

### Fonts

The interface, the data grid and the SQL editor each have a font family setting; null, the
default, is a family bundled with the apps (`packages/rose_ui/fonts/`, under the SIL Open Font
License, registered with the licence page by `registerBundledFontLicenses`): Inter for the
interface, JetBrains Mono for the grid's data and for SQL, so the apps look the same on every desktop. The desktop's own families are offered by name, the first after
the bundled one. Flutter's own default on Linux is a fixed list (Roboto, then Ubuntu,
Cantarell, DejaVu Sans…), not the desktop's font, so the shell's Linux plugin answers
`FontsApi` (`packages/rose_shell/linux/system_fonts.cc`): `defaults` reads the
`font-name` and `monospace-font-name` keys of `org.gnome.desktop.interface`, which desktops
other than GNOME fill in too, falling back to GTK's `gtk-font-name` for the interface font;
`families` lists the installed families through Pango, each with whether it is monospaced.
`main` asks for the defaults before the first frame, so the text never changes font after it;
the families are listed when the settings first show.

`SystemFonts.resolve` (`packages/rose_shell/lib/src/system_fonts.dart`) turns the settings into `AppFonts`, a theme
extension: a setting left at its default is the bundled family (`AppFonts.inter`,
`AppFonts.jetBrainsMono`, named `packages/rose_ui/…` as Flutter names a package's fonts, and
shown without the prefix). Families are passed to Flutter by name: the engine finds installed fonts
through fontconfig, and characters a family lacks fall back to other installed fonts. The grid
takes its family as `GridStyle.fontFamily`, which its glyph atlas and column fitter use.
`FontChoice` is the picker: a button with the family's name in that family, and a list under it
that narrows as the user types.

The desktop's text scaling (GNOME's *Large Text*, `text-scaling-factor`) reaches Flutter as
`MediaQuery.textScaler`, which every `Text` applies. Fixed heights of the interface (rows,
fields, menus) are given for the base size and taken through `UiFont.scale`; `UiFont.of` folds
the text scaler into the size, so they grow with their text instead of cutting it. The grid
draws its own text in its own font size and ignores the scaler.

### Scrolling

A wheel tick glides: the view scrolls by it in a short animation (100 ms, easing out) instead of
jumping, so the content and the scrollbar's thumb move smoothly however short the list is. Ticks
that come during a glide add to where it goes, and a drag of the thumb takes over at once. While
a glide runs, the scrolled content ignores the pointer, as it does in any animated scroll.

Flutter decides how a wheel tick scrolls in the scroll position, which the controller creates;
neither `ScrollBehavior` nor scroll physics reach it, and a view without a controller makes a
plain one. So every scroll view of the app family takes a `GlidingScrollController`
(`packages/rose_ui/lib/src/gliding_scroll.dart`): a `State` owns one, and a widget without state
builds its view in a `GlidingScroll`, which owns it. Views that take controllers for their axes
take gliding ones: the grid's two, the SQL editor's (`CodeScrollController`). A widget that
handles the wheel itself, such as the tree over its stuck rows or the tab row turning the
vertical wheel into horizontal scrolling, passes the tick to `ScrollPosition.pointerScroll`
instead of jumping, so that it glides the same way. Text fields are left out: the multi-line ones
grow with their text and do not scroll. `test/app/scrolling_rule_test.dart` fails on a
`ScrollController()` or a scroll view without a controller.

## Localization

The interface is translated with `gen-l10n` (`l10n.yaml`): `lib/l10n/app_en.arb` is the source,
with a description for every string whose context is not obvious, and `app_<language>.arb`
holds each translation. The generated `AppLocalizations` is committed; `flutter pub get` and
every build regenerate it when an ARB file changes (`flutter gen-l10n` does it by hand).
Widgets read the strings with `context.l10n` (`lib/l10n/l10n.dart`), which falls back to English
where the app's localizations are not set up, as in a widget test that pumps a bare widget.
The shared widgets of `rose_ui` have ARB files of their own (`packages/rose_ui/lib/l10n/ui_*.arb`,
`UiLocalizations`, read with `context.uiStrings`), which every app lists among its delegates; a
language is offered only when `rose_ui` has it too, which `test/l10n/l10n_test.dart` checks.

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
  `NULL` are the same in every language. So are the colour schemes' names and the grid lab.
- Keys of saved state never use a translated word: an open tree folder is saved under its
  English id, not under its label.

## Commands and shortcuts

User actions are Flutter `Intent`s handled by `Action`s, bound to keys with `Shortcuts`. One
action serves the menu, the keyboard and, later, a command palette.

The keys come from the keymap (`Keymap`, `packages/rose_shell/lib/src/keymap.dart`), which the user
edits in the settings:

- Each command with a shortcut is a value of an enum that implements `CommandSpec`: the
  family's `CommonCommand` (tabs, settings, zoom; `packages/rose_shell/lib/src/commands.dart`) or
  rosebase's `DbCommand` (`lib/state/keymap.dart`). A value holds its scope (the workspace, or
  a table tab being edited, whose shortcuts win there), its default shortcuts and its intent;
  `Keymap.shortcutsOf` builds the `Shortcuts` of a scope. `rosebaseCommands` lists every
  command in the order the settings show them. A new command is a new value, its place in
  that list and its title and description in the ARB files.
- A shortcut (`Shortcut`) is a key and the modifiers held with it (`KeyCombo`), or a modifier
  pressed twice (`ModifierTwice`, `Shift, Shift`). A key matches by its position
  (`PhysicalKeyboardKey`), not by what it types, and is named by its US-layout label
  (`Ctrl+Alt+S`): a shortcut stays on the same keys and has the same name under a Russian, a
  German or a Dvorak layout, and in every interface language.
- On macOS a default shortcut has Command where it is written with Ctrl, and is named by the
  signs of the keys (`⇧⌘Enter`). A command whose keys the system has there (Command+H hides the
  app) or that edit text (Option+Left) gives its own in `macDefaults`: a workspace shortcut comes
  before a text field's keys. Widgets with keys of their own ask `isPrimaryPressed`
  (`packages/rose_ui/lib/src/platform_keys.dart`), never Ctrl; in the grid Command+arrow goes to
  the edge, as a Mac's keyboard has no Home and End.
- A modifier pressed twice fires as the second release ends, when both presses were short
  (500 ms at most, as is the pause) and nothing else was pressed or clicked meanwhile: capitals
  typed with Shift, a Shift+click or a modifier held long never fire it. Which presses were
  alone is followed through every key event (`HardwareKeyboard` handler) and every click (a
  global pointer route), not only those that reach the shortcuts: a field may handle the
  letter typed with Shift before them. The handler is handed again by every keymap that binds
  one, as tests clear the keyboard's handlers.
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

## Empty workspace

Without a tab, the tabs' place shows the logo and a few commands to start with
(`EmptyWorkspace`, `lib/app/empty_workspace.dart`): the global search first, then a new
console, opening a file, the database tree, the next block and the settings, each with its
first shortcut as the keymap has it now, a rebinding showing at once. Each hint is a button
that invokes its command's intent, so it works from the keyboard too. The hints sit in a card;
under it, how to open a data source or a table
from the tree.

## Console toolbar

A console's band holds two `ToolbarRow`s, each with a More menu for what has no room: at the
start Run (bold, in the success colour, with its keys), Run all and Stop, then one pill for where
the queries run, `● source / schema` (the source's mark, the schema marked while none is chosen),
whose menu lists the source's schemas and, in a submenu, the other data sources, and a warning
while no schema is chosen,
as unqualified table names then resolve nowhere; at the end Format, Compact, Explain plan and,
for a console of its own, Save. Explain plan (Ctrl+E) runs the dialect's plan of the selection or
the statement at the caret (`SqlDialect.explain`: `EXPLAIN` on PostgreSQL and MariaDB,
`EXPLAIN QUERY PLAN` on SQLite and Access, whose copy runs in SQLite), as rows. The EXPLAIN is
not the editor's text: it runs unplaced (`run`'s `placed`), marking no statement.

## Console results

A console runs a script of up to 200 statements one by one (`QueryTabNotifier.run` with
`eachStatement`): each is its own query on the tab's connection, so each leaves a result of its
own (`QueryTabState.results`, the last 20) and a message (`messages`: when, how it went, its rows
or the rows it changed, its time, where it is). A result paused at its page while statements
follow ends, keeping its first page (`cut`). The first failure stops the script. A longer script,
such as a dump, runs as one query, which is faster: its messages come from the driver's
per-statement reports, without counts, and only its last rows are kept. The next statement starts
only once the stream of the one before has ended: the stream's end, not its `QueryFinished`,
frees the connection.

The output under the editor (`ConsoleOutput`) has a tab for each result, named by the statement's
kind with what it left (rows, rows changed, error) and a dot for how it went, then Messages and
History, the run's summary (statements, time, errors), a button that gives the output the
editor's place too and one that folds it (Ctrl+J, View → Toggle output) to a line that names it,
sums the run up and unfolds it. The fields of `QueryTabState`'s result are those of the shown
result: switching tabs keeps the one left as it is (filtered, sorted, a later page). A result
with rows shows the grid; one that changed rows, how many; a failure, its code and message, which
statement of the run and which line it was, that the statements before it ran, and buttons to go
there and to copy the error. A message goes to its statement on a click. While a run has nothing
to show yet a progress bar and Stop show; before any, the keys that run (from the keymap). A new
failure, not a failed result shown again, selects where it happened (`QueryTabState.failures`).

The history, the output's last tab, lists the tab's queries or the data source's; each one runs
again as it is from its row or the details (`QueryHistory.onRun`), without going into the editor:
it is not placed (`run`'s `placed`), so it marks no statement and its message has no line.

The editor and the output are kept by `GlobalKey`s; folded or under the output, the other stays
laid out unseen (`Offstage`), so it keeps its focus, scroll and rows. The fold and the size are
the console's and not saved.

## SQL files

A SQL file is edited in a console of its own (`ConsoleTab.file`): Open file (it offers SQL files
beside database files), a file dropped on the window (`desktop_drop`; a database file dropped
there opens as a data source) or a start-up argument ending in `.sql` opens it on the current
tab's data source, or the first one, and the console's source and schema boxes move it to
another. The same file opens in one tab only. Save writes the console's text to its file; on a
console without one, and with Save as, it asks where, confirms replacing a file there and the
console edits that file from then on. The tab shows a file icon, the file's name and a dot while
there are changes not saved; closing it then asks first ([Session](003-state.md#session)).

## Global search

Ctrl+K, Shift, Shift or the field in the title bar (`DbCommand.globalSearch`, rebindable) opens
a window over the app (`lib/app/global_search.dart`), framed like a command palette: a field in
an accent frame, the categories as chips with their counts, the items (tables and columns in the
code font) and, under them, its keys; a field, the categories (All, data sources, tables, columns,
open tabs, settings) with what each holds, and the items found, the best first (fewest
separate runs of the label, then the shortest), their typed letters marked. Up and Down move
and go round from the last item to the first and back, the pages move and stop at the ends, the
list keeps the chosen item in sight, Enter opens, Tab and Shift+Tab change the category, Escape closes; All lists a few
of each category under its name.

- A data source opens a console; a table its tab; a column its table's tab, which goes to the
  column once the rows are there (`columnRequestProvider`); a tab comes to the front; a
  setting opens the settings with it searched for (`settingsSearchProvider`).
- Tables and columns come only from the schemas already read: the schema providers record what
  they read in `schemaIndexProvider`, which the search reads; it never connects to a data
  source or reads a schema itself. Under the items, an `Alert` names the data sources whose
  schemas were not read, so not searched. Tables, columns and settings wait for a query; an
  empty one lists the data sources and the tabs.

## Moving without a mouse

The window is made of blocks the keyboard goes between: the database tree, the tabs, and in a
tab its toolbars, its editors (a console's SQL, a table's filter, a structure tab's tree of
items and their properties) and its grids. Each is a
`FocusBlock` (`packages/rose_ui/lib/src/focus_blocks.dart`) under the workspace's
`FocusBlocks`:

- **F6** and **Shift+F6** (`CommonCommand.nextBlock`, `previousBlock`) go round them in a
  fixed order: the tree, the tabs when they are on top, the tab's blocks from top to bottom,
  the tab column when the tabs are on the right. A block that cannot take the keyboard (a
  hidden tab's, behind `ExcludeFocus`) is left out.
- **Ctrl+Alt+1…5** (`DbCommand.goToExplorer` … `goToGrid`) go to a block of a kind: the one of
  that kind that had the keyboard last, or the next one of it when one has it already (a
  table tab's panel has a console of its own).
- A block says how it takes the keyboard (`FocusBlock.onEnter`): the tree its rows, the tab
  list itself on top and its search field in the column (whose keys the field names), the editor
  its text, the grid its current cell; a toolbar its first button. Tab
  goes through a block's controls before it leaves it (each block is a
  `FocusTraversalGroup`).
- The settings' categories over the page in a narrow window give the keyboard back as they
  close, by Escape or a click beside them. Menus and dialogs are routes: Flutter gives the
  keyboard back to what had it when they close.

The keyboard is always in sight: the tree's selected row, the active tab and the chosen item of
a list are framed (`chosenItemBorder`) while their list has it, a field's frame turns the
accent, a button with it is framed in the accent (`appTheme`), and the grid frames its current
cell in the accent only while it has it (`RenderDataGrid.focused`), in `outline` otherwise. A
block that takes the keyboard without a current item takes its first: the tree selects its
first row, the grid makes the first cell in view current.

## SQL editor

The riskiest component: a Flutter text field is not a code editor. The editor is `re_editor` with
`re_highlight` grammars (`sql` for SQLite and MariaDB, `pgsql`), chosen after a spike (`make bench-editor`, 10,000 lines
of SQL): a keystroke in the middle of the script costs about 5 ms of UI time at p90, with or
without highlighting. Known risk: single frames of 0.2–0.6 s after the first edit of a very
large script (highlighting and layout of the whole text); measure again with the window on
screen before optimizing. A hidden window gets almost no frames, so frame rates measured then
mean nothing; UI time per frame still does.

`re_editor` colors the whole text in an isolate and leaves a script over 4 MB plain. The
console's controller colors such lines itself, one at a time as they are laid out
(`SqlLineHighlighter`, its `spanBuilder`), and so the lines shown before the engine's first pass
ends; a line colored alone does not know a comment or a string opened above it. A long line
costs a few milliseconds and a drag of the scrollbar brings a screen of new lines at every frame,
so a frame colors lines for 4 ms at most: the others show plain and are colored between frames,
the editor laid out again once they are (`ROSEBASE_EDITOR_LONG=true` in the editor benchmark:
a drag's longest frame 770 ms without the budget, 190 ms with it).

`re_editor` is a copy with a fix of ours (`third_party/re_editor/README.rosebase.md`): a scroll
up by more than the view places the lines by estimate, as a scroll down does, instead of laying
out every line between. With wrapped lines the estimate is one line height each, so a slow drag
up still moves the view by the difference as lines come into view. Wrapping is a setting
(`DbSettings.softWrap`, View → Toggle line wrapping, Alt+Z): off, every line is one line high,
the estimate is exact and the scrollbar follows the pointer.

The editor shows its statements (`lib/features/editor/statement_guide.dart`): a play mark before
the line number of each one's first line, a click on which runs it (its outcome, ✓ or ✗, takes
the mark's place once it ran), and the statement at the caret with a bar between its line numbers
and its text and a tint over its lines. Both
are found by splitting only the lines around those in view or the caret (20,000 characters each
way at most), as on every scroll step and key; a statement that begins above that window is not
marked. Under the editor a status line gives the caret's line and column and the statement it is
in, of how many, and of what kind (its first word, two for CREATE, ALTER and DROP): that reads
the whole script, so it is worked out once keys rest for 250 ms, in an isolate past 200,000
characters.

The editor shows names before pieces of its statements, each in a box
(`lib/features/editor/sql_hints.dart`, `inline_hints.dart`; `DbSettings.inlineHints`, on by
default): the column each value of an INSERT goes into (from its column list, or the table's
columns when it has none), and so for the items of an INSERT's SELECT, the rows of
`(VALUES …) AS t(a, b)` and the body of `WITH t(a, b) AS (…)`; the names of a row compared with
values (`(a, b) IN ((1, 2), …)`); and the parameter a literal is passed for, by the routines the
schema reader lists (`SqlDialect.routineParametersQuery`) or the dialect's built-in functions
(`lib/drivers/sql_functions.dart`). A function's argument gets a name only when it is a literal:
a column or an expression says what it is, and a name before every argument is noise. A piece
that ends in its own name (`SELECT a` into column a) gets none. The columns and routines come
from the console's completion source, loaded on first use; the editor lays its lines out again
once they arrive.

Text put into a line would move every position the editor and the console count, so the span
builder gives the character before a piece letter spacing as wide as the name, and a painter
over the editor draws the name there; a piece at the very start of its line has no character to
widen and no name. The hints are worked out for the lines around the one laid out (up to 20,000
characters each way), each statement parsed once while its text stays (a key re-parses one).

A dump's INSERT can run for megabytes below its column list. Once the text rests for 400 ms,
`HintIndexer` (`hint_index.dart`) indexes every INSERT longer than 16,000 characters: its
lines, its column list and a row start about every 8,000 characters. A line inside one is read
from the last indexed row above it. The index is built on the interface isolate between frames,
4 ms at a time, reading a piece of lines at a time and the last tokens of a piece again with the
next (`scanSql` keeps no string of its tokens). An isolate was tried: the text has to be copied
to it, and copying a script of tens of megabytes, as heap or as transferable memory, brought a
collection of the heap that holds the script, a pause of 30 to 60 ms. An index of as many lines
as the text stays in use while a line is edited, where its rows still begin as indexed.

The gutter is the line numbers (right-aligned in room for three digits), a gap as wide as the
two digits left free before short line numbers, and a column for statement outcomes. Times are
painted over the editor after the text of a statement's last line: `re_editor` reports its
visible lines (with their offsets, scrolling applied) only to the indicator builder, so the
painter takes them from there and starts at the gutter's right edge.

The editor's context menu opens on a secondary click (`re_editor` asks for it as a desktop
selection toolbar, `SqlEditor`'s `toolbarController`) and with Shift+F10 or the Menu key, at the
caret's line. It holds the owner's actions first (a console's Run and Run all), then Cut, Copy,
Paste and Select all, then the owner's again (Format and Compact), then Undo and Redo; a
keymap command shows its keys.

Format SQL (Ctrl+Alt+L) and Compact SQL (Ctrl+Alt+Shift+L) reshape the selection, or the whole
text, as one edit to undo (`lib/features/editor/sql_format.dart`). Both change only the space
between tokens, read by the dialect's rules for strings, quoted names and comments (MariaDB's `#`
and backslashes, PostgreSQL's `$tag$` and `E'…'`, Access' `#dates#` and `[names]`), so a
statement means what it meant; the case of words stays. Format puts clauses on lines of their
own; the items of SELECT and SET, the columns of a CREATE TABLE and of an INSERT, the values
of each row of VALUES (`VALUES (`, then `), (` between rows) and the conditions joined by AND
and OR one a line; and indents
subqueries; inside other parentheses (a function's arguments, OVER) nothing moves. Compact puts
each statement on one line. Both space commas and parentheses alike: none before `,` `;` `)` nor
after `(`, one after `,`. A selection grows to the whole statements it touches, so a piece of a
CREATE TABLE is laid out as its statement has it. The code in view and at the caret stays so:
as only space changed, `reshapedOffset` finds it again by the code before it, and the new text
is set as one value (`runRevocableOp`, one edit to undo) rather than by `replaceSelection`, which
scrolls on to the end of what it put in. A text over 100,000 characters is reshaped in an
isolate (5 MB: half a second), and left alone if it was typed into meanwhile; the isolate is
started from a top-level function, as a closure made in the console's state would carry the
state, app database and all, which no isolate can take.

Completion runs on every key, so it never reads the whole script: `statementAtCaret` splits
only the lines within 20,000 characters of the caret (at most 1,000 lines each way), read segment
by segment from `CodeLines`, and the caret's offset comes from the lines' lengths, never from
`controller.text`. On a script of 100,000 lines that is about 0.3 ms a key instead of 120 ms
(`make bench-editor`, with `--dart-define=ROSEBASE_EDITOR_LINES=100000` for that size; it
prints completion's time per key). A statement longer than the window is cut, and a comment or
string opened before it may be split wrongly, which completion survives.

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
