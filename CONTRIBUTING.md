# Contributing

Requirements, commands and environment notes are in [docs/development.md](docs/development.md);
`make help` lists the targets.

## Ground rules

Paths under `lib/`, `test/` and `linux/` below are inside `apps/rosebase/`
([App family](docs/architecture/006-app-family.md)).

- **Self-contained.** Tests and benchmarks run on synthetic data or on databases created for the
  purpose, never on a third-party or work database. The one exception is a database an open
  source project publishes under a licence that allows it, together with what its own tool
  exported from it, when that export is the only reference there is: it is kept unchanged with
  its licence and origin beside it (the Access forms of `SportsAdmin`, checked against the
  SaveAsText output of Access itself).
- **Performance is a feature.** A change to grid painting or scrolling is measured with
  `make bench` before and after; both reports go into the pull request.
- **Painting stays proportional to the viewport.** The grid never iterates rows or columns outside
  the visible range and creates no widget per cell.
- **The privacy policy stays true.** A change that stores something new on the user's computer
  or sends anything over the network updates `apps/<app>/PRIVACY.md` in the same pull request
  ([Privacy policy](docs/architecture/007-diagnostics.md#privacy-policy)).
- **The grid knows only `TableData`.** Nothing under `lib/grid/` depends on a database driver;
  `lib/core/` imports no Flutter. The design behind these rules is in
  [docs/architecture/](docs/architecture/README.md).

## Workflow

- For now all work happens on the `beta` branch: commits go there directly, and `beta` reaches
  `main` through a pull request. Nobody commits or pushes to `main` directly. Branches off `beta`
  are named after the commit type: `feat/…`, `fix/…`, `ci/…`, `docs/…`.
- Commits and pull request titles follow [Conventional Commits](https://www.conventionalcommits.org/):
  `<type>(<scope>): <short description>`, e.g. `fix(grid): keep the selection visible on resize`.
  Formatting-only changes go in their own `style:` commit.
- One concern per pull request. Every commit should make sense on its own: pull requests are
  usually merged with **Rebase**, which keeps them; a branch with fix-up commits is squashed.
  `main` keeps a linear history, so merge commits are not possible.
- Rebase and Squash put copies of the branch's commits on `main`, with new SHAs. Right after
  `beta`'s pull request is merged, run `make sync-beta` before committing anything new: it
  checks that every change of `beta` is on `main`, resets `beta` to `main` and force-pushes
  it. Without it, the next pull request carries the old commits again and conflicts with their
  copies.
- `main` takes a pull request only when the **CI result** check passed, and only the owner
  merges. GitHub enforces this with the rulesets described in
  [docs/development.md](docs/development.md#rulesets).
- Run `make check` before pushing.
- Each app is released on its own: cut with `make release APP=<app>` and published by a tag
  `<app>-v<version>` on `main` ([docs/development.md](docs/development.md#releases)). An app's
  release notes are drafted from the titles of the `feat`, `fix` and `perf` commits that
  changed it or a shared package: write them as what the user gets.

## Definition of done

Always: `make check` and `make build`.

Also, depending on the change:

| Change                                   | Also run                                                        |
|------------------------------------------|-----------------------------------------------------------------|
| Grid painting, scrolling or text         | `make bench` before and after (same `PRESET`), and look at the app |
| The Linux runner (`linux/`) or `rose_shell`'s plugin (`packages/rose_shell/linux/`) | `make run`: the window opens and the grid scrolls |
| The Flutter version or dependencies      | `FLUTTER_VERSION` in `.github/workflows/ci.yml` and `release.yml` matches `flutter --version` |

## Tests

- Data and formatting changes need unit tests (`test/core`).
- Grid behaviour (selection, keyboard, scrolling, what gets painted) needs a widget test
  (`test/grid`).
- A test for a bug should fail without the fix; say in the pull request that you checked.
- Helpers shared by tests live in `test/support/` (the workspace harness, the fake connection,
  the grid's cell geometry, waiting for states); a test never imports another test file.
- Collaborators with behaviour of their own are fakes (`FakeConnection`, `MemorySecretStore`,
  `AppDatabase.inMemory()`). `mocktail` is for checking the calls a unit makes or making a
  dependency fail (`test/state/profiles_keyring_test.dart`).
- No test waits a fixed time for a state. It waits on the state itself: `until()` with the
  providers to watch, `tester.pump`, a `Completer`, or a worker's `exited`. Only state outside
  the process that nothing reports (a server's running queries) is polled, with
  `untilChecked()`; a delay that cannot be avoided says why.
- The layers' import rules are checked by `test/app/layer_rules_test.dart`, the scroll
  controllers by `scrolling_rule_test.dart`: extend them rather than relying on review.
- Every interface string has a key in every ARB file; `make l10n-check` fails when the
  committed generated localizations differ from them.

## Pull requests

Opening a pull request fills in [the template](.github/pull_request_template.md). Keep its
sections, and fill in **AI assistance** every time, in one line:

- the tool and the exact model, and which parts it wrote (code, tests, docs, the description
  itself), or "None" if no AI tool was used;
- what a person checked, and only what was really checked.

For example: "Claude Code (`claude-opus-5-5`): code, tests and description. Reviewed by the
author." Add more only when a reviewer needs it, such as a part nobody has tried on real data.

No "Generated with …" lines or AI co-author trailers in commits or descriptions: the AI section
says it once, in a form every pull request shares.

Comments in code follow the rules in [CLAUDE.md](CLAUDE.md#comments): a comment says why, never
the history.
