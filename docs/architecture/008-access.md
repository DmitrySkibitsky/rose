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
- Stage 1 speaks SQLite's SQL; stage 2 translates Access SQL (`[names]`, `#dates#`, `&`,
  `IIf`, `Nz`, `TOP`, `Like '*'`) into it, and the saved queries' SQL is rebuilt from
  `MSysQueries`.

## Read-only until stage 3

The copy in SQLite can be changed, but the file would not be: until rows are written back, an
Access data source is read-only by its driver (`DriverKind.writes`), whatever its switch says,
and the copy runs with `PRAGMA query_only`. The interface disables editing as for any read-only
source.

Writing (stage 3) changes the file in place, and no Access is at hand to check the result: a
write keeps a copy of the file from before the first change of a session, and the tests read
what was written back with the reader and with mdbtools.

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
complex columns and Date/Time Extended. Expected values were read with mdbtools.
