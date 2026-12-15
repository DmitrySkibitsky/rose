# Architecture

Decisions that shape the code, with the reason for each. The rules that follow from these
decisions are in [CONTRIBUTING.md](../../CONTRIBUTING.md). Paths under `lib/`, `test/`,
`linux/` and `assets/` in these notes are inside `apps/rosebase/` ([App family](006-app-family.md)).

- [Data grid and result sets](001-grid.md): Data grid, Result sets
- [Drivers and storage](002-drivers.md): Drivers, Connections and profiles, SSH tunnels, Local storage
- [App state](003-state.md): State: Riverpod, Tabs, Session, Pane sizes, Settings
- [Interface](004-interface.md): Visual style, Localization, Commands and shortcuts, SQL editor
- [Editing data](005-editing.md): Editing data, Editing structure, Read-only data sources, Broken connections
- [App family](006-app-family.md): Repository, Packages, What an app adds, Commands, settings and
  storage across packages, Migration
- [Diagnostics](007-diagnostics.md): Logs, Report a problem, Privacy policy
- [Microsoft Access](008-access.md): Stages, The file format, Queries run in SQLite, Forms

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

Dependencies point one way only. Every layer may also import `rose_ui`, the family's shared
look ([App family](006-app-family.md)), except `core` and `drivers`; every layer but `core`
writes to the log through `rose_log`, which has no Flutter ([Diagnostics](007-diagnostics.md)).

| Layer      | Contents                                                        | May import |
|------------|-----------------------------------------------------------------|------------|
| `core`     | `TableData`, column vectors, value types, result chunks         | Dart only |
| `drivers`  | the driver interface, SQL dialects, SQLite, PostgreSQL, MariaDB and Access drivers | `core`, `rose_log`, Dart only |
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
    access/
  grid/
  state/
  features/
    connections/
    schema/
    editor/
    results/
  app/           # shell, theme, shortcuts, routing
```

The grid, `TableData` and the shared interface move into packages of a Dart pub workspace
([App family](006-app-family.md)), which makes the "grid knows only `TableData`" rule a
compile-time boundary.

## Platform

Linux first. The runner works around a Flutter 3.50 Wayland deadlock by preferring X11
(see [development.md](../development.md#environment)); the workaround goes away when the fix ships.
Windows and macOS are part of 1.0 ([roadmap](../roadmap.md)). What a platform brings of its own:
the keyring backend and the shell's plugin (window geometry, the desktop's fonts).
