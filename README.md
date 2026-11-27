# wingbase

A desktop database client written in Flutter, aiming for a data grid that stays smooth on result
sets with hundreds of columns and millions of rows. Linux first.

Status: early. The app opens SQLite databases in a query console: run SQL, stream the result
into the grid, stop long queries. PostgreSQL, the schema tree and a real SQL editor come next
(see the roadmap).

Quick start with Nix: `direnv allow` (or `nix develop`), then `make run-demo`.

- Architecture and plan: [docs/architecture.md](docs/architecture.md), [docs/roadmap.md](docs/roadmap.md)
- Development, commands and benchmark: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)
