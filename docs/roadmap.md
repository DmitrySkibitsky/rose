# Rosebase: the road to 1.0

What 1.0 contains, in which order it is built, and when a release may call itself beta or
stable. A stage is reached by its conditions, not by a date. How a release is cut is in
[development.md](development.md#releases).

## Stages

| Stage  | What the user can expect                    | Conditions to enter |
|--------|---------------------------------------------|---------------------|
| alpha  | Worth trying; anything may change           | none |
| beta   | Fit for daily work; only fixes and polish follow | every item of [Scope](#scope) is done; no known bug loses or corrupts data; the database of every earlier release opens without loss, checked by a test; the last alpha brought no new serious bug |
| stable | Can be relied on                            | people other than the author use the beta on each platform, and the last beta brought no new serious bug; no known crash or data loss; an update from the last beta tested in every package format that updates itself |

A serious bug loses data, writes something the user did not ask for, crashes the app or keeps it
from starting or connecting. A feature that comes up during beta waits for 1.1.

## Scope

The order puts what existing users notice first, and the means to report a problem before the
app reaches new platforms, where most unknown errors are. The versions are the plan, not a promise.

### 0.2: keyboard and navigation

- **Moving without a mouse.** A predictable order between the tree, the tabs, the editor, the
  toolbar and the grid; a visible focus everywhere; a command to go to each block; closing a
  menu, dialog or floating pane returns the focus to where it was.
- **Date editing from the keyboard.** The calendar opened by editing a date can be walked with
  the arrows, Enter takes the day, Escape returns to the cell. Today only the time fields take
  the keyboard.
- **Cell context menu** in the grid: copy and copy as, edit, set NULL, filter by the value, open
  in the value panel, the row's actions. What cannot be done to the cell is disabled.
- **Table columns at a glance.** A button on the table's toolbar lists the columns with type and
  keys, with a search; choosing one scrolls the grid to it.
- **Global search** on Shift, Shift: a window over the app with a field and results in
  categories (All, data sources, tables, columns, open tabs, settings).
  - The keymap has only combinations that end with a key: a double press of a modifier is a new
    kind, can be rebound like the others, and must not fire while capitals are typed.
  - Tables and columns come from the schemas already read. A search never connects to a data
    source by itself; results say which sources were not searched.
- **Empty workspace.** Without open tabs, the logo and a few hints with their current shortcuts,
  global search first.
- **Trial builds for macOS and Windows** in CI, unpublished: they show early what the platforms
  will cost.

### 0.3: diagnostics and privacy

- **Local logs**: rotated files of limited size. They hold no passwords, query text, or values.
- **Report a problem**: opens a prefilled GitHub issue with version and system, and shows the log
  for review before the user attaches it. Nothing is attached without being seen.
- **Privacy policy** in the repository and in the app: what is stored locally, what each network
  feature sends, where to and for how long it is kept.
- **About**: version, build, licences, links to the policy, the changelog and the issues.

### 0.4: connections

- **SSH tunnels** for PostgreSQL and MariaDB: password, key with a passphrase, agent; the
  server's host key is checked and a changed one refused. Secrets go to the keyring.
- **Broken connections**: what happens to a Submit or a structure change when the connection
  drops half-way is defined, told to the user and tested.
- **Read-only data sources**, so that production is not changed by accident. A switch in the
  data source's settings:
  - The database enforces it, not a check of the query's text: SQLite opens the file read-only,
    PostgreSQL and MariaDB get a read-only session. A console can turn a session's mode off
    with SQL, so this guards against mistakes; against intent, only the database user's rights do.
  - Editing rows, the structure, import, truncate and drop are disabled and say why.
- **A colour for a data source**, chosen by the user and shown in the tree, on its tabs and in
  its consoles. It does not depend on the read-only switch.

### 0.5: platforms and packages

- **Linux**: deb, AppImage and Flatpak beside the archive and the Nix package. The Flatpak's
  sandbox needs the keyring, the SSH agent and files picked by the user to work.
- **macOS and Windows**: installers, signed on Windows. The macOS build is neither signed with a
  Developer ID nor notarized, which takes a paid Apple account: the download page says how to
  allow the first start in System Settings.
- CI builds and tests every platform, and a release publishes every package.

### 0.6: updates, settings backup and transfer

- **Updates.** The app checks for a new version, shows its notes, and installs it where the
  package is the app's own to replace:

  | Package                  | Update |
  |--------------------------|--------|
  | AppImage, macOS, Windows | by the app; the download's signature is checked first |
  | Flatpak                  | the app downloads the bundle into the Downloads folder, checks its signature and gives the `flatpak install` command to copy |
  | deb, archive             | the app tells of the version and how to install it; the package manager or the user installs it |
  | Nix                      | the app tells of the version; the flake that provides it updates it |

  A newer version shows in the app's header ("Update to 0.6.0"), which opens its notes. An alpha
  or beta is offered only to those who run one. The check can be turned off.
- **Settings export and import** as a file, without an account. The file and the gist below
  have the same format.
  - Contents: the app's settings and keymap only. No data sources, passwords, query history,
    console text or session.
  - Built from a list of the settings that belong in it: the table they are stored in also
    keeps the window's geometry, pane sizes and the tree's open nodes, which name schemas and
    tables.
  - It carries a version of its format and of the app. An older format is migrated on import; a
    newer one is refused with a request to update. Importing shows what will change and keeps a
    copy of the current settings to go back to.
- **Settings backup to GitHub Gist**: the same file, saved and restored from the app after
  signing in through GitHub's device flow. The gist is secret: not listed or searchable, but
  readable by anyone who has its link. With these contents it needs no encryption.

### 0.7: Microsoft Access

- **Access files** (`.mdb`, `.accdb`, Access 97 to 2019) on every platform, read by a reader of
  the app's own: the tables in the tree and the grid, a console that queries them, then Access
  SQL and the saved queries.
- **Editing rows** of an Access file, written into the file; a copy of the file is kept from
  before the first change.
- **Forms** stored in the file open bound to their data, with record navigation, subforms and
  embedded macros. VBA is not run. Needs sample files made in Access.

The stages and the design are in [008-access.md](architecture/008-access.md).

### Then

`0.8.0-beta.1` is the beta; `1.0.0` comes once the conditions for stable hold.
