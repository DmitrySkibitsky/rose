# Rosebase changelog

Every release of rosebase has a section here, and the GitHub release takes its notes from it. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions follow
[Semantic Versioning](https://semver.org/) (`docs/development.md#releases`).

`make release APP=rosebase` drafts **Unreleased** from the `feat`, `fix` and `perf` commits
that changed rosebase or a shared package since its last release (git-cliff, `cliff.toml`) and
cuts the release once the draft is rewritten for users: what they notice, under **Added**,
**Changed**, **Fixed** or **Removed**.

## [Unreleased]

## [0.8.0-beta.4] - 2026-12-22

### Added

- On Linux and Windows a setting, Window buttons, hides any of the title bar's minimize, maximize
  and close buttons: under a tiling window manager windows are seldom minimized or maximized.
- Dragging a data source's title in the tab column moves all its tabs together.

### Fixed

- A drop-down or a button in the settings keeps its width whatever it shows, so the text beside it
  no longer jumps when the value or the update status changes.

## [0.8.0-beta.3] - 2026-12-22

### Added

- The list that picks the databases or schemas a data source shows works from the keyboard: Up
  and Down move, Enter ticks or unticks and keeps the list open, Escape closes, and Tab reaches
  Select all and Deselect all.
- In the global search, Up on the first item goes to the last one and Down on the last to the
  first; the list keeps the chosen item in sight.

### Changed

- A console's messages scroll smoothly after a script of thousands of statements, the scroll bar
  dragged too.

### Fixed

- Stopping or running a very long script, such as a dump, no longer freezes the window: the
  history and the output show the start of its text.
- In the database tree, Right opens a closed node and stays on it; a second Right goes into it.

## [0.8.0-beta.2] - 2026-12-20

### Changed

- The Flatpak downloads a newer version itself, with its progress, and checks that it is the
  release's. The file goes into the Downloads folder, and the update window gives the
  `flatpak install` command for it, with a button that copies it.

### Fixed

- Linux: files dragged from a file manager onto the window open, under niri and other Wayland
  desktops whose X11 support passes no drag and drop. Rosebase now runs as a Wayland window
  there.

## [0.8.0-beta.1] - 2026-12-20

### Added

- SQL files in the console: open one, or drop it on the window, edit it, save it and run it.
  The console's toolbar picks the data source it runs on.
- Running a script shows a result tab and a message for each of its statements. A statement can
  be run from the mark beside it, and the editor shows the one at the caret and where it is in
  the script.
- Inline hints in the SQL editor: the column each value of an INSERT goes into, in `VALUES`,
  `INSERT … SELECT` and row comparisons, and the name of the parameter a literal is passed for in
  a function call. A setting turns them off.
- Formatting SQL for reading, or compacting it to a statement a line; the rows of an INSERT are
  laid out one a line.
- Explain plan, a context menu in the editor, and a toolbar of named actions whose overflow goes
  into a menu.
- A query from the history runs again as it is.
- The results under the editor fold to their tabs.
- A setting and a command to wrap long lines or scroll sideways.
- A data source's tabs sit under it, led by its colour, and a table's tab names its data source.

### Changed

- Very large scripts stay responsive: completion and hints read only the lines around the
  caret, formatting runs in the background, and a scroll far up no longer lays out every line on
  the way.

### Fixed

- Exporting asks before replacing a file that is already there.
- Scripts over 4 MB are coloured.
- Formatting keeps the view where it was.
- The history button hides the history it showed.
- Long menu items are cut short instead of overflowing, and the database tree's title is no
  longer cut short while it has room.
- The update button in the title bar is an icon with a tooltip.

## [0.7.0-alpha.1] - 2026-12-17

### Added

- Microsoft Access files, `.accdb` and `.mdb` from Access 97 to 2019, on Linux, Windows and
  macOS, without Access or a driver: open one like a SQLite file. Its tables and saved queries
  are in the database tree, and the console runs Access SQL, with crosstab queries
  and about ninety of Access' functions, such as `IIf`, `Format` and `DLookup`. A file encrypted
  with a password asks for it and keeps it in the keyring only if you tick "Remember".
- Changing Access files. Rows are edited in the grid and by SQL, attachments and multi-valued
  columns included; relationships are enforced and cascade as in Access, and tables, columns and
  indexes can be created. **This is new and was checked without Access itself:** before its first
  change to a file Rosebase puts a copy beside it, `<name> (backup <date> <time>)`. Keep it until
  you have opened the changed file in Access. Files of Access 97, and a file that is open in
  Access, are read-only.
- Access forms and reports. A form opens as it was drawn, with its records, subforms, lists and
  pictures; records are edited, added and deleted in it, and its macros run. Reports are shown page
  by page. VBA code is shown but never run. The forms of Access 97 and 2000 are not read yet.
- Menus in the title bar: File, Edit, View, Query and Window, with every command and its shortcut.
- A status bar: the data source of the tab and its connection, what the last query returned and
  how long it took.
- The panel beside a table's rows shows the table's structure and its relations: the tables it
  refers to and those that refer to it.
- Pin a table to the top of its data source: "Pin to the top" in its menu.
- A folder of 30 tables or more groups those whose names start alike, such as `members_…`, and
  the tab column on the right groups the tabs by data source. Both can be turned off in the
  settings.
- "Confirm before submitting" in the settings shows the statements that write a table's changes
  before they run. It is off by default.
- Select or deselect all the schemas found by the search in a data source's schema list.

### Changed

- A new look for the whole app: the database tree, the tabs, the grid, the settings and the
  global search, with the fonts Inter and JetBrains Mono built in. Fonts you chose yourself stay.
- Rosebase draws the window's title bar itself, with the settings and the search in it. On macOS
  the window keeps the system's buttons.
- The global search also opens with Ctrl+K (⌘K on macOS) and from the field in the title bar.
- The settings mark what you changed and reset it one by one, and a setting that does not apply
  says why.
- Toolbar actions that do not fit go into a "More" menu instead of scrolling out of sight.
- NULL is written as `NULL` in italics instead of `<null>`.
- The window is never narrower than the database tree, a table's toolbar and the tabs need: 920
  pixels at the normal scale.
- The accents of the Gruvbox, Solarized Light and Rosé Pine Dawn schemes fit their colours better.

### Removed

- Hiding the database tree and the tab column, with their buttons and the shortcuts Alt+1 and
  Alt+2. Ctrl+Alt+1 and Ctrl+Alt+2 still take the keyboard there.

### Fixed

- A connection of the database tree could stay open after its data source was closed while it was
  still connecting.

## [0.6.0-alpha.1] - 2026-12-14

### Added

- Updates. Rosebase checks for a newer version when it starts and once a day, and shows
  "Update to …" in the header of the workspace; it opens the notes of every version since yours.
  An alpha or beta is offered only to those who run one, and the check can be turned off in
  Settings → About → Updates.
- The AppImage, the Windows app and the macOS app install a newer version themselves and restart:
  the download is checked against the release's signature first. The deb, the Flatpak, the
  archive and the Nix package say how to update them. Updating by the app itself works from this
  version on: to reach it, install it by hand once.
- Settings → Backup → Settings file: export the settings and the keyboard shortcuts to a file and
  import them, such as on another computer. Data sources, passwords, history and open tabs are
  not in it. An import shows which settings change and can be undone.
- Settings → Backup → GitHub Gist: save the same file to a secret gist of your GitHub account and
  restore it from there. Signing in asks only for access to your gists.

## [0.5.0-alpha.1] - 2026-12-11

### Added

- Rosebase for Windows 10 and newer, x64: an installer that needs no administrator rights.
  Passwords are kept in the Credential Manager, and an SSH tunnel takes keys from the OpenSSH
  agent service of Windows. The installer is not signed yet, so Windows may warn of an unknown
  publisher.
- Rosebase for macOS 12 and newer, Apple silicon and Intel: a disk image. Passwords are kept in the
  Keychain, and shortcuts use Command, such as ⌘T for a new console and ⌘, for the settings. The
  app is not notarized by Apple: the first start has to be allowed in System Settings → Privacy &
  Security, and after an update macOS may ask again whether Rosebase may read its passwords.

### Fixed

- The AppImage starts on NixOS with `appimage-run`. It ended there at once with
  `libepoxy.so.0: cannot open shared object file`.

## [0.4.0-alpha.3] - 2026-12-11

### Added

- Linux packages beside the archive: a deb for Debian and Ubuntu, an AppImage that runs without
  installing, and a Flatpak. The Flatpak keeps its data apart from the other packages, and a
  SQLite file in a folder its sandbox does not open, such as `/var/www`, is refused with the
  command that allows the folder.

### Fixed

- The app starts on Debian 12 and Ubuntu 22.04. Earlier releases ended there at once with
  `undefined symbol: g_once_init_enter_pointer`.

## [0.4.0-alpha.2] - 2026-12-11

### Added

- Drop a MariaDB database or a PostgreSQL schema from its menu in the database tree, after a
  dialog that shows the statement. The tabs of its tables are closed, consoles stay. PostgreSQL
  drops a schema that is not empty only with CASCADE. When it is the data source's default
  database, the dialog says so and the data source is left without one.
- Select several rows of the database tree with Ctrl+click: data sources, the databases of one
  data source, or its tables and views. Their menu acts on all of them: refresh, copy, open data,
  truncate and drop, and for data sources the colour, read-only and remove. When some cannot be
  dropped, the others are, and the dialog keeps the rest with the reason, to try again.

### Fixed

- In a narrow window the tab column on the right folds away sooner, while there is still room
  for the content beside it.

## [0.4.0-alpha.1] - 2026-12-11

### Added

- SSH tunnels for PostgreSQL and MariaDB data sources: sign in to the SSH server with a
  password, a key file (with or without a passphrase) or your SSH agent. The SSH password and
  the passphrase are kept in the keyring. The server's host key is shown the first time to be
  trusted; a key that changes later is refused, and the data source's dialog can forget the
  trusted one. A PostgreSQL data source cannot use TLS `verify-full` through a tunnel.
- Read-only data sources, from the data source's menu or its dialog: the database itself
  refuses changes (SQLite opens the file read-only, PostgreSQL and MariaDB sessions are
  read-only). Editing rows, import, executing structure changes, rename, truncate and drop are
  off and say why; a lock shows beside the data source and on its tabs. Switching it connects
  the open tabs again in the new mode. A console can still turn a server session back with SQL.
- A colour for a data source, from its menu: it marks the data source in the tree, its tabs and
  its consoles.
- Data sources can be dragged into the order you want in the tree. A new one comes last, and
  using one no longer moves it to the top; the order you had is kept.

### Changed

- A lost connection is now told and handled: the tab says the connection was lost and its next
  query connects again. Submitting rows says whether nothing was written, the changes may have
  been written (the connection broke during the commit), or the server rolled back an open
  transaction; the changes stay pending. A MariaDB structure change runs one statement at a
  time and says which ones ran. The database tree connects again by itself.
- The hints shown when no tab is open sit in a card.

### Fixed

- The tab column on the right no longer changes width with the titles of the tabs you open: it
  starts as wide as the database tree and keeps the width you give it. Its width is reset once.

## [0.3.0-alpha.1] - 2026-12-10

### Added

- A local log of the app's starts, connections and errors, in `~/.local/state/rosebase/logs/`
  on Linux: a few rotated files of about 1 MiB. It holds no passwords, queries, values, host
  names or file paths.
- Report a problem (Settings, About): opens GitHub's bug report form with the version and the
  system filled in. The end of the log goes in only if you tick it after seeing it, and a button
  opens the log's folder to attach the files themselves.
- A privacy policy, in the repository and in Settings, Privacy: what the app keeps on your
  computer and what it sends over the network. Its links open in the browser.
- Settings, About: the version and build, copied with the system's for a problem report, the
  changelog and the issues on GitHub, and the licences of the app and the packages it is built
  with.

### Fixed

- Removing a data source also removes its query history; the history of data sources removed
  before is deleted on the first start.

## [0.2.0-alpha.3] - 2026-12-10

### Added

- Search everywhere with Shift, Shift: data sources, the tables and columns already read, open
  tabs and settings, in categories. The search never connects by itself and says which data
  sources it could not search. Pressing a modifier twice is a new kind of shortcut that can be
  rebound in the keymap.
- The whole window works without a mouse: F6 and Shift+F6 go round the database tree, the tabs,
  the toolbar, the editor and the grid, and Ctrl+Alt+1…5 go straight to each, showing a hidden
  pane first. Buttons and the grid's current cell show clearly where the keyboard is.
- A context menu on grid cells: copy, copy as CSV, TSV, JSON or INSERT statements, edit, set
  NULL, revert values, filter the rows by the value, show the value, and add, duplicate, delete
  or restore rows. What cannot be done to the cell is disabled.
- A button on a table's toolbar lists its columns with their types and keys; choosing one takes
  the grid to it.
- The calendar of a date cell works from the keyboard: Down enters it, the arrows and Page
  Up/Down walk it, Enter takes the day, Escape goes back to the cell.
- Without open tabs, the workspace shows the logo and the commands to start with, each with its
  shortcut.

### Fixed

- Escape closes the database tree shown over the tabs in a narrow window when the keyboard is in
  the tree.

## [0.2.0-alpha.2] - 2026-12-09

### Added

- Context menus open from the keyboard with Shift+F10 or the Menu key: a database tree row's
  menu, and in the grid the menu of the focused cell's column.
- Selecting all cells, copying them and editing a cell are commands of the keymap and can be
  rebound in the settings.
- Screen readers hear the tree's rows (open or closed, selected), which tab is shown, the grid's
  size and the focused cell.

### Changed

- Rows arriving in a console no longer slow down its editor and toolbar, and moving the mouse
  over the grid costs less.

### Fixed

- Rows and fields grow with the desktop's text scaling instead of cutting the text.
- A double click on a tree node's arrow opened and closed it again.
- Closing a tab frees its editor and closes its connections.
- A connection whose driver fails while connecting shows the error instead of waiting forever;
  an unexpected error in a query ends that query, not the connection.
- The app starts when the saved state of the database tree is damaged.
- The run icons and edited cells take their colours from the colour scheme.
- "Not connected" in the structure tab is in the interface language.

## [0.2.0-alpha.1] - 2026-12-07

### Added

- Narrow windows: the database tree, the tab column and the settings' categories fold to a strip
  when there is no room for them, and open over the content with their button, Alt+1 (the tree)
  or Alt+2 (the tabs). Forms and toolbars fit a small window too.
- Consoles: choose the database or schema the queries run in. A table's console starts in the
  table's own.
- Query history: each query shows the data source and the database it ran in.
- Database tree menus: add columns, keys and indexes, rename, drop and truncate, copy a name or
  the DDL, refresh a single table, folder or schema. Dropping and truncating a table show the
  statement first; other changes wait in the structure tab until Execute.
- Open a column's structure from its header menu in a table tab.

### Changed

- The tree refreshes by itself after a console changes the schema.
- A table has one structure tab: choosing another column or index goes to it there and keeps the
  changes not yet executed.
- Pinned tabs stay in view while the others scroll.
- The mouse wheel scrolls smoothly everywhere.
- Removing a data source asks first.
- The window has a minimum size, which follows the interface scale.

### Fixed

- Modify Index on the index of a primary or unique key opens that key; it used to choose nothing.
- Names in the database tree are no longer cut short to make room for the details beside them.

## [0.1.0-alpha.1] - 2026-12-01

### Added

- Data sources: SQLite, PostgreSQL and MariaDB, browsed in a database tree with search, schema
  selection and passwords kept in the desktop keyring.
- Query consoles: SQL highlighting, completion of keywords, tables and columns, output and
  history tabs, a searchable query history per data source.
- Table tabs: paging, filtering and sorting, editing rows (also in tables without a primary key)
  with a preview of the statements before they are written.
- Table structure: edit a table's columns, keys, foreign keys, indexes, checks and triggers in a
  tab of its own, with the DDL shown before it runs.
- Grid: stays smooth on results with hundreds of columns and millions of rows; cell, row and
  column selection copied as TSV, pinned and hidden columns, a transposed view, a side panel with
  the row as fields and the value, export to CSV, TSV, JSON or SQL `INSERT` statements, import of
  CSV and TSV.
- Workspace: tabs that can be pinned and reopened, colour schemes (Everforest by default) with a
  high-contrast mode, an interface scale, a configurable keymap, 13 interface languages; tabs,
  consoles, the tree, pane sizes and the window are restored on start.
- The release stage (Alpha, Beta) beside the app name, with the version in its tooltip.
- Install from the Linux x64 archive of a release, or on NixOS from the flake's package and
  overlay.
