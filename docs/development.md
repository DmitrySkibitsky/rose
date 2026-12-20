# Development

## Requirements

With Nix, the flake in the repository root provides everything: Flutter, the Linux toolchain from
the same nixpkgs, `make`, `gdb`, ImageMagick and git-cliff.

```bash
direnv allow          # once; the shell then loads on entering the directory
nix develop           # or enter it by hand
nix develop -c make check   # one command, e.g. from a script or an agent's shell
```

The shell also clears variables that break native builds when they leak in from outside (see
[Environment](#environment)), so it works the same in a plain terminal and inside an AppImage's
sandbox. `nix flake update` moves Flutter forward; keep `FLUTTER_VERSION` in
`.github/workflows/ci.yml` and `release.yml` in step with `flutter --version`.

The flake's Flutter carries framework fixes that are not released yet, as patches in `nix/`;
each one names its upstream pull request. After a `nix flake update`, drop the patches that the
new Flutter already contains (a patch that no longer applies fails the shell's build).

Without Nix:

- Flutter **3.50.3** (stable). CI pins the same version (`FLUTTER_VERSION` in
  `.github/workflows/ci.yml` and `release.yml`). A stock SDK lacks the patches in `nix/`: the app builds and
  runs, but every frame costs more with many tabs open while accessibility is on.
- The Linux desktop toolchain: clang, CMake, Ninja, pkg-config and GTK 3 headers
  (`flutter doctor` checks them).

## Commands

The repository is a Dart pub workspace ([App family](architecture/006-app-family.md)): the
apps are under `apps/`, shared packages under `packages/`, and the root's `pubspec.yaml` and
`pubspec.lock` resolve them together. Run `flutter pub get` and every `make` target at the root.
Targets that build or run an app take `APP=<directory under apps/>`, `rosebase` by default.
The apps are rosebase and rosegit, the family's git client, which so far is the shell's frame
without git (`make run APP=rosegit`).

| Command             | What it does                                                    |
|---------------------|-----------------------------------------------------------------|
| `make check`        | formatting check, analysis (infos fail too), unit and widget tests of every package |
| `make format`       | formats every package                                           |
| `make build`        | profile build of the Linux app                                  |
| `make run`          | runs the app in profile mode                                    |
| `make dev`          | runs the app in debug mode with hot reload (see below)          |
| `make run-demo`     | runs the app on the demo database (generated on first use)      |
| `make demo-db`      | regenerates `build/demo.sqlite`: a shop with 1M+ rows, JSON, blobs, a 300-column table |
| `make lab`          | runs the grid lab (synthetic data, statistics, benchmark button) |
| `make pg-start`     | starts a local PostgreSQL 17 in `build/pg` (port 55432, user and password `rosebase`) and prints its URL |
| `make pg-demo`      | loads the PostgreSQL demo database `demo` (numeric, timestamptz, jsonb, uuid, arrays, a second schema) |
| `make pg-stop`      | stops the local PostgreSQL |
| `make mariadb-start` | starts a local MariaDB 11.4 in `build/mariadb` (port 53306, user and password `rosebase`) and prints its URL |
| `make mariadb-demo` | loads the MariaDB demo database `demo` (decimal, datetime(3), json, enum, bit, varbinary, a table without a key) |
| `make mariadb-stop` | stops the local MariaDB |
| `make ssh-start`    | starts a local SSH server in `build/sshd` (port 52222, the current user, key sign-in only) and prints its URL |
| `make ssh-stop`     | stops the local SSH server |
| `make bench`        | scripted scroll benchmark; `PRESET=<n>` picks the dataset       |
| `make bench-editor` | SQL editor benchmark: scroll and type in a 10,000-line script  |
| `make dist`         | release build of `APP` packed into `build/dist/<app>-<version>-linux-x64.tar.gz` with its SHA-256 |
| `make packages`     | that release build packed as a deb, an AppImage and a Flatpak ([Linux packages](#linux-packages)) |
| `make package-test` | installs and starts those packages on clean distributions, in Docker |
| `make release APP=<app> VERSION=<v>` | cuts a release of the app: see [Releases](#releases) |

The demo databases also suit manual checks: add a source from the + in the database tree with
host `127.0.0.1`, database `demo`, user and password `rosebase`, and port `55432`
(PostgreSQL) or `53306` (MariaDB).

Server driver tests run only when their variable holds a server URL; they create and drop their
own schemas or databases. Locally: `make pg-start`, `make mariadb-start` and `make ssh-start`,
then

```sh
ROSEBASE_PG=postgres://rosebase:rosebase@127.0.0.1:55432/rosebase \
ROSEBASE_MARIADB=mariadb://rosebase:rosebase@127.0.0.1:53306/rosebase \
ROSEBASE_SSH=$(make -s ssh-start) make test
```

The SSH server lets in the current user with the keys it generates in `build/sshd`
(`client_ed25519`, and `client_rsa` with the passphrase `rosebase`); the tunnel tests reach the
database servers through it and start an `ssh-agent` of their own. It cannot check passwords
without root, so password sign-in is tested only up to what is sent.

CI runs them against `postgres:17` and `mariadb:11.4` service containers and the runner's own
`sshd`.

Performance numbers only mean something in profile or release mode; the overlay says so in a debug
build.

`make dev` is for working on the interface: `r` in its terminal reloads the changed code into the
running window and `R` restarts it. It writes its process id to `build/flutter.pid`, so a script
or an agent can reload it too: `kill -USR1 $(cat build/flutter.pid)` (`-USR2` restarts).

### Build values

Values an app is built with but that are not code live in `apps/<app>/config/build.json`, read
with `String.fromEnvironment`. They are public by nature and committed, so that every build has
them, the Nix package and a build from source included; secrets never go there.

| Value | What it is |
|-------|------------|
| `ROSEBASE_SIGNING_KEY` | the public key that checks the release downloads ([Signatures](#signatures)) |
| `ROSEBASE_GITHUB_CLIENT_ID` | the OAuth app the user signs in to for the settings backup to a gist; its client ID is public, and it has no secret ([gist](architecture/003-state.md#settings-backup-to-a-gist)) |

Every `make` target, CI, the release and the Nix package pass the file with
`--dart-define-from-file=config/build.json`; so must a build or run started some other way, such
as from an IDE (add it to the run configuration's additional arguments). A build without it
works, but does not install updates itself, and has no backup to a gist.

## Workspace

The database tree is on the left, tabs on the right of it (their row can move to a column at
the right edge in the settings). `rosebase path/to/file.sqlite` (or
`make run-demo`) adds the file to the tree and opens a console on it. Data sources, settings and
the interface scale are saved in `~/.local/share/dev.rosebase.rosebase/rosebase.sqlite`.

| Key                         | Action |
|-----------------------------|--------|
| Shift, Shift                | search data sources, tables and columns read, tabs and settings |
| Ctrl+O                      | add a SQLite file and open a console on it |
| Ctrl+T                      | new console on the current data source |
| Ctrl+F4, Ctrl+W             | close the tab |
| Alt+Left/Right, Ctrl+(Shift+)Tab | previous / next tab |
| Ctrl+Enter                  | run the selection, else the statement at the caret |
| Ctrl+Shift+Enter            | run every statement in the console |
| Ctrl+H                      | query history of the console's data source (type to search, Enter to insert) |
| Ctrl+F2                     | stop the running query |
| Ctrl+F5                     | refresh the schema of the current data source |
| Ctrl+= / Ctrl+- / Ctrl+0    | zoom the interface / reset to 100% |
| F6, Shift+F6                | the keyboard to the next / previous block: tree, tabs, toolbar, editor, grid |
| Ctrl+Alt+1 … 5              | the keyboard to the tree, the tabs, the toolbar, the editor, the grid |
| Ctrl+Alt+S                  | settings |
| Shift+F10, Menu             | the context menu of the selected tree row or grid column |
| Shift+Enter                 | Value tab of the side panel (in the grid) |
| Ctrl+C                      | copy the selected cells as TSV (in the grid) |

In a tree, the database's or a structure tab's (a click in it takes the keyboard; Up, Down,
Left, Right and Enter work the same in its search field):

| Key                         | Action |
|-----------------------------|--------|
| Up / Down                   | previous / next row |
| Left                        | close an open node; on a closed one or a leaf, go to its parent |
| Right                       | open the node and go into it; on a leaf, the next row |
| Enter                       | what a double click does: open a console or a table, or open/close a folder |
| Ctrl+click                  | add the row to the selection or take it out, in the database tree: data sources, schemas, or tables and views; the context menu is then for all of them |
| typing                      | search the shown rows loosely (`zmem` finds `z_change_log_members`); Up/Down go from match to match, a node opened meanwhile shows all its rows, Backspace edits, Escape ends |

In the tab list (a click in it takes the keyboard): Up/Down (and Left/Right) switch to the
previous / next tab, typing searches the titles the same way, and Enter gives the keyboard to the
tab's editor or grid.

In a table tab with a primary key:

| Key                         | Action |
|-----------------------------|--------|
| Enter, F2, double click, typing | edit the cell; Enter or Tab keeps the value, Escape drops it |
| Escape, Alt+Down (date or time cell) | close the picker to type the value, open it with the keyboard in it |
| Down (date or time cell, picker open) | the keyboard to the calendar, or to the hours |
| Arrows, Page Up/Down, Home/End (calendar) | walk the days, a month (Shift: a year), the month's first or last day |
| Enter, Space, Escape, Tab (calendar) | take the day and end the edit, take it, back to the cell, on to the time |
| Up, Down, Tab (time field of the picker) | step the value, go to the next field |
| Alt+Insert                  | add a row |
| Ctrl+Y                      | delete the selected rows, or restore them |
| Ctrl+Alt+N                  | set the selected cells to NULL |
| Ctrl+Alt+Z                  | revert the pending changes |
| Ctrl+Enter                  | submit the pending changes (without any: reload) |

**Preview** in the edit bar shows the statements before they are written.

The defaults are the commands' (`DbCommand` in `lib/state/keymap.dart`, `CommonCommand` in
`packages/rose_shell/lib/src/commands.dart`), and the user changes them in the keymap settings;
they win over the SQL editor's own bindings. Completion pops up while typing (tables after FROM/JOIN, columns after
`alias.`, keywords elsewhere); arrows and Enter pick, Escape closes.

A console's result pauses after a page of rows (the **Page size** setting, 1,000 by default);
**Fetch more** and **Fetch all** continue it, a new run closes it. A table tab shows one page at
a time and pages with the buttons beside its row range.

## Grid lab and benchmark

`make lab` (or `--dart-define=ROSEBASE_LAB=true`) opens the grid lab instead: a synthetic
table, a live statistics overlay and a **Run benchmark** button. Presets (`presets` in `lib/app/grid_lab_page.dart`):

| `PRESET` | Rows × columns |
|----------|----------------|
| 0        | 10k × 300      |
| 1        | 100k × 300 (default) |
| 2        | 1M × 50        |
| 3        | 50k × 1000     |
| 4        | 1M × 50, streamed: rows arrive in 10k chunks from an isolate |

`make bench` builds with `--dart-define=ROSEBASE_AUTOBENCH=true`: the app loads the preset, runs
four scripted scroll phases, prints the report to stdout and exits. The window is visible for
about half a minute.

Other start-up options (`--dart-define`, combine as needed):

| Define                        | Effect |
|-------------------------------|--------|
| `ROSEBASE_PRESET=<n>`         | dataset, see the table above |
| `ROSEBASE_TEXT=atlas\|paragraph` | text renderer (also switchable in the toolbar) |
| `ROSEBASE_SCREENSHOT=<path>.png` | saves the grid at the top and at a fractional scroll offset (`<path>-scrolled.png`), then exits |

A change to text rendering is checked by comparing screenshots of both renderers: they should
differ only in a fraction of a percent of anti-aliased pixels
(`magick compare -metric AE a.png b.png null:`).
`test/grid/text/atlas_golden_test.dart` keeps goldens of what the atlas paints (in the test font,
so they hold on any machine); a change meant to alter the text updates them with
`flutter test --update-goldens` after the screenshots were compared.

Reading the report:

- **ui**: Dart work per frame (build, layout, paint). **gpu**: the raster thread.
- The two threads are pipelined, so the frame rate is bounded by the slower one: a frame misses
  60 Hz when either exceeds 16.7 ms (`>16ms`), 120 Hz at 8.3 ms (`>8ms`).
- *rows arriving* (streamed preset only) scrolls while chunks are appended.
- *wheel speed* is everyday scrolling; *whole table* drags through every row in six seconds, so
  every frame shows rows never seen before (the worst case for text layout).
- **blank/f**: cells per frame left blank because text layout ran out of its per-frame budget;
  they are painted in the next frames. A low frame time with many blank cells is not a win.
- On the development machine (Intel graphics, XWayland) the raster thread needs about 6.5 ms per
  frame even when the grid paints only its background: that is the cost of presenting the
  window, not of the grid.
- Numbers vary between runs by tens of percent; compare runs made back to back on the same preset.

## Environment

Notes for the NixOS machine this is developed on; other setups can skip this section. The dev
shell (`flake.nix`) takes care of the first three points; they matter when building outside it.

- **Flutter and `FLUTTER_ROOT`.** The `flutter` wrapper honours an existing `FLUTTER_ROOT`. If it
  points at a different Flutter package than the wrapper, the tool talks to the wrong compiler:
  `Could not find an option named "--track-creation-locations"`. Both have to come from the same
  nixpkgs (unstable here).
- **Toolchain from the same nixpkgs.** Flutter's Linux build links against GTK and glib from
  Flutter's own nixpkgs. A clang from an older nixpkgs earlier in `PATH` links against an older
  glibc: `undefined reference to free_sized@GLIBC_2.43`.
- **Terminals inside Orca.** Orca is an AppImage running in an FHS sandbox whose `/etc/profile`
  exports `NIX_LDFLAGS`, `NIX_CFLAGS_LINK`, `NIX_CFLAGS_COMPILE` and `PKG_CONFIG_PATH` pointing at
  `/usr/lib`, i.e. at the sandbox's libraries. Builds started from such a terminal fail with the
  same glibc errors. The NixOS configuration unsets these variables in the sandbox profile; if
  they come back, run `unset NIX_LDFLAGS NIX_CFLAGS_LINK NIX_CFLAGS_COMPILE PKG_CONFIG_PATH`
  before building.
- **Wayland.** The app runs as a native Wayland window under a Wayland session; Flutter before
  3.50.2 deadlocked on startup there ([flutter/flutter#196529](https://github.com/flutter/flutter/issues/196529)).
  `GDK_BACKEND=x11` still runs it on XWayland, where the scripted checks below work. Some
  compositors' XWayland (xwayland-satellite under niri) does not pass drag and drop between
  Wayland and X11 windows: files dropped from a Wayland file manager reach only the Wayland app.
- **Keyring.** Passwords go to the Secret Service on the session bus (gnome-keyring here).
  `test/storage/secret_store_test.dart` exercises the real keyring only with
  `ROSEBASE_KEYRING=1`; it writes an item labelled "rosebase test" and deletes it.
  `nix shell nixpkgs#libsecret -c secret-tool search application rosebase` lists what the app
  stored.
- **Driving the app from a script.** Started with `GDK_BACKEND=x11`, the app runs on XWayland,
  where `xdotool key` / `type` (with `--window`) and `import -window` work for keyboard-driven
  checks and screenshots.
  Synthetic mouse clicks do not reach it under Wayland; cover mouse behaviour with widget tests.
  Keystrokes arrive only while the window has the desktop's focus, which a script cannot
  force: a run where typing has no effect is not an app bug. Pass a SQLite file or a saved
  source's name as the argument to start with a console open.
- **The README's screenshot.** `make screenshot` builds the profile app and runs
  `tool/screenshot.sh`, which takes `docs/assets/rosebase.png` the same way every time: the app in
  a virtual X server (Xvfb, drawn at twice the default window size), with the default settings but
  the light theme, the demo SQLite file and the demo databases of `tool/pg.sh` and
  `tool/mariadb.sh` (which it starts and loads) as three data sources in different colours, tabs
  of each, open nodes in the tree and a console whose first query has run. The servers' password
  goes into a keyring of its own in a D-Bus session of its own; the user's keyring is not touched.
  There, unlike under XWayland, the mouse works: a click lands once the pointer has rested on its
  target. `SCREENSHOT_KEEP=1` keeps the app's data and log.
- **The app's log.** `~/.local/state/<app>/logs/<app>.log` (`$XDG_STATE_HOME` if set): uncaught
  errors with their stacks, workers that died, connections opened or refused. It names error
  types only, never their text ([Diagnostics](architecture/007-diagnostics.md)).
- **Debugging a hang.** A profile build prints its VM service URL; when no window shows up,
  `ext.flutter.didSendFirstFrameRasterizedEvent` tells whether a frame was ever produced. With
  `kernel.yama.ptrace_scope = 1` gdb cannot attach to a running process, but it can start one:
  `nix shell nixpkgs#gdb -c gdb --args apps/rosebase/build/linux/x64/profile/bundle/rosebase`, then interrupt
  and `thread apply all bt`.

## Releases

Versions follow [Semantic Versioning](https://semver.org/), with the stage as a pre-release
suffix:

| Stage  | Version         | GitHub release |
|--------|-----------------|----------------|
| alpha  | `0.1.0-alpha.1` | pre-release    |
| beta   | `0.7.0-beta.1`  | pre-release    |
| stable | `1.0.0`         | latest release |

When rosebase moves from one stage to the next is in [roadmap.md](roadmap.md#stages).

Every app is released on its own, with its own versions: its version in
`apps/<app>/pubspec.yaml`, its notes in `apps/<app>/CHANGELOG.md`, its tags `<app>-v<version>`
(rosebase's first, `v0.1.0-alpha.1`, predates the app tags and still counts as rosebase's).
The alpha and beta counters start at 1 for every version; `0.1.0-alpha.0` in an app's
`pubspec.yaml` means nothing was released yet. That file holds the version of the last release
(and is the one place it is written), with a build number after `+` that every release raises
by one: Flutter puts both in the bundle's `data/flutter_assets/version.json` and the CMake build.

The app's `CHANGELOG.md` is required: the GitHub release takes its notes from the version's
section, and a release cannot be cut without one. The notes are drafted by
[git-cliff](https://git-cliff.org/) (in the dev shell; rules in `cliff.toml`) from the commits
since the app's last tag that changed `apps/<app>/` or a shared package under `packages/`, which
every app ships: `feat` under **Added**, `perf` under **Changed**, `fix` under **Fixed**, the
other types left out. A commit that changes only another app, or only the repository's tooling,
stays out. The draft is the commit titles, written for developers; it is rewritten for users
before the release. Lines can also be added under **Unreleased** by hand at any time.

To release an app (`rosebase` and `0.8.0-beta.2` here):

1. On `beta`: `make release APP=rosebase VERSION=0.8.0-beta.2`. With **Unreleased** in
   `apps/rosebase/CHANGELOG.md` empty, `tool/release.sh` writes the draft there and stops.
2. Rewrite the draft: merge related lines, drop what users do not notice.
3. `make release APP=rosebase VERSION=0.8.0-beta.2` again (the tree may differ from `HEAD`
   only in the app's changelog). It checks the version, moves **Unreleased** to
   `## [0.8.0-beta.2] - <date>`, sets `version: 0.8.0-beta.2+<build + 1>` in the app's
   `pubspec.yaml`, writes the release's database ([below](#release-databases)) and commits
   `chore(release): rosebase 0.8.0-beta.2`.
4. Push `beta` and merge it into `main` through a pull request, as usual, then
   `make sync-beta`.
5. Tag the merged commit and push the tag:
   `git fetch origin && git tag rosebase-v0.8.0-beta.2 origin/main && git push origin rosebase-v0.8.0-beta.2`.

The tag starts `.github/workflows/release.yml`:

| Job       | Steps |
|-----------|-------|
| `build`   | the tag is `<app>-v` + the version in `apps/<app>/pubspec.yaml`, the app's `CHANGELOG.md` has notes for it, the commit is on `main`; `make check`; `make dist packages package-test APP=<app>` |
| `windows` | for an app with `windows/`: the release build, its installer and the check of the installed app's window |
| `macos`   | for an app with `macos/`: the same with its disk image |
| `publish` | signs the checksums ([Signatures](#signatures)) and creates the GitHub release, titled with the app's name and version, with the notes, the archive, the deb, the AppImage, the Flatpak, the Windows installer and the macOS disk image, each with its SHA-256 and the checksum's signature; a version with `-alpha` or `-beta` is a pre-release |

Only `publish` gets a token that can write, and it runs no project code. A failed release is
fixed with a new commit and a new version: a pushed tag is not moved.

### Release databases

The app database of every release opens in the current version without loss: a beta condition
([roadmap](roadmap.md#stages)), checked by `apps/rosebase/test/storage/release_databases_test.dart`.
`test/storage/release_databases/` holds, for each release, `<version>.sqlite`, written by that
release's own code, and `<version>.json`, what it wrote. The test opens a copy of each with the
current code, twice, and finds everything listed: the data sources in their order, the query
history, the open tabs with a console's text and a table's filter, the trusted host keys, every
setting and the keymap, the tree's open nodes, a pane's size and the window's place. A migration
that drops or garbles any of it fails the test for every release that had it.

- `test/storage/release_database_writer_test.dart` writes them: the same data each time, as far
  as the release keeps it. `tool/release.sh` runs it when it cuts a release (it is skipped
  otherwise) and commits the two files.
- **Something new that is stored**, a column or a setting, is added to the writer and to the
  test's reading in the same change, so that the next release's database holds it.
- The files of the releases before this test were written by the writer at each tag, in a
  worktree, with what that release did not have yet taken out.

### Signatures

Every package's checksum file, `<package>.sha256`, is signed with an Ed25519 key; the signature
lies beside it as `<package>.sha256.sig`, 64 bytes. The checksum names the file, so the signature
covers both the package's content and its name. A download checked against a signed checksum is
the one the release job built: altered on the way or on GitHub, it no longer matches.

- **The private key** is the repository secret `RELEASE_SIGNING_KEY`, in PEM. Only the `publish`
  job reads it; it checks every signature against the public key before it publishes anything, so
  a missing or wrong secret fails the release. The owner keeps a copy offline: a lost key can only
  be replaced.
- **The public key** is `tool/release-signing.pub.pem`. The apps are built with it as
  `ROSEBASE_SIGNING_KEY` ([build values](#build-values)) and install no download whose checksum
  it did not sign ([updates](architecture/006-app-family.md#updates)); a test keeps the two the
  same.
- **A new key** reaches the apps in a release signed with the old one: commit the new public key
  to both places, release, and only then replace the secret.

A key is made with OpenSSL, and the secret set from the file:

```bash
openssl genpkey -algorithm ed25519 -out release-signing.pem
openssl pkey -in release-signing.pem -pubout -out tool/release-signing.pub.pem
gh secret set RELEASE_SIGNING_KEY < release-signing.pem
```

A download is checked by hand in the folder it was saved to:

```bash
openssl pkeyutl -verify -rawin -pubin -inkey tool/release-signing.pub.pem \
  -in rosebase-0.6.0-linux-x64.AppImage.sha256 -sigfile rosebase-0.6.0-linux-x64.AppImage.sha256.sig
sha256sum -c rosebase-0.6.0-linux-x64.AppImage.sha256
```

## Linux packages

`tool/package.sh` packs the bundle of `make dist` as a deb, an AppImage and a Flatpak, beside the
archive. The first two start on glibc 2.34 and GLib 2.72 or newer: Debian 12, Ubuntu 22.04 and later.

- **GLib.** The app is built on a newer GLib than it must start on, and the newer headers call
  functions the older library lacks. `GLIB_VERSION_MAX_ALLOWED` in `apps/<app>/linux/CMakeLists.txt`
  keeps the runner and the plugins to the API of 2.72.
- **What is bundled.** Only what the archive has. GTK 3 and the graphics drivers are the system's:
  the deb depends on them, an AppImage expects them. The AppImage also brings libepoxy, which
  Flutter loads itself: NixOS' `appimage-run` has GTK but not what GTK depends on.
- **What the app brings.** `apps/<app>/linux/packaging/` holds the deb's `control`, the Flatpak's
  metadata, the AppStream description, whose version and date the script fills in, and the desktop
  entry, which the Nix package installs too. An app needs them before its first release; rosegit
  has none yet.
- **The AppImage** is the runtime of AppImage/type2-runtime, pinned by its SHA-256 in the script,
  followed by a SquashFS image. It mounts itself with the system's `fusermount`; without one,
  `APPIMAGE_EXTRACT_AND_RUN=1` unpacks it for the run.

A bundle built on NixOS is linked against `/nix/store`, and the script refuses it: pack on Ubuntu
or Debian, or in a container of one. The tools are `dpkg-deb`, `mksquashfs` (`squashfs-tools`),
`readelf`, `curl` and `flatpak`.

`tool/package-test.sh` installs the deb on clean Debian and Ubuntu images with only the
dependencies it names, and waits for the window of each package on a virtual screen; the Flatpak
gets its runtime from Flathub. CI runs it on
every pull request that changes code, a release before it is published.

### Flatpak

The bundle runs on `org.freedesktop.Platform`, which has GTK 3; its version is in
`packaging/flatpak.ini` and is supported for two years. The same file says what the sandbox lets
through:

| Permission | Why |
|------------|-----|
| the host's files | SQLite keeps `-journal`, `-wal` and `-shm` beside the database, so access to the one file the user picked is not enough |
| `org.freedesktop.secrets` | passwords are in the desktop's keyring |
| the SSH agent's socket | signing in to a tunnel's SSH server |
| network, Wayland (X11 without it), the graphics card | servers, the window |

`host` leaves out the system's own directories, `/var` and `/tmp` among them. A file there still
opens in the file dialog, but as a single file under `/run/user/<uid>/doc/`, where a database in
WAL mode does not open and a crash would lose a journal. Rosebase refuses such a path and names
the command that opens the folder to it:
`flatpak override --user --filesystem=<folder> dev.rosebase.rosebase`.

The Flatpak keeps its data under `~/.var/app/dev.rosebase.rosebase/`, apart from the other
packages'. A bundle file is not updated by Flatpak: that takes a repository, such as Flathub. The
app downloads a newer bundle into the Downloads folder and gives the command that installs it
([updates](architecture/006-app-family.md#updates)).

## Windows

CI builds and tests it on every pull request and keeps the installer as an artifact; a release
publishes it. It is not signed, so Windows may warn of an unknown publisher. The runner is `apps/rosebase/windows/`, the shell's side `packages/rose_shell/windows/`.

- **Build** on Windows with Visual Studio's C++ desktop workload: `flutter build windows` in
  `apps/rosebase`, then `tool/package-windows.ps1 rosebase`, which needs Inno Setup 6. The
  installer is for the signed-in user and asks for no administrator rights; the C++ runtime comes
  beside the executable.
- **Window.** `tool/package-windows-test.ps1` installs it and checks the place, the maximized state
  and the smallest size on the real window, with screenshots; then updates the running app as
  the app does itself.
- **Update.** The app runs the installer with `/SILENT /NORESTART /WAITPID=<its process id>` and
  closes; the installer's `[Code]` waits for that process to exit, and its `[Run]` starts the app
  again ([updates](architecture/006-app-family.md#updates)).
- **Tests** that use the system run with `ROSEBASE_KEYRING=1` (the Credential Manager) and
  `ROSEBASE_WINDOWS_AGENT=1` (OpenSSH's agent service, which must be started).
- **Data** is in `%APPDATA%\dev.rosebase\rosebase`, named after `CompanyName` and `ProductName` in
  `Runner.rc`: changing them loses the users' data.

## macOS

The runner is `apps/rosebase/macos/`, the shell's side a Swift package in
`packages/rose_shell/macos/`. CI builds and tests it on every pull request, a release publishes it.

- **Build** on a Mac with Xcode: `flutter build macos` in `apps/rosebase`, then
  `tool/package-macos.sh rosebase`. The app runs on Apple silicon and Intel.
- **Signature.** There is no paid Apple account, so the app is signed ad hoc and not notarized:
  the user allows its first start in System Settings. The Keychain knows an app by its signature,
  and an ad hoc one is new with every build: after an update macOS asks once per saved password
  whether the app may read it.
- **No sandbox.** SQLite keeps its journal beside the database, and the SSH agent's socket and
  `~/.ssh` are outside of what a sandbox opens. The app also replaces its own bundle when it
  updates itself ([updates](architecture/006-app-family.md#updates)): a bundle the user may not
  write, in a shared `/Applications`, is updated by hand. What the app downloads itself carries
  no quarantine, so macOS asks nothing on the new version's first start.
- **Window.** The runner keeps the window transparent until the plugin has put it in its place: the
  engine starts only with a window on the screen. `tool/package-macos-test.sh` checks the place
  and the smallest size on the real window, with screenshots.
- **Tests** that use the Keychain run with `ROSEBASE_KEYRING=1`.
- **Data** is in `~/Library/Application Support/dev.rosebase.rosebase`, named after the bundle
  identifier in `Runner/Configs/AppInfo.xcconfig`.

## Nix package

`nix/package.nix` builds the release bundle with nixpkgs' `buildFlutterApplication`, on the same
patched Flutter as the dev shell, and installs a desktop entry and the icon. The flake exposes it
as `packages.<system>.default` and as `pkgs.rosebase` through `overlays.default`.

```bash
nix build              # result/bin/rosebase
nix run . -- file.sqlite
```

The dependencies come from the workspace's `pubspec.lock` (`autoPubspecLock`, an import from
derivation); they are set up at the root and the app is built in `apps/rosebase`. The sandbox
has no network, so `package:sqlite3` does not download its library there: the package appends
`hooks.user_defines.sqlite3.source: system` to the root's `pubspec.yaml` and loads nixpkgs'
SQLite through `LD_LIBRARY_PATH`. `make dist` keeps the library the hook downloads.

A system configuration takes a release tag as a flake input:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    rosebase = {
      url = "github:DmitrySkibitsky/rose/v0.1.0-alpha.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, rosebase, ... }: {
    nixosConfigurations.<host> = nixpkgs.lib.nixosSystem {
      modules = [
        { nixpkgs.overlays = [ rosebase.overlays.default ]; }
        ({ pkgs, ... }: { environment.systemPackages = [ pkgs.rosebase ]; })
      ];
    };
  };
}
```

`pkgs.rosebase` goes into `home.packages` the same way. A new release: change `ref` to its tag,
then `nix flake update rosebase`. With `inputs.nixpkgs.follows` the app builds with the
configuration's Flutter; a Flutter version other than the one in `FLUTTER_VERSION` may fail to
build or reject the patch in `nix/`.

## CI

`.github/workflows/ci.yml` runs on pull requests only: pushes to `beta` or another branch are
checked once a pull request carries them, which saves Actions minutes. Run `make check` before
pushing (CONTRIBUTING.md).

A `changes` job looks at the changed files first. When they are all documentation (`docs/**`,
`*.md`, `LICENSE`), the jobs below are skipped and **CI result** still passes. The filter lives
inside the workflow on purpose: a workflow that does not start would leave a required check
pending. A rename counts with both paths, so moving code under `docs/` still runs everything.

| Job       | Steps |
|-----------|-------|
| `changes` | decides whether the change is documentation only, and whether it touches what the Nix package is built from |
| `check`   | `make format-check`, `make analyze`, `make l10n-check`, `make test COVERAGE=1`; uploads each package's `coverage/lcov.info` |
| `linux`   | `make dist` of every app under `apps/`: their release builds; `make packages package-test` of rosebase |
| `nix`     | only when the flake, `nix/`, a pubspec or a `linux/` directory changes: checks that the flake's Flutter is `FLUTTER_VERSION`, then `nix build` |
| `windows` | the release build, its installer (`tool/package-windows.ps1`), the installed app's window (`tool/package-windows-test.ps1`), and the tests of `tool/test-platform.sh` (run by `tool/test-windows.ps1`, so that a test that hangs is named and not lost with the job's log; all but an app's `test/app`, which builds the whole workspace as on Linux and runs there), with the Credential Manager and OpenSSH's agent; keeps the installer and screenshots a week |
| `macos`   | the release build, its disk image (`tool/package-macos.sh`), the installed app's window (`tool/package-macos-test.sh`), and the same tests as `windows`, with the Keychain; keeps the disk image and screenshots a week |
| `result`  | **CI result**, the check to require: every job passed or was skipped |

- Jobs get a read-only token, and checkouts do not keep it.
- Actions are pinned to commit SHAs; Dependabot (`.github/dependabot.yml`) proposes updates of them
  and of the Dart packages weekly. Lower bounds in the pubspecs are the versions the lock file
  tests: raise them with the lock, not past it.
- A newer push to a pull request cancels its older run.
- A pull request runs its **own** `ci.yml`, so a change to the workflow can make **CI result** pass
  on anything. Read workflow changes before merging.

### Rulesets

Two rulesets protect the default branch, `main`
(`gh api repos/DmitrySkibitsky/rose/rulesets`):

- **main**: no direct pushes, no force pushes, no deletion, linear history, and a pull request is
  merged only when the **CI result** check passed. Nobody can bypass it, the owner included.
- **main: only the owner merges**: nobody may update `main` except the repository admin role,
  which in a personal repository only the owner has, so only the owner can merge.

Linear history rules out merge commits: a pull request into `main` is merged with **Rebase** or
**Squash**. Both copy the commits with new SHAs, so `beta` is reset to `main` after its pull
request is merged: `make sync-beta` (`tool/sync-beta.sh`) refuses while a change of `beta` is
missing from `main` or the working tree has changes, then resets and pushes with
`--force-with-lease`.
