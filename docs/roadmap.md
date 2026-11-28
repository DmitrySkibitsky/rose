# Roadmap

Milestones in order. Each one ends with something usable, and each task is roughly one pull
request. The design behind them is in [architecture.md](architecture.md).

Tick a task in the pull request that finishes it. When a milestone is done, its section stays as
a record.

## M0 — Grid prototype ✅

- [x] Virtualized grid as a single render object, pinned header and row numbers
- [x] Columnar synthetic data generated on an isolate
- [x] Live statistics overlay and scripted scroll benchmark
- [x] Glyph-atlas text rendering and a per-frame text budget
- [x] CI, contribution rules, development notes

## M1 — Grid essentials ✅

Goal: the grid can show a real result set and be worked with by mouse and keyboard.

- [x] Growing `TableData`: rows arrive in chunks; the scroll range grows and the position stays
- [x] Column resize by dragging the header edge; only the resized column's text is relaid out
- [x] Column auto-width from a sample of rows (atlas advances, no paragraphs)
- [x] Range selection: Shift+click, Shift+arrows, whole row from the gutter, whole column from
      the header
- [x] Copy the selection as TSV (Ctrl+C), with a size limit and a warning
- [x] Value viewer panel for long text and JSON of the selected cell
- [x] Benchmark phase for a growing table
- [x] Move `lib/data` to `lib/core` (layout from architecture.md)

## M2 — SQLite end to end ✅

Goal: open a SQLite file, run a query, scroll through the result. The first real use of the app.

- [x] `core`: `ResultChunk` and the result stream; SQLite's dynamic types mapped per chunk
      (mixed values in one column fall back to text)
- [x] `drivers`: the `DatabaseDriver` / `Connection` interfaces and the isolate proxy with its
      message protocol
- [x] SQLite driver on the `sqlite3` package: open, execute with chunked stepping, interrupt,
      errors with position
- [x] A script that generates a demo database (`tool/`), used by tests and for manual checks
- [x] Minimal screen: open file, multi-line SQL field, Run (Ctrl+Enter), result grid, row count
      and timing, error panel
- [x] Cancel a running query
- [x] Tests: driver unit tests on generated files, a widget test for run → grid

## M3 — Application shell ✅

Goal: a usable desktop layout with state in Riverpod.

- [x] Riverpod in place: provider structure from architecture.md, overrides in tests
- [x] Connection profiles and recent files in the local database
- [x] Schema tree: tables, views, columns, indexes; loaded lazily from `introspect()`
- [x] Tabs: query tabs and table tabs (open a table → paged `SELECT *`)
- [x] Split panes: tree | editor over results
- [x] Commands as `Intent`s/`Action`s with default shortcuts
- [x] Settings: theme, font size, row height, interface scale (Ctrl+= / Ctrl+- / Ctrl+0)
- [x] Choose the keyring access (the Secret Service over D-Bus, see architecture.md);
      passwords never touch the local database

## M4 — PostgreSQL ✅

Goal: the same workflow against a PostgreSQL server.

- [x] Driver on the `postgres` package; profiles with host, port, database, user, SSL mode
- [x] Streaming large results through server-side cursors
- [x] Type mapping: numeric, timestamptz, json/jsonb, arrays, uuid, bytea
- [x] Cancel requests
- [x] Schemas in the tree; search path
- [x] CI service container and driver tests against it
- [x] Passwords in the desktop keyring (Secret Service over D-Bus)

## M5 — SQL editor ✅

Goal: writing SQL is comfortable.

- [x] Spike: `re_editor` on a 10,000-line file (`make bench-editor`); adopted, see
      architecture.md for the numbers and the open risk
- [x] Syntax highlighting for SQLite and PostgreSQL dialects
- [x] Completion: keywords, tables, columns, aliases in the current statement
- [x] Run the statement under the cursor or the selection
- [x] Query history per connection, searchable

## M6 — Editing data ✅

Goal: change data from the grid safely.

- [x] Editable cells with pending changes highlighted
- [x] Generated UPDATE / INSERT / DELETE by primary key; editing refused without a key
- [x] Transaction mode: auto-commit or manual commit/rollback
- [x] Preview of the generated statements before applying

## M6.5 — MariaDB ✅

Goal: the same workflow against a MariaDB server.

- [x] Wire-protocol client: handshake, TLS, `mysql_native_password` and
      `caching_sha2_password`; profiles with host, port, optional database, user, TLS mode
- [x] Streaming large results with backpressure and the fetch limit
- [x] Type mapping: integers, decimal, float, dates and times, bit, binary as hex, json and text
- [x] Cancel with `KILL QUERY` from a second connection
- [x] Databases as schemas in the tree; scripts with `DELIMITER`; backtick names in completion
- [x] Editing data: matched-row counts, literals that ignore `NO_BACKSLASH_ESCAPES`
- [x] Local server script, demo database, CI service container and driver tests

## Stop: polish before the release

**Work stops here.** After M6.5 nothing moves on to M7 until the owner says so. This stage belongs
to the owner: use the app day to day, compare it with DataGrip, and smooth out what feels rough.
No new features; changes come from using the app, not from this list.

What polishing usually covers (a starting point, not a checklist to work through):

- Walk through every workflow as a user would and note what feels slow, unclear or unlike
  DataGrip
- Visual consistency: spacing, colors, icons, light and dark themes
- Keyboard: every action reachable, shortcuts matching DataGrip
- Error messages and empty states that say what happened and what to do
- Performance on real databases, not only synthetic data
- Code: refactor what grew in a hurry, fill test gaps, update the docs

Tasks found while polishing go below as they come up; the owner decides when the list is done.

- [ ] (to be filled by the owner)

## M7 — First release

- [ ] Name, icon, about dialog
- [ ] Linux packages: AppImage and a Nix flake (Flatpak later)
- [ ] Versioning, changelog and a release workflow
- [ ] `alpha` merged into `main`; from then on branches per change (see CONTRIBUTING.md)

## Later

- MySQL: test against MySQL 8 in CI; RSA key exchange for `caching_sha2_password` without TLS
- MariaDB `client_ed25519` authentication
- Windows and macOS builds
- Native Wayland once Flutter ships the deadlock fix (drop the X11 preference in the runner)
- Command palette, user-defined shortcuts
- Export (CSV, JSON, SQL inserts), import
