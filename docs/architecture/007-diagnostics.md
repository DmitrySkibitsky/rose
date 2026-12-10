# Diagnostics

Part of the [architecture notes](README.md).

## Logs

Every app of the family writes a local log, which a user can read and attach to a problem report.
It is written by `packages/rose_log`, a package with no Flutter, so that the drivers' isolates
log as well; `startLogging` in `rose_shell` opens it before `runApp`.

| Platform      | Directory |
|---------------|-----------|
| Linux         | `$XDG_STATE_HOME/<app>/logs`, by default `~/.local/state/<app>/logs` |
| macOS, Windows | `logs/` in the app's data directory (the platforms' own places come with their packages) |

- **Files.** `<app>.log` is written; past 1 MiB it becomes `<app>.1.log`, the older ones move up,
  and `<app>.5.log` would be deleted: the log never takes much more than 5 MiB. Each start
  writes a line with the time, the app's version and build, the system and the Dart version.
- **Writing.** Synchronous appends from the UI isolate: records are rare, and the one written
  just before a crash must be in the file. A write that fails (disk full, directory removed) is
  dropped: the log never stops the app.
- **Isolates.** The UI isolate's `Log.listenToIsolates()` gives a port; `WorkerConnection.spawn`
  passes it to every worker, whose records then travel there (`Log.forwardTo`). One isolate owns
  the files, so rotation needs no locking.
- **Static.** `Log` is a static, not a provider: the drivers and their isolates have no provider
  container. Without a sink, as in tests, records are dropped.
- **What is logged**: errors nothing caught (`FlutterError.onError`,
  `PlatformDispatcher.onError`), a query that failed past a driver's own handling, a worker that
  died, and each connection opened or refused with its driver and time.

### Privacy

A log holds no passwords, query text, values, hosts or paths. Removing what is known to be
private does not get there: the text of a database error can quote a row, a host or a query, and
a new kind of error would quote something nobody thought of. So a record is built only from what
cannot carry them:

- **The message is a string literal.** `log_rule_test.dart` checks every `Log.info`,
  `Log.warning` and `Log.error` call of the repository.
- **Fields are typed.** `LogValue` is made only from a number, a flag, an enum's name or a
  duration; a name the user chose (a data source, a table) has no way in.
- **An error is its type and its stack trace**, never its `toString()`. A worker's crash arrives
  as text only, so its record is a `RemoteError` with the worker's stack.

## Privacy policy

Each app's policy is a file of its own, `apps/<app>/PRIVACY.md`, in English: what the app keeps
on the computer, what it sends over the network, where to and for how long. The app bundles the
same file as an asset and shows it from the settings (category Privacy), so it reads without a
network and cannot drift from the repository's.

- **One language.** The policy is the text one can hold the app to; translations would be
  thirteen versions of it to keep exact. The interface around it is translated.
- **Markdown it can show.** `MarkdownView` in `rose_ui` shows headings, paragraphs, bullets,
  bold, code and links, and `parseMarkdown` refuses anything else, so a policy that uses a table
  fails its test instead of showing the markup.
- **Links open in the browser** through `openLink` in `rose_shell` (`url_launcher`), which takes
  web addresses only: a document the app shows must not start a program or open a file. A link
  the desktop does not open is told in the dialog, where a snack bar would sit under its barrier.
- **Kept true by tests.** `privacy_policy_test.dart` lists the tables of the app's database: a new
  one fails it until the policy says what it holds. A change that sends something over the network
  updates the policy in the same pull request ([CONTRIBUTING.md](../../CONTRIBUTING.md)).
