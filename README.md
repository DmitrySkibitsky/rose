# wingbase

A desktop database client written in Flutter, aiming for a data grid that stays smooth on result
sets with hundreds of columns and millions of rows. Linux first.

Status: an early prototype. The app opens a grid lab with synthetic data and a scroll benchmark;
no database connections yet.

Quick start with Nix: `direnv allow` (or `nix develop`), then `make run`.

- Architecture and plan: [docs/architecture.md](docs/architecture.md), [docs/roadmap.md](docs/roadmap.md)
- Development, commands and benchmark: [docs/development.md](docs/development.md)
- Rules for changes and pull requests: [CONTRIBUTING.md](CONTRIBUTING.md)
