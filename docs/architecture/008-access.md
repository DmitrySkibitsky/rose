# Microsoft Access

Part of the [architecture notes](README.md).

Rosebase opens Microsoft Access files (`.mdb`, `.accdb`) on every platform, Linux included, where
no Access engine exists. The goal goes past the tables: the forms stored in the file open and work
against their data, which few tools outside Access do.

## Stages

Each stage is a pull request of its own and leaves the app usable.

| Stage | What the user gets | Needs |
|-------|--------------------|-------|
| 1. Reader | the file's tables in the tree, their rows in the grid, a console that queries them | nothing outside the repository |
| 2. Queries | Access SQL in the console; the saved queries in the tree, opened as results | stage 1 |
| 3. Writing rows | rows edited, added and deleted in the grid, written into the file | stage 1 |
| 4. Forms | a form opens with its controls in place, bound to its table or query, with record navigation and subforms | stages 2, 3; sample files made in Access |
| 5. Macros | the embedded macros of a form's events: open a form, go to a record, filter, close | stage 4 |

VBA is not run: a form with code says so, and its controls still show and edit their data.

## The file format

The format is undocumented. What is known comes from reverse engineering:
mdbtools' `HACKING.md` (page layouts, rows, long values, catalog, properties), Jackcess (Java,
reading and writing) and jetdb (Rust, forms' design streams). Rosebase reads the file with a
reader of its own in pure Dart (`lib/drivers/access/`), for the same reasons as the MariaDB
client: no native library to ship on every platform, and full control of how values and errors
come out. mdbtools through FFI was the alternative; it only reads, its SQL is minimal, and
forms would still be ours to parse.

- **Versions.** Jet 3 (Access 97, 2 KiB pages, text in the file's code page) and Jet 4 / ACE
  (Access 2000 to 2019, 4 KiB pages, UCS-2 text, optionally in the compressed form). The
  version is the byte at 0x14 of page 0, after the header's fixed RC4 mask is removed.
- **Encryption.** A Jet 3 / Jet 4 file with a database key has every page RC4-encrypted with
  the key and the page number; the reader decrypts it. An ACCDB encrypted with a password
  (Office CryptoAPI or AES) is refused with a message that says so: that needs the password and
  is a later step.
- **Catalog.** `MSysObjects`, whose definition is always on page 2, lists the tables (type 1,
  `Id` = their definition page), linked tables (4, 6), queries (5), forms, reports and macros.
  System and hidden objects (`Flags` 0x80000000, 0x2, 0x8) are not shown.
- **Rows.** A table's pages come from its usage map; each data page holds rows from its end,
  with deleted and overflow flags in the row offsets. Long values (memo, OLE) are inline or in
  LVAL pages, one or a chain.
- **Values.** Every Access type maps to a SQLite value: Yes/No as 1/0, integers as INTEGER,
  Single and Double as REAL, Currency and Decimal as exact decimal TEXT with NUMERIC
  affinity, Date/Time as `YYYY-MM-DD HH:MM:SS` text, GUIDs as `{…}` text, OLE and binary as
  BLOB. Date/Time Extended keeps its seven digits of fractional seconds. A complex column
  (attachments, multi-valued fields) shows its key in stage 1; its values come with the forms.

## Queries run in SQLite

An Access file holds no query engine: Access is one, Jackcess has none. Rosebase runs SQL in an
in-memory SQLite database inside the connection's worker:

- A statement that names a table not read yet reads it first: its rows are copied from the
  file into a SQLite table of the same name. A table is read once per connection; refreshing the
  schema reconnects and reads it again.
- The tables, columns and indexes of the file are written at connection time into the attached
  schema `jet` of the copy (`jet.tables`, `jet.columns`, `jet.indexes`): the tree and the
  structure view read them there, and a console can query them.
- The SQLite statement runner is the SQLite driver's own, so streaming, pausing, cancelling
  (`sqlite3_interrupt` on a borrowed handle) and per-statement outcomes behave the same.
- The copy is in memory, not in a temporary file: the user's data never lands anywhere on disk
  it did not come from, so the privacy policy does not change. A table larger than memory is the
  limit of this design; Access files stop at 2 GiB.
- Text and memo columns of the copy compare with `COLLATE NOCASE`, as Access compares text
  without regard to case. NOCASE folds only ASCII letters: `'ж' = 'Ж'` is false in the copy.
  A collation of our own would fold every letter, at the price of a call into Dart per
  comparison, which sorting a large table cannot afford.

## Access SQL

Everything that runs on an Access source is Access SQL: the console, the grid's filter and
sort, the saved queries, and what the app writes itself through `AccessDialect`. Each statement
is translated into SQLite's before it is prepared (`access_sql.dart`, the `translate` hook of
`SqliteRunner`):

- A tokenizer knows Access' literals: `[names]` (quoted for SQLite), `"strings"` (strings, not
  names), `#dates#` (in the US order whatever the locale, written as the text the copy holds
  dates in, so they compare as dates).
- Expressions are parsed with Access' operator precedence and written back fully
  parenthesized, so that SQLite's different precedence cannot regroup them. `&` sits below
  `+` and above the comparisons in Access, and above `*` in SQLite.
- Operators whose meaning differs become functions: `&` (Null joins as empty text), `+`
  (joins text, adds days to a date), `-` (a date minus a date is days), `/` (always real),
  `\`, `Mod`, `^`, `Xor`, `Eqv`, `Imp`.
- Access' own functions (about 90: text, conversions, numbers, dates, `IIf`, `Nz`, `Switch`,
  `Format`, and the aggregates `First`, `Last`, `StDev`, `Var`) are SQLite functions written in
  Dart and registered on the copy under an `acc_` prefix (`access_functions.dart`); a call to
  any other name goes to SQLite as written, so SQLite's functions still work. `Like` replaces
  SQLite's `like()`: `*`, `?`, `#`, `[a-z]`, `[!a-z]`, without regard to case.
- `TOP n` becomes `LIMIT n` at the end of its query; `DISTINCTROW` and `WITH OWNERACCESS
  OPTION` are dropped. `TOP` keeps no ties, unlike Access.
- `True` is 1, as Yes/No columns are in the copy; Access' True is -1.
- What has no counterpart is refused with a message at its place in the script: crosstab
  queries (`TRANSFORM … PIVOT`), parameters, `TOP … PERCENT`, `TOP` in a union, tables in other
  databases (`IN 'file'`). Domain functions (`DLookup`, `DCount`) and references to forms
  (`Forms!f!c`) are not translated: SQLite reports an unknown function or column.
- A function given arguments that make no sense returns Null, where Access stops with an error:
  package:sqlite3 reports an exception thrown in a function without its message.
- An error SQLite finds in a translated statement marks the statement, not a place in it: its
  offset is in the translation.

## Saved queries

Access stores no SQL text for a saved query: `MSysQueries` holds its parts, one row each (type,
flags, tables, columns, joins, conditions, ordering), and the text is rebuilt from them as
Jackcess does (`jet_queries.dart`); the result matches Jackcess' tests character for character.

- Every query is in `jet.queries` with its type and SQL.
- The tree lists the queries that select (select, union, crosstab) as views. A statement that
  names one makes it a SQLite view of its translated SQL, after the tables and queries it names
  in turn, so opening one shows its rows and the grid filters and sorts them as a table's.
- The view's DDL is the query's Access SQL.
- Action queries (append, update, delete, make-table) are only in `jet.queries` until rows are
  written (stage 3). Hidden queries (`~sq_…`, the record sources of forms and combo boxes)
  come with the forms.

## Writing rows

Rows are changed as in any other data source: the grid's edits become `DELETE`, `UPDATE` and
`INSERT` statements (`docs/architecture/005-editing.md#editing-data`), and so do statements
typed into a console. The copy in SQLite runs them, and what they changed is then written into
the file. SQLite does what it already does well (finding the rows a `WHERE` names, types,
`NOT NULL`, unique keys, transactions); the writer only puts finished rows into pages.

- **What changed.** Each copied table gets temporary triggers that record the rowid of every row
  inserted, updated or deleted in a table of changes, inside the statement's transaction: a
  rollback forgets them with the rows. When the copy is back in autocommit mode (after a
  statement outside a transaction, or after `COMMIT`), the worker writes the recorded rows into
  the file and empties the table.
- **Where a row is.** A copied row's rowid is its place in the order it was read; the worker
  keeps the file location (page and row) of each, and records the location of a row it writes.
- **Constraints first.** The copy's tables have the file's `NOT NULL` (required) columns, its
  primary key and unique indexes, so a statement that would break them fails in SQLite before
  anything reaches the file. Each value is converted to the column's type before the first
  byte is written; a value that does not convert fails the whole change.
- **Auto numbers.** A new row's AutoNumber comes from the table definition's counter, as Access
  gives it, and is written back into the copy.
- **Indexes** are updated with the rows: every index of the table gets its entry removed and
  added, with Access' key encoding (General sort order for text). A table whose index the
  writer cannot encode is read-only, and says why.
- **When writing fails** half-way, the file may hold part of the change: the worker reads the
  table again from the file, so that the copy shows what the file holds, and reports the error.

### Indexes

Jet 4 and ACE keep each physical index as a B-tree of keys: leaf pages hold `key | page | row`
entries in key order, node pages the last entry of each child, with a shared prefix and a bitmap
of where entries end (`jet_index.dart`). How a key is made and how pages split follows Jackcess,
written down from its source before any code.

- A key is each column's value in an order-preserving form: integers and dates big-endian with
  the sign bit turned, text through the sort order's weights, a descending column with its bits
  inverted.
- Text uses the General or General Legacy sort order, whichever the column records; their tables
  come from Jackcess (Apache License 2.0), compressed into `jet_index_codes.g.dart` by
  `tool/gen_index_codes.dart`, and their licence is listed with the app's.
- The encoder is checked against Access itself: for every row of every index in every Jet 4 and
  ACE test file (about 3,600 keys, text in both orders, numbers, dates, Decimal, GUID, Date/Time
  Extended), the key it makes equals the one Access wrote.
- What the sources disagree on is refused, not guessed: keys over 510 bytes (Access shortens
  them with a checksum), letters that weigh as two (ß, Æ) before accented or unprintable ones,
  descending Decimal in an ACCDB, text sorted in another language's order, indexes over OLE.

### Safety

No Access is at hand to check what is written, so:

- The first change of a connection copies the file beside itself, as
  `<name> (backup <date> <time>).<extension>`, before it writes anything. The copy is a file
  Access opens; the app never deletes it.
- A file with a lock file beside it (`.laccdb`, `.ldb`) is open in Access, which would not see
  our changes in its cache: it stays read-only while the lock file is there.
- Access 97 files (Jet 3) and files encrypted with a password stay read-only.
- The tests write into copies of the test files and read them back with the reader and, where
  installed, mdbtools. During development the results are also opened with Jackcess, which
  checks the indexes against the rows.

The copy runs with `PRAGMA query_only` while a source is read-only, and the `jet` schema stays
read-only always.

## Forms

Forms are stored in `MSysAccessStorage` (ACCDB) or `MSysAccessObjects` (MDB) as a tree of
streams; each form has a `Blob` (its properties and controls), `TypeInfo` (control names and
types) and `PropData`. jetdb decodes the record and control sources, captions and events; the
geometry, fonts and colours are not described anywhere. They are found by comparing files that
differ in one property, which needs files made in Access for the purpose.

## Test files

The reader is tested on the test databases of Jackcess (Apache License 2.0), which were made
for testing, in `test/drivers/access/data/` with their licence and origin beside them. They
cover Jet 3, Jet 4 and ACE 12 to 17, overflow rows, compressed text, decimals, old dates,
complex columns, Date/Time Extended and every type of saved query. Expected values were read
with mdbtools; the saved queries' SQL is what Jackcess' tests expect.

The translation and the functions are tested on SQL and values whose results Access documents;
none was checked against Access itself, which needs Windows.
