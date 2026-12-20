# Privacy policy

Rosebase is a desktop database client. It has no account, shows no ads, and collects nothing
about you: no usage statistics, no error reports, no identifiers. What it keeps stays on your
computer, and it connects only to the databases you set up.

## What is stored on your computer

**The app's database**, `rosebase.sqlite` in the app's data directory
(`%APPDATA%\dev.rosebase\rosebase\` on Windows, `~/Library/Application Support/dev.rosebase.rosebase/` on macOS, `~/.local/share/dev.rosebase.rosebase/` on Linux; a Flatpak keeps it, and the log, under
`~/.var/app/dev.rosebase.rosebase/`):

- your data sources: name, driver, file path, host, port, database, user name, SSL mode,
  search path, whether it is read-only, its colour and the schemas you chose to show; for one reached through an SSH tunnel, the SSH
  server's host, port and user name, how you sign in to it and the path of the key file;
- the host keys of the SSH servers you chose to trust: the server's host name and port and the
  key's type and fingerprint;
- the query history: the SQL you ran, when, how long it took, how many rows it returned and
  the error, if there was one; the last 1000 queries of each data source;
- the session: the open tabs, the text of each console, the filters of table tabs and the
  open nodes of the database tree; for a SQL file open in a console, its path, and its text
  while it has changes you have not saved to the file;
- the names of the tables you pinned to the top of each data source in the tree;
- your settings and keymap, the window's size and position and the sizes of its panes; after
  you import settings from a file, the settings and keymap you had before, until the next
  import or until you undo it.

It is kept until you change or delete it: removing a data source removes its query history,
closing a tab forgets its text. A trusted host key stays until you forget it in the settings of
a data source that uses the server. Deleting the file resets the app; the passwords stay in the
keyring until you remove them there.

**Settings files** (Settings, Backup) hold your settings and keymap only: no data source,
password, query, history or tab. The app writes one only where you tell it to, and reads one
only when you pick it.

**Backup to GitHub Gist** (Settings, Backup) sends your settings file to GitHub only when you
save it there, into a secret gist of your account: not listed or searchable, but readable by
anyone who has its link. Signing in gives the app access to your gists only; its token is kept
in your system's keyring, and the app database keeps your GitHub account's name and the gist's
id. Signing out forgets them; the gist stays in your account until you delete it on GitHub.
GitHub's own privacy statement applies to what it receives.

**Passwords**, SSH passwords and the passphrases of SSH keys are kept in your system's keyring
(the Secret Service on Linux, the Credential Manager on Windows, the Keychain on macOS), never in the app's database or anywhere else. The password of an
encrypted Access file is kept there only when you tick "Remember" as you give it. Removing a data
source removes them. The key files themselves stay where they are; the app reads one when it
connects.

**The log**, `rosebase.log` and up to four older files of about 1 MiB each, in
`~/.local/state/rosebase/logs/` on Linux and in `logs` beside the app's database on Windows and macOS. It records the app's start (version and system),
connections opened or refused (the driver, whether through SSH, and the time taken) and errors (their type and where
in the app's code they happened). It holds no passwords, no SQL, no values, no host names and no
file paths: the code that writes it has no way to put them there. Old files are deleted as new
ones fill.

**Query results** are kept in memory only, and are written to a file only when you export them.
The tables of a Microsoft Access file are read into memory as well, not into another file.

**Backups of Access files.** The first change you make to a Microsoft Access file after opening
it copies the file beside itself first, as `<name> (backup <date> <time>).<extension>`, so that
a change the app writes wrongly can be undone. The copy holds what the file held; the app never
reads, sends or deletes it.

## What is sent over the network

Only what you ask for, to the servers you set up: connecting to a PostgreSQL or MariaDB data
source sends its user name and password to that server, then the queries you run and the
changes you submit. What that server keeps is up to its owner. A SQLite data source is a file
and uses no network.

**An SSH tunnel** sends the SSH user name to the SSH server, then the SSH password, or a
signature made with your key (by the app, or by your SSH agent; the key itself is never sent),
and asks it to connect to the database server; everything above then travels encrypted through
it. The SSH server sees which database server you connect to, and keeps logs as its owner
chooses.

**Reporting a problem** (Settings, About) opens GitHub's bug report form in your browser with
the app's version and your system (distribution, desktop, session type, kernel) filled in, and
the end of the log if you tick it after seeing it. The browser sends all of it to GitHub as the
page opens; the report is published only when you submit it there, and GitHub's issues are
public. GitHub's own privacy statement applies to what it receives.

**Checking for updates**: when the app starts and once a day while it runs, it asks GitHub
(`api.github.com`) for the list of Rosebase's releases, to tell you of a newer one. The request
carries what every request on the web does, your IP address, and the app's name as its user agent;
nothing about you, your data sources or this computer. GitHub's own privacy statement applies to
what it receives. Turn the check off in Settings, About, Updates.

**Installing an update**: a newer release is downloaded only when you ask. When you press
Install and restart, the app downloads the release's file for your installation, with its
checksum and signature, from GitHub (`github.com` and the servers it sends the download to), with
the same user agent and nothing else. It checks the signature and the checksum, then installs
the file in place of the running version, and deletes a download that does not match.
The Flatpak cannot replace itself: its Download saves the checked file in your Downloads folder,
where it stays until you delete it, and shows the command that installs it. Otherwise Download asks
your browser instead.

**Links** in the app, such as the changelog and the issues, open in your browser like any other
page.

Nothing else is sent, to us or to anyone: the app does not report errors by itself.

## Changes

A feature that sends anything over the network or stores something new is listed here before
it is released. The history of this policy is the history of this file:
<https://github.com/DmitrySkibitsky/rose/commits/main/apps/rosebase/PRIVACY.md>.

## Questions

Open an issue: <https://github.com/DmitrySkibitsky/rose/issues>.
