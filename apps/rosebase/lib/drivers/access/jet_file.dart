import 'dart:io';
import 'dart:typed_data';

import 'jet_crypto.dart';
import 'jet_format.dart';

/// A file the reader cannot read: not an Access database, encrypted in a way
/// it does not support, or damaged. The message is the database's error, as
/// a server's would be.
final class const JetFormatException(final String message)
    implements Exception {
  @override
  String toString() => message;
}

const _notAccess = 'Not a Microsoft Access database file';

/// The fixed key that masks part of the first page of every file.
const _headerKey = [0xC7, 0xDA, 0x39, 0x6B];

/// Pages kept in memory; a table scan reads each page once, the catalog
/// and long values come back to a few.
const _cachedPages = 256;

/// A Jet or ACE database file, read page by page.
class JetFile._(
  final String path,
  final RandomAccessFile _file,
  final JetVersion version,

  /// The Windows code page of a Jet 3 file's text; Jet 4 text is Unicode.
  final int codePage,

  /// Non-zero when the pages of a Jet 3 or Jet 4 file are RC4-encrypted.
  final int _databaseKey,
  var int pageCount, {
  final bool writable = false,

  /// How the pages of an ACE file encrypted with a password are read.
  final JetPageCipher? _cipher,
}) {
  // Insertion order is the order of last use.
  final _cache = <int, Uint8List>{};

  /// Pages changed or added since the last [commit], by number.
  final _changed = <int, Uint8List>{};
  int? _committedPages;

  /// Whether its pages are encrypted: read decrypted, written encrypted
  /// again.
  bool get encrypted => _databaseKey != 0 || _cipher != null;

  JetLayout get layout => version.layout;
  int get pageSize => layout.pageSize;

  /// Opens the file at [path] for reading, and for [writable] also for
  /// writing; throws [JetFormatException] when it is not an Access database
  /// the reader can read, [JetPasswordException] when it needs a [password]
  /// it was not given.
  static JetFile open(String path, {bool writable = false, String? password}) {
    // Append mode reads and writes anywhere; Dart has no plain read-write.
    final file = File(path)
        .openSync(mode: writable ? FileMode.append : FileMode.read);
    try {
      final length = file.lengthSync();
      if (length < 2048) throw const JetFormatException(_notAccess);
      final header = Uint8List(2048);
      // Append mode starts at the end.
      file.setPositionSync(0);
      file.readIntoSync(header);
      final version = JetVersion.fromCode(header[0x14]);
      final engine = String.fromCharCodes(header.sublist(4, 19));
      if (version == null ||
          header[0] != 0 ||
          !(engine == 'Standard Jet DB' || engine == 'Standard ACE DB')) {
        throw const JetFormatException(_notAccess);
      }
      final layout = version.layout;
      if (length < layout.pageSize * 3) {
        throw const JetFormatException(_notAccess);
      }
      final raw = Uint8List.fromList(header);
      final masked = Uint8List.sublistView(
        header,
        0x18,
        0x18 + layout.headerMaskLength,
      );
      rc4(_headerKey, masked);
      final data = ByteData.sublistView(header);
      final codePage = data.getUint16(0x3C, .little);
      // ACE files keep their own encryption elsewhere; the key field of a
      // Jet 3 or Jet 4 file is what encrypts its pages.
      final key = data.getUint32(0x3E, .little);
      final jet = JetFile._(
        path,
        file,
        version,
        codePage,
        version.isAce ? 0 : key,
        length ~/ layout.pageSize,
        writable: writable,
        cipher: version.isAce ? jetOfficeCipher(raw, key, password) : null,
      );
      // Page 2 is always the catalog's table definition.
      if (jet.page(2)[0] != 0x02) {
        throw const JetFormatException(_notAccess);
      }
      return jet;
    } on Object {
      file.closeSync();
      rethrow;
    }
  }

  /// Page [number], decrypted, as changed since the last [commit]. The list
  /// must not be changed: [edit] gives one that may.
  Uint8List page(int number) {
    final changed = _changed[number];
    if (changed != null) return changed;
    final cached = _cache.remove(number);
    if (cached != null) return _cache[number] = cached;
    if (number < 0 || number >= pageCount) {
      throw JetFormatException('Page $number is outside the file');
    }
    final bytes = Uint8List(pageSize);
    _file.setPositionSync(number * pageSize);
    if (_file.readIntoSync(bytes) != pageSize) {
      throw JetFormatException('Page $number is cut short');
    }
    if (_cipher case final cipher? when number > 0) {
      cipher.decrypt(bytes, number);
    } else if (_databaseKey != 0 && number > 0) {
      final key = _databaseKey ^ number;
      rc4([
        key & 0xFF,
        (key >> 8) & 0xFF,
        (key >> 16) & 0xFF,
        (key >> 24) & 0xFF,
      ], bytes);
    }
    if (_cache.length >= _cachedPages) _cache.remove(_cache.keys.first);
    return _cache[number] = bytes;
  }

  /// The bytes of row [row] of data page [pageNumber], without the flags
  /// of its offset; null for a row the page does not have.
  ({Uint8List page, int start, int end, int flags})? row(
    int pageNumber,
    int row,
  ) {
    final bytes = page(pageNumber);
    final data = ByteData.sublistView(bytes);
    final count = data.getUint16(layout.rowCountOffset, .little);
    if (row >= count) return null;
    final raw = data.getUint16(layout.rowOffsetsStart + row * 2, .little);
    final start = raw & 0x1FFF;
    final end = row == 0
        ? pageSize
        : data.getUint16(layout.rowOffsetsStart + (row - 1) * 2, .little) &
              0x1FFF;
    if (start > end || end > pageSize) {
      throw JetFormatException('Row $row of page $pageNumber is damaged');
    }
    return (page: bytes, start: start, end: end, flags: raw & 0xC000);
  }

  /// Page [number] to change; the change reaches the file at [commit].
  Uint8List edit(int number) {
    _assertWritable();
    return _changed[number] ??= Uint8List.fromList(page(number));
  }

  /// A new page of zeros at the end of the file, to fill; its number.
  /// The caller marks it used in the global page map.
  int allocate() {
    _assertWritable();
    _committedPages ??= pageCount;
    if ((pageCount + 1) * pageSize > _maxFileSize) {
      throw const JetFormatException(
        'The database would grow past 2 GiB, the most Access allows',
      );
    }
    final number = pageCount++;
    _changed[number] = Uint8List(pageSize);
    return number;
  }

  /// Writes the changed and added pages, in page order, and flushes them to
  /// the disk.
  void commit() {
    final numbers = _changed.keys.toList()..sort();
    for (final number in numbers) {
      final bytes = Uint8List.fromList(_changed[number]!);
      _cache.remove(number);
      _cache[number] = Uint8List.fromList(bytes);
      _file.setPositionSync(number * pageSize);
      _file.writeFromSync(stored(number, bytes));
    }
    _file.flushSync();
    _changed.clear();
    _committedPages = null;
  }

  /// Forgets the changes since the last [commit]: the file was not touched.
  void discard() {
    _changed.clear();
    if (_committedPages case final pages?) pageCount = pages;
    _committedPages = null;
  }

  /// Page [number] holding [bytes] as the file keeps it: encrypted as its
  /// other pages are; page 0 never is.
  Uint8List stored(int number, Uint8List bytes) {
    if (number == 0) return bytes;
    if (_cipher case final cipher?) return cipher.encrypt(bytes, number);
    if (_databaseKey == 0) return bytes;
    final key = _databaseKey ^ number;
    final out = Uint8List.fromList(bytes);
    rc4([
      key & 0xFF,
      (key >> 8) & 0xFF,
      (key >> 16) & 0xFF,
      (key >> 24) & 0xFF,
    ], out);
    return out;
  }

  void _assertWritable() {
    if (!writable) {
      throw StateError('The file is not open for writing');
    }
  }

  /// Forgets the pages read: another program changed the file.
  void forgetPages() {
    assert(_changed.isEmpty, 'Changes not written are lost');
    _cache.clear();
    pageCount = _file.lengthSync() ~/ pageSize;
  }

  void close() => _file.closeSync();
}

/// Access refuses files larger than this.
const _maxFileSize = 2 << 30;

/// Encrypts or decrypts [data] in place with RC4 and [key].
void rc4(List<int> key, Uint8List data) {
  final s = Uint8List(256);
  for (var i = 0; i < 256; i++) {
    s[i] = i;
  }
  var j = 0;
  for (var i = 0; i < 256; i++) {
    j = (j + s[i] + key[i % key.length]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  var i = 0;
  j = 0;
  for (var n = 0; n < data.length; n++) {
    i = (i + 1) & 0xFF;
    j = (j + s[i]) & 0xFF;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
    data[n] ^= s[(s[i] + s[j]) & 0xFF];
  }
}
