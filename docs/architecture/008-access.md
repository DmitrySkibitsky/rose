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

VBA is read and shown, never run: a form with code says so, shows the code an event would run, and
its controls still show and edit their data ([VBA](#vba)).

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
  shows its values as text ([Complex columns](#complex-columns)).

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
- `TOP n` becomes `LIMIT n` at the end of its query, `TOP n PERCENT` a `LIMIT` of that part of
  the query's rows, rounded up; `DISTINCTROW` and `WITH OWNERACCESS OPTION` are dropped. `TOP`
  keeps no ties, unlike Access.
- `True` is 1, as Yes/No columns are in the copy; Access' True is -1.
- A column of the SELECT list may use the alias of one before it (`[Extras]` after `… AS
  Extras`), in its function calls too: the alias' expression is put in. A member after a dot
  that SQLite keeps as a keyword (`Units.Order`) is quoted.
- `PARAMETERS name type, …;` is dropped; a reference to a declared name reads
  `acc_param('name')`, Null, where Access would ask for its value. A declared `[Forms]![f]![c]`
  reads the form as any reference to it does.
- What has no counterpart is refused with a message at its place in the script: `TOP` in a
  union, tables in other databases (`IN 'file'`). Crosstab queries are built by the copy
  ([Crosstab queries](#crosstab-queries)); domain functions and references to forms run as
  functions of it ([Domain functions and forms](#domain-functions-and-forms)).
- A function given arguments that make no sense returns Null, where Access stops with an error:
  package:sqlite3 reports an exception thrown in a function without its message.
- An error SQLite finds in a translated statement marks the statement, not a place in it: its
  offset is in the translation.

### Crosstab queries

`TRANSFORM aggregate SELECT … PIVOT expression [IN (values)]` has a column for each value of its
pivot, which SQLite cannot leave to the data. The copy builds it (`expandCrosstabs`,
`parseCrosstab`, `_Copy.translate`) once the tables it reads are copied: the values its `IN`
lists, else those of `SELECT DISTINCT pivot` over its source and conditions, sorted, as Access
orders its column headings; then the query is its SELECT with a column per value,
`Sum(IIf(pivot = value, x, Null)) AS [value]` (`Count(*)` counts 1s, Null's column is `<>`).
A crosstab query in parentheses, such as a report's source in the query it reads, is built where
it is. A saved one becomes a view of the columns its data had when the view was made. Only one
aggregate as its value is read; anything else is refused.

### Domain functions and forms

`DLookup`, `DCount`, `DSum`, `DAvg`, `DMin`, `DMax`, `DFirst`, `DLast`, `DStDev(P)` and `DVar(P)`
become `acc_d…` functions of the copy (`access_domain.dart`). One builds the Access SQL of its
arguments, `SELECT Sum(expression) FROM domain WHERE criteria`, translates it, and runs it on the
copy from inside the statement that calls it; the statements are kept by their text. Its domain
is a string, so a table or query named by a whole string literal of a statement is copied for it
like one named in its text; a query only a string names is made when it can be, since the
string may be text and not a domain. A criteria built at run time (`"[ID] = " & [ID]`) works,
since the function gets its value.

`Forms!Form!Control` (and `Forms![Form]![Sub].Form![Control]`, read as the last control) becomes
`acc_form('Form', 'Control')`, which reads the values the open forms gave the connection: a form
tab, and a report tab, gives its connection the current values of every form open on the same
file before it queries (`acc_set_forms`), when they changed. A form that is not open, or a
control it does not have, is Null, where Access would ask for the value. The queries the forms
build themselves still put their own references in as literals.

## Saved queries

Access stores no SQL text for a saved query: `MSysQueries` holds its parts, one row each (type,
flags, tables, columns, joins, conditions, ordering), and the text is rebuilt from them as
Jackcess does (`jet_queries.dart`); the result matches Jackcess' tests character for character.

- Every query is in `jet.queries` with its type and SQL.
- The tree lists the queries that select (select, union, crosstab) as views. A statement that
  names one makes it a SQLite view of its translated SQL, after the tables and queries it names
  in turn, so opening one shows its rows and the grid filters and sorts them as a table's.
- The view's DDL is the query's Access SQL.
- Action queries are listed as routines, the type's statement as their detail (`UPDATE`,
  `DELETE`, `INSERT`, …); opened, one is a console with its SQL, run when the user runs it.
  `EXECUTE name` (or `EXEC`) runs a saved query, and copies the tables its own SQL names first;
  a data-definition query runs as its DDL and a make-table one makes its table ([Table
  definitions](#table-definitions)). A pass-through query is refused. Hidden queries (`~sq_…`, the record sources of forms and combo boxes) come with the
  forms.
- Access writes an UPDATE of joined tables (`UPDATE A INNER JOIN B ON … SET A.x = …`) and a
  DELETE that lists what it deletes (`DELETE T.* FROM T …`), which SQLite has not. The
  translator finds the rows by a SELECT over the whole source: `UPDATE T SET x = j.v FROM
  (SELECT T.rowid AS r, <value> AS v FROM <source> WHERE …) AS j WHERE T.rowid = j.r`, and
  `DELETE FROM T WHERE rowid IN (SELECT T.rowid FROM <source> WHERE …)`. Each column set must
  name its table, all the same one.

## Writing rows

Rows are changed as in any other data source: the grid's edits become `DELETE`, `UPDATE` and
`INSERT` statements (`docs/architecture/005-editing.md#editing-data`), and so do statements
typed into a console. The copy in SQLite runs them; what they changed is written into the file
before the copy keeps it. SQLite finds the rows a `WHERE` names and keeps transactions; the
writer puts finished rows into pages (`access_writes.dart`, `jet_table_writer.dart`).

- **What changed.** Each copied table of a writable file gets temporary triggers that record the
  rowid of every row inserted, updated or deleted, inside the statement's transaction: a
  rollback forgets them with the rows.
- **When it is written.** A statement outside a transaction runs inside a savepoint; the worker
  then writes the recorded rows into the file and releases the savepoint, or rolls it back if
  the file refused the change, so the copy and the file never differ. Inside a transaction the
  changes are written at `COMMIT`, before SQLite commits: a refused change leaves the
  transaction open, to be fixed or rolled back. A transaction a `RELEASE` ends is written after
  it, and on failure its tables are read again from the file.
- **All or nothing.** The file's pages are changed in memory (`JetFile.edit`, `allocate`) and
  written together by `commit` with a flush; a change refused half-way is discarded without a
  byte written. A failure of the disk itself between two pages is what the backup is for.
- **Other connections.** Each connection has its own copy: a table tab, a form and a console
  on one file each read it. A connection notes the file's size and time of change when it reads
  and writes it; when another connection or program changed it, the next statement outside a
  transaction drops the copied tables and reads them again, and a write in a transaction that
  began before refuses at `COMMIT`. A row is thus never written from a stale copy, which would
  undo the other's change.
- **Where a row is.** A copied row's rowid is its place in the order it was read; the worker
  keeps the file location (page and row) of each, and records where it writes a new one.
- **Rows** are written as Jackcess writes them: into the last page with room, or a new one; a row
  that grows past its place moves and leaves a pointer; a deleted row is flagged, its space not
  reused (Access' Compact & Repair reclaims it); memo and OLE values inline up to 64 bytes, then
  on LVAL pages, one row or a chain; the row count and the AutoNumber counter in the definition.
- **Checks.** Each value is converted to its column's type exactly (a Currency with five decimals,
  a Byte of 300 or a date that is not one is refused, not rounded); a `Required` column needs a
  value; a unique index refuses a key it already holds. These run before anything is written.
- **Auto numbers.** A new row's AutoNumber comes from the definition's counter, as Access gives
  it, a GUID AutoNumber is a new random one; both are written back into the copy.
- **Not written**, and so the table read-only with a `TableWriteBlock` the grid's lock tells:
  a calculated column in the fixed part of a row or without its expression, and columns of the
  unknown type 0x11. An index the key encoder refuses (below) does not make a table read-only:
  only a change that needs a new key from it is refused; nor does a complex column
  ([Complex columns](#complex-columns)) or a calculated one ([Calculated
  columns](#calculated-columns)).
  Tables are created and dropped, not altered ([Table definitions](#table-definitions)).

### Indexes

Jet 4 and ACE keep each physical index as a B-tree of keys: leaf pages hold `key | page | row`
entries in key order, node pages the last entry of each child, with a shared prefix and a bitmap
of where entries end (`jet_index.dart`). How a key is made follows Jackcess, written down from
its source before any code.

- A changed index is rebuilt whole (`jet_index_writer.dart`): its entries are read, the changed
  rows' taken out and put in again, and the tree is laid out afresh on its own pages, the root
  on its page, new pages at the end of the file, pages left over freed. That is a valid tree as
  Access reads it, without the page splits and parent updates of an insert in place, at the cost
  of writing the whole index: hundreds of pages for the tables Access holds.

- A key is each column's value in an order-preserving form: integers and dates big-endian with
  the sign bit turned, text through the sort order's weights, a descending column with its bits
  inverted.
- Text uses the General or General Legacy sort order, whichever the column records; their tables
  come from Jackcess (Apache License 2.0), compressed into `jet_index_codes.g.dart` by
  `tool/gen_index_codes.dart`, and their licence is listed with the app's.
- The encoder is checked against Access itself: for every row of every index in every Jet 4 and
  ACE test file (about 3,600 keys, text in both orders, numbers, dates, Decimal, GUID, Date/Time
  Extended), the key it makes equals the one Access wrote.
- What the sources disagree on is refused, not guessed (`JetKeyRefusal`): keys over 510 bytes
  (Access shortens them with a checksum), letters that weigh as two (ß, Æ) before accented or
  unprintable ones, descending Decimal in an ACCDB, text sorted in another language's order,
  indexes over OLE.
- Such an index still takes the changes that need no new key from it. An entry points to a
  row's first place, which an update keeps, so an index none of whose columns change keeps the
  row's entry, bytes as Access wrote them; a delete takes the row's entries out by that place.
  An insert or an update that needs a key the encoder refuses fails, naming the column and
  why; a row whose indexed columns are all Null needs no text key and is written.

### Passwords

An ACCDB file encrypted with a password keeps an EncryptionInfo (MS-OFFCRYPTO) at 0x299 of page 0
and a non-zero encoding key in its masked header; every other page is encrypted
(`jet_crypto.dart`, after Jackcess Encrypt and MS-OFFCRYPTO). Read:

- **Agile** (4.4, Access 2010 and later): the XML's password key encryptor (SHA-512 spun, AES)
  decrypts the file's key; a page is AES-CBC with an IV hashed from the key data's salt and the
  encoding key XOR the page number.
- **RC4 CryptoAPI** (2.2 to 4.2, Access 2007): a SHA-1 of the salt and password, with each page's
  block (the encoding key XOR its number) hashed in, keys RC4; a 40-bit key padded to 128 bits.
- **Standard AES** (the AES flag) and Access' **non-standard AES** (the RC4 layout naming AES):
  AES-ECB with keys made as MS-OFFCRYPTO 2.3.4.7 makes them, the hash iterated 50,000 times for
  the standard one, not for Access' own.
- The password is checked against the verifier before any page is read: a wrong one is a
  `PasswordRequired(wrong: true)`, none a `PasswordRequired(wrong: false)`. The connection
  opener then asks the user (`passwordQuestionsProvider`, `PasswordPrompt`) and opens again,
  until the file opens or the user cancels; ticked, "Remember" keeps the password in the keyring
  under the profile's password key, where the opener looks first.
- An encrypted file is written as any other: each changed page is encrypted again as it is
  written (`JetFile.stored`), page 0 never; a Jet 4 file encrypted with its database key too.
  Every page of each encrypted test file, encrypted again, is the bytes Access wrote.
- Checked against the encrypted test databases of Jackcess Encrypt, one per scheme, with the
  passwords and rows its own tests use (`jet_crypto_test.dart`).

### Table definitions

`CREATE TABLE` and `DROP TABLE` change the file (`access_ddl.dart` reads Access SQL's DDL,
`jet_table_creator.dart` writes it, after Jackcess' `TableCreator`).

- **Created.** A definition page, a page of usage maps (the table's owned pages, a reference map,
  and its free pages; each index's pages, its empty root leaf among them; each Memo and OLE
  column's owned and free LVAL pages), the catalog row in `MSysObjects` under the `Tables`
  container, owned as `MSysDb` is, and the `MSysACEs` rows the container's entries give, with
  full access. Where Access and Jackcess write unknown bytes differently (a header word at 36,
  column ids from 1, cascade bytes of a plain index), Jackcess' are written: Access opens files
  Jackcess made.
- **Types** are Access SQL's names (`TEXT(n)`, `MEMO`, `BYTE`, `SHORT`, `LONG`, `COUNTER`,
  `SINGLE`, `DOUBLE`, `CURRENCY`, `DATETIME`, `BIT`, `GUID`, `DECIMAL(p, s)`, `BINARY(n)`,
  `LONGBINARY` and their synonyms); text is Unicode-compressed and sorted in the file's General
  order, as Access makes it. `PRIMARY KEY` and `UNIQUE`, on a column or the table, make
  indexes.
- **Indexes added** (`CREATE [UNIQUE] INDEX name ON table (…) [WITH PRIMARY | DISALLOW NULL |
  IGNORE NULL]`), as Jackcess' `TableUpdater` adds one: the definition gets a row count, a
  physical and a logical index block and a name, each after the others of its kind, so that no
  index, nor a relationship of another table that names one by number, is renumbered; the map
  of its pages goes on the table's map page, or a new one when that is full; then every row is
  put in with the key encoder, and a key it refuses, or a value a unique index finds twice,
  refuses the index and writes nothing.
- **Columns added** (`ALTER TABLE t ADD [COLUMN] …`), as `TableUpdater` adds one: the next
  column number, the next variable-length place or the fixed one after the others, its block
  and name after the others, and for a Memo or OLE column two maps of its LVAL pages. The rows
  there are not touched: the column is past their end, which the reader takes as Null.
- **A definition over a page** is read as one run (its first page whole, the others after their
  8-byte header) and written back over its pages, new ones added as it grows.
- **Properties.** `NOT NULL` and `DEFAULT` are what Access keeps as a column's `Required` and
  `DefaultValue` properties, in the `LvProp` of the table's catalog row (`JetPropertyMaps`,
  after Jackcess' `PropertyMaps`): a magic word, the list of property names, then a block of
  values per object and column, each value with its flags (1, as Access sets them by DDL), its
  DAO type (Yes/No, Memo), the index of its name and its bytes. What is not changed is written
  back byte for byte: every property map of the test files, read and written again, is the
  bytes Access wrote. `DefaultValue` is an Access expression (`"M"`, `7`, `Date()`), a string
  in double quotes as Access writes one; the copy makes it the column's SQLite `DEFAULT`, so
  that an insert that names no value gets it, as Jet gives it. A column added with `NOT NULL`
  is refused on a table that has rows.
- **Refused:** `REFERENCES` and `FOREIGN KEY`, an AutoNumber added to a table that has rows,
  dropping or changing a column (it rewrites every row, as Access does in a compact),
  `DROP INDEX` (the indexes after it would be renumbered), a name Access does not take or one in
  use, DDL inside a transaction. A table a relationship names is not dropped.
- **Made by a query:** `SELECT … INTO name FROM …` (typed, or a saved make-table query run
  with `EXECUTE`) runs its SELECT in the copy, then creates the table and writes the rows in one
  change. The columns are typed by their values, as Access types an expression's: whole numbers
  `LONG` (`DOUBLE` past 32 bits), other numbers `DOUBLE`, the copy's dates `DATETIME`, text
  `TEXT(255)` or `MEMO` past 255 characters, bytes `LONGBINARY`, a column of Nulls `TEXT(255)`.
  A Currency or Decimal of the source becomes a `DOUBLE`: the copy holds them as REAL. A table
  of that name already there is refused, not replaced.
- **Dropped:** the catalog row and permissions go, and every page the table had (definition,
  rows, LVAL, index and map pages) is freed in the global map.
- The connection then reads the file's catalog again (`JetDatabase.forgetAll`, the copy's `jet`
  schema), as it does when another program changed the file; the tree reads it after the
  statement as for any DDL.

### Calculated columns

Access 2010 stores a calculated column's value, computed when the row is written, inside a
wrapper (`jet_row_writer.dart`, after Jackcess' `CalculatedColumnUtil`): 16 zero bytes, the
value's length, the value, 3 zero bytes. A Yes/No is a byte there, not a null mask bit; a
Decimal is a VARIANT's DECIMAL (variant type, scale, sign, high 32 and low 64 bits).

- **Computed.** A column is computed again only when a column it reads (named in its
  `Expression`, directly or through another calculated column) changed; otherwise its stored
  bytes are put back in a new wrapper. The expression runs in the copy as Access SQL, and the
  result is converted as Access converts it: Currency and whole numbers rounded half to even, a
  double into a Decimal by its 15 significant digits, a copy of a Decimal column with that
  column's scale. The copy shows the new value.
- **Refused.** A calculated cell changed by hand, a new row's value for one, and a change to
  what a column computed with a Decimal operand reads: Access does that in 28-digit decimal
  arithmetic, and the copy holds Decimals as REAL.
- **Where the file and Jackcess differ**, the file wins: Access compresses a calculated Text's
  value where it can, never a calculated Memo's, and a copy of a Decimal column has variant
  type 0 where a computed Decimal has 14.
- **Checked** against `calcFieldV2010.accdb`: every calculated value but the Decimal arithmetic
  one, computed in a copy and encoded, is the bytes Access wrote (`jet_calculated_test.dart`).

### Complex columns

Attachment, multi-valued and version-history columns (`jet_complex.dart`, after Jackcess'
`ComplexColumnSupport`) keep a number in the row; the values are rows of a hidden table
(`f_…`) whose foreign key holds that number. `MSysComplexColumns` names, per table and column,
the hidden table and a type table, whose name tells the kind: `MSysComplexType_Attachment`,
`MSysComplexTypeVH_…` for a history, another `MSysComplexType_…` for multiple values.

- **Read.** The copy's cell is text: multiple values and attachments' file names joined by
  commas, a history's versions one per line with their time, oldest first. The number is not
  shown: it means nothing to the user, and the writer takes it from the file.
- **Written.** A changed row keeps its number. A new row gets the next number from the
  definition's counter (offset 28 of an ACCDB's), one for all its complex columns, as Access
  and Jackcess give it. A deleted row's values are deleted from the hidden tables.
- **Multiple values** change with their cell: its text, cut at the commas, is the new set;
  values gone from it are deleted from the hidden table, new ones added with the row's number
  and the next AutoNumber, and the copy shows the set as the file now holds it. A column with a
  value that holds a comma is not changed this way (the cell cannot tell its values apart).
- **Attachments** change with their cell too: a name gone from it deletes that attachment, a
  full path to a file added to it attaches the file under its own name (anything else is
  refused). The table describes the column as `ATTACHMENT` (`ColumnInfo.attachments`), and its
  cells' menu offers to attach a file, which adds the path as an edit, written on Submit, and to
  save the row's files into a folder (a file of the same name there is kept, the saved one
  numbered). Those are read with `acc_attachments(table, rowid, column)`, a function of the
  copy: the row is the file's at the place the copy's rowid stands for (its stored rows in
  order, or where this connection wrote it), the result its files as JSON. A
  `FileData` is written as Jackcess writes one: the content (its header with the extension, then
  the file) deflated, or stored as it is for formats already compressed; the content made for
  each attachment of `complexDataV2010.accdb` is the bytes Access deflated.
- A history is not changed through a cell: only the file adds versions to it.
- **History.** A version-history column keeps the earlier texts of an append-only Memo, the
  hidden table's text column named after it. A new or changed text of that Memo adds a version
  with the time, as Access does, and the copy's history cell shows it.

### Safety

No Access is at hand to check what is written, so:

- The first change of a connection copies the file beside itself, as
  `<name> (backup <date> <time>).<extension>`, before it writes anything. The copy is a file
  Access opens; the app never deletes it.
- A file with a lock file beside it (`.laccdb`, `.ldb`) is open in Access, which would not see
  our changes in its cache: it stays read-only while the lock file is there.
- Access 97 files (Jet 3) and files encrypted with a password stay read-only.
- The tests write into copies of the test files and read them back: every row, the row count,
  and every index holding each row once with the key Access would give it, in order. During
  development files written so (3,000 inserts, updates that move rows, deletes, memo chains,
  decimals) were opened with Jackcess, which found every row through every index, and read with
  mdbtools.

The copy runs with `PRAGMA query_only` while a source is read-only, and the `jet` schema stays
read-only always.

## Forms

Forms are stored in `MSysAccessStorage` as a tree of folders and streams, as an OLE compound
file keeps them (some names start with a control character, `\x03DirData`). `Forms/DirData`
maps each form's name to its folder; the folder's `Blob` holds the design (`jet_forms.dart`):

- After a 14-byte header, a group of property entries for the form itself, then its nodes: the
  default control of each type and the sections, each section holding its controls and a tab
  control its pages. A node is its `acControlType`, 4 bytes, its group, and the nodes in it.
- An entry is `id (u16) | type (u32) | 4 bytes | length (u32) | value | trailer (u32)`; the
  trailer grows from entry to entry, and 253, 254 or 255 ends the group, followed by no node,
  one, or a count of them. The type tells the value: Yes/No (none for `NotDefault`), integers,
  colours, Single, Double, GUID, UTF-16 text, bytes.
- The names of the IDs (`Left` 0x0036, `ControlSource` 0x001B, `RecordSource` 0x009C, events…)
  come from jetdb's notes (MIT), which tied each to the SaveAsText key that holds its values;
  an ID names different properties for values of different kinds.
- Access 2000's format (a Blob starting with 0x13) and Access 97's `MSysAccessObjects` are not
  read yet. Reports are kept the same way under `Reports` ([Reports](#reports)).

### The form tab

The tree lists a file's forms under Forms; one opens in a tab of its own (`FormTab`,
`features/forms/access_form_view.dart`), which the session keeps.

- The worker reads every design when it opens the file and turns it into the app's
  `FormDesign` (`drivers/form_design.dart`, `access_forms.dart`): each property from the control,
  else from the form's default control of its type, else Access' own default, a `NotDefault`
  Yes/No turning that default round. The catalog's `jet.forms` holds it as JSON, or why it could
  not be read; the connection gives it as a `FormSource`.
- The sections stand one under another and the controls at their places: 15 twips to a logical
  pixel, fonts in points, colours as the design has them, Windows' system colours as Windows 10
  shows them. A form looks as its author drew it, whatever the app's theme.
- Its records come from its record source (a table, a query or a SELECT, in Access SQL) over a
  connection of the tab's own (`state/form_records.dart`); the bound controls show the current
  record, a continuous form repeats its detail for each, and Access' navigation bar moves
  between them.
- A field is changed in the form as in Access: what is typed is written when Enter is pressed
  or the keyboard leaves it, a check box when it is clicked. The write is an `UPDATE` of the
  record's table by its primary key, over the form's connection, so it goes through the writer
  of [Writing rows](#writing-rows). A form's records are changed when they are rows of one table
  of the file (the table itself, or a query or SELECT that reads only it, without joins,
  grouping or DISTINCT) whose primary key is among the form's fields, the form allows edits
  and the data source is writable; otherwise a lock in the navigation bar says which of these
  it lacks. A continuous form only shows its records yet.
- A subform shows the form its source object names, with the records whose child fields equal
  the master fields of the parent's current record; it follows the parent from record to
  record. A record source that refers to a control of an open form (`[Forms]![F]![C]`,
  `Forms!F!C`) gets that control's value as a literal, which is how a subform often follows its
  parent; a reference to a form that is not open stays and fails as an unknown column. Subforms
  only show their records yet.
- A combo or list box shows the text of its value's row: the first column its widths do not
  hide, of the row whose bound column holds the value; its row source is a query or a value
  list, and a click opens its rows to choose from when its field can be changed. A tab control
  switches between its pages, wrapping tabs that do not fit.
- A control whose source is an expression (`=…`) shows its value, computed as Access SQL: in
  the detail over the current record's fields and controls, in a header or footer that sums,
  counts or averages over all the form's records. One that fails shows `#Error`, as Access
  does, with the reason in its tooltip.
- Every form of SportsAdmin opens in a test with its records, subforms, lists and expressions,
  and draws without an error (`sports_admin_forms_test.dart`).
- A continuous form keeps its header and footer in place and scrolls its records between them;
  a datasheet shows the detail's controls that hold a value as columns, top to bottom and left
  to right (the order Access gives them when no tab order is set), titled by their attached
  labels. Both build only the records in view. A click in a record makes it the current one,
  marked in the record selector, and a field is written into its own record.
- A subform's records are its own (`subformRecordsProvider`): read and written over the form
  tab's connection, in the same queue as the form's. A form and a subform share what they do with
  their records (`FormRecordsEditor`): moving, editing, adding and deleting by the same rules, and
  filtering and reading again. A subform's new record takes its child fields from the parent's
  record, as Access fills them. Its combo boxes, expressions and events work as the form's do,
  its references to the forms around it put in, and its macros act on its own records; where
  its design has them it has its own navigation buttons, in its frame.

### Pictures

An image or a button keeps its picture in the design (`PictureData`), which the reader turns
into an image file (`jet_pictures.dart`):

- a device-independent bitmap (a button's, with its mask after the rows, which is dropped) gets
  a BMP file header;
- a GIF, JPEG or PNG put into a form is kept as a metafile after 8 bytes of Access' own (the
  first is 0x0E); its `EMR_STRETCHDIBITS` or `EMR_SETDIBITSTODEVICE` record holds the bitmap it
  draws, which is used. A metafile of other drawing is not drawn.

An image fits its picture as `SizeMode` says (clip, stretch, zoom) where `PictureAlignment`
puts it; a button shows its picture instead of its caption.

A picture that is not embedded (`PictureType` other than 0) is named by `Picture`:

- **Shared** (2): a row of `MSysResources` of type `img` by that name, whose `Data` is an
  attachment column; its file is the image (`jetSharedImages`).
- **Linked** (1): a file at that path, found as a linked table's file is (the path as it is,
  else its last parts beside the database); read when the form's design is.
- An attachment's `FileData` is a type (0 raw, 1 deflated) and a length, then a header that
  begins with its own length and the file (`jetAttachmentFile`, after Jackcess'
  `AttachmentColumnInfoImpl`), checked against the attachments of `complexDataV2010.accdb` and
  the theme `Sports.accdb` shares. No test file shares or links a picture: the lookup by name is
  checked on a design made for the test.

### Linked tables

A database is often split: forms, reports and queries in one file, the tables in another that it
links (`MSysObjects` type 6, with the other file's path and the table's name there). A linked
table is read from that file, which is found by its path as the computer that linked it wrote it
(often `C:\…`): as it is, else by its last parts under the linking file's folder, without regard
to case. A link whose file is not found is listed, and reading it says which path it names
(`TableWriteBlock.linkedTable`).

A linked table is written into its own file, as Access does: that file is opened for writing
when the linking one is, gets its own backup before its first change, its own lock-file check,
and its own watch for changes made elsewhere. A statement that changes tables of two files
writes them one after the other, not as one.

### Relationships

`MSysRelationships` keeps the relationships of a file's tables: a row per column, with flags
(`grbit`: 0x2 not enforced, 0x100 cascade updates, 0x1000 cascade deletes, 0x2000 cascade to
Null; `jet_relationships.dart`). A change is checked against those enforced, on the pages as
they are once its rows are written, so a parent and its children added together pass:

- a row of a referring table whose columns of the relationship are all set must match a row of
  the referenced table;
- a row others still refer to cannot be deleted or have its key changed, unless the relationship
  cascades.

A cascade is done in the copy, as part of the statement: when a statement names a parent table,
the tables its relationships cascade into are copied with it, and temporary triggers on the parent
delete the child's rows with it (0x1000), set their columns to Null (0x2000), or give them the
parent's new key (0x100). The child's rows change in the copy like any other, so they are written
into the file and checked with the rest. A cascade into a table the writer cannot change refuses
the statement; one into a table the file does not have (a data file's relationship to a table
not linked here) cannot be done, and the change is refused as a row still referred to.

The indexes Access keeps for a relationship are physical indexes of the tables, rebuilt with
the others.

The reader is checked against Access itself: `test/drivers/access/data/SportsAdmin` holds
`Sports.accdb` of the SportsAdmin project (MIT) and the SaveAsText output Access wrote of each of
its 74 forms. Every control of every form is there with its type, and its place, size, sources,
captions, colours, links and events equal the export's (over 6,000 values). SaveAsText writes
an attached label into its control's block in a few places; those blocks are not compared.

## Macros

A macro is stored as a grid, the classic macro sheet: a row per action with its number, an
optional submacro name, condition and comment, and ten arguments by position
(`jet_macros.dart`, as jetdb reads it). Named macros are in `MSysAccessStorage` under
`Scripts`, mapped by name in `Scripts/DirData` as forms are; a macro embedded in an event of a
form or control is a bytes property of it holding such a grid.

- Since Access 2010 the grid also holds the macro as a `UserInterfaceMacro` XML document, cut
  into `_AXL:` comment rows. The reader takes the XML when there is one: it names every argument,
  keeps `If … ElseIf … Else`, comments and submacros, and an embedded macro's `For` and `Event`
  say which control and event it handles. A macro without XML (saved before 2010) is read from
  its rows: a macro name starts a submacro, a condition (`...` for the one above) guards its
  row's action.
- Action numbers and argument names (`jet_macro_actions.g.dart`) come from jetdb's table (MIT),
  read from macros Access made one per action; a number names its argument's value (`Next` of
  `GoToRecord`'s `Record`).
- The app's `Macro` (`drivers/macro.dart`) is the statements; the catalog's `jet.macros` holds
  each named macro as JSON, and a form's design its embedded ones by `control.event`.
- The rows of all 24 macros of SportsAdmin equal those of their SaveAsText output: submacro
  names, conditions, actions, comments (the `_AXL:` rows too) and arguments.

### Running macros

A form tab runs its events (`state/macro_runner.dart`): a click on a control with an `OnClick`
handler, and the form's `OnOpen` and `OnLoad` once its records are read.

- A handler names a macro (`Macro` or `Macro.Submacro`, read from the file), says
  `[Embedded Macro]` (the design's macro of that control and event), or is VBA:
  `[Event Procedure]` or `=Function()`. VBA is not run; a click shows the procedure it would run
  ([VBA](#vba)), an opening event says
  nothing.
- `If … ElseIf … Else` conditions are Access expressions, computed as Access SQL over the current
  record, as the values of controls are; a record's numbers go in as numbers.
- Actions done: `OpenForm` (with its `WhereCondition`, references to the form put in; a form
  already open takes the new condition), `CloseWindow`, `GoToRecord`, `ApplyFilter`/`SetFilter`,
  `ShowAllRecords`/`RemoveFilterSort`, `Requery`/`Refresh`, `MessageBox` (an expression message
  computed), `RunMacro`, `StopMacro`, `OpenTable`, `OpenQuery`, `RunSQL`. `OpenQuery` of an
  action query and `RunSQL` change rows over the form's connection, after a `ConfirmDialog`
  showing the SQL, as Access warns, unless `SetWarnings No` ran earlier in the event; a refusal
  or a statement the file refuses stops the macro. Actions of the screen (`Echo`, `Hourglass`,
  `GoToControl`…) do nothing; any other is told as not run, and the macro goes on, as Access goes
  on after an error it shows.
- A form's filter is kept with its tab in the session.

### Reports

A report's design is a form's (`Reports/DirData`, a `Blob` per report), read into the same
`FormDesign`, with what only reports have:

- **Sections**: the report's header and footer, the page's (`PageHeader`, `PageFooter`), and each
  group's (`BreakHeader`, `BreakFooter`, their group in `BreakLevel`), with `ForceNewPage`
  (before 1, after 2) and `RepeatSection`.
- **Groups**: nodes of type 159 (`BreakLevel`) among the defaults, outermost first: the field or
  `=expression` the records are sorted and grouped by, and three Yes/No properties tied to the
  reports of SportsAdmin: 0x00AE descending (set on its groups by total points), 0x00AF a group
  header, 0x00B0 a group footer (each set where the report has that section). A level with
  neither only sorts. `GroupOn` and `GroupInterval` (grouping by prefix or range) do not occur
  there and are not read: a group starts where its value changes.
- **Page**: `PrtMip` holds the margins, the column width and spacing, the number of columns and
  their order (1953 across, then down; 1954 down, then across); the DEVMODE in `PrtDevMode` the
  paper's size (in tenths of a millimetre, or by its paper code) and its orientation.

A report tab (`ReportTab`) shows the pages one under another, fitted to the width or at a zoom.
They are laid out (`state/report_layout.dart`) over a connection of their own, as Access prints
them:

- The records are the record source sorted by the groups. SQLite names the second of two
  columns of one name `Name:1`; where there is no first, the report gets it as `Name`, and a
  group's field or a subreport's child field finds it either way. The values of the detail's
  expressions come with them in one query; a group's header and footer have theirs from a
  `GROUP BY` of the group's keys, so `=Sum([Points])` sums the group, and the report's header
  and footer from the whole. An expression that fails is computed apart from the others and
  shows `#Error`, its reason listed once above the pages.
- The report's header comes first, then, for each record, the footers of the groups that end and
  the headers of those that start, then the detail; at the end the last footers and the report's
  footer. Running sums (`RunningSum`, over a group or the whole report) and hidden duplicates
  (`HideDuplicates`) are kept in that order.
- Sections are not split: one that does not fit goes on to the next page, between the page's
  header and footer, a repeating group header first. A forced new page is not started on a page
  that holds nothing yet, so a group header of no height that starts a page per group does not
  leave a blank one. The page header shows the first record on its page, the footer the last;
  `[Page]` and `[Pages]` are numbered once all pages are known. On the first page the report's
  header comes before the page's.
- Detail and group sections go into the page's columns when it has several.
- A subreport is laid out inside its control for the record it is printed for, linked by its
  child and master fields, without pages; it is cut to the control.
- Not done: sections that grow or shrink with their text (`CanGrow`, `CanShrink`), keeping a
  group together on one page, formats (`Format`), events (`OnFormat`), printing.

### VBA

The file's VBA project is read, never run: running it would take the Access object model, DAO,
the Windows API and COM, and a part of them would fail in places nobody could foresee. Its code
is shown instead (`jet_vba.dart`), as [MS-OVBA] keeps it under `VBA/VBAProject/VBA` in
MSysAccessStorage:

- the `dir` stream, compressed, lists the modules: each with its name, its stream, the offset of
  its source in it (after the compiled code), and whether it is a standard module or a
  document's (a form's, a report's or a class);
- a module's source is compressed from that offset; its leading `Attribute` lines, which the VBA
  editor hides, are dropped. Text is in the project's code page: Windows-1252 and UTF-8 are
  decoded, other code pages show their ASCII.

The catalog keeps the modules (`modules(name, position, kind, source)`). The tree lists them
under Modules, without the forms' and reports' own (`Form_…`, `Report_…`), as Access' navigation
pane does; a module opens in a read-only tab (`ModuleTab`). A click on a control whose event is
VBA shows the procedure it would run, `Control_Click` in the form's module or the function an
`=Function()` calls, found in the standard modules, with a way to open its module there. A
project that cannot be read leaves the file without modules; the rest opens.

The source of each SportsAdmin form is checked against the `CodeBehindForm` part of its SaveAsText
export (`jet_vba_test.dart`).

[MS-OVBA]: https://learn.microsoft.com/en-us/openspecs/office_file_formats/ms-ovba/

## Test files

The reader is tested on the test databases of Jackcess (Apache License 2.0), which were made
for testing, in `test/drivers/access/data/` with their licence and origin beside them. They
cover Jet 3, Jet 4 and ACE 12 to 17, overflow rows, compressed text, decimals, old dates,
complex columns, Date/Time Extended and every type of saved query. Expected values were read
with mdbtools; the saved queries' SQL is what Jackcess' tests expect.

The translation and the functions are tested on SQL and values whose results Access documents;
none was checked against Access itself, which needs Windows.
