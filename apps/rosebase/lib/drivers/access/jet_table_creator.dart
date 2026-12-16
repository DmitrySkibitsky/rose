// New tables in a Jet 4 or ACE file, and dropping them, as Jackcess'
// TableCreator writes them (docs/architecture/008-access.md#table-definitions).

import 'dart:typed_data';

import 'jet_database.dart';
import 'jet_file.dart';
import 'jet_format.dart';
import 'jet_index.dart';
import 'jet_properties.dart';
import 'jet_relationships.dart';
import 'jet_row_writer.dart';
import 'jet_table.dart';
import 'jet_table_writer.dart';
import 'jet_usage_map.dart';

/// A column of a table to create. [length] is in characters for text, in
/// bytes for binary; Decimal has [precision] and [scale].
final class const JetNewColumn({
  required final String name,
  required final JetColumnType type,
  final int length = 0,
  final int precision = 18,
  final int scale = 0,
  final bool autoNumber = false,

  /// Access' `Required` property: a row must give it a value.
  final bool required = false,

  /// Access' `DefaultValue` property, an Access expression such as `"M"`,
  /// `0` or `Date()`; null for none.
  final String? defaultValue,
});

/// The properties Access keeps of [column]: written into [maps].
void _columnProperties(JetPropertyMaps maps, JetNewColumn column) {
  if (column.required) {
    maps.set(column.name, 'Required', .boolean, Uint8List.fromList([1]));
  }
  if (column.defaultValue case final value?) {
    maps.set(column.name, 'DefaultValue', .memo, _utf16(value));
  }
}

Uint8List _utf16(String text) {
  final out = Uint8List(text.length * 2);
  for (final (i, u) in text.codeUnits.indexed) {
    out[i * 2] = u & 0xFF;
    out[i * 2 + 1] = u >> 8;
  }
  return out;
}

/// The catalog row of the table whose definition is on [page], to change.
({JetTable catalog, JetStoredRow row}) _catalogRow(JetDatabase db, int page) {
  final catalog = db.table('MSysObjects')!;
  final id = catalog.columns.indexWhere((c) => c.name == 'Id');
  for (final row in catalog.storedRows(db.file)) {
    if (row.values[id] == page) return (catalog: catalog, row: row);
  }
  throw const JetFormatException('A table is missing from the catalog');
}

/// Writes [change] to the property maps of table [table]'s catalog row.
void _changeProperties(
  JetDatabase db,
  JetTable table,
  void Function(JetPropertyMaps maps) change,
) {
  final (:catalog, :row) = _catalogRow(db, table.definitionPage);
  final at = catalog.columns.indexWhere((c) => c.name == 'LvProp');
  if (at < 0) throw const JetFormatException('The catalog keeps no properties');
  final maps = JetPropertyMaps.read(db.file, row.values[at] as Uint8List?);
  change(maps);
  final values = [...row.values];
  values[at] = maps.encode();
  final writer = JetTableWriter(db.file, catalog);
  writer.update((page: row.page, row: row.row), row, values);
  writer.finish();
  db.forgetCatalog();
}

/// An index of a table to create: its columns, each ascending or not.
final class const JetNewIndex({
  required final String name,
  required final List<(String, bool)> columns,
  final bool primary = false,
  final bool unique = false,
  final bool required = false,
  final bool ignoresNulls = false,
});

/// The value Jackcess and Access put in a definition's header, columns and
/// logical indexes.
const _tableMagic = 1625;
const _indexMagic = 1923;

/// A user table's type in its definition.
const _userTable = 0x4E;

/// Bytes of a definition's parts in Jet 4 and ACE.
const _headerSize = 63;
const _realIndexCountSize = 12;
const _columnSize = 25;
const _realIndexSize = 52;
const _logicalIndexSize = 28;
const _longValueMapSize = 10;

/// A usage map row: its type, first page and bitmap.
const _mapRowSize = 5 + 64;

/// What Access grants on a new object (`MSysACEs.ACM`).
const _fullAccess = 1048575;

/// The catalog's ParentId of the database's own objects.
const _databaseParent = 0xF000000;

/// Adds table [name] with [columns] and [indexes] to [db]'s file, in its
/// current change; [now] is when, in the copy's text of a date. The
/// file's [JetFile.commit] writes it. Its definition: [JetTable.read]
/// reads it before the catalog does.
JetTable jetCreateTable(
  JetDatabase db,
  String name,
  List<JetNewColumn> columns,
  List<JetNewIndex> indexes, {
  required String now,
}) {
  final file = db.file;
  if (file.layout == .jet3) {
    throw const JetValueException('Access 97 files are not changed here');
  }
  _checkName(name, 'table');
  if (db.objects.any((o) => o.name.toLowerCase() == name.toLowerCase())) {
    throw JetValueException('There is already an object named $name');
  }
  if (columns.isEmpty) {
    throw const JetValueException('A table needs at least one column');
  }
  final names = <String>{};
  for (final c in columns) {
    _checkName(c.name, 'column');
    if (!names.add(c.name.toLowerCase())) {
      throw JetValueException('Column ${c.name} is there twice');
    }
  }
  if (columns.where((c) => c.autoNumber).length > 1) {
    throw const JetValueException('A table has at most one AutoNumber');
  }
  for (final index in indexes) {
    _checkName(index.name, 'index');
    for (final (column, _) in index.columns) {
      if (!names.contains(column.toLowerCase())) {
        throw JetValueException('Index ${index.name} names no column $column');
      }
    }
  }
  if (indexes.where((i) => i.primary).length > 1) {
    throw const JetValueException('A table has one primary key at most');
  }

  final textOrder = file.version.code >= JetVersion.ace14.code ? 1 : 0;
  final longColumns = [
    for (final (i, c) in columns.indexed)
      if (c.type.isLong) i,
  ];
  final definitionPage = allocatePage(file);
  final mapPage = allocatePage(file);

  // The maps' page: the table's owned and free pages, each index's pages
  // (its root first), each long-value column's owned and free pages.
  final mapCount = 2 + indexes.length + 2 * longColumns.length;
  if (mapCount * (_mapRowSize + 2) > file.pageSize - 14) {
    throw const JetValueException('The table has too many indexes');
  }
  final map = file.edit(mapPage)..fillRange(0, file.pageSize, 0);
  map[0] = 0x01;
  map[1] = 0x01;
  ByteData.sublistView(map).setUint16(2, file.pageSize - 14, .little);
  final roots = <int>[];
  for (var i = 0; i < mapCount; i++) {
    final row = Uint8List(_mapRowSize);
    if (i == 0) {
      row[0] = 0x01;
    } else if (i >= 2 && i < 2 + indexes.length) {
      final root = allocatePage(file);
      roots.add(root);
      ByteData.sublistView(row).setUint32(1, root, .little);
      row[5] = 1;
      _writeEmptyLeaf(file, root, definitionPage);
    }
    jetAddRow(file, mapPage, row);
  }

  // The definition.
  final out = BytesBuilder();
  final header = ByteData(_headerSize);
  header.setUint8(0, 0x02);
  header.setUint8(1, 0x01);
  header.setUint32(8, 0, .little);
  header.setUint32(12, _tableMagic, .little);
  // "This makes autonumbering work in Access", as Jackcess has it.
  header.setUint8(24, 1);
  header.setUint8(40, _userTable);
  header.setUint16(41, columns.length, .little);
  header.setUint16(43, columns.where((c) => _variable(c.type)).length, .little);
  header.setUint16(45, columns.length, .little);
  header.setUint32(47, indexes.length, .little);
  header.setUint32(51, indexes.length, .little);
  header.setUint32(55, 0 | mapPage << 8, .little);
  header.setUint32(59, 1 | mapPage << 8, .little);
  out.add(header.buffer.asUint8List());
  out.add(Uint8List(_realIndexCountSize * indexes.length));

  final shortVariable = columns
      .where((c) => _variable(c.type) && !c.type.isLong)
      .length;
  var fixedOffset = 0;
  var varIndex = 0;
  var longIndex = shortVariable;
  for (final (number, c) in columns.indexed) {
    final block = ByteData(_columnSize);
    block.setUint8(0, c.type.code);
    block.setUint32(1, _tableMagic, .little);
    block.setUint16(5, number, .little);
    final variable = _variable(c.type);
    block.setUint16(
      7,
      !variable
          ? varIndex
          : c.type.isLong
          ? longIndex++
          : varIndex++,
      .little,
    );
    block.setUint16(9, number, .little);
    if (c.type == .text || c.type == .memo) {
      block.setUint16(11, 1033, .little);
      block.setUint8(14, textOrder);
    } else if (c.type == .numeric) {
      block.setUint8(11, c.precision);
      block.setUint8(12, c.scale);
    }
    var flags = 0x02;
    if (!variable) flags |= 0x01;
    if (c.autoNumber) flags |= c.type == .guid ? 0x40 : 0x04;
    block.setUint8(15, flags);
    // Unicode compression, Access' default for text.
    if (c.type == .text || c.type == .memo) block.setUint8(16, 0x01);
    if (!variable && c.type != .boolean) {
      block.setUint16(21, fixedOffset, .little);
      fixedOffset += c.type.fixedSize;
    }
    block.setUint16(23, _length(c), .little);
    out.add(block.buffer.asUint8List());
  }
  for (final c in columns) {
    out.add(_name(c.name));
  }

  int numberOf(String column) =>
      columns.indexWhere((c) => c.name.toLowerCase() == column.toLowerCase());
  for (final (i, index) in indexes.indexed) {
    final block = ByteData(_realIndexSize);
    block.setUint32(0, _indexMagic, .little);
    for (var k = 0; k < 10; k++) {
      final at = 4 + k * 3;
      if (k < index.columns.length) {
        final (column, ascending) = index.columns[k];
        block.setUint16(at, numberOf(column), .little);
        block.setUint8(at + 2, ascending ? 1 : 0);
      } else {
        block.setUint16(at, 0xFFFF, .little);
      }
    }
    block.setUint32(34, (2 + i) | mapPage << 8, .little);
    block.setUint32(38, roots[i], .little);
    var flags = 0x80;
    if (index.primary || index.unique) flags |= 0x01;
    if (index.ignoresNulls) flags |= 0x02;
    if (index.primary || index.required) flags |= 0x08;
    block.setUint8(46, flags);
    out.add(block.buffer.asUint8List());
  }
  for (final (i, index) in indexes.indexed) {
    final block = ByteData(_logicalIndexSize);
    block.setUint32(0, _tableMagic, .little);
    block.setUint32(4, i, .little);
    block.setUint32(8, i, .little);
    block.setInt32(13, -1, .little);
    block.setUint8(23, index.primary ? 1 : 0);
    out.add(block.buffer.asUint8List());
  }
  for (final index in indexes) {
    out.add(_name(index.name));
  }
  for (final (k, i) in longColumns.indexed) {
    final block = ByteData(_longValueMapSize);
    block.setUint16(0, i, .little);
    final owned = 2 + indexes.length + 2 * k;
    block.setUint32(2, owned | mapPage << 8, .little);
    block.setUint32(6, (owned + 1) | mapPage << 8, .little);
    out.add(block.buffer.asUint8List());
  }
  out.add(const [0xFF, 0xFF]);
  final definition = out.takeBytes();
  ByteData.sublistView(definition).setUint32(8, definition.length, .little);
  _writeDefinition(file, [definitionPage], definition);

  final properties = JetPropertyMaps.read(file, null);
  for (final c in columns) {
    _columnProperties(properties, c);
  }
  _addToCatalog(
    db,
    name,
    definitionPage,
    now,
    columns.any((c) => c.required || c.defaultValue != null)
        ? properties.encode()
        : null,
  );
  return JetTable.read(file, name, definitionPage);
}

/// Removes table [name] from [db]'s file, in its current change: its
/// catalog and permission rows, and every page it had. A table a
/// relationship names stays.
void jetDropTable(JetDatabase db, String name) {
  final file = db.file;
  final table = db.table(name);
  if (table == null) throw JetValueException('No table named $name');
  for (final r in readRelationships(db)) {
    if (r.table.toLowerCase() == name.toLowerCase() ||
        r.referencedTable.toLowerCase() == name.toLowerCase()) {
      throw JetValueException(
        'Relationship ${r.name} names table $name: delete it in Access first',
      );
    }
  }
  final pages = <int>{
    ..._definitionPages(file, table.definitionPage),
    ...table.dataPages(file),
    for (final index in table.physicalIndexes)
      ..._mapPages(file, index.usageMap),
    for (final maps in table.longValueMaps.values)
      ..._mapPages(file, maps.owned),
  };
  // The maps' own page goes when nothing else keeps rows on it.
  final mapPage = table.ownedPagesMap.page;
  final catalog = db.table('MSysObjects')!;
  final writer = JetTableWriter(file, catalog);
  final id = catalog.columns.indexWhere((c) => c.name == 'Id');
  for (final row in catalog.storedRows(file)) {
    if (row.values[id] == table.definitionPage) {
      writer.delete((page: row.page, row: row.row));
    }
  }
  writer.finish();
  if (db.table('MSysACEs') case final aces?) {
    final aceWriter = JetTableWriter(file, aces);
    final objectId = aces.columns.indexWhere((c) => c.name == 'ObjectId');
    for (final row in aces.storedRows(file)) {
      if (row.values[objectId] == table.definitionPage) {
        aceWriter.delete((page: row.page, row: row.row));
      }
    }
    aceWriter.finish();
  }
  if (!_mapPageShared(db, table, mapPage)) pages.add(mapPage);
  final global = JetUsageMap.global(file);
  for (final page in pages) {
    file.edit(page).fillRange(0, file.pageSize, 0);
    global.markFree(page);
  }
}

/// Adds [index] to table [tableName] of [db], in the file's current
/// change, and puts the table's rows into it, as Jackcess' TableUpdater
/// adds one: its blocks after the definition's others, so that no index
/// already there, nor a relationship that names one, changes number.
void jetCreateIndex(JetDatabase db, String tableName, JetNewIndex index) {
  final file = db.file;
  if (file.layout == .jet3) {
    throw const JetValueException('Access 97 files are not changed here');
  }
  final table = db.table(tableName);
  if (table == null) throw JetValueException('No table named $tableName');
  _checkName(index.name, 'index');
  if (table.indexes.any(
    (i) => i.name.toLowerCase() == index.name.toLowerCase(),
  )) {
    throw JetValueException('Table $tableName has an index ${index.name}');
  }
  if (index.primary && table.indexes.any((i) => i.primary)) {
    throw JetValueException('Table $tableName has a primary key already');
  }
  final numbers = [
    for (final (column, _) in index.columns)
      table.columns
              .where((c) => c.name.toLowerCase() == column.toLowerCase())
              .firstOrNull
              ?.number ??
          (throw JetValueException('Table $tableName has no column $column')),
  ];
  final (page, pages) = _readDefinition(file, table.definitionPage);
  final data = ByteData.sublistView(page);
  final length = page.length;
  final columnCount = data.getUint16(45, .little);
  final logicalCount = data.getUint32(47, .little);
  final realCount = data.getUint32(51, .little);

  // Where each part of the definition ends.
  final countsEnd = _headerSize + _realIndexCountSize * realCount;
  var at = countsEnd + _columnSize * columnCount;
  for (var i = 0; i < columnCount; i++) {
    at += 2 + data.getUint16(at, .little);
  }
  final realEnd = at + _realIndexSize * realCount;
  final logicalEnd = realEnd + _logicalIndexSize * logicalCount;
  at = logicalEnd;
  for (var i = 0; i < logicalCount; i++) {
    at += 2 + data.getUint16(at, .little);
  }
  final namesEnd = at;

  // Its pages: an empty root, in a map on a page with room for one.
  final root = allocatePage(file);
  _writeEmptyLeaf(file, root, table.definitionPage);
  final mapRow = Uint8List(_mapRowSize);
  ByteData.sublistView(mapRow).setUint32(1, root, .little);
  mapRow[5] = 1;
  var mapPage = table.ownedPagesMap.page;
  if (!jetRowFits(file.page(mapPage), _mapRowSize)) {
    mapPage = allocatePage(file);
    final map = file.edit(mapPage)..fillRange(0, file.pageSize, 0);
    map[0] = 0x01;
    map[1] = 0x01;
    ByteData.sublistView(map).setUint16(2, file.pageSize - 14, .little);
  }
  final mapNumber = jetAddRow(file, mapPage, mapRow);

  final real = ByteData(_realIndexSize);
  real.setUint32(0, _indexMagic, .little);
  for (var k = 0; k < 10; k++) {
    final pos = 4 + k * 3;
    if (k < numbers.length) {
      real.setUint16(pos, numbers[k], .little);
      real.setUint8(pos + 2, index.columns[k].$2 ? 1 : 0);
    } else {
      real.setUint16(pos, 0xFFFF, .little);
    }
  }
  real.setUint32(34, mapNumber | mapPage << 8, .little);
  real.setUint32(38, root, .little);
  var flags = 0x80;
  if (index.primary || index.unique) flags |= 0x01;
  if (index.ignoresNulls) flags |= 0x02;
  if (index.primary || index.required) flags |= 0x08;
  real.setUint8(46, flags);
  final logical = ByteData(_logicalIndexSize);
  logical.setUint32(0, _tableMagic, .little);
  logical.setUint32(4, logicalCount, .little);
  logical.setUint32(8, realCount, .little);
  logical.setInt32(13, -1, .little);
  logical.setUint8(23, index.primary ? 1 : 0);

  final old = Uint8List.sublistView(page, 0, length);
  final definition = Uint8List.fromList([
    ...old.sublist(0, countsEnd),
    ...Uint8List(_realIndexCountSize),
    ...old.sublist(countsEnd, realEnd),
    ...real.buffer.asUint8List(),
    ...old.sublist(realEnd, logicalEnd),
    ...logical.buffer.asUint8List(),
    ...old.sublist(logicalEnd, namesEnd),
    ..._name(index.name),
    ...old.sublist(namesEnd),
  ]);
  ByteData.sublistView(definition)
    ..setUint32(8, definition.length, .little)
    ..setUint32(47, logicalCount + 1, .little)
    ..setUint32(51, realCount + 1, .little);
  _writeDefinition(file, pages, definition);

  db.forget(tableName);
  final changed = db.table(tableName)!;
  final writer = JetTableWriter(file, changed);
  writer.indexAllRows(realCount);
  writer.finish();
  db.forget(tableName);
}

/// Adds [column] to table [tableName] of [db], in the file's current
/// change, as Jackcess' TableUpdater adds one: the next column number, the
/// next variable-length place or the fixed one after the others, its block
/// and name after the others, and the maps of a long value's pages. The
/// rows already there are not touched: the column is past their end, and
/// Null in each.
void jetAddColumn(JetDatabase db, String tableName, JetNewColumn column) {
  final file = db.file;
  if (file.layout == .jet3) {
    throw const JetValueException('Access 97 files are not changed here');
  }
  final table = db.table(tableName);
  if (table == null) throw JetValueException('No table named $tableName');
  _checkName(column.name, 'column');
  if (table.columns.any(
    (c) => c.name.toLowerCase() == column.name.toLowerCase(),
  )) {
    throw JetValueException('Table $tableName has a column ${column.name}');
  }
  if (column.autoNumber) {
    throw const JetValueException(
      'An AutoNumber is not added to a table that exists: its rows would '
      'need numbers',
    );
  }
  if (column.required && table.rowCount > 0) {
    throw const JetValueException(
      'A required column is not added to a table that has rows: they have '
      'no value in it',
    );
  }
  final (page, pages) = _readDefinition(file, table.definitionPage);
  final data = ByteData.sublistView(page);
  final length = page.length;
  final maxColumns = data.getUint16(41, .little);
  final varColumns = data.getUint16(43, .little);
  final columnCount = data.getUint16(45, .little);
  final logicalCount = data.getUint32(47, .little);
  final realCount = data.getUint32(51, .little);

  final blocksEnd =
      _headerSize + _realIndexCountSize * realCount + _columnSize * columnCount;
  var at = blocksEnd;
  for (var i = 0; i < columnCount; i++) {
    at += 2 + data.getUint16(at, .little);
  }
  final namesEnd = at;
  at += _realIndexSize * realCount + _logicalIndexSize * logicalCount;
  for (var i = 0; i < logicalCount; i++) {
    at += 2 + data.getUint16(at, .little);
  }
  // The long values' maps run up to an unused column number.
  while (at + 2 <= length && data.getUint16(at, .little) != 0xFFFF) {
    at += _longValueMapSize;
  }
  final mapsEnd = at;

  final variable = _variable(column.type);
  var varIndex = 0;
  var fixedOffset = 0;
  for (final c in table.columns) {
    if (!c.isFixed && c.varIndex >= varIndex) varIndex = c.varIndex + 1;
    if (c.isFixed && c.type != .boolean) {
      final end =
          c.fixedOffset + (c.type.fixedSize > 0 ? c.type.fixedSize : c.length);
      if (end > fixedOffset) fixedOffset = end;
    }
  }
  final number = maxColumns;
  final block = ByteData(_columnSize);
  block.setUint8(0, column.type.code);
  block.setUint32(1, _tableMagic, .little);
  block.setUint16(5, number, .little);
  block.setUint16(7, varIndex, .little);
  block.setUint16(9, columnCount, .little);
  if (column.type == .text || column.type == .memo) {
    block.setUint16(11, 1033, .little);
    block.setUint8(14, file.version.code >= JetVersion.ace14.code ? 1 : 0);
    block.setUint8(16, 0x01);
  } else if (column.type == .numeric) {
    block.setUint8(11, column.precision);
    block.setUint8(12, column.scale);
  }
  block.setUint8(15, variable ? 0x02 : 0x03);
  if (!variable && column.type != .boolean) {
    block.setUint16(21, fixedOffset, .little);
  }
  block.setUint16(23, _length(column), .little);

  Uint8List longMaps = Uint8List(0);
  if (column.type.isLong) {
    var mapPage = table.ownedPagesMap.page;
    if (!jetRowFits(file.page(mapPage), 2 * (_mapRowSize + 2))) {
      mapPage = allocatePage(file);
      final map = file.edit(mapPage)..fillRange(0, file.pageSize, 0);
      map[0] = 0x01;
      map[1] = 0x01;
      ByteData.sublistView(map).setUint16(2, file.pageSize - 14, .little);
    }
    final owned = jetAddRow(file, mapPage, Uint8List(_mapRowSize));
    final free = jetAddRow(file, mapPage, Uint8List(_mapRowSize));
    final maps = ByteData(_longValueMapSize)
      ..setUint16(0, number, .little)
      ..setUint32(2, owned | mapPage << 8, .little)
      ..setUint32(6, free | mapPage << 8, .little);
    longMaps = maps.buffer.asUint8List();
  }

  final old = Uint8List.sublistView(page, 0, length);
  final definition = Uint8List.fromList([
    ...old.sublist(0, blocksEnd),
    ...block.buffer.asUint8List(),
    ...old.sublist(blocksEnd, namesEnd),
    ..._name(column.name),
    ...old.sublist(namesEnd, mapsEnd),
    ...longMaps,
    ...old.sublist(mapsEnd),
  ]);
  ByteData.sublistView(definition)
    ..setUint32(8, definition.length, .little)
    ..setUint16(41, maxColumns + 1, .little)
    ..setUint16(43, varColumns + (variable ? 1 : 0), .little)
    ..setUint16(45, columnCount + 1, .little);
  _writeDefinition(file, pages, definition);
  db.forget(tableName);
  if (column.required || column.defaultValue != null) {
    _changeProperties(db, table, (maps) => _columnProperties(maps, column));
  }
}

/// A table's definition as one run of bytes (its first page whole, the
/// others after their 8-byte header, as the reader joins them), and its
/// pages.
(Uint8List, List<int>) _readDefinition(JetFile file, int first) {
  final pages = _definitionPages(file, first).toList();
  final out = BytesBuilder(copy: false);
  for (final (i, number) in pages.indexed) {
    final page = file.page(number);
    out.add(i == 0 ? page : Uint8List.sublistView(page, 8));
  }
  final bytes = out.takeBytes();
  final length = ByteData.sublistView(bytes).getUint32(8, .little);
  return (Uint8List.sublistView(bytes, 0, length), pages);
}

/// Writes [definition] over [pages], a definition's, as Jackcess splits
/// one: the first page whole, each next after a header naming no next
/// page; pages added as it grows, freed as it shrinks.
void _writeDefinition(JetFile file, List<int> pages, Uint8List definition) {
  final size = file.pageSize;
  final chunks = <Uint8List>[
    Uint8List.sublistView(definition, 0, definition.length.clamp(0, size)),
    for (var at = size; at < definition.length; at += size - 8)
      Uint8List.sublistView(
        definition,
        at,
        at + size - 8 < definition.length ? at + size - 8 : definition.length,
      ),
  ];
  final numbers = [
    for (var i = 0; i < chunks.length; i++)
      i < pages.length ? pages[i] : allocatePage(file),
  ];
  for (final (i, chunk) in chunks.indexed) {
    final page = file.edit(numbers[i])..fillRange(0, size, 0);
    final used = i == 0 ? chunk.length : 8 + chunk.length;
    if (i == 0) {
      page.setAll(0, chunk);
    } else {
      page[0] = 0x02;
      page[1] = 0x01;
      page.setAll(8, chunk);
    }
    ByteData.sublistView(page)
      ..setUint32(4, i + 1 < numbers.length ? numbers[i + 1] : 0, .little)
      ..setUint16(2, size - used - 8 < 0 ? 0 : size - used - 8, .little);
  }
  final global = JetUsageMap.global(file);
  for (final number in pages.skip(chunks.length)) {
    file.edit(number).fillRange(0, size, 0);
    global.markFree(number);
  }
}

bool _variable(JetColumnType type) => switch (type) {
  .text || .memo || .binary || .ole || .bigBinary => true,
  _ => false,
};

int _length(JetNewColumn c) => switch (c.type) {
  .text => c.length * 2,
  .binary => c.length,
  .memo || .ole => 0,
  .boolean => 1,
  _ => c.type.fixedSize,
};

/// A name as a definition holds it: its length in bytes, then UTF-16LE.
Uint8List _name(String name) {
  final units = name.codeUnits;
  final out = ByteData(2 + units.length * 2);
  out.setUint16(0, units.length * 2, .little);
  for (final (i, u) in units.indexed) {
    out.setUint16(2 + i * 2, u, .little);
  }
  return out.buffer.asUint8List();
}

/// Access' rules for an object's name: at most 64 characters, none of
/// `.!`[]`, no leading space, no control characters.
void _checkName(String name, String what) {
  if (name.isEmpty ||
      name.length > 64 ||
      name.startsWith(' ') ||
      RegExp(r'[.!`\[\]\x00-\x1F]').hasMatch(name)) {
    throw JetValueException('"$name" is not a name Access takes for a $what');
  }
}

/// An index root with no entries.
void _writeEmptyLeaf(JetFile file, int number, int definitionPage) {
  final page = file.edit(number)..fillRange(0, file.pageSize, 0);
  final data = ByteData.sublistView(page);
  page[0] = 0x04;
  page[1] = 0x01;
  data.setUint16(2, file.pageSize - JetIndexPage.entriesStart, .little);
  data.setUint32(4, definitionPage, .little);
}

/// The catalog row and permissions of a new table, as Jackcess adds them:
/// under the `Tables` container, owned as the database's properties are,
/// with the permissions the container's entries give.
void _addToCatalog(
  JetDatabase db,
  String name,
  int id,
  String now,
  Uint8List? properties,
) {
  final file = db.file;
  final catalog = db.table('MSysObjects')!;
  int at(String column) => catalog.columns.indexWhere((c) => c.name == column);
  int? tables;
  Uint8List? owner;
  for (final row in catalog.rows(file)) {
    final rowName = row[at('Name')];
    if (rowName == 'Tables' && row[at('ParentId')] == _databaseParent) {
      tables = row[at('Id')] as int?;
    }
    if (rowName == 'MSysDb') owner = row[at('Owner')] as Uint8List?;
  }
  if (tables == null) {
    throw const JetFormatException('The catalog has no Tables container');
  }
  final values = List<Object?>.filled(catalog.columns.length, null);
  void put(String column, Object? value) {
    final i = at(column);
    if (i >= 0) values[i] = value;
  }

  put('Id', id);
  put('ParentId', tables);
  put('Name', name);
  put('Type', 1);
  put('DateCreate', now);
  put('DateUpdate', now);
  put('Flags', 0);
  put('Owner', owner == null || owner.isEmpty ? _defaultSid : owner);
  put('LvProp', properties);
  final writer = JetTableWriter(file, catalog);
  writer.insert(values);
  writer.finish();

  final aces = db.table('MSysACEs');
  if (aces == null) return;
  int ace(String column) => aces.columns.indexWhere((c) => c.name == column);
  final sids = [
    for (final row in aces.rows(file))
      if (row[ace('ObjectId')] == tables) row[ace('SID')] as Uint8List,
  ];
  final aceWriter = JetTableWriter(file, aces);
  for (final sid in sids.isEmpty ? [_defaultSid] : sids) {
    final row = List<Object?>.filled(aces.columns.length, null);
    row[ace('ACM')] = _fullAccess;
    row[ace('FInheritable')] = 0;
    row[ace('ObjectId')] = id;
    row[ace('SID')] = sid;
    aceWriter.insert(row);
  }
  aceWriter.finish();
}

/// Jackcess' owner and permission holder when the file names none.
final _defaultSid = Uint8List.fromList([0xA6, 0x33]);

Iterable<int> _definitionPages(JetFile file, int first) sync* {
  var page = first;
  final seen = <int>{};
  while (page != 0 && seen.add(page)) {
    yield page;
    page = ByteData.sublistView(file.page(page)).getUint32(4, .little);
  }
}

Iterable<int> _mapPages(JetFile file, ({int row, int page}) map) {
  final found = file.row(map.page, map.row);
  if (found == null) return const [];
  return usageMapPages(file, found.page, found.start, found.end);
}

/// Whether a table other than [table] keeps its maps on [page].
bool _mapPageShared(JetDatabase db, JetTable table, int page) {
  for (final o in db.objects) {
    if (o.type != .table || o.id == table.definitionPage) continue;
    final other = db.table(o.name);
    if (other?.ownedPagesMap.page == page) return true;
  }
  return false;
}
