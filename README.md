<p align="center">
  <img src="docs/assets/rose-apps-logo.png" alt="rose-apps logo" width="160" height="160">
</p>

<h1 align="center">Rose</h1>

<p align="center">
  A family of fast desktop apps in Flutter that share one look and one frame.<br>
  For Linux, Windows and macOS.
</p>

---

## Apps

| App | What it is | Status |
|-----|------------|--------|
| <img src="apps/rosebase/assets/app_icon.png" alt="" width="20" height="20"> [Rosebase](#rosebase) | A database client for SQLite, PostgreSQL, MariaDB and Microsoft Access files | Beta, [released](https://github.com/DmitrySkibitsky/rose/releases) |
| [Rosegit](apps/rosegit/) | A git client | Started: the window and the shared frame, no repositories yet |

## Rosebase

A database client whose data grid stays smooth on results with hundreds of columns and millions of
rows.

<p align="center">
  <img src="docs/assets/rosebase.png" alt="Rosebase with three data sources in the database tree, each in its colour; a console whose query has run, the column names beside an INSERT's values, and the result in the data grid; the open tabs grouped by data source on the right">
</p>

- **Data sources.** SQLite files, PostgreSQL and MariaDB servers, directly or through an SSH
  tunnel, and Microsoft Access files (`.accdb` and `.mdb`, Access 97 to 2019) without Access or a
  driver. A data source can be read-only, which the database itself enforces, and have a colour,
  so that production is not mistaken for anything else.
- **Consoles.** SQL highlighting, completion of keywords, tables and columns, and a searchable
  query history. Run the statement at the caret, one by the mark beside it, or the whole script,
  with a result tab and a message for each statement; Explain shows a query's plan. Format SQL or
  compact it, and see the column each value of an `INSERT` goes into and the parameter each
  literal is passed for, also in dumps of many megabytes. Open, edit and save `.sql` files, or
  drop one onto the window.
- **Tables.** Filter, sort and edit rows. Changes wait until you submit them, and the statements are
  shown before they run. A panel beside the rows shows the table's structure and its relations,
  and a table can be pinned to the top of its data source.
- **Structure.** Edit columns, keys, indexes, checks and triggers in a tab of their own, with the DDL
  shown first.
- **Access.** Tables and saved queries in the tree, Access SQL with about ninety of its functions,
  rows edited in the grid or by SQL. Forms open as they were drawn, with their records and macros,
  and reports page by page; VBA is shown, never run. Before its first change to a file Rosebase
  keeps a copy of it beside it.
- **Grid.** Pinned and hidden columns, a transposed view, and a side panel with the whole row or
  value. Export to CSV, TSV, JSON or `INSERT` statements, import from CSV and TSV.
- **Keyboard.** Everything works without a mouse: <kbd>Shift</kbd>, <kbd>Shift</kbd> or
  <kbd>Ctrl</kbd>+<kbd>K</kbd> searches data
  sources, tables, columns, tabs and settings, and every command can be rebound.
- **Workspace.** Menus with every command and its shortcut, a status bar, and the tabs grouped by
  data source. Tabs and consoles come back on the next start. Colour schemes (Everforest by
  default), an interface scale and 13 interface languages.
- **Updates.** Rosebase says when a new version is out; the AppImage, the Windows and the macOS
  app update themselves, after checking the download's signature.
- **Privacy.** Passwords are kept in the system's keyring: the Secret Service, the Credential Manager
  or the Keychain. No telemetry: the [privacy policy](apps/rosebase/PRIVACY.md) lists what is stored
  and sent.

It is a beta: fit for daily work, with only fixes and polish to come before 1.0. The stages are in the
[roadmap](docs/roadmap.md), what each version brought in the
[changelog](apps/rosebase/CHANGELOG.md). Found a bug?
[Open an issue](https://github.com/DmitrySkibitsky/rose/issues), or use **Report a problem** in
Settings, About.

## Install

Downloads are on the [releases page](https://github.com/DmitrySkibitsky/rose/releases), each with its
SHA-256. Every app is released on its own, tagged `<app>-v<version>`.

### Linux

x64, Debian 12, Ubuntu 22.04 or newer:

- **deb:** `sudo apt install ./rosebase-<version>-linux-x64.deb`
- **AppImage:** `chmod +x` the file and start it. It needs GTK 3, which desktops usually have.
- **Flatpak:** `flatpak install ./rosebase-<version>-linux-x64.flatpak`. It runs on older
  distributions too.
- **Archive:** unpack it and start `rosebase`. It needs GTK 3 as well.

On NixOS the flake provides Rosebase as a package and an overlay
([docs/development.md](docs/development.md#nix-package)); the AppImage starts with `appimage-run`.

### Windows

x64, Windows 10 or newer: start `rosebase-<version>-windows-x64.exe`. It installs for your user only
and needs no administrator rights. The installer is not signed yet, so Windows may warn of an unknown
publisher: **More info**, then **Run anyway**.

### macOS

macOS 12 or newer, Apple silicon and Intel: open `rosebase-<version>-macos.dmg` and drag Rosebase to
Applications. The app is not notarized by Apple, so the first start is refused: allow it in
**System Settings → Privacy & Security** with **Open Anyway**. After an update macOS may ask again
whether Rosebase may read its saved passwords.

## Development

With Nix on Linux: `direnv allow` (or `nix develop`), then `make run-demo` for Rosebase on a demo
database, or `make run APP=rosegit`. `make help` lists the other targets; build, run and dist
targets take `APP` (`rosebase` by default). Building on Windows and macOS is in
[docs/development.md](docs/development.md#windows).

One [pub workspace](https://dart.dev/tools/pub/workspaces) holds every app and the packages they
share ([App family](docs/architecture/006-app-family.md)):

```
apps/
  rosebase/      # the database client
  rosegit/       # the git client
packages/
  rose_ui/       # the design system: theme, controls, menus, alerts, panels, trees
  rose_shell/    # the app frame: keymap, settings, session, window
  rose_log/      # the local log
```

- Commands, packaging, benchmarks and releases: [docs/development.md](docs/development.md)
- Architecture: [docs/architecture/](docs/architecture/README.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)

## License

[MIT](LICENSE)
