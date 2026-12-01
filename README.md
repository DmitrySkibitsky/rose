<p align="center">
  <img src="apps/rosebase/assets/app_icon.png" alt="Rosebase logo" width="160" height="160">
</p>

<h1 align="center">Rosebase</h1>

<p align="center">
  A desktop database client in Flutter, with a data grid that stays smooth on result sets with
  hundreds of columns and millions of rows. Linux first.
</p>

---

## Status

Early. What works today:

- **Data sources:** SQLite, PostgreSQL and MariaDB, browsed in a database tree.
- **Query consoles:** completion and a query history. Results stream into the grid.
- **Table tabs:** filtering, sorting and editing rows, with changes written on Submit.
- **Grid:** pinned and hidden columns, a transposed view, export to CSV, TSV, JSON or SQL
  `INSERT` statements, and import of CSV and TSV.
- **Workspace:** tabs that can be pinned and reopened, colour schemes (Everforest by default),
  an interface scale, a configurable keymap, and 13 interface languages.

## Quick start

With Nix: `direnv allow` (or `nix develop`), then `make run-demo`. `make help` lists the other
targets.

## Install

Releases are on the [releases page](https://github.com/rose-apps/rose/releases) as a
Linux x64 archive. On NixOS the flake provides a package and an overlay:
[docs/development.md](docs/development.md#nix-package).

## Documentation

- Architecture: [docs/architecture/](docs/architecture/README.md)
- Development, commands and benchmark: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)

## License

[MIT](LICENSE)
