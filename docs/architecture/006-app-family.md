# App family

Part of the [architecture notes](README.md).

Rosebase is the first of a family of desktop apps; rosegit, a git client, is the next. The apps
share their look and their frame: the theme and colour schemes, fields, select boxes, menus,
alerts, panels, trees, split panes, the tab column, the settings page, the keymap, the session
and the window. These are written once and every app takes them, so that the work is not done
twice and the apps look and behave as one family. What each app does on top of them (databases,
repositories) is its own.

## Repository: one pub workspace

The family lives in one repository, [DmitrySkibitsky/rose](https://github.com/DmitrySkibitsky/rose), named
after the family rather than one app, as a Dart pub workspace (`workspace:` in the root
`pubspec.yaml`, `resolution: workspace` in each package):

```
pubspec.yaml            # the workspace; no code of its own
packages/
  rose_ui/              # the design system
  rose_shell/           # the app frame
  rose_log/             # the log, Dart only
  rose_table/           # TableData and the columnar result sets, pure Dart
  rose_grid/            # the data grid
apps/
  rosebase/
  rosegit/
  rose_gallery/         # every rose_ui widget in every state, for golden tests
```

- One repository, not a UI repository the apps depend on through git: a change to a shared
  widget and its use in every app land in one commit and one pull request, CI checks all apps
  against it, and there are no versions to keep in step.
- A pub workspace, not directories inside one package: a package boundary is checked by the
  compiler, so `rose_ui` cannot import an app, where a directory rule holds only by review.
  The workspace resolves one set of dependency versions for every package, so the apps cannot
  drift apart on Flutter or Riverpod either. It needs no extra tool (melos is not used).
- The flake, the Makefile and CI serve the whole workspace: `make check` analyzes and tests
  every package; build, run and dist targets take the app (`APP=rosegit`, `rosebase` by
  default). Each app is released on its own: its version in `apps/<app>/pubspec.yaml`, its
  notes in `apps/<app>/CHANGELOG.md`, its tags `<app>-v<version>`, `make release APP=<app>`.
  Its notes are drafted from the commits that changed the app or a shared package, which
  every app ships ([Releases](../development.md#releases)).
- The nix package sets the dependencies up at the workspace root and builds the app in its
  directory (`nix/package.nix`).
- The runners (`linux/`, `windows/`, `macos/`) are per app (its application id, name and
  icon). What every runner needs beyond Flutter's template is `rose_shell`'s plugin
  (`packages/rose_shell/linux/`, `windows/`, `macos/`: the window's geometry, its title bar and
  its buttons, the desktop's fonts), which each app gets by depending on `rose_shell`. On Linux
  the X11 default (`main.cc`) and the hidden header bar that lets the app draw its title bar
  (`my_application.cc`) are a few lines each runner keeps; on Windows and macOS the plugin hides
  the desktop's title bar itself, when the app asks (`WindowControls.ownTitleBar`).

## Packages

```
apps/*  ──►  rose_shell  ──►  rose_ui
   │              │              ▲
   │              ▼              │
   ├──────►    rose_log          │
   │                             │
   ├──────►  rose_grid  ─────────┘
   │             │
   └──────►  rose_table
```

A package's code lives under `lib/src/`, and one library at the top of `lib/`
(`package:rose_ui/rose_ui.dart`, `package:rose_shell/rose_shell.dart`) exports its public API:
apps import that library, never a file under `src/`.

What the shell asks of its platform plugin (the window's geometry, moving, minimizing,
maximizing and closing it, the desktop's fonts) is
declared once in `packages/rose_shell/pigeons/messages.dart`; `make pigeon` generates the typed
Dart side (`lib/src/messages.g.dart`) and the GObject side the Linux plugin implements
(`linux/messages.g.*`). A plugin for another platform implements the same generated API.

| Package | Contents | May import |
|---------|----------|------------|
| `rose_ui` | the theme (`appTheme`, `ColorTheme`, `Palette`, `Shades`, `CodeColors`), `Alert`, `Panel`, `WindowFrame`, `TitleBar`, `StatusBar`, controls, `showChoiceMenu` and its widgets, `TreeView`, `GlidingScrollController`, `MarkdownView`, `SplitLayout`, `UiScale`, `TabFocusScope`, speed search, fuzzy matching, its own ARB files | Flutter, `material_ui` |
| `rose_shell` | the settings every app has and the settings page, the keymap and its settings, commands, pane sizes, the checks for updates, the session, the window geometry and `ShellTitleBar`, the app database's frame, the tabbed workspace, `AppSpec`, `startLogging`, `openLink` | `rose_ui`, `rose_log`, Riverpod, `sqlite3`, `url_launcher` |
| `rose_log` | `Log`, `LogValue`, the rotated `LogFile`, records sent between isolates ([Diagnostics](007-diagnostics.md)) | Dart only |
| `rose_table` | `TableData`, the column vectors, chunks and their codec, sorting, TSV | Dart only |
| `rose_grid` | `RenderDataGrid` and its text atlas | `rose_table`, `rose_ui`, Flutter |
| an app | its domain (drivers, git), its features, its tabs, its commands and settings | everything above |

- `rose_ui` has no Riverpod and no storage: its widgets take everything as constructor
  arguments and callbacks, so the gallery and widget tests pump them bare. `SplitLayout` takes
  its size and reports a drag's result; `SplitView` in `rose_shell` keeps it as a `Pane`'s.
- `rose_grid` is the grid's package that [Layers](README.md#layers) planned once its API settled;
  it is shared because rosegit's log and diff views are long, wide tables too. `TableData` goes
  to a pure Dart package of its own, not into the grid's: rosebase's drivers build result sets
  in background isolates and must not depend on Flutter.
- The layer rules inside an app ([Layers](README.md#layers)) stay as they are; `drivers` and
  what is left of `core` (editing, export, temporal values) remain rosebase's.

## What an app adds: `AppSpec`

A shared widget never asks which app it is in. Where its behaviour depends on the app, the shared
package declares what it needs, and each app gives it:

```dart
// rose_shell (packages/rose_shell/lib/src/app_spec.dart)
class AppSpec {
  const AppSpec({required this.name, required this.commands, this.releases, this.settings,
      this.minimumWindowSize = WindowGeometry.minimumSize});
  final String name;                 // the product name, not translated
  final List<CommandSpec> commands;  // CommonCommand and the app's own, in keymap order
  final ReleaseFeed? releases;       // where its releases are published (Updates below)
  final PortableSettings? settings;  // its own settings a settings file carries
  final Size minimumWindowSize;      // the smallest window its layout is made for
}

final appSpecProvider = Provider<AppSpec>((ref) => throw StateError(...));
```

The app's `main` overrides it: `ProviderScope(overrides: [appSpecProvider.overrideWithValue(...)])`;
rosebase passes it with its database through `appOverrides`. `AppSpec` grows with what the
shell takes over: the app's settings categories when the settings page moves into the shell,
its tab contents when the tabs do.

- **Why not an enum of the apps.** An `enum RoseApp { rosebase, rosegit }` switched over in
  shared widgets would make the shared packages know every app: a third app would change
  `rose_ui`, and a fix for one app would run through code paths of the other. An interface
  turns the dependency around: the shared code names what it needs, the app supplies it.
- **Smaller differences** take the narrowest tool that fits: a widget slot (`leading`,
  `actions`, a builder) when only one call site differs, a `ThemeExtension` when only the look
  differs.
- Every app's root is a `ShellApp` (`packages/rose_shell/lib/src/shell_app.dart`): the
  `MaterialApp` in the theme, language, interface scale and fonts of the shell's settings,
  with the shared widgets' strings. The app passes its home, its languages and strings, and
  how its own font settings pick the families.
- Tests give a fake `AppSpec` like any other provider override
  ([State: Riverpod](003-state.md#state-riverpod)).

## Commands, settings and storage across packages

A Dart enum cannot gain values from another package, but it can implement an interface, which
keeps commands and settings as enums ([CLAUDE.md](../../CLAUDE.md#enums-not-strings)):

```dart
// rose_shell
abstract interface class CommandSpec implements Enum {
  CommandScope get scope;
  List<KeyCombo> get defaults;
}

enum CommonCommand implements CommandSpec { closeTab, nextTab, openSettings, zoomIn, ... }

// rosebase
enum DbCommand implements CommandSpec { runQuery, stopQuery, addRow, setNull, ... }
```

- `Keymap` works on the app's list of `CommandSpec`s, and each value carries its scope (an enum
  implementing `CommandScope`), defaults and intent. It stores a changed command by its name
  alone: each app has a database of its own, so only its own commands meet, and their names
  must differ, which keeps the keymaps users already saved. The rule that a shortcut belongs
  to one command at most holds across the shared and the app's commands. Rosebase's commands
  are `CommonCommand` (tabs, settings, zoom) and `DbCommand` (queries, schema, panes, table
  editing).
- Settings split the same way: `ShellSettings` in `rose_shell` holds what every app has
  (language, theme mode and schemes, high contrast, interface font and size, interface scale,
  tab placement, keymap); each app keeps its own beside it (rosebase: the grid's and editor's
  fonts, font size, row height, page size: `DbSettings`). Each `SettingEntry`'s control reads
  and saves its own provider, so the settings page lists the shell's and the app's settings
  alike, and its search covers both.
- Each app has its own data directory and its own app database: one app's settings, session or
  keymap never change another's. The database frame (opening, the settings and session tables,
  migrations) is `rose_shell`'s; an app adds its tables (rosebase: profiles, history). One
  `PRAGMA user_version` cannot number two sets of migrations, so each set keeps its version in
  a `schema_version` table under its own key (`shell`, `app`), and the shell's run first. A
  database from before the split counted rosebase's migrations in `user_version`; it is
  converted once on opening, without running any again.
- Strings follow the code: `rose_ui` and `rose_shell` have their own ARB files and
  localizations delegates, which every app lists before its own. A shared string never names a
  product. A language is offered when every package has its translation.

## Updates

The shell checks for new releases of every app whose `AppSpec` names a `ReleaseFeed`: the GitHub
releases of its repository whose tags carry its prefix (`rosebase-v`, as
[releases](../development.md#releases) are tagged). `updatesProvider` reads the list when the app
starts and once a day after, and keeps the releases newer than the running one that it is
offered, newest first. A release is offered when it is at least as stable as the running one
(`ReleaseVersion.isOfferedTo`): an alpha reaches only those who run an alpha, a beta those who
run an alpha or a beta. The request carries nothing but the app's name as its user agent
([privacy policy](../../apps/rosebase/PRIVACY.md)), and the check can be turned off in the
settings (`ShellSettings.checkForUpdates`).

How a newer release is installed depends on how the running app was (`InstallKind`):

| Installation | Recognised by | Update |
|--------------|---------------|--------|
| AppImage | `APPIMAGE` in the environment | by the app: the AppImage replaces the file `APPIMAGE` names |
| Flatpak | `FLATPAK_ID` | the app downloads and checks the bundle; the user installs it with the `flatpak install` command it gives |
| Nix | the program under `/nix/store/` | the flake that provides it is updated |
| deb | the program under `/usr/` | the package is downloaded and installed with `apt` |
| archive | anything else on Linux | the archive is downloaded and unpacked |
| Windows | the platform: it has one package | by the app: the installer, run silent, waits for the app to exit |
| macOS | the platform: it has one package | by the app: the bundle from the disk image replaces the running one |
| debug or profile build | `kReleaseMode` | none: it does not check |

The title bar shows an icon while a release is offered, with "Update to 0.6.0" in its tooltip; it
opens the notes of every release since the running one, says how this installation is updated, and
downloads its file in the browser.

An installation whose `InstallKind.installsItself` is set installs a release itself, when the
release has signed the checksum of its file (`PublishedRelease.signedAssetFor`).
`updateInstallProvider` downloads the checksum and its signature first and checks the signature
with `ReleaseFeed.signingKey` ([signatures](../development.md#signatures)); only then the file,
which must match the checksum (`downloadSigned`). A download that fails either check is deleted
and never run. An AppImage is written beside the one it replaces and renamed over it, so an update is either
whole or absent, and the running app keeps its open file; the app then starts a process that
waits for it to exit and starts the new version. The Windows installer cannot replace the files
of a running app: the app starts it with its process id, and the installer waits for the app to
exit before it installs and starts it again ([Windows](../development.md#windows)). On macOS the
app mounts the disk image, copies the bundle beside its own with `ditto` and swaps the two by
renaming; the old bundle is deleted, and the new one opened once the app has exited. Every way,
the app closes as the window's close button would, so that the session is saved first. A failure
leaves the old version and says why; the user can still download the release in the browser.

A Flatpak cannot replace itself: `flatpak install` runs on the host, which the sandbox reaches only
with `org.freedesktop.Flatpak`, a permission that lets it run anything there. Its
`InstallKind.downloadsForUser` is set instead: the app downloads and checks the bundle the same
way, into the user's downloads folder (`XDG_DOWNLOAD_DIR`, since the sandbox's `/tmp` is its own),
under a `.part` name until it is whole, and shows the command that installs it, with a button that
copies it. The command names the installation the app runs from: `--user` when `app-path` in
`/.flatpak-info` is under the home folder (`flatpakInstallCommand`).

## Migration

The split comes in steps, each a pull request that leaves rosebase working:

1. **Inside rosebase.** What becomes `rose_ui` gathered in `lib/ui/` behind an import check:
   the theme and the colour schemes, `Alert`, `Panel`, controls, choice menus, `TreeView`,
   `UiScale`, `TabFocusScope`, speed search and fuzzy matching, and `SplitLayout`, the divider
   without the saving that `SplitView` adds.
2. **The workspace.** Rosebase moved to `apps/rosebase` and `lib/ui` to `packages/rose_ui`,
   with ARB files of its own; the package boundary replaces the import check. The Makefile,
   the flake and CI serve the workspace. `rose_table` and `rose_grid` move out the same way
   when rosegit first shows a grid.
3. **The frame.** `rose_shell` took the keymap engine (`CommandSpec`, `CommonCommand`), the
   database frame with migrations counted per part, pane sizes, `SessionWriter`, the shell's
   settings, `AppSpec`, `ShellApp`, and the window's geometry and the desktop's fonts as a
   Linux plugin. `apps/rosegit` is the frame's second user from the start: a window with a
   sidebar whose width, the window's geometry, the theme and the zoom shortcuts all come from
   the shell, with no git yet and English only until it has strings of its own. Still to move,
   each when rosegit needs it: the settings page (with the shell's own ARB files for its
   categories and the common commands' titles), and the tabs, where `workspace_tabs` splits
   into a tab column that knows nothing of its tabs and rosebase's tab contents.
4. **The gallery.** `apps/rose_gallery` shows every `rose_ui` widget in every state, in a light
   and a dark scheme and at an interface scale other than 1; its golden tests catch a change to
   the shared look before an app shows it.

Rules that hold from step 2 go into [CONTRIBUTING.md](../../CONTRIBUTING.md) and
[CLAUDE.md](../../CLAUDE.md): which package may import which, and that a shared widget never
branches on the app.
