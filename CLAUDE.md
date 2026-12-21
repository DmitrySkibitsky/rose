# rosebase — notes for AI agents

A desktop database client in Flutter, Linux first; the goal is a data grid that stays fast on
very wide and long result sets. Requirements, commands and environment notes:
`docs/development.md` and `make help`. Design decisions: `docs/architecture/` (index in `README.md`).

Rosebase is the first app of a family that shares its look and frame: the repository is a pub
workspace with the apps under `apps/` and shared packages under `packages/`
(`docs/architecture/006-app-family.md`). Paths under `lib/`, `test/`, `linux/` and `assets/` in
these notes are inside `apps/rosebase/`.

## Rules

Ground rules, workflow, the definition of done, test rules and the pull request template are in
`CONTRIBUTING.md`, imported here and binding for agents:

@CONTRIBUTING.md

On top of it, for agents:

- Commit only when the user explicitly asks for a commit; finishing a task is not a request.
- Changes that do not depend on each other go into separate commits, even when they were made
  in one task (a fix found on the way is its own commit).
- Open the pull request and report; merge only when the user asks.
- Pull request bodies follow `.github/pull_request_template.md`, every section filled in.
  **AI assistance** is one line: the tool, the exact model ID, the parts it wrote, and what a
  person checked, only if the user said they did. No "Generated with …" line and no AI
  co-author trailer, whatever a tool's default says.
- "Self-contained" also rules out work databases and real credentials.
- `make bench` opens a window on the user's screen for about half a minute: say so before running
  it.

## Environment facts

The development machine is NixOS; terminals usually run inside Orca. Details and fixes are in
`docs/development.md#environment`.

- Run every Flutter, Dart and make command in the dev shell: `nix develop -c <command>`, make
  and `flutter pub get` at the repository root. direnv
  does not load in non-interactive shells, and outside the dev shell the variables listed below
  break native builds.

- The `flutter` wrapper and `FLUTTER_ROOT` must come from the same nixpkgs package. A mismatch
  shows as `Could not find an option named "--track-creation-locations"`.
- Linking errors with undefined `GLIBC_2.43`/`GLIBC_2.44` symbols mean an older toolchain or
  `-L/usr/lib` from an FHS sandbox leaked in, not a project problem.
- The app runs as a native Wayland window (Flutter before 3.50.2 deadlocked there,
  flutter/flutter#196529). No window plus a live VM service means no first frame: check
  `ext.flutter.didSendFirstFrameRasterizedEvent`.
- Scripted UI checks: start the app with `GDK_BACKEND=x11`; `xdotool key`/`type --window` and
  `import -window` work on its XWayland window only while it has the desktop focus (not under
  the script's control); synthetic mouse clicks never arrive. Prove behaviour with widget tests
  first.
- PostgreSQL tests need `ROSEBASE_PG` (`make pg-start` prints it), MariaDB tests
  `ROSEBASE_MARIADB` (`make mariadb-start`), SSH tunnel tests `ROSEBASE_SSH` (`make ssh-start`);
  the real-keyring test needs `ROSEBASE_KEYRING=1`.
  The machine also runs a system MariaDB on port 3306: never use it, the tests' server is on
  53306. Never run `psql` without `PGPASSWORD`: it waits for a password and
  hangs the command.
- `kernel.yama.ptrace_scope` is 1: gdb cannot attach to a running app; start it under gdb
  (`nix shell nixpkgs#gdb`) to get native stacks.

## Architecture facts

- The grid is a single render object (`RenderDataGrid`). `TwoDimensionalScrollable` handles input
  and scrollbars and hands it two `ViewportOffset`s; the render object applies content dimensions
  in `performLayout` and repaints on offset changes.
- Paint statistics are polled, not notified: listeners must not fire during the paint phase.
- Cell text is drawn from a glyph atlas (`lib/grid/text/`): white glyphs tinted per sprite with
  `BlendMode.modulate`, all visible text in one `drawRawAtlas` call. Glyph positions in the
  atlas never move (rebuilds copy the old texture), so cached `CellTextRun`s stay valid. Cell
  origins and baselines are snapped to physical pixels; 4 subpixel variants per glyph keep
  proportional spacing.
- Pending edits live beside the rows (`EditedTable` in `lib/core/table_edits.dart`), never in
  the fetched columns; the grid only tints cells and opens a cell editor. Design and the
  one-row-per-statement rule: `docs/architecture/005-editing.md#editing-data`.
- A table's definition is changed in a `StructureTab`: `TableStructure` (`lib/drivers/structure/`)
  numbers the items as read and finds changes by that `origin`, never by name; each `DriverKind`
  has a `StructureDialect` that writes the statements. SQLite's definitions are read from its
  CREATE text (`sqlite_ddl_parser.dart`). Design: `docs/architecture/005-editing.md#editing-structure`.
- The cell editor is outside the grid's `Focus`: key events bubble up the focus chain, and the
  grid's arrow keys would otherwise take them from the text field.
- The grid's commands (select all, copy, edit) are intents it acts on, bound by the keymap's
  `DbScope.grid` commands that its owner passes as `DataGrid.shortcuts`; Enter, typing and
  Shift+Enter are the grid's own keys, since the keymap takes no Shift with a key that types.
- `paints` matchers: a `Paint` keeps its colour as float32, so compare `color.toARGB32()`, not
  `Color`s.
- Text that needs shaping (combining marks, RTL, surrogate pairs) or does not fit a full atlas
  falls back to `Paragraph`; `isAtlasCodeUnit` decides.
- Uncached text is built within `RenderDataGrid.textBudgetMicros` per frame; the rest is
  deferred and repainted from a post-frame callback. Widget tests must `pumpAndSettle` before
  asserting on painted cells.
- The log (`packages/rose_log`, `docs/architecture/007-diagnostics.md`) holds no user data by
  construction: a `Log` call's message is a string literal (`log_rule_test.dart`), what varies
  goes into `LogValue` fields (numbers, flags, enum names, durations), and an error is logged as
  its type and stack, never its text. Workers get the log through `WorkerConnection.spawn`.
- Result sets are columnar typed arrays (`lib/core/`). Chunks cross isolates through
  `encodeChunk`/`decodeChunk` (`TransferableTypedData`); never send a `ColumnarTable` through a
  port directly, the receiving UI isolate would copy every list and string.
- A read-only data source is enforced by the database (a read-only file or session), never by
  checking SQL text; the interface only turns writes off and says why
  (`docs/architecture/005-editing.md#read-only-data-sources`).
- A lost connection is a `ConnectionLost` from the driver, and `DatabaseConnection.lost` between
  queries. A write that meets one says what became of it, by where it came, and never connects
  again in the middle of a transaction (`docs/architecture/005-editing.md#broken-connections`).
- An SSH tunnel belongs to its connection's worker: `SshTunnel` forwards a loopback port the
  driver connects to. Host keys are trusted on first use in the app database, never accepted
  unchecked (`docs/architecture/002-drivers.md#ssh-tunnels`).
- Access files are read by our own reader (`lib/drivers/access/`, pure Dart): a statement copies
  the tables it names into an in-memory SQLite database in the worker and runs there, through the
  SQLite driver's `SqliteRunner`; the file's catalog is in the copy's `jet` schema
  (`docs/architecture/008-access.md`).
- Rows are written into an Access file by the copy's changes: temporary triggers record them, and
  `AccessWrites` writes them into the file before the copy keeps them (a savepoint around a
  statement, or before `COMMIT`). Every index is rebuilt from its entries; what the writer does
  not handle makes a table read-only with a `TableWriteBlock`, never a guess. Tests write only
  into copies of the test files: `AccessConnection.open` takes `readOnly` explicitly
  (`docs/architecture/008-access.md#writing-rows`).
- Every statement on an Access source is Access SQL, the app's own included: the runner's
  `translate` hook rewrites it for SQLite, operators that differ become `acc_op_` functions and
  Access' functions `acc_` ones, registered in Dart. Saved queries are rebuilt from
  `MSysQueries` and become views when a statement names them
  (`docs/architecture/008-access.md#access-sql`).
- An Access form's events run only as macros (`MacroRunner`). VBA is read from the file and
  shown, never run: a VBA event shows the procedure it would run
  (`docs/architecture/008-access.md#vba`).
- Drivers (`lib/drivers/`) run each connection in its own isolate; the SQLite specifics (one
  statement prepared at a time, raw API, interrupt via a borrowed handle, byte offsets in
  errors) are in `docs/architecture/002-drivers.md#drivers`.
- App state is in Riverpod providers under `lib/state/` (table in `docs/architecture/003-state.md`).
  `state` never imports `features`. Providers cannot change while the widget tree builds: start
  work from `initState` in a post-frame callback.
- Tabs live in an `IndexedStack`; hidden ones are wrapped in `ExcludeFocus`. The active
  console's editor takes the focus when its tab comes to the front, unless the tab list has
  the keyboard (`TabFocusScope`): Enter there hands it to the content.
- Widget tests that build the SQL editor run with
  `variant: TargetPlatformVariant.only(TargetPlatform.linux)` (`testDesktop` in
  `test/support/workspace.dart`): `re_editor` picks a mobile code path on the test default
  platform (Android), where Enter handling swallows Ctrl+Enter. Its platform flags are computed
  once per test isolate, so every editor test in a file must use the variant. `re_editor` draws
  text itself: assert on `controller.text`, not with `find.text`.
- The workspace is a `FocusScope` inside its `Shortcuts`: a widget that drops the focus (the
  editor does on a click elsewhere) must not leave it above the shortcuts.
- The editor drops its focus on a pointer press outside it, after anything that requested the
  focus on the same press: a panel that takes the keyboard on a click requests it on release
  (the database tree does).
- `UiScale` sits between the screen and the navigator, so dialogs, menus and overlays are laid
  out in scaled coordinates. Never place one with a screen position (`globalPosition`,
  `localToGlobal()` without `ancestor`): convert it with the overlay's `globalToLocal`, or
  `localToGlobal(..., ancestor: overlay)`. `PopupMenuButton` and `DropdownButton` already do.
  Test a popup's position at a scale other than 1.
- `UiScale` must keep the same widget structure at every scale, 1 included: a structural change
  moves the whole app in the tree and, under GTK, loses the keyboard focus.
- Every drop-down, popup or context menu is a `showChoiceMenu` (`MenuButton`, `SelectBox`,
  `SelectField` in `packages/rose_ui/lib/src/choice_menu.dart`), never `PopupMenuButton`,
  `DropdownButton` or `showMenu`: it opens under its widget and searches as the user types.
  Every item of a context menu, or of any menu of actions, has an icon (`Choice.leading`); lists
  of values do not. A list that ticks several values is a `showCheckMenu` (`check_menu.dart`),
  with the same keys (`docs/architecture/004-interface.md#visual-style`).
- Every error, warning or notice the user is shown is an `Alert`
  (`packages/rose_ui/lib/src/alert.dart`): in place, `dense` in a list row, or `showAlert` instead of
  a plain `SnackBar`; never text in the error colour
  (`docs/architecture/004-interface.md#visual-style`).
- Everything that cannot be undone is confirmed in a `ConfirmDialog`
  (`packages/rose_ui/lib/src/confirm_dialog.dart`), never in an `AlertDialog` of its own: Cancel has
  the keyboard, and the dialog stays while the work runs
  (`docs/architecture/004-interface.md#visual-style`).
- Every pane is a `Panel` (`packages/rose_ui/lib/src/panel.dart`): header band, line, body with
  `Panel.inset`. Build new panes and toolbars from it instead of setting heights and paddings
  by hand, so that lines and first items of neighbouring panes stay level
  (`docs/architecture/004-interface.md#visual-style`).
- Every toolbar of actions is a `ToolbarRow` (`packages/rose_ui/lib/src/toolbar_row.dart`), never
  a row in a horizontal scroll view: the actions it has no room for go into its More menu, so each
  `ToolbarAction` gives its menu item (icon, name, shortcut, or a submenu for a control that is a
  menu) (`docs/architecture/004-interface.md#visual-style`).
- Everything clickable shows the hand: the theme gives Material's buttons, checkboxes and
  switches `WidgetStateMouseCursor.clickable`, every `InkWell` names `mouseCursor`
  (`test/app/cursor_rule_test.dart`), and a clickable widget of our own sets the cursor in its
  `MouseRegion` (`docs/architecture/004-interface.md#visual-style`).
- Every tree is a `TreeView` (`packages/rose_ui/lib/src/tree_view.dart`): rows built flat with their
  level; the view gives sticky open nodes, the search field and the keyboard
  (`docs/architecture/004-interface.md#visual-style`).
- Every scroll view takes a `GlidingScrollController` (`packages/rose_ui/lib/src/gliding_scroll.dart`),
  never a plain `ScrollController` or none: the wheel glides only through its scroll position. A
  stateless widget builds its view in a `GlidingScroll`; code that handles the wheel itself calls
  `ScrollPosition.pointerScroll` (`docs/architecture/004-interface.md#scrolling`).
- `packages/rose_ui` is the shared look of the app family (`docs/architecture/006-app-family.md`):
  it depends only on Flutter, `material_ui` and `intl`, has its own ARB files
  (`packages/rose_ui/lib/l10n/ui_*.arb`, read with `context.uiStrings`) and takes what varies as
  arguments and callbacks; a shared widget never asks which app it is in.
- A link opens through `linkOpenerProvider` (`openLink` in `rose_shell`, web addresses only)
  and a folder through `folderOpenerProvider`, never `url_launcher` directly, so that tests can
  fake them.
- `packages/rose_shell` is the family's frame: keymap and `CommonCommand`, `ShellDatabase`,
  pane sizes, `SessionWriter`, `ShellSettings`, `AppSpec`, `ShellApp` (every app's root, which
  lists `UiLocalizations.delegate`) and a Linux plugin for the window's geometry, its title
  bar and the desktop's fonts (`docs/architecture/006-app-family.md`).
- Every resizable block keeps its size between sessions: a `SplitView`
  (`packages/rose_shell/lib/src/split_view.dart`) requires a `Pane`, whose size `paneSizeProvider`
  saves; the main window's geometry goes through `WindowGeometry`
  (`docs/architecture/003-state.md#pane-sizes`).
- The tabs, each console's text and the tree's open nodes and scroll are restored on start
  (`docs/architecture/003-state.md#session`). What changes on every key or scroll step is written through
  `SessionWriter`, which also writes on exit; a restored tab connects when it is first shown.
- Shortcuts come from the keymap (`packages/rose_shell/lib/src/keymap.dart`,
  `docs/architecture/004-interface.md#commands-and-shortcuts`): a command is a value of an
  enum implementing `CommandSpec` (`CommonCommand`, rosebase's `DbCommand`) with its scope,
  defaults and intent, matched by physical key and named by its US-layout keys. Defaults are written with Ctrl and become Command on
  macOS, or the command's `macDefaults`; a widget's own keys ask `isPrimaryPressed`, never
  `isControlPressed` alone. Never write a command's keys into an interface string or a
  `SingleActivator`; tooltips take them from `keymapProvider`.
- `main.dart` opens the workspace; the grid lab needs `ROSEBASE_LAB=true` (or a lab start-up
  option such as `ROSEBASE_AUTOBENCH`).
- Interface text lives in `lib/l10n/app_en.arb` and its translations, read with `context.l10n`;
  a new string gets a key in every `app_*.arb` (`docs/architecture/004-interface.md#localization`). Layers
  below `features` return types, not text, for what the user is told.
- `package:flutter/material.dart` is deprecated since Flutter 3.47: import
  `package:material_ui/material_ui.dart`.
- The Linux window is shown from the first-frame callback (`my_application.cc`): if no frame is
  produced, no window appears.

## Enums, not strings

- A closed set of values (database kinds, menu actions, modes, formats) is an `enum`, never
  string or int constants compared by value.
- What belongs to each value (a label, a default, a flag such as `DriverKind.isServer`) is a
  field of an enhanced enum, declared once with the value. No `driver == X ? 'a' : 'b'` and no
  maps from values to data elsewhere.
- Code in another layer that varies by value switches over the enum exhaustively (the analyzer
  then flags a new value), instead of comparing with one value.
- Strings stay only at the boundaries: text the user reads, SQL, what a server returns, and
  storage (`enum.name`, parsed back with `values.asNameMap()`).

## Dart and Flutter

- **Syntax of Dart 3.14.** Constructors that only store their parameters are primary
  constructors in the class header (`class const Point(final int x, final int y);`), and a class
  declared entirely there ends in `;`. An enum value whose type the context gives is a dot
  shorthand (`kind: .rows`, `case .finished:`). Closed sets of types are `sealed` hierarchies
  matched by exhaustive `switch`es, not `is` chains; several values travel as records.
- **Class modifiers.** Subclasses of a sealed type are `final`. Value classes of the shared
  packages are `final`; widgets stay open, as Flutter's are.
- **Errors.** What is thrown implements `Exception` (or is an `Error` for a bug). Code that turns
  a failure into a message for the user catches `on Exception` or narrower: a `TypeError` must
  stay loud. `on Object` only keeps a worker or a best-effort task alive, and then logs the
  stack (`catch (e, stack)`). A rethrow as another type keeps the stack with
  `Error.throwWithStackTrace`.
- **Providers.** What a tab owns (its query tabs, table editor, waiting edits) is auto-dispose
  and calls `ref.keepWhileTabOpen(id)` in `build` (`lib/state/tab_lifetime.dart`): closing the
  tab releases it. Never free a provider's resources with `invalidate`: one nobody listens to
  keeps its subscriptions. A notifier exposes its state and methods, no public getters
  (`riverpod_lint`); after each `await` it checks `ref.mounted`. A widget watches with `select`
  what it shows when the state changes often (a query's state changes with every chunk). The
  time comes from `clockProvider`, not `DateTime.now()`.
- **Widgets.** A widget acts on another through a controller (`DataGridController`), not a
  `GlobalKey` to its `State`. A build method that grows past a screen gives its parts widgets of
  their own. Nothing with side effects (measuring, starting work) runs in `build`.
- **Accessibility.** Anything clickable that is not a Material control is a `Semantics` node
  (button, selected, expanded); content a widget paints itself describes itself to a screen
  reader (the grid: its size and the focused cell). Every context menu also opens from the
  keyboard: the widget acts on `ShowContextMenuIntent` (Shift+F10, Menu).
- **Text scaling.** Fixed heights come from `UiFont.of(context).scale(...)`, which follows the
  desktop's text scaling; a hard-coded height cuts large text.
- **Packages.** A shared package's code is under `lib/src/`; apps import
  `package:rose_ui/rose_ui.dart` and `package:rose_shell/rose_shell.dart`, never a `src/` file.

## Comments

- A comment says **why**: a constraint, a workaround, a non-obvious invariant, a link to a bug or
  spec. If the name and the type already say it, write no comment.
- No references to DataGrip (or any other product) in code, comments or tests: it is the UI/UX
  reference for design decisions, recorded in `docs/architecture/README.md`, not a justification in
  the code.
- No history: no "stage N", "previously", "now", "fixed", "new". Git keeps history.
- One explanation, one place. A decision is explained where it is made, not in every file it
  touches; other code points there in a line instead of repeating it.
- File headers: one to three lines, only when the file's role is not obvious from its name.
- Public API keeps its doc comments, with units (logical or physical pixels, milliseconds).
- Tests: the test name says what is checked. Comment only non-obvious setup or why an assertion is
  loose.
- A change that makes a comment wrong updates or deletes it in the same commit.

## Lint and format

`analysis_options.yaml` adds to `flutter_lints` strict casts, inference and raw types, lints for
futures, dynamic calls, unresolved doc references and the newer syntax, and `riverpod_lint` as
an analyzer plugin; `make analyze` fails on infos too. A future nobody awaits is wrapped in
`unawaited`. An `// ignore:` names its lint and says why after a comma; there are almost none,
keep it so. Formatting is plain `dart format`. Formatting-only changes go in their own `style:`
commit.
