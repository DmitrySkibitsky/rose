import 'dart:io';

import 'package:path/path.dart' as p;

import 'log.dart';

/// The log's files in [directory]: `<name>.log` and the [keep] older ones,
/// `<name>.1.log` the newest of them. A file that passes [maxBytes] (bytes)
/// becomes `<name>.1.log`, so the log never takes much more than
/// `(keep + 1) * maxBytes`.
///
/// Writes synchronously: records are rare, and one written just before a
/// crash must be in the file.
final class LogFile._(
  final Directory directory,
  final String name,
  final int maxBytes,
  final int keep,
) {
  RandomAccessFile? _file;

  /// Opens the current file in [directory], creating both if needed.
  static LogFile open(
    Directory directory,
    String name, {
    int maxBytes = 1024 * 1024,
    int keep = 4,
  }) {
    directory.createSync(recursive: true);
    return LogFile._(directory, name, maxBytes, keep).._open();
  }

  /// The file being written.
  File get current => File(_path(0));

  /// Every file of the log that exists, newest first.
  List<File> get files => [
    for (var i = 0; i <= keep; i++)
      if (File(_path(i)) case final file when file.existsSync()) file,
  ];

  void write(LogRecord record) => writeText(format(record));

  /// Writes [text] as it is; it ends with a line break.
  void writeText(String text) {
    final file = _file;
    if (file == null) return;
    try {
      file
        ..writeStringSync(text)
        ..flushSync();
      if (file.lengthSync() >= maxBytes) _rotate();
    } on FileSystemException {
      // A full disk or a removed directory must not stop the app; the
      // records are lost until the next start.
    }
  }

  void close() {
    _file?.closeSync();
    _file = null;
  }

  /// `2026-12-10T14:03:12.123Z ERROR message rows=12 error=RangeError`,
  /// then the stack, indented.
  static String format(LogRecord record) {
    final line = StringBuffer()
      ..write(record.time.toIso8601String())
      ..write(' ')
      ..write(record.level.name.toUpperCase().padRight(8))
      ..write(record.message);
    for (final MapEntry(:key, :value) in record.fields.entries) {
      line.write(' $key=${value.text}');
    }
    if (record.errorType case final type?) line.write(' error=$type');
    line.writeln();
    if (record.stack case final stack?) {
      for (final frame in stack.split('\n')) {
        if (frame.trim().isNotEmpty) line.writeln('    $frame');
      }
    }
    return line.toString();
  }

  String _path(int index) =>
      p.join(directory.path, index == 0 ? '$name.log' : '$name.$index.log');

  void _open() {
    try {
      _file = current.openSync(mode: .append);
    } on FileSystemException {
      _file = null;
    }
  }

  void _rotate() {
    close();
    final oldest = File(_path(keep));
    if (oldest.existsSync()) oldest.deleteSync();
    for (var i = keep - 1; i >= 0; i--) {
      final file = File(_path(i));
      if (file.existsSync()) file.renameSync(_path(i + 1));
    }
    _open();
  }
}
