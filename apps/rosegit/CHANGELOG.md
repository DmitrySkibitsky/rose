# Rosegit changelog

Every release of rosegit has a section here, and the GitHub release takes its notes from it. The format
follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions follow
[Semantic Versioning](https://semver.org/) (`docs/development.md#releases`).

`make release APP=rosegit` drafts **Unreleased** from the `feat`, `fix` and `perf` commits
that changed rosegit or a shared package since its last release (git-cliff, `cliff.toml`) and
cuts the release once the draft is rewritten for users: what they notice, under **Added**,
**Changed**, **Fixed** or **Removed**.

## [Unreleased]
