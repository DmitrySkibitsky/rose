# rosebase

A desktop database client written in Flutter, aiming for a data grid that stays smooth on result
sets with hundreds of columns and millions of rows. Linux first.

Status: early. SQLite data sources in a database tree, query consoles and table tabs, results
streamed into the grid, settings including an interface scale.

Quick start with Nix: `direnv allow` (or `nix develop`), then `make run-demo`.

- Architecture: [docs/architecture/](docs/architecture/README.md)
- Development, commands and benchmark: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)
