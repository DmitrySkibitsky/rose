<p align="center">
  <img src="docs/assets/rose-apps-logo.png" alt="rose-apps logo" width="160" height="160">
</p>

<h1 align="center">Rose</h1>

<p align="center">
  A family of fast desktop apps in Flutter that share one look and one frame. Linux first.
</p>

---

## Apps

| App | What it is | Status |
|-----|------------|--------|
| <img src="apps/rosebase/assets/app_icon.png" alt="" width="20" height="20"> [Rosebase](apps/rosebase/) | A database client with a data grid that stays smooth on result sets with hundreds of columns and millions of rows | Alpha, [released](https://github.com/DmitrySkibitsky/rose/releases) |
| [Rosegit](apps/rosegit/) | A git client | Started: the window and the shared frame, no repositories yet |

### Rosebase

What works today:

- **Data sources:** SQLite, PostgreSQL and MariaDB, browsed in a database tree.
- **Query consoles:** completion and a query history. Results stream into the grid.
- **Table tabs:** filtering, sorting and editing rows, with changes written on Submit.
- **Grid:** pinned and hidden columns, a transposed view, export to CSV, TSV, JSON or SQL
  `INSERT` statements, and import of CSV and TSV.
- **Workspace:** tabs that can be pinned and reopened, colour schemes (Everforest by default),
  an interface scale, a configurable keymap, and 13 interface languages.

## Repository

One [pub workspace](https://dart.dev/tools/pub/workspaces) holds every app and the packages
they share ([App family](docs/architecture/006-app-family.md)):

```
apps/
  rosebase/      # the database client
  rosegit/       # the git client
packages/
  rose_ui/       # the design system: theme, controls, menus, alerts, panels, trees
  rose_shell/    # the app frame: keymap, settings, session, window
```

## Quick start

With Nix: `direnv allow` (or `nix develop`), then `make run-demo` for Rosebase on a demo
database, or `make run APP=rosegit`. `make help` lists the other targets; build, run and dist
targets take `APP` (`rosebase` by default).

## Install

Each app is released on its own, tagged `<app>-v<version>`. Releases are on the
[releases page](https://github.com/DmitrySkibitsky/rose/releases).

Linux x64 (Debian 12, Ubuntu 22.04 or newer):

- **deb:** `sudo apt install ./rosebase-<version>-linux-x64.deb`
- **AppImage:** `chmod +x` the file and start it. It needs GTK 3, which desktops usually have.
- **Flatpak:** `flatpak install ./rosebase-<version>-linux-x64.flatpak`. It runs on older
  distributions too.
- **Archive:** unpack it and start `rosebase`. It needs GTK 3 as well.

Windows x64 (10 or newer): start `rosebase-<version>-windows-x64.exe`.
It installs for your user only and needs no administrator rights. The installer is not signed yet,
so Windows may warn of an unknown publisher: **More info**, then **Run anyway**.

macOS 12 or newer, Apple silicon and Intel: open `rosebase-<version>-macos.dmg` and drag Rosebase to
Applications. The app is not notarized by Apple, so the first start is refused: allow it in
**System Settings → Privacy & Security** with **Open Anyway**. After an update macOS may ask again
whether Rosebase may read its saved passwords.

On NixOS the flake provides Rosebase as a package and an overlay:
[docs/development.md](docs/development.md#nix-package).

## Documentation

- Rosebase's road to 1.0: [docs/roadmap.md](docs/roadmap.md)
- Rosebase's privacy policy: [apps/rosebase/PRIVACY.md](apps/rosebase/PRIVACY.md)
- Architecture: [docs/architecture/](docs/architecture/README.md)
- Development, commands, benchmark and releases: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)

## License

[MIT](LICENSE)
