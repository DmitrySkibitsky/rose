# Rosebase changelog

Every release of rosebase has a section here, and the GitHub release takes its notes from it. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions follow
[Semantic Versioning](https://semver.org/) (`docs/development.md#releases`).

`make release APP=rosebase` drafts **Unreleased** from the `feat`, `fix` and `perf` commits
that changed rosebase or a shared package since its last release (git-cliff, `cliff.toml`) and
cuts the release once the draft is rewritten for users: what they notice, under **Added**,
**Changed**, **Fixed** or **Removed**.

## [Unreleased]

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
