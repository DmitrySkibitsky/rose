# wingbase

A desktop database client written in Flutter, aiming for a data grid that stays smooth on result
sets with hundreds of columns and millions of rows. Linux first.

Status: early. SQLite data sources in a database tree, query consoles and table tabs, results
streamed into the grid, settings including an interface scale. PostgreSQL and a real SQL editor
come next (see the roadmap).

Quick start with Nix: `direnv allow` (or `nix develop`), then `make run-demo`.

- Architecture and plan: [docs/architecture.md](docs/architecture.md), [docs/roadmap.md](docs/roadmap.md)
- Development, commands and benchmark: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)
