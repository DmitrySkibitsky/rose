# Editing data

Part of the [architecture notes](README.md).

## Editing data

A table tab's rows are editable when a row can be found again (`rowKey` in
`lib/drivers/edit_statements.dart`): by the primary key, if the result holds all of its
columns; else by a unique index over NOT NULL columns; else, like DataGrip, by the values of
every column that compares as text, which leaves out blobs, floats (their text may not read back
to the same bits) and PostgreSQL types without `=` (json, xml, geometric). Duplicate rows then
match together, and the one-row check of a submit refuses the change; an info icon in the edit
bar says so in its tooltip. When none of this works (only blobs, say), or the definition cannot
be read, an icon there says why and nothing can be changed. A failed submit shows a red icon
there; a click opens the whole error. The toolbar holds no sentences: on a narrow window they
would be cut off.

- **Pending changes** (`lib/core/table_edits.dart`) are kept beside the rows, not in them:
  `EditedTable` shows the fetched `TableData` with new values in place, new rows after the
  fetched ones and deleted rows kept in place, tinted red. Values are text as the grid shows it; an edit set
  back to the original value disappears. The grid only tints cells (`cellChange`) and opens an
  editor over a cell (`onEditCell`); it knows nothing about databases.
- **Statements** (`lib/drivers/edit_statements.dart`): deletes, then updates, then inserts.
  Rows are found by their key values as read. Values go in as string literals, so the
  database converts them: PostgreSQL types the literal by the column, SQLite by its affinity,
  MariaDB converts it to the column's type.
  Blob columns are not editable (the grid shows only a preview of them).
- **Date and time pickers**: the editor of a date, time or timestamp cell opens with a panel
  under it (above it when the window has more room there): a calendar, the time of day, or both
  (`lib/grid/temporal_picker.dart`). The kind comes from the column's declared type
  (`TemporalKind.ofDeclaredType`), the same for every driver: SQLite results carry no types.
  - Look: the grid's font, sizes derived from it, the frame of the theme's popup menus (the
    grid cannot import the app's `Corners`). The calendar's page has one size for days (always
    six weeks), months and years, so the panel never changes size; its title goes up from a
    month's days to the year's months to twelve years, and a click on a year or a month comes
    back down.
  - Keyboard: the editor keeps it while the panel opens, so the value can be typed. Down (the
    field has one line) sends it into the panel: to the calendar, or to the hours without one;
    Alt+Down opens the panel with the keyboard in it. In the calendar the arrows move a framed
    day (only Enter or Space take it: walking past days changes nothing), Page Up and Down
    turn a month, with Shift a year, Home and End go to the month's ends; Enter takes the day
    and goes on to the editor, which ends the edit, as it does from a time field. The hours,
    minutes and seconds are typed or stepped with Up and Down; Tab goes from the calendar
    through them, Shift+Tab back. The edit ends when the keyboard leaves both the editor and
    the panel. Escape or the close button hide the panel and give the keyboard back to the
    editor; the icon in the editor brings it back. Typing into a cell opens the editor without
    the panel.
  - A pick rewrites only the date or the time: fractional seconds, a zone offset and a `T`
    separator stay as written. Text the panel cannot read (`infinity`, MariaDB's
    `0000-00-00`, a time over 24 hours) is left alone until a pick.
- The cell editor's frame covers its cell exactly and shows the value where the cell does,
  without the theme's letter spacing. It is as wide as the column, wider only when a date's
  value and the picker's icon need more room.
- **One editor, one set of rules.** The editor is `CellEditor` (`lib/grid/cell_editor.dart`),
  with `CellEdit` for what an edit starts with and ends with (a NULL left empty stays NULL)
  and `CellEditEnd` for how it ended (Enter, Escape, Tab, Shift+Tab, the keyboard leaving).
  The grid shows it over the cell; the side panel's Record tab in a field. Which cells can be
  edited, which are dates and where a value goes is one `CellEditing` the result panel makes in
  the result's coordinates: the grid's callbacks turn its cell back and call it, the record
  calls it directly, so both edit by the same rules, turned or not. Change tints come from
  `GridStyle.changeFill` in both.
- **Writing** (`TableEditorNotifier.submit`): every UPDATE and DELETE must change exactly one
  row and every INSERT one row, else everything written in this submit is undone and the
  changes stay pending. A row changed or deleted by someone else after it was read thus
  fails loudly instead of being missed. Auto-commit wraps a submit in `BEGIN … COMMIT`;
  manual mode opens one transaction, puts each submit under a savepoint, and leaves Commit and
  Rollback to the user. The rows are read again after each submit, inside that transaction.
- Statements run on the tab's own connection (`QueryTabNotifier.execute`), which leaves the
  shown result alone; a result paused at the fetch limit is closed first.

### The table toolbar

A table tab has one toolbar over the grid, then a WHERE and an ORDER BY field:

- **Pages**: the tab shows one page of rows at a time (`QueryTabState.page`), read with
  `LIMIT size + 1 OFFSET n`; the extra row, hidden by `FirstRows`, tells that another page
  follows ("of 501+"). First, previous, next and last page; the range ("1-500") opens the page
  size (`QueryTabState.pageSize`), which starts at the **Page size** setting (1,000 rows by
  default; consoles use it too) and follows it until a size is picked here, for this tab only.
  "of N" counts the rows on a short-lived connection of its own: the tab's connection may hold
  a paused result, and counting a large table is slow. The last page counts first, and a page
  with nothing after it gives the count too. Paging waits while changes are pending: another
  page would drop them. Row numbers count from the page's place in the table; an export writes
  the shown page. The shown page stays until the next one has arrived and then gives way to it
  in one frame, at the top, with the column widths kept (the grid keeps widths for rows of the
  same columns): the grid never blanks between pages.
- **Reload**, **auto-refresh** (a timer that skips a tick while a query runs or changes are
  pending) and **Stop**.
- **Editing**: add, delete, revert, preview and submit, and the transaction mode.
- **Go to column** (a column icon at the toolbar's end) lists the table's columns in the
  definition's order, each with its type and keys: primary key and unique from the table's
  details, foreign keys (`→ table.column`) from its structure (`tableStructureProvider`, read
  only while the tab is shown: hidden tabs are built too). Typing searches the list; the
  chosen column, shown again if it was hidden, becomes the current cell in the current row,
  flashes, and the grid takes the keyboard (`ResultPanelControls.goToColumn`).
- **The panel over the grid** (`TableToolPanel`, `lib/features/query/table_panel.dart`):
  **Preview**, **DDL** and the history button open it, on Changes, DDL or History. It covers
  the lower part of the grid instead of taking height from it, its top edge sets its height
  (`Pane.tablePanel`, shared by every table tab), and it closes with its own button. Panels
  shown once keep their state while another is shown. A tab of the workspace is kept for
  what stands on its own, a console; what belongs to a table stays in its tab.
  - Changes and DDL are consoles embedded in the panel (`ConsoleView.embedded`), on
    connections of their own: their query tabs are the table tab's id and the panel's name
    (`panelQueryTabId`), their queries go into the table tab's history (`historyTabOf`), and
    closing the table tab closes them.
  - The Changes console holds the statements of the pending changes: while the panel is
    open, every change to them (an edit, a deletion, a revert, a submit) replaces its text,
    with nothing once none are pending. **Preview** shows it. A run there is outside the table tab's transaction and has no one-row check
    (that is **Submit**). When a run ends, the table tab reads its page again
    (`tableWritesProvider`), which drops the pending changes. Not after a failure: the
    statements, the failed one too, would go with the pending changes. They stay to be fixed
    and run again, the ones that ran marked in the editor; the rows show what was read
    before.
  - **DDL** reads the statements into the DDL console from the driver
    (`DatabaseConnection.tableDdl`). SQLite and MariaDB keep the text; PostgreSQL's is put
    together from the catalog: columns with defaults, identity and generated expressions,
    constraints, then indexes not behind a constraint.
- **Export** (`lib/core/table_export.dart`): CSV, TSV, JSON or INSERT statements, of every row.
  A paused result is fetched to the end first. NULL is an empty unquoted CSV field and an empty
  string a quoted one, so the two read back apart. Values are the grid's text, so a SQLite
  blob exports as its preview.
- **Import** reads CSV or TSV with a header naming the columns and adds the rows as pending
  inserts: they are checked and written by Submit like rows added by hand.
- With **Confirm before submitting** on (Data views, `DbSettings.confirmSubmit`, off by
  default), Submit first shows the statements it is about to run in a `ConfirmDialog`; they run
  once confirmed, Cancel leaves the changes pending.
- The toolbar and the filter fields are `RowsToolbar` and `FilterBar`
  (`lib/features/query/rows_toolbar.dart`), shared with a console's result; the editing controls,
  the DDL and Import are the table tab's (`RowsEditing`).

### A console's schema

A drop-down at the end of a console's toolbar names the schema its queries run in (MariaDB's
database; SQLite has none), picked from all of the connection's, not only those the tree shows. It
starts as the table's for the consoles of a table (its query console, and the DDL and Changes panels)
and for a console opened from a table's menu, otherwise as the profile's own (`sessionSchema`).

- It always names where the next query runs. `USE` (`SET search_path` in PostgreSQL) in a query wins:
  the drop-down follows it (`SqlDialect.usedSchema`), so that the next statement, run on its own, goes
  to the same place.
- A choice reaches the connection with the next run (`QueryTabNotifier.setSchema`): the shown result
  is paged, sorted and counted where it was read. When the schema cannot be entered the query does
  not run. SQL that starts with `USE` is run without entering the chosen one first.
- The end of a transaction has it entered again: PostgreSQL takes `SET search_path` back on ROLLBACK.
- Completion offers that schema's tables. The choice is saved with the session
  (`session_tabs.console_schema`).

### A console's result and history

Under a console's editor are two tabs: **Database Output** and **History**.

- **Database Output** (`ConsoleResult`) is a table tab's grid and toolbar, read-only: pages,
  the count, reload, auto-refresh, sorting by a column's header, WHERE and ORDER BY, export,
  the side panel.
- Its pages are windows on the rows read so far (`RowWindow`): the query paused after a page,
  and the next page fetches one more. The query does not run again, so every result pages, also
  one a derived table would refuse: `SELECT *` over a join has duplicate column names, which
  MariaDB does not allow in a derived table. The last page fetches every row.
- Filtering, sorting, reloading and counting run the query again
  (`QueryTabNotifier.requery`), as `SELECT * FROM (<query>) q WHERE … ORDER BY …` once a filter
  or a sort is applied. Only a result whose statement just reads rows has them
  (`isReadQuery`: SELECT, VALUES, TABLE, WITH without data-modifying statements), so a reload
  never repeats an INSERT … RETURNING. A requery is not recorded in the history, and its
  errors have no place in the editor text.
- A new query of the user's starts on its first page, unfiltered (`QueryTabState.resultRun`).
- **History** (`ConsoleHistory`) lists the queries run in this console, newest first, with a
  search, or every query on its data source; the list shows each query on one line, the
  chosen one is shown whole beside it, both highlighted with the editor's grammar, to copy or
  put into the editor. A history entry keeps its console's id (`history.tab_id`), and a
  console keeps its id between sessions, so a console opened again shows its own queries.
  Each entry names its data source and the schema it ran in (`history.schema_name`; the table's for
  a table or structure tab): the same SQL run in another schema is another entry.
  The history command (Ctrl+H by default) shows the tab with the keyboard in the search.
- A table tab has a history too: every query it sends (its pages, counts, the statements a
  submit writes, and those its panel's consoles run) goes into the history with its id, and
  its history button or the history command shows the same list (`QueryHistory`) in its
  panel. A console's requeries stay out of its history: the user did not write them.
- **To console** in a table's history puts the chosen query at the end of the table's query
  console, a tab (`TableConsole.queries`, "people console", one per table), opening it if
  needed:
  on a line of its own, the text before it and the query each closed with a semicolon so they
  stay apart as statements, as one edit that undo takes back. The text goes through the
  console's inbox (`consoleInboxProvider`), which keeps it until a console reads it, so a
  console just opened gets it too.
- WHERE and ORDER BY are SQL pasted into the table's SELECT (`QueryTabState.filter`), so a
  reload after a submit keeps them. Both fields highlight SQL with the editor's grammar and
  complete the table's column names (`CompletionField`, the editor's popup list); a name goes
  in bare only when the database reads it back unchanged and it is no keyword, so
  PostgreSQL's `UserId` is inserted as `"UserId"`.
- **Sorting** from the headers: every column header of a table tab has a sort icon at its right
  end, showing how the applied ORDER BY sorts the column (an arrow up or down, a muted pair of
  chevrons when it does not; with several sorted columns, its place in ORDER BY). A click goes
  ascending, descending, unsorted, sorting on that column alone; Shift+click keeps the other
  terms. The new ORDER BY is written into the field with an explicit `ASC` or `DESC` and
  applied from the first page, with the WHERE that is applied, not the one typed. Terms the
  click does not touch stay as written; a term counts as the column's when it is the column's
  name, maybe qualified, bare in any case or quoted exactly (`lib/core/order_by.dart`), so an
  ORDER BY typed by hand shows on the icons too. Like paging, sorting waits while changes are
  pending. The grid knows only each column's `ColumnSort` and reports the click
  (`DataGrid.columnSorts`, `onSort`); the name and the type stop before the icon and end in an
  ellipsis when cut, so fitted columns make room for the icon (not for the order beside it).
- **A column header's menu** (a secondary click on the header, in a table tab and in a
  console's output) selects the column and lists, in groups with an icon each: copy its name;
  pin or unpin it, pin the columns up to it, unpin all (when some are pinned); hide it or the
  others, show all again (when some are hidden); fit the columns to the window, reset their
  widths; and, where the rows can be sorted, ORDER BY ascending or descending, which writes
  ORDER BY with that column alone as a sort icon click does. The items are DataGrip's, plus
  Unpin, Unpin All and Show All, without which pinning and hiding could not be undone short of
  a new result. Groups start with `Choice.startsGroup`: a line over the item while the list is
  not searched.
  - What shows is a `ColumnArrangement` (`lib/core/column_view.dart`) kept by the result
    panel: the pinned columns first, in the order they were pinned, then the others in the
    result's order, without the hidden ones. The grid gets a `ColumnView` of the rows in that
    order and the number of pinned columns; it knows nothing of hiding, and the panel maps its
    columns back to the result's for edits, the change tints, the editors and Set NULL. The
    arrangement stays while the result has the same column names (another page, a reload, a
    sort) and is dropped for another result.
  - Pinned columns (`DataGrid.pinnedColumns`) are painted in an area of their own left of the
    scrolled columns, which scroll from its right edge; the scroll range does not change, and
    painting stays within the visible columns of each area. Pinning that would leave no room
    for the other columns pins nothing.
  - Columns that pinning or unpinning moves flash where they went
    (`DataGridState.flashColumns`): the header tinted and the column framed in the accent,
    the same flash as a moved tab's (`MoveFlash`, `lib/grid/move_flash.dart`). The grid does
    not scroll to them.
  - Widths follow the columns through `DataGrid.columnKeys` (the panel passes the result's
    column index with a counter bumped for another result): a column hidden and shown again,
    or moved, keeps its width. Fitting to the window scales the widths to the grid's width,
    keeping their proportions; resetting fits them to the content as when the rows arrived.
- **A cell's menu** (`DataGrid.onCellMenu`: a secondary click on a cell, which selects it
  unless the selection holds it, or Shift+F10 and the Menu key at the current cell; with whole
  columns selected the key opens the column's menu instead) lists, in groups with an icon
  each: Copy and a **Copy as** submenu (the export's formats, applied to the selected cells
  through a `TableSlice`, with the columns' names; INSERT statements name the table, or
  `result` in a console); Edit, Set NULL and Revert values (the selected cells' unwritten
  values, `EditedTable.revertValue`); a **Filter by value** submenu; Show value (the side
  panel's Value tab); and in a table tab Add row, Duplicate rows (`duplicateRows`: blobs left
  to their defaults, the grid has only a preview of them) and Delete or Restore rows. An item
  that cannot apply to the cell is shown disabled, not left out: a console's result can be
  copied, not edited. Items with a command show its shortcut.
  - The filter is a `ValueFilter` (`lib/core/value_filter.dart`): `= value` and `<> value`,
    `LIKE '%value%'` for text without LIKE's wildcards (escaping them differs between
    databases), `IS NULL` and `IS NOT NULL` for NULL. The condition is added to the applied
    WHERE with AND (`addCondition`, the old filter in parentheses when it has an OR), and
    the first page is read again. The menu shows the condition with the value cut to 40
    characters; the filter gets it whole. It is disabled while changes wait (reading the rows
    again would drop them) and in a console's result that cannot be read again.
- **Transpose** (the view menu, an eye in the toolbar, as in DataGrip) shows each row of the
  page as a column, headed by its number, and each column as a row, headed in the gutter by
  its name and type. The panel gives the grid a `TransposedTable` (`lib/core/`) of the arranged
  rows and their columns as `DataGrid.rowHeaders`; the grid then sizes the gutter to the
  headers (up to `ColumnFitter.maxRowHeaderWidth`) and drops the types from the column
  headers. Everything that reaches the result (edits, change tints, the editors, Set NULL,
  deleting the selected rows, which are the selected columns, and the side panel) turns the
  grid's cell back first. A column's menu opens from its row's header in the gutter
  (`DataGrid.onRowHeaderMenu`), without pinning, which the grid has for columns only; a
  record's header offers the widths alone. The sort icons move to the row headers
  (`DataGrid.rowSorts`, `onRowSort`) and act as a column's do. The gutter's right edge drags
  to resize it, within the grid's width, and a double click fits it to the headers again; the
  width stays for the grid's life, as column widths do. Values all read as text from the left, since a
  column now mixes kinds. A result without rows shows as it is, with its columns and the empty
  message. The table is made again when the page gains rows, so a streaming result resets the
  selection as it grows; widths follow the row numbers through `columnKeys`.
- **The side panel** (`ResultSidePanel`, the panel button in the toolbar) stands beside the
  grid with two tabs, as in DataGrip. **Record** lists every shown column of the focused row,
  its name and kind above its value on one line; the focused column is outlined and scrolled
  into view, and a click on a field selects that column of the row in the grid
  (`DataGridState.select`, which scrolls to it) and, when the cell can be edited, edits it in
  place with the grid's editor ([Editing data](#editing-data)); otherwise the grid takes the
  keyboard. Enter and Escape end the edit and give the grid the keyboard, Tab goes on to the
  next field. **Value** shows the
  focused cell whole: wrapped text, JSON pretty-printed and highlighted. Both read the
  arranged result, not the grid's view, so they look the same transposed. Fields have a fixed
  height: the list scrolls to one without laying out the others; a JSON value is coloured on
  its line as in the Value tab. Shift+Enter opens the Value tab, or closes the panel showing
  it; the button keeps the last tab. The panel's left edge drags to resize it
  (`Pane.resultSidePanel`, shared by every result); the grid keeps its state across the split
  through its global key.

## Dropping and truncating

Drop on a table, a view or a schema of the tree, and Truncate on a table, run at once and cannot be
undone, so a `ConfirmDialog` shows the exact statement first (`showObjectChangeDialog`). CASCADE is
offered where the database has it (`StructureFeature.cascade`), off by default.
`StructureDialect.changes` writes the statements: SQLite has no TRUNCATE, PostgreSQL's
materialized views and foreign tables have a DROP of their own (`SchemaObjectVariant`), and a
MariaDB schema is a database (`schemaKeyword`), dropped with everything in it. Without CASCADE
PostgreSQL drops only an empty schema, and its refusal is shown.

The statements run over a connection of their own (`objectChangeProvider`), because one may wait for
another session's lock; Cancel then stops it. A change to several objects is one statement where
the database makes that whole or not at all (PostgreSQL, `StructureFeature.severalAtOnce`),
otherwise one for each: a failure does not stop the others, and what failed is tried again as long
as something else went through, since a table may be held by the foreign key of one dropped after
it. Those that still fail stay in the dialog with the reason, to try again, with CASCADE for
example. Nothing is tried again once the connection is lost; the tree then reads what is there.

A dropped table's data and structure tabs are closed and cannot be reopened, its consoles stay, as
they hold what the user wrote; a truncated table's tab reads its rows again. A dropped schema does
the same for all its tables. When it was the data source's default database, which every session
starts in, the data source is left without one, or it could not connect any more; the dialog says so.

## Editing structure

A table's definition is changed in a structure tab, the counterpart of DataGrip's Modify Table
dialog. The tree's context menu opens it: Modify Table on a table, Modify Column on a column,
Modify Index on an index; a table tab's column header menu has Modify Column too (not on a
view's). A table has one structure tab (`Modify orders`), where all of its definition is changed:
opening it again for another item shows the same tab with its pending changes and chooses that
item, found by the name it was read with even when the changes renamed it. The tab and the item
it was last opened for are saved with the session.

The menus of a table and of a column also add an item, from their New submenu (Column, Key,
Foreign Key, Index, Check, Trigger): the structure tab opens with the item added to its pending
changes and chosen. From a column's menu a key, foreign key or index starts with that column, and a new
column follows it. Rename opens the tab with the keyboard in the name's field, and Drop, on a column
or an index, with the item removed: like every change there, nothing reaches the database before
Execute. The index of a key, which the tree lists among the indexes, stands for that key; SQLite's
automatic ones have no name to be changed by, so their menu has neither. These requests
(`structureRequestsProvider`) are kept apart from the tab and taken once, when the table has been
read, so a restored session does not carry them out again.

The tab has three panes: the table's items in a tree (columns, keys, foreign keys, indexes,
checks, triggers; added items are tinted as a success, changed ones as information), the chosen
item's properties beside it, and under both the statements that make the changes, which follow
every edit. The toolbar adds an item after the chosen one, removes, duplicates and moves it;
columns move only where the database can reorder them. Execute runs the statements over the
tab's own connection and reads the table again; Open in Console puts them into the table's
console instead; Reset drops the changes.

- **Model** (`lib/drivers/structure/table_structure.dart`): `TableStructure` and one class per
  kind of item. The structure as read is numbered (`numbered()`), every item's `origin` being
  its number, and the edited copy keeps the numbers: changes are found by origin, so a renamed
  column is a rename, and SQLite's unnamed constraints are told apart. A renamed column is
  renamed in the keys, foreign keys and indexes that use it, as the databases do, and items are
  compared after that renaming, so they are not dropped and created again.
- **Reading** (`DatabaseConnection.tableStructure`): PostgreSQL from `pg_catalog`, MariaDB from
  `information_schema` with constant filters only (see [Drivers](002-drivers.md#drivers)),
  SQLite from the text of its CREATE statements (`sqlite_ddl_parser.dart`), the only place
  constraint names, check and generated expressions, collations and AUTOINCREMENT are kept.
- **Writing** (`StructureDialect`, one per `DriverKind`): the statements that turn the table as
  read into the edited one, and what the database lets the editor show (`StructureFeature`:
  comments, engine, column order, virtual columns…). First what refers to columns that may
  change (triggers, foreign keys, checks, indexes, keys), then the table's rename, the columns,
  and what is added back. An item that only changed its name is renamed where the database can.
  - PostgreSQL runs the statements in one transaction, which a failure rolls back whole.
  - MariaDB commits every DDL statement, so they run one at a time: a failure after some took
    effect reads the table again, and says which ran. Columns are placed with `FIRST` / `AFTER`
    as they are reached in the new order, and a statement whose body has semicolons (a trigger)
    goes between `DELIMITER` lines.
  - SQLite's ALTER TABLE only renames and adds simple columns. Any other change rebuilds the
    table as its documentation describes: a new table, the rows copied, the old one dropped,
    the new one renamed (with `legacy_alter_table` on, or views on the table fail the rename),
    then its indexes and triggers written again — as read while neither the table nor a column
    was renamed, otherwise from their fields. It runs in one transaction too.

## Read-only data sources

A data source can be made read-only (`ConnectionProfile.readOnly`): from its menu in the tree, or
in its dialog for a server. It guards against changing production by accident, and the database
enforces it, never a check of the SQL's text, which a statement can always slip past:

- **SQLite** opens the file read-only; nothing in the session can change that.
- **PostgreSQL** sessions start with `SET SESSION CHARACTERISTICS AS TRANSACTION READ ONLY`,
  **MariaDB** sessions with `SET SESSION TRANSACTION READ ONLY`. Both refuse rows and
  definitions alike (INSERT, UPDATE, DELETE, TRUNCATE, CREATE, ALTER, DROP). A console can set
  the session back to read-write with SQL: this guards against mistakes; against intent, only
  the database user's rights do.
- **The interface** turns off what would change the data source and says why: a table's rows
  cannot be edited or imported (`ReadOnlySource`, a lock in the toolbar), the structure tab
  prepares changes and opens them in a console but does not execute them, and the tree's
  menus show rename, new, truncate and drop disabled, marked read-only. A lock shows beside the
  data source in the tree and after the icon of every tab open on it; both follow the switch
  while the tabs are open.
- **Switching** the mode ends the sessions of the tabs open on the data source, which connect
  again in the new mode on their next query: a session opened writable stays writable
  (`ConnectionProfile.connectsLike`). The same goes for any change to how a data source connects.
  An open manual transaction is rolled back with it, as for a [broken connection](#broken-connections).

## Broken connections

A connection can break while it writes: the server restarts or ends the session, the network or
an [SSH tunnel](002-drivers.md#ssh-tunnels) drops. What then happened in the database is
defined by one fact, true of PostgreSQL, MariaDB (InnoDB) and SQLite alike: the server rolls
back whatever a lost session left uncommitted. What the app knows is where in its own sequence
the loss came, so it tells the user that, and never guesses past it.

- **The drivers** report a lost connection as a `ConnectionLost` (an `SqlException`): a
  statement that was running fails with it, and a loss between queries completes
  `DatabaseConnection.lost`, which the workers notice from the socket's end (`LostReply`). The
  connection is then closed for good; every later query fails with the same error.
- **A tab** that lost its connection shows it over its result ("the next query connects
  again"), and its next query, page or reload connects again, keeping the rows on screen and
  their pending changes. What the session held is gone: an open transaction, temporary tables,
  a schema it changed to (entered again by the next query).
  `QueryTabNotifier.execute`, which the editors use, does not connect again by itself: what it
  runs may belong to the lost session.
- **Submitting rows** (`TableEditorNotifier.submit`), by where the loss came:

  | When                                  | Outcome            | What the user is told |
  |---------------------------------------|--------------------|-----------------------|
  | before COMMIT (auto mode)             | `NothingWritten`   | the server rolled the changes back; they are still pending, and Submit connects again |
  | during COMMIT (auto mode)             | `CommitUnknown`    | they may or may not be written; reload the rows before submitting again, which could write them twice |
  | any time a manual transaction is open | `TransactionLost`  | the server rolled back the transaction with every change submitted into it; the pending changes are not written either |
  | during Commit (manual mode)           | `CommitUnknown`    | as above, for the whole transaction |
  | during Rollback (manual mode)         | none               | the server did what was asked: the rows are read again |

  The changes being submitted always stay pending: they are either not written or not known to
  be. A manual transaction lost between submits is noticed when the tab hears of the loss, not
  at the next click. Only a new transaction connects again: Submit never carries on a
  transaction on a new session as if it were the old one.
- **Changing a structure** (`StructureEditorNotifier.apply`, `StructureConnectionLost`): where
  DDL is transactional (PostgreSQL, SQLite), a loss before COMMIT changed nothing and keeps the
  edits; a loss during COMMIT may have applied them, so the table is read again. MariaDB runs the
  statements one at a time and commits each: the error lists those that ran, the one that may or
  may not have, and those that did not run, and the table is read again so that nothing is
  written twice.
- **The tree's connection** reconnects on its next read after a loss.

Tests: `test/state/connection_lost_test.dart` loses real SQLite connections at chosen
statements (`LosingConnection`), which also shows the rollback; `test/drivers/connection_lost_test.dart`
has the PostgreSQL and MariaDB servers end the session between and during queries, and checks
that they roll back the open transaction.
